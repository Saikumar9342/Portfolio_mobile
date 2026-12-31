import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'atom_surface.dart';

/// Native, reusable visual modules; never invent account metrics or portfolio imagery.
class SignalPortfolioPanel extends StatelessWidget {
 final String name,url;
 final VoidCallback? onOpen;
 const SignalPortfolioPanel({super.key,required this.name,required this.url,this.onOpen});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context);
  return AtomSurface(padding:EdgeInsets.all(p.inset),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[
      Container(padding:EdgeInsets.all(p.rowGap),decoration:BoxDecoration(color:p.accentColor,borderRadius:BorderRadius.circular(p.iconRadius)),
        child:Icon(Icons.language,color:p.accentForeground,size:22)),
      SizedBox(width:p.rowGap),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(name,overflow:TextOverflow.ellipsis,maxLines:2,style:AppTheme.display(context,fontSize:20,fontWeight:FontWeight.w700)),
        Text(url.isEmpty?'Portfolio website':url,maxLines:1,overflow:TextOverflow.ellipsis,
          style:AppTheme.body(context,fontSize:13,color:p.textSecondary)),
      ])),
    ]),
    SizedBox(height:p.space),
    SizedBox(width:double.infinity,child:ElevatedButton.icon(onPressed:onOpen,icon:const Icon(Icons.north_east_rounded,size:18),
      label:const Text('View portfolio'))),
  ]));
 }

}
class SignalMetric extends StatelessWidget {
 final String label;
 final IconData icon;
 final Stream<int> count;
 const SignalMetric({super.key,required this.label,required this.icon,required this.count});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context);
  return Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
    Row(children:[Icon(icon,size:18,color:p.primaryColor),const SizedBox(width:6),Expanded(child:StreamBuilder<int>(stream:count,
      builder:(context,snapshot)=>Text(snapshot.hasData?(snapshot.data!>=1000?(snapshot.data!/1000).toStringAsFixed(1)+'k':snapshot.data.toString()):'—',
        maxLines:1,overflow:TextOverflow.ellipsis,style:AppTheme.display(context,fontSize:22,fontWeight:FontWeight.w900))))]),
    const SizedBox(height:4),
    Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:AppTheme.body(context,fontSize:12,color:p.textSecondary)),
  ]);
 }
}
class SignalActionTile extends StatelessWidget {
 final String title,subtitle;
 final IconData icon;
 final VoidCallback onTap;
 const SignalActionTile({super.key,required this.title,required this.subtitle,required this.icon,required this.onTap});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context);
  return Semantics(button:true,label:'$title, $subtitle',child:AtomSurface(onTap:onTap,
    padding:EdgeInsets.all(p.rowGap),child:Row(children:[
      Container(padding:EdgeInsets.all(p.rowGap*.6),
        decoration:BoxDecoration(color:p.accentColor,borderRadius:BorderRadius.circular(p.iconRadius)),
        child:Icon(icon,color:p.accentForeground,size:22)),SizedBox(width:p.rowGap),
      Expanded(child:Text(title,maxLines:2,overflow:TextOverflow.ellipsis,
        style:AppTheme.body(context,fontSize:14,fontWeight:FontWeight.w700))),
      Icon(Icons.chevron_right_rounded,color:p.textSecondary,size:18),
    ])));
 }
}
