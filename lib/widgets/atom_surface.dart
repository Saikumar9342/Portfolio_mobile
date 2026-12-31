import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Shared Studio-shaped surfaces (nested and top-level).
class AtomSurface extends StatelessWidget {
 final Widget child;
 final bool nested;
 final EdgeInsetsGeometry? padding;
 final VoidCallback? onTap,onLongPress;
 final bool selected;
 const AtomSurface({super.key,required this.child,this.nested=false,this.padding,
   this.onTap,this.onLongPress,this.selected=false});
 @override Widget build(BuildContext context){
   final p=AppTheme.of(context),shape=p.cardShape(nested:nested,
      side:BorderSide(color:selected?p.primaryColor:p.borderColor,width:selected?2:1));
   return Material(key:const ValueKey('atom-surface-material'),color:p.surfaceColor,
     shape:shape,elevation:nested?0:1,shadowColor:Colors.black.withValues(alpha:.12),
     clipBehavior:Clip.antiAlias,
     child:InkWell(onTap:onTap,onLongPress:onLongPress,customBorder:shape,
       child:Padding(padding:padding??EdgeInsets.all(p.rowGap),child:child)));
 }
}

class AtomRoundAction extends StatelessWidget {
 final IconData icon;
 final String tooltip;
 final VoidCallback? onTap;
 final bool primary;
 const AtomRoundAction({super.key,required this.icon,required this.tooltip,this.onTap,this.primary=false});
 @override Widget build(BuildContext context){
   final p=AppTheme.of(context);
   return Material(color:primary?p.primaryColor:p.surfaceColor,
      borderRadius:BorderRadius.circular(p.iconRadius),clipBehavior:Clip.antiAlias,
      child:IconButton(onPressed:onTap,tooltip:tooltip,icon:Icon(icon,
         color:primary?p.primaryForeground:p.textPrimary,size:22)));
 }
}
