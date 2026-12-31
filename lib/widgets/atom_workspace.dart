import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'atom_surface.dart';

/// Shared true native workspace components; no backend or sample content.
class AtomSectionHeading extends StatelessWidget {
 final String title;
 final String? detail;
 final VoidCallback? onTap;
 const AtomSectionHeading({super.key,required this.title,this.detail,this.onTap});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context);
  return Row(children:[
    Expanded(child:Text(title,style:AppTheme.sectionTitle(context))),
    if(detail!=null)
      onTap==null?Text(detail!,style:AppTheme.meta(context,color:p.primaryColor,weight:FontWeight.w600)):
        TextButton(onPressed:onTap,style:TextButton.styleFrom(minimumSize:const Size(44,44),padding:EdgeInsets.symmetric(horizontal:p.rowGap*.5)),
          child:Row(mainAxisSize:MainAxisSize.min,children:[Text(detail!,style:AppTheme.meta(context,color:p.primaryColor,weight:FontWeight.w600)),Icon(Icons.arrow_outward_rounded,size:15,color:p.primaryColor)])),
  ]);
 }
}

class AtomIconTile extends StatelessWidget {
 final IconData icon;
 final Color? color;
 const AtomIconTile({super.key,required this.icon,this.color});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context),ink=color??p.accentForeground;
  return Container(width:44,height:44,alignment:Alignment.center,
   decoration:BoxDecoration(color:color==null?p.accentColor:ink.withValues(alpha:.09),
     borderRadius:BorderRadius.circular(p.nestedRadius)),
   child:Icon(icon,color:ink,size:21));
 }
}

class AtomWorkspaceRow extends StatelessWidget {
 final String title,subtitle;
 final IconData icon;
 final Color? tone;
 final VoidCallback onTap;
 const AtomWorkspaceRow({super.key,required this.title,required this.subtitle,required this.icon,required this.onTap,this.tone});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context);
  return InkWell(onTap:onTap,borderRadius:BorderRadius.circular(p.nestedRadius),
   child:Padding(padding:EdgeInsets.symmetric(vertical:p.rowGap,horizontal:p.rowGap*.5),
    child:Row(children:[
      AtomIconTile(icon:icon,color:tone),SizedBox(width:p.rowGap),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
        Text(title,style:AppTheme.rowTitle(context)),
        SizedBox(height:p.rowGap*.3),Text(subtitle,style:AppTheme.meta(context),maxLines:2,overflow:TextOverflow.ellipsis),
      ])),
      SizedBox(width:p.rowGap*.5),Icon(Icons.chevron_right_rounded,color:p.textSecondary,size:19),
    ])));
 }
}

class AtomWorkspaceGroup extends StatelessWidget {
 final String title;
 final String? detail;
 final List<Widget> children;
 const AtomWorkspaceGroup({super.key,required this.title,this.detail,required this.children});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context);
  return AtomSurface(padding:EdgeInsets.all(p.rowGap*1.5),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Padding(padding:EdgeInsets.fromLTRB(p.rowGap*.5,p.rowGap*.25,p.rowGap*.5,p.rowGap*.5),
     child:AtomSectionHeading(title:title,detail:detail)),
   for(var i=0;i<children.length;i++)...[
    if(i>0)Divider(height:1,color:p.borderColor.withValues(alpha:.7),indent:p.rowGap*.5,endIndent:p.rowGap*.5),
    children[i]
   ],
  ]));
 }
}

class AtomThumbnail extends StatelessWidget {
 final String imageUrl;
 final double width,height;
 final Key? clipKey;
 const AtomThumbnail({super.key,required this.imageUrl,required this.width,required this.height,this.clipKey});
 @override Widget build(BuildContext context){
   final p=AppTheme.of(context),uri=Uri.tryParse(imageUrl);
   final valid=uri!=null&&{'https','http'}.contains(uri.scheme)&&uri.host.isNotEmpty;
   final placeholder=Container(color:p.accentColor,alignment:Alignment.center,
    child:Icon(Icons.web_asset_outlined,color:p.accentForeground,size:24));
   return ClipRRect(key:clipKey,borderRadius:p.thumbnailRadius(height),child:SizedBox(width:width,height:height,
     child:valid?Image.network(imageUrl,fit:BoxFit.cover,
       cacheWidth:(width*MediaQuery.devicePixelRatioOf(context)).round().clamp(96,480).toInt(),
       frameBuilder:(context,child,frame,sync)=>sync||frame!=null?child:placeholder,
       errorBuilder:(_,__,___)=>placeholder):placeholder));
 }
}
