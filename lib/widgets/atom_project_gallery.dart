import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'atom_surface.dart';

/// A real project cover, not fabricated/generated portfolio imagery. Loading
/// and missing images remain truthful. Cache width is bounded for mobile.
class AtomProjectCover extends StatelessWidget {
 final String imageUrl;
 final bool featured;
 const AtomProjectCover({super.key,required this.imageUrl,this.featured=false});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context),uri=Uri.tryParse(imageUrl);
  final valid=uri!=null&&{'https','http'}.contains(uri.scheme)&&uri.host.isNotEmpty;
  Widget empty(String label)=>ColoredBox(color:p.accentColor,child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
    Icon(Icons.image_outlined,size:featured?32:24,color:p.accentForeground),
    SizedBox(height:p.rowGap*.5),
    if(featured)Text(label,style:AppTheme.meta(context,color:p.accentForeground)),
  ])));
  return LayoutBuilder(builder:(context,box){
    final pixels=(box.maxWidth*MediaQuery.devicePixelRatioOf(context)).round().clamp(160,1200).toInt();
    return AspectRatio(aspectRatio:p.native.thumbShape=='circle'?1:(featured?1.12:1.18),
      child:ClipRRect(borderRadius:p.thumbnailRadius(box.maxWidth),child:valid?Image.network(imageUrl,fit:BoxFit.cover,cacheWidth:pixels,
        frameBuilder:(context,child,frame,sync)=>sync||frame!=null?child:empty('Loading cover'),
        errorBuilder:(_,__,___)=>empty('Cover unavailable')):empty('No project cover')));
  });
 }
}

/// Gallery cards share Studio geometry with editors and actual project data.
/// The cover is intentionally rectangular: an immersive editorial canvas, not
/// a small circular avatar. The thumbnail profile still controls its corners.
class AtomGalleryCard extends StatelessWidget {
 final String title,category,imageUrl;
 final bool linked,featured,selected,selectionMode;
 final Widget? menu;
 final VoidCallback onTap;
 final VoidCallback? onLongPress;
 const AtomGalleryCard({super.key,required this.title,required this.category,required this.imageUrl,
   required this.linked,required this.onTap,this.onLongPress,this.menu,this.featured=false,
   this.selected=false,this.selectionMode=false});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context);
  return Semantics(button:true,selected:selected,label:title,child:AtomSurface(
   selected:selected,onTap:onTap,onLongPress:onLongPress,padding:EdgeInsets.zero,
   child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
    Stack(children:[
     AtomProjectCover(imageUrl:imageUrl,featured:featured),
     Positioned(top:p.rowGap,right:p.rowGap,child:Material(color:p.surfaceColor,shape:const CircleBorder(),clipBehavior:Clip.antiAlias,
       child:selectionMode?Padding(padding:EdgeInsets.all(p.rowGap),child:Icon(selected?Icons.check_circle_rounded:Icons.radio_button_unchecked,color:p.primaryColor,size:21)):
         menu??IconButton(tooltip:'Open project',onPressed:onTap,icon:Icon(Icons.arrow_outward_rounded,color:p.textPrimary,size:19)))),
    ]),
    Padding(padding:EdgeInsets.all(featured?p.inset:p.rowGap),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Text(title,style:featured?AppTheme.sectionTitle(context):AppTheme.rowTitle(context),maxLines:1,overflow:TextOverflow.ellipsis),
       SizedBox(height:p.rowGap*.35),
       Text(category.isEmpty?'Project':category,style:AppTheme.meta(context),maxLines:1,overflow:TextOverflow.ellipsis),
     ])),
     SizedBox(width:p.rowGap*.5),Tooltip(message:linked?'Live link added':'No live link',child:Icon(linked?Icons.link_rounded:Icons.link_off_rounded,size:featured?18:15,color:linked?p.primaryColor:p.textSecondary))
    ])),
   ]),
  ));
 }
}

/// Small, scrollable actual filters, using the Studio button radius and tokens.
class AtomGalleryFilters extends StatelessWidget {
 final List<String> labels;
 final int selected;
 final ValueChanged<int> onSelected;
 const AtomGalleryFilters({super.key,required this.labels,required this.selected,required this.onSelected});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context);
  return SingleChildScrollView(scrollDirection:Axis.horizontal,padding:EdgeInsets.symmetric(horizontal:p.inset),
    child:Row(children:[
     for(var i=0;i<labels.length;i++)...[
      if(i>0)SizedBox(width:p.rowGap),
      Semantics(button:true,selected:i==selected,child:Material(
       color:i==selected?p.primaryColor:p.surfaceColor,
       shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(p.buttonRadius)),
       clipBehavior:Clip.antiAlias,child:InkWell(onTap:()=>onSelected(i),
        child:ConstrainedBox(constraints:const BoxConstraints(minHeight:44),
         child:Padding(padding:EdgeInsets.symmetric(horizontal:p.inset,vertical:p.rowGap),child:Center(
           child:Text(labels[i],style:AppTheme.body(context,fontSize:13,fontWeight:FontWeight.w600,
             color:i==selected?p.primaryForeground:p.textPrimary)))))))),
     ]
    ]));
 }
}

/// Responsive two-column mobile gallery. At narrow or large accessible text
/// widths consumers fall back to one cover card per row.
class AtomGalleryLayout {
 static int columns(BuildContext context,double width){
   if(width<300||MediaQuery.textScalerOf(context).scale(1)>1.35)return 1;
   return math.min(4,math.max(2,(width/172).floor()));
 }
 static double tileExtent(BuildContext context,double width,int columns){
   final p=AppTheme.of(context),tile=(width-(columns-1)*p.rowGap)/columns;
   final text=MediaQuery.textScalerOf(context).scale(1);
   return tile/(p.native.thumbShape=='circle'?1:1.18) + math.max(63.0,48*text+p.rowGap*2);
 }
}
