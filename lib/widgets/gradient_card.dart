import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../studio_ui/studio_ui_host.dart';
import '../studio_ui/studio_ui_theme.dart';

class GradientCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const GradientCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final settings = StudioUiHost.of(context);
    final radius = settings.radius(24);
    return Container(
      margin: EdgeInsets.only(bottom: settings.spacing(16)),
      decoration: studioUiCard(context: context, radius: 24,
        original: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.surfaceColor,
            AppTheme.surfaceColor.withValues(alpha: 0.8),
            const Color(0xFF252525),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: padding ?? EdgeInsets.all(settings.spacing(24)),
            child: child,
          ),
        ),
      ),
    );
  }
}
