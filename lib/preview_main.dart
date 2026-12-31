import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'preview/preview_backend.dart';
import 'screens/home_screen.dart';
import 'studio_ui/studio_ui_host.dart';
import 'studio_ui/studio_ui_theme.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 if (!kDebugMode || !PreviewBackend.enabled) throw StateError('Isolated preview only');
 await PreviewBackend.seed();
 final prefs=await SharedPreferences.getInstance();
 await prefs.setBool('tutorial_permanently_complete',true);
 await prefs.setStringList('tutorial_completed_task_keys',['projects','resume','design']);
 runApp(const RepaintBoundary(child:FullAtomPreview()));
}
class FullAtomPreview extends StatelessWidget {
 const FullAtomPreview({super.key});
 @override Widget build(BuildContext context)=>StudioUiHost(product:'atom',
  builder:(context,ui){
   final brand=StudioUiHost.brandOf(context),design=StudioUiHost.designOf(context),native=StudioUiHost.nativeOf(context);
   return MaterialApp(title:'Atom Preview',debugShowCheckedModeBanner:false,
    theme:applyStudioUiTheme(AppTheme.fromStudio(design,native:native,reduced:brand.motion=='reduced'),ui,native:native),
    themeAnimationDuration:native.duration(reduced:design.reduced),home:const HomeScreen());
  });
}
