import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Existing navigation and route state remain material-native; only bounded
/// visual transition duration is resolved from the Studio appearance profile.
class StudioMaterialRoute<T> extends MaterialPageRoute<T>{
 final Duration duration;
 StudioMaterialRoute({required super.builder,required this.duration,super.settings});
 @override Duration get transitionDuration=>duration;
 @override Duration get reverseTransitionDuration=>duration;
}
StudioMaterialRoute<T> studioRoute<T>(BuildContext context,{required WidgetBuilder builder})=>
 StudioMaterialRoute<T>(builder:builder,duration:AppTheme.of(context).motion(context));
