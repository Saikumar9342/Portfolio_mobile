import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:typed_data';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:atom_admin/preview_main.dart' as preview;
import 'package:atom_admin/screens/home_screen.dart';
import 'package:atom_admin/screens/projects_screen.dart';
import 'package:atom_admin/screens/content_management_screen.dart';
import 'package:atom_admin/screens/profile_screen.dart';
import 'package:atom_admin/screens/content_editor_screen.dart';
import 'package:atom_admin/preview/preview_backend.dart';

void main(){
 testWidgets('Actual full Atom screens, navigating the real entry and local data', (tester) async{
  tester.view.physicalSize=const Size(390,844);
  tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  final sdk=Platform.environment['FLUTTER_ROOT']??'';
  final icon=File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  final font=File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
  final bold=File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf');
  expect(icon.existsSync()&&font.existsSync()&&bold.existsSync(),isTrue);
  await tester.runAsync(()async{
    final icons=FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icon.readAsBytesSync())));
    await icons.load();
    final sans=FontLoader('ReviewSans')..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())))..addFont(Future.value(ByteData.sublistView(bold.readAsBytesSync())));
    await sans.load();
  });
  await tester.runAsync(preview.main);
  Future<void> settle() async {
   for(var i=0;i<8;i++){await tester.pump(const Duration(milliseconds:100));await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:25)));}
   await tester.pumpAndSettle();
   expect(tester.takeException(),isNull);
  }
  Future<void> shot(String name) async{
   await tester.runAsync(()async{
   final root = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
   final img=await root.toImage(pixelRatio:2);
   final data=await img.toByteData(format:ui.ImageByteFormat.png);
   final dir=Directory('build/full-preview');dir.createSync(recursive:true);
   File('${dir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
   img.dispose();
   });
  }
  Future<void> tab(int i) async{
    await tester.tap(find.byKey(ValueKey('atom-nav-item-$i')).last);
    await settle();
  }
  await settle();
  expect(find.byType(HomeScreen),findsOneWidget);expect(find.text('Your portfolio'),findsOneWidget);
  await shot('01-home');
  await tab(1);expect(find.byType(ProjectsScreen),findsOneWidget);
  expect(find.text('Travel journal'),findsOneWidget);
  await shot('02-projects');
  await tester.tap(find.text('Travel journal'));await settle();
  expect(find.byType(ProjectEditorScreen),findsOneWidget);
  await shot('05-project-editor');
  await tester.pageBack();await settle();
  await tab(2);expect(find.byType(ContentManagementScreen),findsOneWidget);
  expect(find.text('Hero Section'),findsOneWidget);await shot('03-content');
  await tester.tap(find.text('Hero Section'));await settle();
  expect(find.byType(ContentEditorScreen),findsOneWidget);
  await shot('06-content-editor');
  await tester.pageBack();await settle();
  await tab(3);expect(find.byType(ProfileScreen),findsOneWidget);
  await shot('04-profile');
  final snap=await tester.runAsync(()=>PreviewBackend.db.collection('users').doc(PreviewBackend.uid).collection('projects').get());
  expect(snap!.docs.length,5);
  await tab(0);expect(find.byType(HomeScreen),findsOneWidget);
  await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
 });
}
