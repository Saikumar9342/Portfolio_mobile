import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import '../studio_ui/studio_brand_theme.dart';
import '../studio_ui/studio_ui_host.dart';
import '../studio_ui/studio_ui_theme.dart';

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isLoading;
  final Color? backgroundColor;
  final IconData? icon;

  const PrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.backgroundColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final config = StudioUiHost.of(context);
    final primary = AppTheme.of(context).primaryColor;
    final foreground = accessibleForeground(backgroundColor ?? primary);
    final outlined = config['buttonStyle'] == 'outline' && backgroundColor == null && !isLoading;
    return SizedBox(
      width: double.infinity,
      height: 52, // Accessible height
      child: ElevatedButton(
        style: studioUiPrimaryStyle(context,
          primary: primary, onPrimary: foreground,
          semantic: backgroundColor != null, enabled: !isLoading,
          original: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? primary,
          foregroundColor: foreground,
          elevation: 2,
          shadowColor:
              (backgroundColor ?? primary).withValues(alpha: 0.3),
        )),
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(foreground),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: outlined ? primary : foreground, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    text,
                    style: AppTheme.display(context, fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.0, color: outlined ? primary : foreground,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
