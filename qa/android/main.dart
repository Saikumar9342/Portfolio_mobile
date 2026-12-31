// Disposable synthetic Android review application. Never part of Atom's
// production entry point, no Firebase initialization/account/data/services.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:atom_admin/studio_ui/studio_ui_host.dart';
import 'package:atom_admin/theme/app_theme.dart';
import 'package:atom_admin/widgets/atom_navigation.dart';
import 'package:atom_admin/widgets/atom_project_row.dart';
import 'package:atom_admin/widgets/primary_button.dart';

void main(){
  WidgetsFlutterBinding.ensureInitialized();
  if(!kDebugMode||!const bool.fromEnvironment('ANITHIX_NATIVE_UI_ENABLED')||
      !const bool.fromEnvironment('ANITHIX_NATIVE_QA_LOOPBACK')){
    throw StateError('Only isolated debug review builds may run this harness');
  }
  runApp(const NativeLinkReview());
}

class NativeLinkReview extends StatelessWidget {
 const NativeLinkReview({super.key});
 @override Widget build(BuildContext context)=>StudioUiHost(product:'atom',
   builder:(context,settings){
     final design=StudioUiHost.designOf(context),native=StudioUiHost.nativeOf(context);
     return MaterialApp(debugShowCheckedModeBanner:false,
       theme:AppTheme.fromStudio(design,native:native),
       themeAnimationDuration:native.duration(reduced:design.reduced),
       home:const _ReviewScreen());
   });
}

class _ReviewScreen extends StatelessWidget {
 const _ReviewScreen();
 @override Widget build(BuildContext context){
   final n=StudioUiHost.nativeOf(context),design=StudioUiHost.designOf(context),p=AppTheme.of(context);
   final motion=p.motion(context).inMilliseconds;
   final stamp='ATOM_NATIVE_LINK_QA native=${n.revision} design=${design.revision} nav=${n.navStyle} card=${n.cardShape} thumb=${n.thumbShape} motion=$motion primary=${design.color('primary')}';
   debugPrint(stamp);
   return Scaffold(
     appBar:AppBar(title:const Text('Atom · Native device QA')),
     body:ListView(padding:EdgeInsets.all(p.inset),children:[
       Text('QA revision ${n.revision}'),
       Text('QA design revision ${design.revision}'),
       Text('QA nav ${n.navStyle}'),
       Text('QA motion $motion ms'),
       Text('QA card ${n.cardShape}'),
       SizedBox(height:p.space),
       AtomProjectGroup(heading:'Synthetic local projects',rows:[
         AtomProjectRow(title:'QA portfolio',subtitle:'Illustrative / no account',imageUrl:'',
           hasLiveLink:true,onTap:(){},onLongPress:(){}),
         AtomProjectRow(title:'Example project',subtitle:'Illustrative / no account',imageUrl:'',
           hasLiveLink:false,onTap:(){},onLongPress:(){}),
       ]),
       SizedBox(height:p.space),
       const TextField(decoration:InputDecoration(hintText:'Synthetic title')),
       SizedBox(height:p.rowGap),PrimaryButton(text:'Example action',onPressed:(){}),
     ]),
     bottomNavigationBar:AtomNavigation(selectedIndex:1,onSelected:(_){}),
   );
 }
}
