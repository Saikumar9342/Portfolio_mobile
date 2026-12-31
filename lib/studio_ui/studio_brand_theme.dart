import 'package:flutter/material.dart';
import 'studio_brand_config.dart';

Color _read(String hex) => Color(int.parse('FF${hex.substring(1)}',radix:16));
double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return x > y ? (x+.05)/(y+.05) : (y+.05)/(x+.05);
}
Color accessibleForeground(Color fill) =>
    _contrast(fill, Colors.black) >= _contrast(fill, Colors.white) ? Colors.black : Colors.white;

Color _tone(Color color, Color surface) {
  if (_contrast(color, surface) >= 4.5) return color;
  final target = accessibleForeground(surface);
  for (var step = 1; step <= 20; step++) {
    final candidate = Color.lerp(color, target, step / 20)!;
    if (_contrast(candidate, surface) >= 4.5) return candidate;
  }
  return target;
}

/// Central identity is applied to native components; no effect on business data.
/// Keep the original native rendering on cold start / unavailable endpoint.
ThemeData applyStudioBrandTheme(ThemeData base, StudioBrandSettings brand) {
  if (brand.primaryColor == null || brand.accentColor == null) return base;
  final primary = _tone(_read(brand.primaryColor!), base.scaffoldBackgroundColor);
  final accent = _tone(_read(brand.accentColor!), base.scaffoldBackgroundColor);
  final onPrimary = accessibleForeground(primary);
  final scheme = base.colorScheme.copyWith(primary: primary, onPrimary: onPrimary,
      secondary: accent, onSecondary: accessibleForeground(accent));
  final input = base.inputDecorationTheme;
  final border = input.focusedBorder;
  return base.copyWith(
    colorScheme: scheme, primaryColor: primary,
    inputDecorationTheme: input.copyWith(
      focusedBorder: border is OutlineInputBorder
        ? border.copyWith(borderSide: border.borderSide.copyWith(color: primary))
        : border),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: (base.elevatedButtonTheme.style ?? const ButtonStyle()).copyWith(
        backgroundColor: WidgetStatePropertyAll(primary),
        foregroundColor: WidgetStatePropertyAll(onPrimary))),
    appBarTheme: base.appBarTheme.copyWith(iconTheme: IconThemeData(color: primary)),
    floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
      backgroundColor: primary, foregroundColor: onPrimary),
    textSelectionTheme: base.textSelectionTheme.copyWith(cursorColor: primary,
      selectionColor: primary.withValues(alpha:.24),selectionHandleColor: primary),
    progressIndicatorTheme: base.progressIndicatorTheme.copyWith(color: primary),
    pageTransitionsTheme: brand.motion == 'reduced' ? const PageTransitionsTheme(
      builders: {TargetPlatform.android:_InstantTransition(),TargetPlatform.iOS:_InstantTransition()}) :
        base.pageTransitionsTheme,
  );
}

class _InstantTransition extends PageTransitionsBuilder {
  const _InstantTransition();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondaryAnimation, Widget child) => child;
}
