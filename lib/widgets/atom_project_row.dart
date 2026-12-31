import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'atom_surface.dart';

/// Real project metadata, compact Studio-controlled layout. No invented
/// publish status; the secondary marker simply describes stored link metadata.
class AtomProjectRow extends StatelessWidget {
 final String title,subtitle,imageUrl;
 final bool hasLiveLink,selected,selectionMode;
 final Widget? menu;
 final VoidCallback onTap,onLongPress;
 const AtomProjectRow({super.key,required this.title,required this.subtitle,
   required this.imageUrl,required this.hasLiveLink,required this.onTap,
   required this.onLongPress,this.selected=false,this.selectionMode=false,this.menu});
 @override Widget build(BuildContext context){
   final p=AppTheme.of(context),side=64.0,uri=Uri.tryParse(imageUrl);
   final image=uri!=null&&{'https','http'}.contains(uri.scheme)&&uri.host.isNotEmpty;
   final placeholder=Container(color:p.accentColor,
       alignment:Alignment.center,child:Icon(Icons.web_asset_outlined,color:p.accentForeground,size:28));
   return Semantics(button:true,selected:selected,label:title,
     child:AtomSurface(nested:true,selected:selected,onTap:onTap,onLongPress:onLongPress,
       child:Row(children:[
         ClipRRect(key:const ValueKey('atom-project-thumb'),borderRadius:p.thumbnailRadius(side),
           child:SizedBox.square(dimension:side,child:const bool.fromEnvironment('ATOM_FULL_PREVIEW')&&imageUrl.startsWith('assets/preview/')?Image.asset(imageUrl,fit:BoxFit.cover,errorBuilder:(_,__,___)=>placeholder):image?Image.network(imageUrl,
             cacheWidth:(side*MediaQuery.devicePixelRatioOf(context)).round().clamp(96,300).toInt(),
             fit:BoxFit.cover,frameBuilder:(context,child,frame,sync)=>sync||frame!=null?child:placeholder,
             errorBuilder:(_,__,___)=>placeholder):placeholder)),
         SizedBox(width:p.rowGap),
         Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
           Text(title,maxLines:1,overflow:TextOverflow.ellipsis,style:AppTheme.display(context,fontSize:17,fontWeight:FontWeight.w700)),
           SizedBox(height:p.rowGap*.35),
           Text(subtitle,maxLines:1,overflow:TextOverflow.ellipsis,style:AppTheme.body(context,fontSize:12,color:p.textSecondary)),
           SizedBox(height:p.rowGap*.25),
           Text(hasLiveLink?'Live link added':'No live link',maxLines:1,overflow:TextOverflow.ellipsis,
             style:AppTheme.body(context,fontSize:12,fontWeight:FontWeight.w600,
               color:hasLiveLink?p.primaryColor:p.textSecondary)),
         ])),
         if(selectionMode)Icon(selected?Icons.check_circle:Icons.radio_button_unchecked,color:selected?p.primaryColor:p.textSecondary)
         else if(menu!=null)menu!,
       ]),
     ));
 }
}

/// Small lazy-group block; actual Projects and synthetic review renderer
/// share the identical composition, with only the data source changed.
class AtomProjectGroup extends StatelessWidget {
 final String heading;
 final List<Widget> rows;
 const AtomProjectGroup({super.key,required this.heading,required this.rows});
 @override Widget build(BuildContext context){
   final p=AppTheme.of(context);
   return AtomSurface(padding:EdgeInsets.all(p.inset),child:Column(
     crossAxisAlignment:CrossAxisAlignment.stretch,children:[
       Text(heading,style:AppTheme.display(context,fontSize:20,fontWeight:FontWeight.w700)),
       for(final row in rows)...[SizedBox(height:p.rowGap),row],
     ]));
 }
}
