import 'package:flutter/material.dart';
import '../studio_ui/studio_design_config.dart';
import '../studio_ui/studio_ui_host.dart';
import '../studio_ui/studio_native_config.dart';

Color _hex(String value)=>Color(int.parse('FF${value.substring(1)}',radix:16));

/// One native semantic palette backed by the validated published Studio design.
/// The Studio-exported snapshot is the safe cold-start/offline fallback.
class AtomPalette {
  final ThemeData theme;
  final StudioDesignSettings design;
  final StudioNativeSettings native;
  const AtomPalette(this.theme,this.design,this.native);
  Color get primaryColor=>theme.colorScheme.primary;
  Color get primaryForeground=>theme.colorScheme.onPrimary;
  Color get accentColor=>theme.colorScheme.secondary;
  Color get accentForeground=>theme.colorScheme.onSecondary;
  Color get scaffoldBackgroundColor=>theme.scaffoldBackgroundColor;
  Color get backgroundColor=>scaffoldBackgroundColor;
  Color get surfaceColor=>theme.colorScheme.surface;
  Color get textPrimary=>theme.colorScheme.onSurface;
  Color get textSecondary=>theme.colorScheme.onSurfaceVariant;
  Color get inputFillColor=>theme.inputDecorationTheme.fillColor??theme.colorScheme.surfaceContainer;
  Color get borderColor=>theme.colorScheme.outline;
  Color get errorColor=>theme.colorScheme.error;
  Color get successColor=>theme.brightness==Brightness.light?const Color(0xFF17643E):const Color(0xFF8BE0A6);
  double get radius=>native.cardShape=='square'?0:native.px('cardRadiusPx');
  double get nestedRadius=>native.cardShape=='square'?0:native.px('nestedRadiusPx');
  double get buttonRadius=>native.px('buttonRadiusPx');
  double get fieldRadius=>native.px('fieldRadiusPx');
  double get iconRadius=>native.px('iconRadiusPx');
  double get space=>native.px('sectionGapPx');
  double get inset=>native.px('contentInsetPx');
  double get rowGap=>native.px('rowGapPx');
  ShapeBorder cardShape({bool nested=false,BorderSide side=BorderSide.none}){
    final r=BorderRadius.circular(nested?nestedRadius:radius);
    return native.cardShape=='squircle'?ContinuousRectangleBorder(borderRadius:r,side:side):
      RoundedRectangleBorder(borderRadius:r,side:side);
  }
  BorderRadius thumbnailRadius(double side)=>BorderRadius.circular(
    native.thumbShape=='square'?0:native.thumbShape=='circle'?side/2:nestedRadius);
  Duration motion(BuildContext context)=>native.duration(reduced:design.reduced||
    StudioUiHost.brandOf(context).motion=='reduced'||StudioUiHost.of(context)['motion']=='reduced'||
    MediaQuery.disableAnimationsOf(context));
}
class AppTheme {
  static AtomPalette of(BuildContext context)=>AtomPalette(Theme.of(context),StudioUiHost.designOf(context),StudioUiHost.nativeOf(context));

  static TextStyle display(BuildContext context,{double? fontSize,FontWeight? fontWeight,Color? color,double? letterSpacing,double? height,TextDecoration? decoration})=>
    (Theme.of(context).textTheme.headlineSmall??const TextStyle()).copyWith(fontSize:fontSize,fontWeight:fontWeight,color:color,letterSpacing:letterSpacing,height:height,decoration:decoration);
  static TextStyle body(BuildContext context,{double? fontSize,FontWeight? fontWeight,Color? color,double? letterSpacing,double? height,TextDecoration? decoration})=>
    (Theme.of(context).textTheme.bodyMedium??const TextStyle()).copyWith(fontSize:fontSize,fontWeight:fontWeight,color:color,letterSpacing:letterSpacing,height:height,decoration:decoration);

  // Semantic type hierarchy shared across the real native workspace. The
  // face, colors and shape/spacing are sourced from the Studio profile.
  static TextStyle screenTitle(BuildContext context)=>display(context,fontSize:25,fontWeight:FontWeight.w700,letterSpacing:-.55,height:1.15);
  static TextStyle sectionTitle(BuildContext context)=>display(context,fontSize:18,fontWeight:FontWeight.w700,letterSpacing:-.3,height:1.2);
  static TextStyle rowTitle(BuildContext context)=>display(context,fontSize:16,fontWeight:FontWeight.w600,letterSpacing:-.2,height:1.25);
  static TextStyle meta(BuildContext context,{Color? color,FontWeight? weight})=>body(context,fontSize:12,fontWeight:weight??FontWeight.w400,color:color??of(context).textSecondary,height:1.3,letterSpacing:0);

  static ThemeData fromStudio(StudioDesignSettings design,{StudioNativeSettings native=const StudioNativeSettings.defaults(),bool reduced=false}) {
    final background=_hex(design.color('background')),surface=_hex(design.color('surface'));
    final foreground=_hex(design.color('foreground')),surfaceForeground=_hex(design.color('surfaceForeground'));
    final primary=_hex(design.color('primary')),onPrimary=_hex(design.color('primaryForeground'));
    final accent=_hex(design.color('accent')),onAccent=_hex(design.color('accentForeground'));
    final muted=_hex(design.color('muted')),onMuted=_hex(design.color('mutedForeground')),border=_hex(design.color('border'));
    final brightness=background.computeLuminance()>.4?Brightness.light:Brightness.dark;
    final scheme=ColorScheme.fromSeed(seedColor:primary,brightness:brightness).copyWith(
      primary:primary,onPrimary:onPrimary,secondary:accent,onSecondary:onAccent,
      surface:surface,onSurface:surfaceForeground,surfaceContainer:muted,
      onSurfaceVariant:onMuted,outline:border,outlineVariant:border);
    final radius=BorderRadius.circular(native.cardShape=='square'?0:native.px('cardRadiusPx'));
    final buttonRadius=BorderRadius.circular(native.px('buttonRadiusPx'));
    final fieldRadius=BorderRadius.circular(native.px('fieldRadiusPx'));
    final ShapeBorder cardShape=native.cardShape=='squircle'
      ?ContinuousRectangleBorder(borderRadius:radius):RoundedRectangleBorder(borderRadius:radius);
    final displayFont=design.font=='jersey-15'?'Jersey 15':null;
    final base=ThemeData(useMaterial3:true,brightness:brightness,colorScheme:scheme,
      primaryColor:primary,scaffoldBackgroundColor:background,dividerColor:border,
      visualDensity:VisualDensity.standard);
    final texts=base.textTheme.apply(bodyColor:surfaceForeground,displayColor:foreground);
    final input=OutlineInputBorder(borderRadius:fieldRadius,borderSide:BorderSide(color:border));
    return base.copyWith(
      textTheme:texts.copyWith(
        headlineSmall:TextStyle(fontFamily:displayFont,fontSize:25,fontWeight:FontWeight.w700,color:foreground,letterSpacing:-.55),
        displayLarge:TextStyle(fontFamily:displayFont,fontSize:42,fontWeight:FontWeight.w900,color:foreground,letterSpacing:-1.8),
        bodyMedium:TextStyle(fontSize:14,color:surfaceForeground,height:1.45),
        bodyLarge:TextStyle(fontSize:16,color:surfaceForeground,height:1.45)),
      appBarTheme:AppBarTheme(backgroundColor:background,foregroundColor:foreground,surfaceTintColor:Colors.transparent,elevation:0,centerTitle:false,
        titleTextStyle:TextStyle(fontFamily:displayFont,fontSize:25,fontWeight:FontWeight.w700,color:foreground),iconTheme:IconThemeData(color:foreground)),
      inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:surface,contentPadding:EdgeInsets.symmetric(horizontal:native.px('contentInsetPx'),vertical:native.px('rowGapPx')+4),
        border:input,enabledBorder:input,focusedBorder:input.copyWith(borderSide:BorderSide(color:primary,width:2)),
        hintStyle:TextStyle(color:onMuted),labelStyle:TextStyle(color:surfaceForeground)),
      elevatedButtonTheme:ElevatedButtonThemeData(style:ElevatedButton.styleFrom(backgroundColor:primary,foregroundColor:onPrimary,elevation:0,
        minimumSize:const Size(48,48),shape:RoundedRectangleBorder(borderRadius:buttonRadius),
        textStyle:TextStyle(fontFamily:displayFont,fontWeight:FontWeight.w600,fontSize:14))),
      cardTheme:CardThemeData(color:surface,elevation:0,surfaceTintColor:Colors.transparent,
        shape:cardShape,margin:EdgeInsets.only(bottom:native.px('sectionGapPx'))),
      floatingActionButtonTheme:FloatingActionButtonThemeData(backgroundColor:primary,foregroundColor:onPrimary,elevation:0,shape:RoundedRectangleBorder(borderRadius:buttonRadius)),
      dialogTheme:DialogThemeData(backgroundColor:surface,shape:cardShape),
      navigationBarTheme:NavigationBarThemeData(backgroundColor:surface,indicatorColor:accent,indicatorShape:RoundedRectangleBorder(borderRadius:radius),
        labelTextStyle:WidgetStatePropertyAll(TextStyle(fontSize:12,fontWeight:FontWeight.w600,color:surfaceForeground))),
      progressIndicatorTheme:ProgressIndicatorThemeData(color:primary),
      textSelectionTheme:TextSelectionThemeData(cursorColor:primary,selectionColor:accent,selectionHandleColor:primary),
      pageTransitionsTheme:reduced||design.reduced||native.motionDurationMs==0?const PageTransitionsTheme(builders:{TargetPlatform.android:_InstantTransition(),TargetPlatform.iOS:_InstantTransition()}):base.pageTransitionsTheme,
    );
  }
}
class _InstantTransition extends PageTransitionsBuilder {
 const _InstantTransition();
 @override Widget buildTransitions<T>(PageRoute<T> route,BuildContext context,Animation<double> animation,Animation<double> secondaryAnimation,Widget child)=>child;
}
