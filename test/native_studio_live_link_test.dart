/// Executes only with both explicit debug QA defines. Real HTTP transport
/// talks to a disposable Studio service on fixed loopback, never production.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:atom_admin/studio_ui/studio_ui_host.dart';
import 'package:atom_admin/studio_ui/studio_native_cache.dart';
import 'package:atom_admin/theme/app_theme.dart';
import 'package:atom_admin/widgets/atom_project_row.dart';
import 'package:atom_admin/widgets/atom_navigation.dart';
import 'package:atom_admin/widgets/atom_surface.dart';
import 'package:atom_admin/widgets/primary_button.dart';

const enabled=kDebugMode&&bool.fromEnvironment('ANITHIX_NATIVE_UI_ENABLED')&&
    bool.fromEnvironment('ANITHIX_NATIVE_QA_LOOPBACK');
const _phases={'alternate','stale','rollback','offline','online'};

Future<void> stage(String name) async{
  if(!_phases.contains(name))throw StateError('Unallowlisted QA stage');
  final client=HttpClient()..connectionTimeout=const Duration(seconds:4);
  client.findProxy=(_)=>'DIRECT';
  try{
    const replay=bool.fromEnvironment('ANITHIX_NATIVE_QA_REPLAY_CONTROL');
    final request=await client.postUrl(Uri.http(replay?'127.0.0.1:18782':'127.0.0.1:18781','/qa/native/stage/$name'));
    request.followRedirects=false;
    final response=await request.close().timeout(const Duration(seconds:15));
    final text=await utf8.decoder.bind(response).join();
    expect(response.statusCode,200,reason:'QA transaction stage $name');
    final data=jsonDecode(text);
    expect(data['phase'],name);
    // Only exact isolated public revision values, no auth or identifiers.
    expect(data['revision'],isA<int>());
  } finally {client.close(force:true);}
}

Future<void> waitFor(WidgetTester tester,Finder finder,{String reason='native HTTP refresh'}) async{
  for(var i=0;i<100;i++){
    await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:100)));
    await tester.pump(const Duration(milliseconds:20));
    if(finder.evaluate().isNotEmpty)return;
  }
  fail('Timed out waiting for $reason');
}
Future<void> settleIO(WidgetTester tester) async{
  // Allow real I/O callbacks and validated persistent cache write to finish.
  for(var i=0;i<8;i++){
    await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:100)));
    await tester.pump(const Duration(milliseconds:30));
  }
  await tester.pumpAndSettle();
}
Future<void> advance(WidgetTester tester,String phase) async{
  await tester.runAsync(()=>stage(phase));
  // Same public app lifecycle entry point used on device returning foreground.
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  await tester.pump();
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pump();
}

Future<void> loadReviewFonts() async{
  final sdk=Platform.environment['FLUTTER_ROOT']??'${Platform.environment['RUNNER_TEMP']}/flutter';
  final icons=File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  expect(icons.existsSync(),isTrue,reason:'Actual widget icon font');
  await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
  final fonts=[File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),
    File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')];
  if(fonts.every((f)=>f.existsSync())){
    final loader=FontLoader('LiveReviewSans');
    for(final font in fonts)loader.addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> capture(WidgetTester tester,GlobalKey key,String name) async{
  await tester.pumpAndSettle();
  await tester.runAsync(()async{
    final object=key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image=await object.toImage(pixelRatio:2);
    final data=await image.toByteData(format:ui.ImageByteFormat.png);
    final out=Directory('build/native-live-review');await out.create(recursive:true);
    await File('${out.path}/$name.png').writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

Widget reviewApp(GlobalKey captureKey,ValueNotifier<bool> reduced)=>StudioUiHost(
  product:'atom', // no injected loaders: exercises real production transport code with fixed QA gate
  builder:(context,settings){
    final design=StudioUiHost.designOf(context),native=StudioUiHost.nativeOf(context);
    final theme=AppTheme.fromStudio(design,native:native);
    return MaterialApp(theme:theme.copyWith(textTheme:theme.textTheme.apply(fontFamily:'LiveReviewSans'),
      appBarTheme:theme.appBarTheme.copyWith(titleTextStyle:theme.appBarTheme.titleTextStyle?.copyWith(fontFamily:'LiveReviewSans'))),
      home:ValueListenableBuilder<bool>(valueListenable:reduced,builder:(context,off,child)=>
        MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:off),child:RepaintBoundary(key:captureKey,
          child:Builder(builder:(context){
            final p=AppTheme.of(context);
            return Scaffold(appBar:AppBar(title:const Text('Atom · Native link QA')),
              body:Padding(padding:EdgeInsets.all(p.inset),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Text('Native revision ${native.revision}',key:const ValueKey('native-revision')),
                Text('Design revision ${design.revision}',key:const ValueKey('design-revision')),
                Text('Motion ${p.motion(context).inMilliseconds} ms'),
                SizedBox(height:p.space),
                AtomProjectGroup(heading:'Local synthetic project',rows:[
                  AtomProjectRow(title:'QA portfolio',subtitle:'Synthetic / no account',imageUrl:'',hasLiveLink:true,onTap:(){},onLongPress:(){}),
                ]),
                SizedBox(height:p.space),const TextField(decoration:InputDecoration(hintText:'Synthetic title')),
                SizedBox(height:p.rowGap),PrimaryButton(text:'Example action',onPressed:(){}),
              ])),
              bottomNavigationBar:AtomNavigation(selectedIndex:1,onSelected:(_){}));
          }),
        )),
      ));
  });

void main(){
 testWidgets('actual Studio GET publish, edit, stale rejection, rollback, offline cache restoration and reduced motion',(tester)async{
  final original=HttpOverrides.current;
  HttpOverrides.global=null; // permit REAL fixed localhost I/O; production host never called with QA gate
  addTearDown(()=>HttpOverrides.global=original);
  SharedPreferences.setMockInitialValues({}); // engine test storage; Android QA uses actual plugin persistence
  tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  await tester.runAsync(loadReviewFonts);
  final captureKey=GlobalKey(),reduced=ValueNotifier(false);
  addTearDown(reduced.dispose);
  await tester.pumpWidget(reviewApp(captureKey,reduced));
  await waitFor(tester,find.text('Native revision 1'),reason:'actual Studio published default');
  await settleIO(tester);
  expect(find.text('Design revision 0'),findsNothing,reason:'approved public palette fetched, not fallback');
  final ctx=tester.element(find.text('Native revision 1'));
  expect(Theme.of(ctx).colorScheme.primary,const Color(0xFF3448C5));
  expect(tester.getSize(find.byKey(const ValueKey('atom-nav-silhouette'))).width,324);
  expect(tester.widget<Material>(find.byKey(const ValueKey('atom-surface-material')).first).shape,isA<RoundedRectangleBorder>());
  expect(find.byKey(const ValueKey('atom-nav-connected-1')),findsOneWidget);
  await capture(tester,captureKey,'live-01-published-default');

  await advance(tester,'alternate');
  await waitFor(tester,find.text('Native revision 2'),reason:'actual Studio alternate publish');
  await settleIO(tester);
  expect(find.byKey(const ValueKey('atom-nav-pill-1')),findsOneWidget);
  expect(tester.getSize(find.byKey(const ValueKey('atom-nav-item-1'))).width,130);
  final group=tester.widget<Material>(find.byKey(const ValueKey('atom-surface-material')).first);
  expect((group.shape as ContinuousRectangleBorder).borderRadius,BorderRadius.circular(32));
  expect(tester.widget<ClipRRect>(find.byKey(const ValueKey('atom-project-thumb'))).borderRadius,BorderRadius.circular(32));
  expect(find.text('Motion 140 ms'),findsOneWidget);
  await capture(tester,captureKey,'live-02-alternate');
  reduced.value=true;
  await tester.pumpAndSettle();
  expect(find.text('Motion 0 ms'),findsOneWidget);
  reduced.value=false;await tester.pumpAndSettle();

  await advance(tester,'stale');
  await settleIO(tester);
  expect(find.text('Native revision 2'),findsOneWidget,reason:'stale revision rejected');
  expect(find.byKey(const ValueKey('atom-nav-pill-1')),findsOneWidget);

  await advance(tester,'rollback');
  await waitFor(tester,find.text('Native revision 3'),reason:'actual Studio monotonic rollback');
  await settleIO(tester);
  expect(find.byKey(const ValueKey('atom-nav-connected-1')),findsOneWidget);
  expect(tester.getSize(find.byKey(const ValueKey('atom-nav-silhouette'))).width,324);
  await capture(tester,captureKey,'live-03-rollback');

  await advance(tester,'offline');
  await settleIO(tester);
  expect(find.text('Native revision 3'),findsOneWidget);
  await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
  // New host while actual GET returns 503: persisted last-good geometry restores.
  await tester.pumpWidget(reviewApp(captureKey,reduced));
  await waitFor(tester,find.text('Native revision 3'),reason:'offline host remount, last-known-good cache');
  await settleIO(tester);
  expect(find.byKey(const ValueKey('atom-nav-connected-1')),findsOneWidget);
  expect((await StudioNativeCache.load())?.revision,3);
  await capture(tester,captureKey,'live-04-offline-cache');
  await advance(tester,'online');await settleIO(tester);
  expect(find.text('Native revision 3'),findsOneWidget);
  expect(tester.takeException(),isNull);
  await tester.pumpWidget(const SizedBox.shrink());
 },skip:!enabled,timeout:const Timeout(Duration(minutes:3)));
}
