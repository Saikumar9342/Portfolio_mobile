# Synthetic native Android snapshot replay (review only)

This disposable GitHub-hosted Linux runner test uses exact public-safe JSON
captured from the real Studio GET route after isolated MFA-owner-controlled
Firebase-emulator publish/alternate/rollback. It is a replay of those exact
responses, not a hosted or private Studio backend. The public Atom review
repository contains no private Studio implementation, account data, or secret.

The script creates a separate synthetic Android APK using checksum-verified,
byte-identical copies of the actual Atom native renderer and transport files.
Only the exact original SharedPreferences plugin is registered; unrelated
Firebase/auth/payment/badge app dependencies are excluded. Its only permitted cleartext destination is explicit
debug-only loopback through ADB reverse. The production Android manifest,
production HTTPS endpoint and compile gates are unchanged. Test controls are
on a separate loopback port that is never ADB-reversed. The script refuses
all targets except its newly created disposable Android emulator, and never
installs or launches the actual app, or initializes Firebase.

The review workflow first runs a native Flutter engine smoke with actual HTTP
against the recorded responses, then repeats the sequence on a real Android
emulator using actual SharedPreferences disk storage. Independent private
Studio CI verifies actual publication-to-native renderer integration on a
fresh isolated service. Those are distinct proof points.

The only uploaded outputs are synthetic screenshots, QA status lines and source
checksum evidence; no
APK artifact, signing, release or production deployment.
