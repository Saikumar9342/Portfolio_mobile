import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'atom_surface.dart';
import 'atom_workspace.dart';

/// Compact real project metadata. No fabricated workflow states.
class AtomProjectRow extends StatelessWidget {
 final String title,subtitle,imageUrl;
 final bool hasLiveLink,selected,selectionMode;
 final Widget? menu;
 final VoidCallback onTap,onLongPress;
 const AtomProjectRow({super.key,required this.title,required this.subtitle,
   required this.imageUrl,required this.hasLiveLink,required this.onTap,
   required this.onLongPress,this.selected=false,this.selectionMode=false,this.menu});
 @override Widget build(BuildContext context){
   final p=AppTheme.of(context),height=(p.rowGap*7.4).clamp(48.0,72.0).toDouble();
   final width=p.native.thumbShape=='circle'?height:height*1.28;
   return Semantics(button:true,selected:selected,label:title,
     child:AtomSurface(nested:true,selected:selected,onTap:onTap,onLongPress:onLongPress,
       padding:EdgeInsets.all(p.rowGap*.75),
       child:Row(children:[
         AtomThumbnail(clipKey:const ValueKey('atom-project-thumb'),imageUrl:imageUrl,width:width,height:height),
         SizedBox(width:p.rowGap),
         Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
           Text(title,maxLines:1,overflow:TextOverflow.ellipsis,style:AppTheme.rowTitle(context)),
           SizedBox(height:p.rowGap*.55),
           Wrap(spacing:p.rowGap*.75,runSpacing:p.rowGap*.25,crossAxisAlignment:WrapCrossAlignment.center,children:[
             Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.layers_outlined,size:14,color:p.textSecondary),
               SizedBox(width:p.rowGap*.35),Flexible(child:Text(subtitle,style:AppTheme.meta(context),maxLines:1,overflow:TextOverflow.ellipsis))]),
             Row(mainAxisSize:MainAxisSize.min,children:[Icon(hasLiveLink?Icons.link_rounded:Icons.link_off_rounded,size:14,color:hasLiveLink?p.primaryColor:p.textSecondary),
               SizedBox(width:p.rowGap*.35),Text(hasLiveLink?'Linked':'No link',style:AppTheme.meta(context,color:hasLiveLink?p.primaryColor:null))]),
           ]),
         ])),
         if(selectionMode)Icon(selected?Icons.check_circle:Icons.radio_button_unchecked,color:selected?p.primaryColor:p.textSecondary)
         else if(menu!=null)menu!,
       ]),
     ));
 }
}

class AtomProjectGroup extends StatelessWidget {
 final String heading;
 final String? detail;
 final List<Widget> rows;
 const AtomProjectGroup({super.key,required this.heading,required this.rows,this.detail});
 @override Widget build(BuildContext context){
   final p=AppTheme.of(context);
   return AtomSurface(padding:EdgeInsets.all(p.rowGap*1.5),child:Column(
     crossAxisAlignment:CrossAxisAlignment.stretch,children:[
       Padding(padding:EdgeInsets.fromLTRB(p.rowGap*.5,p.rowGap*.5,p.rowGap*.5,p.rowGap*.25),
         child:AtomSectionHeading(title:heading,detail:detail)),
       for(final row in rows)...[SizedBox(height:p.rowGap*.75),row],
     ]));
 }
}
