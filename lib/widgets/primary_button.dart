import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
    final primary = Theme.of(context).primaryColor;
    final foreground = accessibleForeground(backgroundColor ?? primary);
    final outlined = config['buttonStyle'] == 'outline' && backgroundColor == null && !isLoading;
    return SizedBox(
      width: double.infinity,
      height: 56, // Accessible height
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
                    text.toUpperCase(),
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
