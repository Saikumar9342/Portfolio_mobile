import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:atom_admin/studio_ui/studio_native_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atom_admin/studio_ui/studio_native_config.dart';
import 'package:atom_admin/studio_ui/studio_design_config.dart';
import 'package:atom_admin/studio_ui/studio_ui_host.dart';
import 'package:atom_admin/theme/app_theme.dart';
import 'package:atom_admin/widgets/atom_project_row.dart';
import 'package:atom_admin/widgets/atom_project_gallery.dart';
import 'package:atom_admin/widgets/atom_navigation.dart';
import 'package:atom_admin/widgets/atom_surface.dart';
import 'package:atom_admin/widgets/primary_button.dart';

final sharedFixture=jsonDecode(File('test/fixtures/native_atom_profile.json').readAsStringSync()) as Map<String,dynamic>;
final raw=jsonEncode(sharedFixture['defaults']);
final alternate=jsonEncode(sharedFixture['alternate']);
Map<String,dynamic> mutated({String style='connected',String shape='squircle',int duration=0}){
 final doc=jsonDecode(raw) as Map<String,dynamic>;
 final atom=doc['products']['atom'];
 atom['navStyle']=style;atom['cardShape']=shape;atom['thumbShape']='square';atom['motionDurationMs']=duration;
 (atom['geometry'] as Map<String,dynamic>).addAll(<String,dynamic>{'cardRadiusPx':42,'nestedRadiusPx':22,'buttonRadiusPx':4,'fieldRadiusPx':6,
  'iconRadiusPx':2,'navHeightPx':70,'navButtonDiameterPx':48,'navActiveWidthPx':110,'navOutlinePx':2,
  'navBridgePx':8,'navGapPx':4,'contentInsetPx':20,'sectionGapPx':24,'rowGapPx':12});
 return doc;
}

Widget host(String snapshot,Widget child,{bool reviewFont=false})=>StudioUiHost(product:'atom',
 loader:()async=>null,brandLoader:()async=>null,designLoader:()async=>null,nativeLoader:()async=>snapshot,
 builder:(context,settings){
   final theme=AppTheme.fromStudio(StudioUiHost.designOf(context),native:StudioUiHost.nativeOf(context));
   return MaterialApp(theme:reviewFont?theme.copyWith(textTheme:theme.textTheme.apply(fontFamily:'ReviewSans'),appBarTheme:theme.appBarTheme.copyWith(titleTextStyle:theme.appBarTheme.titleTextStyle?.copyWith(fontFamily:'ReviewSans'))):theme,home:child);
 });

void main(){
 test('Studio native fixture equals safe bundled fallback',(){
  final s=StudioNativeSettings.parse(raw);const fallback=StudioNativeSettings.defaults();
  expect(s.geometry,fallback.geometry);expect(s.navStyle,fallback.navStyle);
  expect(s.cardShape,fallback.cardShape);expect(s.thumbShape,fallback.thumbShape);expect(s.motionDurationMs,fallback.motionDurationMs);
  expect(studioDesignContrast('#3448C5','#FFFFFF'),greaterThanOrEqualTo(4.5));
 });
 test('strict native contract rejects unsafe and malformed profile',(){
  for(final key in nativeGeometryBounds.keys){
    final doc=mutated();doc['products']['atom']['geometry'][key]=nativeGeometryBounds[key]!.$2+1;
    expect(()=>StudioNativeSettings.parse(jsonEncode(doc)),throwsFormatException,reason:key);
  }
  final bad=mutated();bad['products']['atom']['geometry']['script']='bad';
  expect(()=>StudioNativeSettings.parse(jsonEncode(bad)),throwsFormatException);
  final date=mutated();date['publishedAt']='2026-02-31T00:00:00.000Z';
  expect(()=>StudioNativeSettings.parse(jsonEncode(date)),throwsFormatException);
 });
 test('native cache survives restoration and rejects rollback and invalid data',()async{
  SharedPreferences.setMockInitialValues({});
  await StudioNativeCache.save(alternate);
  expect((await StudioNativeCache.load())?.revision,2);
  await StudioNativeCache.save(raw);
  await StudioNativeCache.save('invalid');
  expect((await StudioNativeCache.load())?.revision,2);
  expect((await StudioNativeCache.load())?.cardShape,'squircle');
 });
 testWidgets('exact Studio alternate fixture maps to actual native controls',(tester)async{
  tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(host(alternate,Scaffold(
    body:Column(children:[AtomSurface(child:const Text('Group')),
      AtomProjectRow(title:'Example',subtitle:'Portfolio',imageUrl:'',hasLiveLink:true,onTap:(){},onLongPress:(){}),
      const TextField(),PrimaryButton(text:'Save',onPressed:(){}),
    ]),bottomNavigationBar:AtomNavigation(selectedIndex:1,onSelected:(_){}))));
  await tester.pumpAndSettle();
  final material=tester.widget<Material>(find.byKey(const ValueKey('atom-surface-material')).first);
  expect((material.shape as ContinuousRectangleBorder).borderRadius,BorderRadius.circular(32));
  final clip=find.byKey(const ValueKey('atom-project-thumb'));
  expect(tester.widget<ClipRRect>(clip).borderRadius,BorderRadius.circular(tester.getSize(clip).height/2));
  expect(find.byKey(const ValueKey('atom-nav-pill-1')),findsOneWidget);
  expect(tester.getSize(find.byKey(const ValueKey('atom-nav-item-1'))).width,130);
  final context=tester.element(find.text('Group'));
  expect(AppTheme.of(context).motion(context),const Duration(milliseconds:140));
  expect(AppTheme.of(context).inset,20);
  expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
 });
 testWidgets('published geometry drives actual card, thumbnail, dock, inset, motion and form', (tester)async{
  tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  int tapped=-1;
  final doc=mutated();
  await tester.pumpWidget(host(jsonEncode(doc),Scaffold(
    body:Column(children:[AtomSurface(child:const Text('Group')),
      AtomProjectRow(title:'Example project',subtitle:'Portfolio',imageUrl:'',hasLiveLink:false,onTap:(){},onLongPress:(){}),
      const TextField(),PrimaryButton(text:'Save',onPressed:(){}),
    ]),bottomNavigationBar:AtomNavigation(selectedIndex:1,onSelected:(i)=>tapped=i))));
  await tester.pumpAndSettle();
  final row= tester.widget<ClipRRect>(find.byKey(const ValueKey('atom-project-thumb')));
  expect(row.borderRadius,BorderRadius.zero);
  final mats=tester.widgetList<Material>(find.byKey(const ValueKey('atom-surface-material'))).toList();
  expect(mats.first.shape,isA<ContinuousRectangleBorder>());
  expect((mats.first.shape as ContinuousRectangleBorder).borderRadius,BorderRadius.circular(42));
  expect((mats[1].shape as ContinuousRectangleBorder).borderRadius,BorderRadius.circular(22));
  final nav=tester.widget<Material>(find.byKey(const ValueKey('atom-nav-surface-1')));
  expect((nav.shape as StadiumBorder).side,BorderSide.none);
  final outline=tester.widget<Padding>(find.byKey(const ValueKey('atom-nav-outline-1')));
  expect(outline.padding,const EdgeInsets.all(2));
  expect(tester.getSize(find.byKey(const ValueKey('atom-nav-item-1'))).width,110);
  final context=tester.element(find.text('Group'));
  expect(AppTheme.of(context).motion(context),Duration.zero);
  expect(AppTheme.of(context).inset,20);
  expect((Theme.of(context).inputDecorationTheme.border as OutlineInputBorder).borderRadius,BorderRadius.circular(6));
  final save=tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton,'Save'));
  expect((save.style!.shape!.resolve({}) as RoundedRectangleBorder).borderRadius,BorderRadius.circular(4));
  await tester.tap(find.byKey(const ValueKey('atom-nav-item-2')));
  expect(tapped,2);expect(tester.takeException(),isNull);
  await tester.pumpWidget(const SizedBox.shrink());
 });
 testWidgets('bar and pill variants, narrow layouts and reduced motion keep navigation functional',(tester)async{
  tester.view.physicalSize=const Size(320,650);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(host(jsonEncode(mutated(style:'bar')), Scaffold(bottomNavigationBar:AtomNavigation(selectedIndex:0,onSelected:(_){}))));
  await tester.pumpAndSettle();expect(find.byKey(const ValueKey('atom-nav-bar')),findsOneWidget);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(host(jsonEncode(mutated(style:'pill')), Scaffold(bottomNavigationBar:AtomNavigation(selectedIndex:0,onSelected:(_){}))));
  await tester.pumpAndSettle();expect(find.byKey(const ValueKey('atom-nav-pill-0')),findsOneWidget);
  expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
 });
 testWidgets('real gallery layout responds to width and navigable filters',(tester)async{
  tester.view.physicalSize=const Size(320,650);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  int filter=-1;bool opened=false;
  await tester.pumpWidget(host(raw,Scaffold(body:Column(children:[
    AtomGalleryFilters(labels:const ['All projects','Live links','No link'],selected:0,onSelected:(i)=>filter=i),
    Expanded(child:Builder(builder:(context){
      final p=AppTheme.of(context);
      return Padding(padding:EdgeInsets.all(p.inset),child:LayoutBuilder(builder:(context,box){
        final cols=AtomGalleryLayout.columns(context,box.maxWidth);
        expect(cols,1);
        return GridView(gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:cols,mainAxisExtent:AtomGalleryLayout.tileExtent(context,box.maxWidth,cols)),
          children:[AtomGalleryCard(title:'Long project title for mobile accessibility',category:'A very long category name',imageUrl:'',linked:true,onTap:()=>opened=true)]);
      }));
    })),
  ]),bottomNavigationBar:AtomNavigation(selectedIndex:1,onSelected:(_){}))));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Live links'));expect(filter,1);
  await tester.tap(find.byType(AtomGalleryCard));expect(opened,isTrue);
  expect(tester.takeException(),isNull);
  await tester.pumpWidget(const SizedBox.shrink());
 });
 testWidgets('render review screenshot using actual native Flutter widgets, synthetic local records only',(tester)async{
  tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  final key=GlobalKey();
  // The widget test runtime does not automatically register the SDK icon font.
  // Load the same pinned Flutter font used by the compiled Android bundle,
  // so the native review raster displays the actual icon glyphs, not tofu.
  final sdk=Platform.environment['FLUTTER_ROOT']??'${Platform.environment['RUNNER_TEMP']}/flutter';
  final materialFont=File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if(Platform.environment['CI']=='true'){
    expect(materialFont.existsSync(),isTrue,reason:'Pinned SDK MaterialIcons font is required for review raster');
  }
  if(materialFont.existsSync()){
    await tester.runAsync(()async{
      final loader=FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(materialFont.readAsBytesSync())));
      await loader.load();
    });
  }
  final font=File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
  final bold=File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf');
  final hasFont=font.existsSync()&&bold.existsSync();
  if(hasFont){
    await tester.runAsync(()async{
      final loader=FontLoader('ReviewSans')
        ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())))
        ..addFont(Future.value(ByteData.sublistView(bold.readAsBytesSync())));
      await loader.load();
    });
  }
  await tester.pumpWidget(host(raw,RepaintBoundary(key:key,child:Scaffold(
   appBar:AppBar(title:const Text('Projects'),actions:[AtomRoundAction(icon:Icons.search,tooltip:'Search',primary:true,onTap:(){}),const SizedBox(width:8)]),
   body:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     AtomGalleryFilters(labels:const ['All projects','Live links','No link'],selected:0,onSelected:(_){}),
     Expanded(child:Builder(builder:(context){
      final p=AppTheme.of(context);
      return Padding(padding:EdgeInsets.all(p.inset),child:LayoutBuilder(builder:(context,box){
       final cols=AtomGalleryLayout.columns(context,box.maxWidth);
       return GridView.builder(itemCount:6,gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(
         crossAxisCount:cols,crossAxisSpacing:p.rowGap,mainAxisSpacing:p.rowGap,
         mainAxisExtent:AtomGalleryLayout.tileExtent(context,box.maxWidth,cols)),
         itemBuilder:(context,i)=>AtomGalleryCard(title:['Portfolio','Web workspace','Design library','Mobile layout','Case study','Project editor'][i],category:'Portfolio / Website',imageUrl:'',linked:i.isEven,onTap:(){}));
      }));
     })),
   ]),
   bottomNavigationBar:AtomNavigation(selectedIndex:1,onSelected:(_){}),
  )),reviewFont:hasFont));
  await tester.pumpAndSettle();expect(tester.takeException(),isNull);
  final dock=tester.getRect(find.byKey(const ValueKey('atom-pill-rail')));
  expect(dock.width,272);
  expect(find.byKey(const ValueKey('atom-nav-silhouette')),findsNothing);
  final origin=tester.getTopLeft(find.byKey(key));
  final seam=Offset(dock.left+4+48+2,dock.center.dy)-origin;
  final active=tester.getRect(find.byKey(const ValueKey('atom-nav-surface-1')));
  final accent=Offset(active.center.dx,active.bottom-6)-origin;
  await tester.runAsync(()async{
    final boundary=key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image=await boundary.toImage(pixelRatio:2);
    final rgba=await image.toByteData(format:ui.ImageByteFormat.rawRgba);
    List<int> pixel(Offset point){
      final ix=(point.dx*2).round(),iy=(point.dy*2).round();
      final start=(iy*image.width+ix)*4;
      return [for(int i=0;i<4;i++)rgba!.getUint8(start+i)];
    }
    expect(pixel(seam),[0x14,0x17,0x18,0xFF],reason:'continuous dark rail, no fused bubbles');
    expect(pixel(accent),[0x34,0x48,0xC5,0xFF],reason:'selected Studio-primary pill');
    final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
    final directory=Directory('build/native-review');await directory.create(recursive:true);
    await File('${directory.path}/atom-projects.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
  await tester.pumpWidget(const SizedBox.shrink());
 });
}
