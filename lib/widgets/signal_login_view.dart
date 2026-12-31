import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../studio_ui/studio_ui_host.dart';
import 'brand_logo.dart';
import 'signal_orbit_art.dart';

/// Actual login composition; authentication remains exclusively with LoginScreen.
class SignalLoginView extends StatelessWidget {
 final VoidCallback onGoogle,onBiometrics;
 final bool loading;
 final String? error;
 const SignalLoginView({super.key,required this.onGoogle,required this.onBiometrics,this.loading=false,this.error});
 @override Widget build(BuildContext context) {
   final palette=AppTheme.of(context),brand=StudioUiHost.brandOf(context),ui=StudioUiHost.of(context);
   final gap=ui.spacing(palette.space),radius=ui.radius(palette.radius);
   final reduce=palette.design.reduced||brand.motion=='reduced'||MediaQuery.disableAnimationsOf(context);
   return Scaffold(backgroundColor:palette.backgroundColor,
     body:SafeArea(child:LayoutBuilder(builder:(context,box){
       final width=box.maxWidth>500?440.0:box.maxWidth-gap*3;
       final artSize=(box.maxHeight*.35).clamp(180.0,300.0).toDouble();
       return SingleChildScrollView(padding:EdgeInsets.symmetric(horizontal:gap*1.5,vertical:gap),
         child:ConstrainedBox(constraints:BoxConstraints(minHeight:box.maxHeight-gap*2),
           child:Center(child:SizedBox(width:width,child:Column(mainAxisAlignment:MainAxisAlignment.spaceBetween,crossAxisAlignment:CrossAxisAlignment.stretch,
             children:[
              Row(children:[const BrandLogo(size:34),SizedBox(width:gap*.6),Text((brand.displayName??'Atom').toUpperCase(),
                style:AppTheme.display(context,fontSize:26,fontWeight:FontWeight.w900,letterSpacing:3))]),
              SizedBox(height:gap),
              Semantics(label:'Atom orbital artwork',image:true,child:TweenAnimationBuilder<double>(duration:reduce?Duration.zero:palette.motion(context),
                tween:Tween(begin:0,end:1),builder:(context,t,child)=>Opacity(opacity:t,child:Transform.translate(offset:Offset(0,12*(1-t)),child:child)),
                child:Center(child:SizedBox(width:artSize,height:artSize,child:const SignalOrbitArt())))),
              SizedBox(height:gap),
              Text('Your work\nin one place.',style:AppTheme.display(context,fontSize:40,fontWeight:FontWeight.w900,letterSpacing:-1.8,height:1.04)),
              SizedBox(height:gap*.6),
              Text('PORTFOLIO  /  PROJECTS  /  PRESENCE',style:AppTheme.body(context,fontSize:11,fontWeight:FontWeight.w700,letterSpacing:1.4,color:palette.textSecondary)),
              SizedBox(height:gap*2.4),
              if(error!=null)...[Container(padding:EdgeInsets.all(gap),decoration:BoxDecoration(border:Border.all(color:palette.errorColor),borderRadius:BorderRadius.circular(radius)),
                  child:Text(error!,style:AppTheme.body(context,color:palette.errorColor))),SizedBox(height:gap)],
              SizedBox(height:54,child:ElevatedButton.icon(onPressed:loading?null:onGoogle,
                icon:loading?SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2,color:palette.primaryForeground)):Text('G',style:AppTheme.display(context,fontSize:21,fontWeight:FontWeight.w900,color:palette.primaryForeground)),
                label:Text(loading?'Connecting…':'Continue with Google'),style:ElevatedButton.styleFrom(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(palette.buttonRadius))))),
              SizedBox(height:gap*.5),
              SizedBox(height:48,child:TextButton.icon(onPressed:loading?null:onBiometrics,icon:Icon(Icons.fingerprint_rounded,color:palette.primaryColor),
                label:Text('Use biometrics',style:AppTheme.body(context,fontWeight:FontWeight.w700,color:palette.textPrimary)))),
             ])))));
     })));
 }
}
