import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../studio_ui/studio_ui_host.dart';
import '../studio_ui/studio_ui_theme.dart';

/// Native, reusable visual modules; never invent account metrics or portfolio imagery.
class SignalPortfolioPanel extends StatelessWidget {
 final String name,url;
 final VoidCallback? onOpen;
 const SignalPortfolioPanel({super.key,required this.name,required this.url,this.onOpen});
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context),ui=StudioUiHost.of(context),gap=ui.spacing(p.space),radius=ui.radius(p.radius);
  return Material(color:p.surfaceColor,borderRadius:BorderRadius.circular(radius),
    child:InkWell(onTap:onOpen,borderRadius:BorderRadius.circular(radius),child:Container(
      padding:EdgeInsets.all(gap),decoration:studioUiCard(context:context,radius:radius,
        original:BoxDecoration(color:p.surfaceColor,borderRadius:BorderRadius.circular(radius),border:Border.all(color:p.borderColor))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Icon(Icons.language_rounded,color:p.primaryColor,size:19),SizedBox(width:gap*.5),
          Expanded(child:Text(url.isEmpty?'Portfolio website':url,maxLines:1,overflow:TextOverflow.ellipsis,style:AppTheme.body(context,fontWeight:FontWeight.w600))),
          Icon(Icons.north_east_rounded,color:p.primaryColor,size:20)]),
        SizedBox(height:gap),
        ClipRRect(borderRadius:BorderRadius.circular(radius*.75),child:Stack(children:[
          Container(height:144,width:double.infinity,decoration:BoxDecoration(color:p.accentColor)),
          Positioned(right:-20,top:-46,child:Transform.rotate(angle:.35,child:Container(width:145,height:220,
            decoration:BoxDecoration(borderRadius:BorderRadius.circular(radius*2),gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[p.primaryColor,p.accentColor]))))),
          Positioned(right:48,bottom:-70,child:Transform.rotate(angle:-.43,child:Container(width:100,height:160,
            decoration:BoxDecoration(borderRadius:BorderRadius.circular(radius),border:Border.all(color:p.surfaceColor.withValues(alpha:.55),width:2))))),
          Positioned.fill(child:Padding(padding:EdgeInsets.all(gap),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.end,children:[
            Text('PORTFOLIO / WEB',style:AppTheme.body(context,fontSize:10,fontWeight:FontWeight.w700,letterSpacing:1.2,color:p.accentForeground)),
            const SizedBox(height:6),
            ConstrainedBox(constraints:const BoxConstraints(maxWidth:210),child:Text(name,maxLines:2,overflow:TextOverflow.ellipsis,
              style:AppTheme.display(context,fontSize:27,fontWeight:FontWeight.w900,letterSpacing:-.8,color:p.accentForeground))),
            const SizedBox(height:4),
            Text('Open website',style:AppTheme.body(context,fontSize:12,color:p.accentForeground)),
          ]))),
        ])),
      ]),
    )));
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
  final p=AppTheme.of(context),ui=StudioUiHost.of(context),radius=ui.radius(p.radius),gap=ui.spacing(p.space);
  return Semantics(button:true,label:'$title, $subtitle',child:Material(color:p.surfaceColor,borderRadius:BorderRadius.circular(radius),
    child:InkWell(borderRadius:BorderRadius.circular(radius),onTap:onTap,
      child:Container(constraints:const BoxConstraints(minHeight:84),padding:EdgeInsets.all(gap*.7),
        decoration:studioUiCard(context:context,radius:radius,original:BoxDecoration(color:p.surfaceColor,borderRadius:BorderRadius.circular(radius),border:Border.all(color:p.borderColor))),
        child:Row(children:[Icon(icon,color:p.primaryColor,size:25),SizedBox(width:gap*.6),
          Expanded(child:Text(title,maxLines:2,overflow:TextOverflow.ellipsis,style:AppTheme.body(context,fontSize:14,fontWeight:FontWeight.w800))),
          Icon(Icons.chevron_right_rounded,color:p.textSecondary,size:18)])))));
 }
}
