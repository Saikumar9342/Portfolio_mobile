import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Original lightweight, procedural art. Every color is derived from Studio tokens.
class SignalOrbitArt extends StatelessWidget {
 const SignalOrbitArt({super.key});
 @override Widget build(BuildContext context) {
   final palette=AppTheme.of(context);
   return RepaintBoundary(child:CustomPaint(
     painter:_OrbitPainter(palette.primaryColor,palette.accentColor,palette.surfaceColor,
       palette.textPrimary),size:const Size.square(280)));
 }
}
class _OrbitPainter extends CustomPainter {
 final Color primary,accent,surface,ink;
 const _OrbitPainter(this.primary,this.accent,this.surface,this.ink);
 @override void paint(Canvas canvas, Size size) {
   final scale=math.min(size.width,size.height), center=Offset(size.width*.5,size.height*.48);
   final radius=scale*.175;
   canvas.save();
   canvas.translate(center.dx,center.dy);
   final shadow=Rect.fromCenter(center:Offset(0,scale*.33),width:scale*.62,height:scale*.115);
   canvas.drawOval(shadow,Paint()..shader=RadialGradient(colors:[primary.withValues(alpha:.19),primary.withValues(alpha:0)]).createShader(shadow));
   void ring(double angle,double strength) {
     canvas.save(); canvas.rotate(angle);
     final rect=Rect.fromCenter(center:Offset.zero,width:scale*.79,height:scale*.43);
     const begin=Alignment.topLeft,end=Alignment.bottomRight;
     canvas.drawOval(rect,Paint()..style=PaintingStyle.stroke..strokeWidth=scale*.065
       ..shader=LinearGradient(begin:begin,end:end,colors:[
         surface.withValues(alpha:.78),accent.withValues(alpha:.8),primary.withValues(alpha:strength),
         surface.withValues(alpha:.85),primary.withValues(alpha:.55)],
         stops:const [0,.20,.48,.68,1]).createShader(rect));
     canvas.drawOval(rect.deflate(scale*.031),Paint()..style=PaintingStyle.stroke
       ..strokeWidth=scale*.005..color=surface.withValues(alpha:.9));
     canvas.restore();
   }
   ring(-.49,.66);
   final orb=Rect.fromCircle(center:Offset.zero,radius:radius);
   canvas.drawCircle(Offset.zero,radius,Paint()..shader=RadialGradient(
     center:const Alignment(-.50,-.55),colors:[Color.lerp(primary,surface,.72)!,primary,Color.lerp(primary,ink,.45)!],
     stops:const [0,.48,1]).createShader(orb));
   ring(.98,.45);
   canvas.restore();
 }
 @override bool shouldRepaint(covariant _OrbitPainter old)=>old.primary!=primary||old.accent!=accent||old.surface!=surface||old.ink!=ink;
}
