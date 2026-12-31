#!/usr/bin/env bash
# Disposable GitHub-hosted Linux runner only; never touches a user's device.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_OS:-}" == Linux && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]]
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[[ -d "$root/lib/studio_ui" && -d "$root/qa/android" ]]
git -C "$root" merge-base --is-ancestor b62ebb6ae371060013bf71979220a9213c87d12d HEAD
: "${RUNNER_TEMP:?}" "${ANDROID_HOME:?}" "${JAVA_HOME:?}"
sdk="$ANDROID_HOME"
adb="$sdk/platform-tools/adb"
emu="$sdk/emulator/emulator"
manager="$sdk/cmdline-tools/latest/bin/sdkmanager"
avdmanager="$sdk/cmdline-tools/latest/bin/avdmanager"
test -x "$adb"; test -x "$manager"; test -x "$avdmanager"
qa="$RUNNER_TEMP/atom-native-link-review-app"
out="$root/build/native-android-live-review"
test ! -e "$qa"; mkdir -p "$out"
# No production credentials. Only freshly staged local synthetic revision 1.
if [ -e "$root/.env" ]; then
  if grep -Eq '^[[:space:]]*[^#[:space:]]' "$root/.env"; then echo "QA requires an inert .env"; exit 1; fi
else
  printf '# Synthetic review only, no credentials.\n' > "$root/.env"
fi
curl --fail --show-error --silent --max-time 10 http://127.0.0.1:18781/api/design/native/v1 |
  python3 -c 'import json,sys; v=json.load(sys.stdin); assert v["revision"]==1 and v["products"]["atom"]["navStyle"]=="connected",v'
if [[ "${ATOM_QA_BUILD_ONLY:-}" != true ]]; then
# Check actual hardware virtualization early; do not attempt paid runners.
if [ ! -c /dev/kvm ]; then echo 'KVM device unavailable on this hosted runner'; exit 3; fi
if [ ! -r /dev/kvm ] || [ ! -w /dev/kvm ]; then sudo chown "$(id -un)" /dev/kvm; fi
test -r /dev/kvm && test -w /dev/kvm
# Standard GitHub-hosted images may ship SDK tools but no emulator executable.
if [ ! -x "$emu" ]; then "$manager" --install emulator; fi
test -x "$emu"
"$emu" -accel-check

fi

flutter create --template app --platforms android --no-pub --project-name atom_studio_link_qa "$qa"
# The device harness imports only exact copied renderer/transport source,
# with the original approved app's exact SharedPreferences versions. This
# avoids registering ANY unrelated authentication, Firebase or badge plugin.
python3 - "$qa" "$root" "$out" <<'PY'
import hashlib, pathlib, re, sys, shutil, xml.etree.ElementTree as ET
qa=pathlib.Path(sys.argv[1]); root=pathlib.Path(sys.argv[2]); out=pathlib.Path(sys.argv[3])
files=[
 'studio_ui/studio_brand_config.dart','studio_ui/studio_brand_theme.dart',
 'studio_ui/studio_design_config.dart','studio_ui/studio_native_cache.dart',
 'studio_ui/studio_native_config.dart','studio_ui/studio_ui_config.dart',
 'studio_ui/studio_ui_host.dart','studio_ui/studio_ui_theme.dart',
 'studio_ui/studio_ui_transport_io.dart','studio_ui/studio_ui_transport_stub.dart',
 'theme/app_theme.dart','widgets/atom_navigation.dart','widgets/atom_project_row.dart',
 'widgets/atom_surface.dart','widgets/primary_button.dart',
]
proof=[]
for relative in files:
 source=root/'lib'/relative; dest=qa/'lib'/relative
 dest.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(source,dest)
 raw=source.read_bytes()
 assert raw==dest.read_bytes(),relative
 proof.append(hashlib.sha256(raw).hexdigest()+'  lib/'+relative)
(out/'copied-source-sha256.txt').write_text('\n'.join(proof)+'\n')
main=(root/'qa/android/main.dart').read_text()
(qa/'lib/main.dart').write_text(main.replace("package:atom_admin/","package:atom_studio_link_qa/"))
spec=qa/'pubspec.yaml'; text=spec.read_text()
assert 'dependencies:\n' in text
text=text.replace('dependencies:\n','dependencies:\n  shared_preferences: 2.5.4\n  shared_preferences_android: 2.4.20\n  shared_preferences_platform_interface: 2.4.1\n',1)
fonts=qa/'assets/fonts';fonts.mkdir(parents=True,exist_ok=True)
for name in ['Jersey15-Regular.ttf','Jersey15-OFL.txt']:
 shutil.copyfile(root/'assets/fonts'/name,fonts/name)
text=text.replace('  uses-material-design: true','  uses-material-design: true\n  fonts:\n    - family: Jersey 15\n      fonts:\n        - asset: assets/fonts/Jersey15-Regular.ttf',1)
spec.write_text(text)
gradle=qa/'android/app/build.gradle.kts'
text=gradle.read_text()
assert 'com.example.atom_studio_link_qa' in text and 'compileOptions {' in text
gradle.write_text(text.replace('JavaVersion.VERSION_11','JavaVersion.VERSION_17'))
props=qa/'android/gradle.properties'
text=props.read_text()
text=re.sub(r'^org.gradle.jvmargs=.*$', 'org.gradle.jvmargs=-Xmx3G -XX:MaxMetaspaceSize=1G -Dfile.encoding=UTF-8', text, flags=re.M)
text=re.sub(r'^org.gradle.workers.max=.*\n?', '', text, flags=re.M)
props.write_text(text+'\norg.gradle.workers.max=2\n')
# Generated QA app ONLY. Atom production manifest is untouched.
a='http://schemas.android.com/apk/res/android'; t='http://schemas.android.com/tools'
ET.register_namespace('android',a);ET.register_namespace('tools',t)
manifest=qa/'android/app/src/main/AndroidManifest.xml'; tree=ET.parse(manifest); doc=tree.getroot()
app=doc.find('application'); assert app is not None
app.set('{'+a+'}networkSecurityConfig','@xml/qa_network_security')
doc.insert(0,ET.Element('uses-permission',{'{'+a+'}name':'android.permission.INTERNET'}))
tree.write(manifest,encoding='unicode')
xml=qa/'android/app/src/main/res/xml';xml.mkdir(parents=True,exist_ok=True)
(xml/'qa_network_security.xml').write_text('<?xml version="1.0" encoding="utf-8"?>\n<network-security-config><base-config cleartextTrafficPermitted="false"/><domain-config cleartextTrafficPermitted="true"><domain includeSubdomains="false">127.0.0.1</domain><domain includeSubdomains="false">localhost</domain></domain-config></network-security-config>')
PY
test ! -e "$qa/android/app/google-services.json"
(
 cd "$qa"
 flutter pub get
 # A clean synthetic harness has no Firebase/auth/payment/badge dependencies.
 if grep -Eq '^  (firebase_|cloud_firestore|google_sign_in|flutter_app_badger|razorpay_flutter)' pubspec.lock; then
   echo 'Unexpected unrelated app dependency in isolated harness'; exit 1
 fi
 grep -A7 '^  shared_preferences_android:' pubspec.lock
 flutter build apk --debug --target-platform="${ATOM_QA_TARGET_PLATFORMS:-android-x64}" --no-pub \
  --dart-define=ANITHIX_NATIVE_UI_ENABLED=true --dart-define=ANITHIX_NATIVE_QA_LOOPBACK=true
)
test -s "$qa/build/app/outputs/flutter-apk/app-debug.apk"
if [[ "${ATOM_QA_BUILD_ONLY:-}" == true ]]; then
  apk="$out/atom-studio-link-qa-debug.apk"
  cp "$qa/build/app/outputs/flutter-apk/app-debug.apk" "$apk"
  aapt="$(find "$sdk/build-tools" -name aapt -type f | sort -V | tail -1)"
  apksigner="$(find "$sdk/build-tools" -name apksigner -type f | sort -V | tail -1)"
  test -x "$aapt"; test -x "$apksigner"
  "$aapt" dump badging "$apk" > "$out/apk-badging.txt"
  "$aapt" dump xmltree "$apk" AndroidManifest.xml > "$out/apk-manifest.txt"
  "$apksigner" verify --verbose --print-certs "$apk" > "$out/apk-signature.txt"
  grep -F "package: name='com.example.atom_studio_link_qa'" "$out/apk-badging.txt"
  grep -F "native-code:" "$out/apk-badging.txt"
  grep -F "'arm64-v8a'" "$out/apk-badging.txt"
  grep -F "android.permission.INTERNET" "$out/apk-manifest.txt"
  grep -F "networkSecurityConfig" "$out/apk-manifest.txt"
  if grep -Ei 'firebase|google_sign_in|razorpay|flutter_app_badger' "$out/apk-manifest.txt"; then exit 1; fi
  (cd "$out"; sha256sum atom-studio-link-qa-debug.apk > apk-sha256.txt)
  git -C "$root" rev-parse HEAD > "$out/source-commit.txt"
  exit 0
fi
# AOSP system image, no Play account / user device.
available="$("$manager" --list)"
image=''
for candidate in 'system-images;android-34;default;x86_64' 'system-images;android-35;default;x86_64' 'system-images;android-34;google_apis;x86_64'; do
  if grep -Fq "$candidate" <<<"$available"; then image="$candidate"; break; fi
done
test -n "$image"
echo "Official isolated emulator image: $image"
"$manager" --install "$image"
printf 'no\n' | "$avdmanager" create avd --force -n AtomStudioLinkQA -k "$image" -d pixel_2
"$emu" -avd AtomStudioLinkQA -no-window -no-audio -no-boot-anim -no-snapshot -wipe-data \
 -gpu swiftshader_indirect -accel on -memory 2048 -cores 2 -camera-front none -camera-back none \
 >"$RUNNER_TEMP/atom-emulator.log" 2>&1 &
emu_pid=$!
device=emulator-5554
cleanup(){
  "$adb" -s "$device" reverse --remove tcp:18781 >/dev/null 2>&1 || true
  "$adb" -s "$device" emu kill >/dev/null 2>&1 || true
  kill "$emu_pid" 2>/dev/null || true
}
trap cleanup EXIT
timeout 180 "$adb" -s "$device" wait-for-device
for i in $(seq 1 90); do
  if [[ "$("$adb" -s "$device" shell getprop sys.boot_completed | tr -d '\r')" == 1 ]]; then break; fi
  sleep 2
done
[[ "$("$adb" -s "$device" shell getprop sys.boot_completed | tr -d '\r')" == 1 ]]
[[ "$("$adb" devices | awk 'NR>1 && $2=="device"{print $1}')" == "$device" ]]
"$adb" -s "$device" reverse tcp:18781 tcp:18781
"$adb" -s "$device" shell wm size 780x1688
"$adb" -s "$device" shell wm density 320
"$adb" -s "$device" shell settings put global animator_duration_scale 1
"$adb" -s "$device" install "$qa/build/app/outputs/flutter-apk/app-debug.apk"
app=com.example.atom_studio_link_qa
start(){ "$adb" -s "$device" shell am start -n "$app/.MainActivity" >/dev/null; }
resume(){ "$adb" -s "$device" shell input keyevent 3; sleep 1; start; }
phase(){
 local name="$1"
 case "$name" in alternate|stale|rollback|offline|online) ;; *) return 1;; esac
 curl -fSs --max-time 20 -X POST "http://127.0.0.1:18782/qa/native/stage/$name" |
  python3 -c 'import json,sys; v=json.load(sys.stdin); assert v["phase"]==sys.argv[1],v; print("Host-only isolated Studio stage:",v["phase"],v["revision"])' "$name"
}
assert_screen(){
 local rev="$1" nav="$2" duration="$3" design="$4"
 for i in $(seq 1 20); do
   if timeout 12 "$adb" -s "$device" shell uiautomator dump --compressed /data/local/tmp/atomqa.xml >/dev/null 2>&1; then
     local xml="$("$adb" -s "$device" shell cat /data/local/tmp/atomqa.xml)"
     if grep -Fq "QA revision $rev" <<<"$xml" && grep -Fq "QA nav $nav" <<<"$xml" &&
        grep -Fq "QA motion $duration ms" <<<"$xml" && grep -Fq "QA design revision $design" <<<"$xml"; then
       echo "Device UI verified: native=$rev design=$design nav=$nav motion=$duration"; return 0
     fi
   fi
   sleep 1
 done
 "$adb" -s "$device" logcat -d -s flutter:I | grep -F 'ATOM_NATIVE_LINK_QA' | tail -12 || true
 echo "Native emulator state did not reach expected revision=$rev nav=$nav motion=$duration design=$design"; return 1
}
shot(){ "$adb" -s "$device" exec-out screencap -p > "$out/$1.png"; test -s "$out/$1.png"; }
start
assert_screen 1 connected 220 1; shot android-01-published-default
phase alternate; resume
assert_screen 2 pill 140 1; shot android-02-alternate
"$adb" -s "$device" shell settings put global animator_duration_scale 0
resume; assert_screen 2 pill 0 1; shot android-03-reduced-motion
"$adb" -s "$device" shell settings put global animator_duration_scale 1
resume; assert_screen 2 pill 140 1
phase stale; resume; sleep 2; assert_screen 2 pill 140 1
phase rollback; resume; assert_screen 3 connected 220 1; shot android-04-rollback
phase offline; resume; sleep 2; assert_screen 3 connected 220 1
# Real process cold restart and actual Android SharedPreferences plugin storage.
"$adb" -s "$device" shell am force-stop "$app"; start
assert_screen 3 connected 220 0; shot android-05-offline-cold-cache
phase online; resume; assert_screen 3 connected 220 1
"$adb" -s "$device" logcat -d -s flutter:I | grep -F 'ATOM_NATIVE_LINK_QA' > "$out/verified-synthetic-state.txt"
echo 'Native Android emulator: actual HTTP consumer, revision edit/monotonic rollback, stale rejection, reduced system motion, persistent offline geometry.'
