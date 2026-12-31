import 'package:flutter/material.dart';

import 'studio_ui_config.dart';
import 'studio_native_config.dart';
import '../theme/app_theme.dart';
import 'studio_ui_host.dart';

/// Preserve existing data/auth/navigation. Only four scoped visual families.
ThemeData applyStudioUiTheme(ThemeData base, StudioUiSettings settings,{StudioNativeSettings native=const StudioNativeSettings.defaults()}) {
  if (settings.values.isEmpty) return base;
  final original = base.inputDecorationTheme;
  final input = settings['inputStyle'];
  final r = native.revision>0?null:settings['radius'];
  InputBorder? resize(InputBorder? border) {
    if (border is OutlineInputBorder && r != null) {
      return border.copyWith(
          borderRadius: BorderRadius.circular(settings.radius(border.borderRadius.topLeft.x)));
    }
    return border;
  }
  final outlined = input == 'outlined';
  final existing = original.border;
  final fallbackRadius = existing is OutlineInputBorder ? existing.borderRadius.topLeft.x : 16.0;
  final shape = BorderRadius.circular(native.revision>0?native.px('fieldRadiusPx'):settings.radius(fallbackRadius));
  final neutral = base.colorScheme.onSurface.withValues(alpha: .45);
  final normal = OutlineInputBorder(
      borderRadius: shape, borderSide: BorderSide(color: neutral));
  final focused = OutlineInputBorder(
      borderRadius: shape,
      borderSide: BorderSide(color: original.focusedBorder?.borderSide.color ?? base.colorScheme.primary, width: 2));
  return base.copyWith(
    inputDecorationTheme: original.copyWith(
      filled: input == null ? original.filled : !outlined,
      contentPadding: settings['density'] == null ? original.contentPadding :
          EdgeInsets.symmetric(horizontal: settings.spacing((original.contentPadding?.resolve(TextDirection.ltr).horizontal??40)/2), vertical: settings.spacing((original.contentPadding?.resolve(TextDirection.ltr).vertical??36)/2)),
      border: outlined ? normal : input == 'filled' ? OutlineInputBorder(borderRadius: shape, borderSide: BorderSide.none) : resize(original.border),
      enabledBorder: outlined ? normal : input == 'filled' ? OutlineInputBorder(borderRadius: shape, borderSide: BorderSide.none) : resize(original.enabledBorder),
      focusedBorder: outlined ? focused : resize(original.focusedBorder),
      disabledBorder: resize(original.disabledBorder),
      errorBorder: resize(original.errorBorder),
      focusedErrorBorder: resize(original.focusedErrorBorder),
    ),
  );
}

/// Generic cards only: callers with semantic color or gradient retain them.
BoxDecoration studioUiCard({
  required BuildContext context,
  required BoxDecoration original,
  required double radius,
  bool semantic = false,
}) {
  final config = StudioUiHost.of(context);
  final native=StudioUiHost.nativeOf(context);
  final corner = BorderRadius.circular(native.revision>0?(semantic?radius:AppTheme.of(context).radius):config.radius(semantic?radius:AppTheme.of(context).radius));
  final option = semantic ? null : config['cardStyle'];
  if (config['radius'] == null && option == null) return original.copyWith(borderRadius:corner);
  final theme = Theme.of(context);
  final surface = theme.cardTheme.color ?? theme.colorScheme.surface;
  final outline = theme.colorScheme.onSurface.withValues(alpha: .40);
  switch(option) {
    case 'outlined':
      return BoxDecoration(color: Colors.transparent, borderRadius: corner,
          border: Border.all(color: outline, width: 1.4));
    case 'filled':
      return BoxDecoration(color: surface, borderRadius: corner);
    case 'elevated':
      return BoxDecoration(color: surface, borderRadius: corner,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .24),
              blurRadius: 14, offset: const Offset(0, 5))],
          border: Border.all(color: outline.withValues(alpha: .25)));
    default:
      return original.copyWith(borderRadius: corner);
  }
}

/// Only default, enabled primary actions are transformed. Explicit
/// destructive/loading/disabled and secondary button styles are preserved.
ButtonStyle? studioUiPrimaryStyle(BuildContext context, {required Color primary,
    required Color onPrimary, ButtonStyle? original, double fallbackRadius = 16,
    bool enabled = true, bool semantic = false}) {
  final config = StudioUiHost.of(context);
  if (semantic || !enabled) return original;
  final option = config['buttonStyle'];

  final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(StudioUiHost.nativeOf(context).revision>0?AppTheme.of(context).buttonRadius:config.radius(AppTheme.of(context).buttonRadius)));
  final result = (original ?? const ButtonStyle()).copyWith(
    shape: WidgetStatePropertyAll(shape),
  );
  if (option == null) return result;
  return result.copyWith(
    backgroundColor: WidgetStatePropertyAll(
        option == 'outline' ? Colors.transparent : primary),
    foregroundColor: WidgetStatePropertyAll(
        option == 'outline' ? primary : onPrimary),
    side: WidgetStatePropertyAll(option == 'outline'
        ? BorderSide(color: primary, width: 1.5) : BorderSide.none),
    elevation: const WidgetStatePropertyAll(0),
  );
}
