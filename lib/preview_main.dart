import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'preview/preview_backend.dart';
import 'screens/home_screen.dart';
import 'studio_ui/studio_ui_host.dart';
import 'studio_ui/studio_ui_theme.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 if (!kDebugMode || !PreviewBackend.enabled) throw StateError('Isolated preview only');
 // Fixed inert preview environment; no credentials or production .env loaded.
 dotenv.testLoad(fileInput:'ATOM_PREVIEW=true');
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
   final theme=applyStudioUiTheme(AppTheme.fromStudio(design,native:native,reduced:brand.motion=='reduced'),ui,native:native);
   final reviewFont=const bool.fromEnvironment('ATOM_PREVIEW_SCREENSHOT_FONT');
   return MaterialApp(title:'Atom Preview',debugShowCheckedModeBanner:false,
    theme:reviewFont?theme.copyWith(textTheme:theme.textTheme.apply(fontFamily:'ReviewSans'),appBarTheme:theme.appBarTheme.copyWith(titleTextStyle:theme.appBarTheme.titleTextStyle?.copyWith(fontFamily:'ReviewSans'))):theme,
    themeAnimationDuration:native.duration(reduced:design.reduced),home:const HomeScreen());
  });
}
