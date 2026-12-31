import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// The native connected-circle dock. All adjustable dimensions, visual style,
/// motion and colors are resolved from the same validated Studio profile.
class AtomNavigation extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  const AtomNavigation({super.key,required this.selectedIndex,required this.onSelected});
  static const labels=['Home','Projects','Content','Profile'];
  static const icons=[Icons.home_outlined,Icons.folder_outlined,Icons.description_outlined,Icons.person_outline_rounded];

  @override Widget build(BuildContext context){
    final p=AppTheme.of(context),n=p.native,duration=p.motion(context);
    return SafeArea(top:false,child:Padding(
      padding:EdgeInsets.fromLTRB(p.inset,p.rowGap,p.inset,p.rowGap),
      child:LayoutBuilder(builder:(context,c){
        final h=n.px('navHeightPx');
        final gap=n.px('navGapPx');
        final available=math.max(0.0,c.maxWidth-gap*3);
        final d=math.min(math.min(math.max(44.0,n.px('navButtonDiameterPx')),h),available/4);
        if(d<44||n.navStyle=='bar'||MediaQuery.textScalerOf(context).scale(1)>1.35){
          return NavigationBar(key:const ValueKey('atom-nav-bar'),height:math.max(64.0,h),
            animationDuration:duration,selectedIndex:selectedIndex,
            onDestinationSelected:onSelected,backgroundColor:p.surfaceColor,
            indicatorColor:p.accentColor,
            destinations:[for(int i=0;i<labels.length;i++)NavigationDestination(icon:Icon(icons[i]),label:labels[i])]);
        }
        final active=math.max(d,math.min(n.px('navActiveWidthPx'),available-d*3));
        final connected=n.navStyle=='connected';
        return SizedBox(height:h,child:Center(child:TweenAnimationBuilder<double>(
          key:ValueKey('atom-nav-${n.navStyle}-$selectedIndex'),
          tween:Tween(begin:d,end:active),duration:duration,
          curve:Curves.easeOutCubic,builder:(context,w,_){
          final widths=List<double>.generate(labels.length,(i)=>i==selectedIndex?w:d);
          final total=widths.reduce((a,b)=>a+b)+gap*3;
          return SizedBox(width:total,height:d,child:CustomPaint(
            key:const ValueKey('atom-nav-silhouette'),
            painter:connected?_BridgePainter(widths:widths,gap:gap,bridge:n.px('navBridgePx'),color:p.primaryColor):null,
            child:Row(children:[
              for(int i=0;i<labels.length;i++)...[
                if(i>0)SizedBox(width:gap),
                SizedBox(key:ValueKey('atom-nav-item-$i'),width:widths[i],height:d,child:Semantics(
                  button:true,selected:i==selectedIndex,label:labels[i],onTap:()=>onSelected(i),
                  child:ExcludeSemantics(child:Tooltip(message:labels[i],child:Material(
                    type:MaterialType.transparency,
                    child:InkWell(onTap:()=>onSelected(i),customBorder:const StadiumBorder(),
                      child:Padding(
                        key:ValueKey('atom-nav-outline-$i'),
                        padding:EdgeInsets.all(connected?n.px('navOutlinePx'):0),
                        child:Material(
                          key:ValueKey('atom-nav-surface-$i'),
                          color:i==selectedIndex&&!connected?p.primaryColor:p.surfaceColor,
                          shape:StadiumBorder(side:connected?BorderSide.none:BorderSide(color:p.borderColor)),
                          clipBehavior:Clip.antiAlias,
                          child:Center(child:Row(mainAxisSize:MainAxisSize.min,children:[
                            Icon(icons[i],size:math.min(24.0,d*.47),
                              color:i==selectedIndex?(connected?p.primaryColor:p.primaryForeground):p.textPrimary),
                            if(i==selectedIndex&&w>d+42)...[
                              SizedBox(width:p.rowGap*.5),
                              Flexible(child:Text(labels[i],overflow:TextOverflow.ellipsis,maxLines:1,
                                style:AppTheme.body(context,fontSize:12,fontWeight:FontWeight.w700,
                                  color:connected?p.primaryColor:p.primaryForeground))),
                            ],
                          ])),
                        ),
                      ),
                    ),
                  ))),
                )),
              ],
            ]),
          ));
        })));
      }),
    ));
  }
}

class _BridgePainter extends CustomPainter {
  final List<double> widths;
  final double gap,bridge;
  final Color color;
  const _BridgePainter({required this.widths,required this.gap,required this.bridge,required this.color});
  @override void paint(Canvas canvas,Size size){
    // Build ONE continuous cobalt silhouette, rather than four outlines
    // touching. White inner stadiums are inset in the real widgets above.
    final y=size.height/2,half=math.min(bridge/2,y*.65),edge=y*.80;
    final silhouette=Path()..fillType=PathFillType.nonZero;
    var offset=0.0;
    for(final width in widths){
      silhouette.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(offset,0,width,size.height),Radius.circular(y)));
      offset+=width+gap;
    }
    if(bridge>0){
      var boundary=0.0;
      for(var i=0;i<widths.length-1;i++){
        boundary+=widths[i];
        final a=boundary-y*.42,b=boundary+gap+y*.42,m=(a+b)/2;
        final neck=Path()..moveTo(a,y-edge)
          ..cubicTo(a+y*.32,y-half,m-y*.12,y-half,m,y-half)
          ..cubicTo(m+y*.12,y-half,b-y*.32,y-half,b,y-edge)
          ..lineTo(b,y+edge)
          ..cubicTo(b-y*.32,y+half,m+y*.12,y+half,m,y+half)
          ..cubicTo(m-y*.12,y+half,a+y*.32,y+half,a,y+edge)
          ..close();
        silhouette.addPath(neck,Offset.zero);
        boundary+=gap;
      }
    }
    canvas.drawPath(silhouette,Paint()..color=color..isAntiAlias=true);
  }
  @override bool shouldRepaint(covariant _BridgePainter old)=>old.widths!=widths||old.gap!=gap||old.bridge!=bridge||old.color!=color;
}
