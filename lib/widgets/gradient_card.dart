import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../studio_ui/studio_ui_host.dart';
import '../studio_ui/studio_ui_theme.dart';
import 'atom_surface.dart';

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
    final palette=AppTheme.of(context);
    if(palette.native.revision>0||settings.values.isEmpty){
      return Padding(padding:EdgeInsets.only(bottom:palette.space),
        child:AtomSurface(onTap:onTap,onLongPress:onLongPress,padding:padding??EdgeInsets.all(palette.inset),child:child));
    }
    final radius = settings.radius(AppTheme.of(context).radius);
    return Container(
      margin: EdgeInsets.only(bottom: settings.spacing(AppTheme.of(context).space)),
      decoration: studioUiCard(context: context, radius: radius,
        original: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: AppTheme.of(context).surfaceColor,
        border: Border.all(color: AppTheme.of(context).borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
            padding: padding ?? EdgeInsets.all(settings.spacing(AppTheme.of(context).space)),
            child: child,
          ),
        ),
      ),
    );
  }
}
