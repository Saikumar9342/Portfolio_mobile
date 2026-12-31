import 'package:flutter/material.dart';
import '../widgets/studio_route.dart';
import '../theme/app_theme.dart';
import '../widgets/atom_surface.dart';
import '../widgets/atom_workspace.dart';
import '../widgets/atom_project_gallery.dart';
import 'content_editor_screen.dart';
import 'skills_manager_screen.dart';
import 'language_list_screen.dart';
import '../services/entitlement_service.dart';
import '../widgets/atom_section_navigation.dart';

class ContentManagementScreen extends StatefulWidget {
 final bool showTabBar;
 const ContentManagementScreen({super.key,this.showTabBar=false});
 @override State<ContentManagementScreen> createState()=>_ContentManagementScreenState();
}
class _ContentManagementScreenState extends State<ContentManagementScreen> {
 late final Future<EntitlementState> _entitlement;
 int _filter=0;
 @override void initState(){super.initState();_entitlement=EntitlementService().getCurrentEntitlement();}
 void _open(Widget page)=>Navigator.push(context,studioRoute(context,builder:(_)=>page));
 void _editor(String title,String id)=>_open(ContentEditorScreen(docId:id,title:title));
 @override Widget build(BuildContext context){
  final p=AppTheme.of(context);
  Widget row(String title,String subtitle,IconData icon,VoidCallback tap)=>AtomWorkspaceRow(title:title,subtitle:subtitle,icon:icon,onTap:tap);
  return Scaffold(backgroundColor:p.backgroundColor,
   bottomNavigationBar:widget.showTabBar?const AtomSectionNavigation(selectedIndex:2):null,
   body:CustomScrollView(slivers:[
    SliverAppBar(pinned:true,backgroundColor:p.backgroundColor,surfaceTintColor:Colors.transparent,titleSpacing:p.rowGap,
      title:Text('Content',style:AppTheme.screenTitle(context)),
      leading:IconButton(tooltip:'Back',icon:const Icon(Icons.arrow_back_rounded),onPressed:()=>Navigator.maybePop(context))),
    SliverPadding(padding:EdgeInsets.fromLTRB(p.inset,p.rowGap,p.inset,p.space),sliver:SliverToBoxAdapter(
     child:AtomSurface(padding:EdgeInsets.all(p.rowGap*1.5),child:Row(children:[
       const AtomIconTile(icon:Icons.description_outlined),SizedBox(width:p.rowGap),
       Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Portfolio content',style:AppTheme.sectionTitle(context)),
        SizedBox(height:p.rowGap*.35),Text('Edit the sections visitors see on your website.',style:AppTheme.meta(context)),
       ])),
     ])))),
    SliverToBoxAdapter(child:Padding(padding:EdgeInsets.only(bottom:p.rowGap),child:AtomGalleryFilters(labels:const ['All sections','Story','Work','Website'],selected:_filter,onSelected:(i)=>setState(()=>_filter=i)))),
    SliverPadding(padding:EdgeInsets.fromLTRB(p.inset,0,p.inset,p.space),sliver:SliverToBoxAdapter(
     child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(_filter==0||_filter==1)AtomWorkspaceGroup(title:'Your story',children:[
       row('Hero Section','Intro and hero image',Icons.monitor_outlined,()=>_editor('Hero Section','hero')),
       row('About & Socials','Bio, profile image and links',Icons.person_outline_rounded,()=>_editor('About & Socials','about')),
       row('Work Expertise','Services and achievements',Icons.lightbulb_outline_rounded,()=>_editor('Expertise','expertise')),
      ]),
      if(_filter==0)SizedBox(height:p.space),
      if(_filter==0||_filter==2)AtomWorkspaceGroup(title:'Your work',children:[
       row('Tech Stack & Skills','Organize skill categories',Icons.code_rounded,()=>_open(const SkillsManagerScreen())),
       row('Projects Page','Dedicated project gallery',Icons.work_outline_rounded,()=>_editor('Projects Page','projects_page')),
      ]),
      if(_filter==0)SizedBox(height:p.space),
      if(_filter==0||_filter==3)AtomWorkspaceGroup(title:'Website settings',children:[
       row('Contact Details','Email and contact form',Icons.email_outlined,()=>_editor('Contact Info','contact')),
       row('Navigation Menu','Website navigation items',Icons.menu_rounded,()=>_editor('Navbar','navbar')),
       row('SEO & Meta Tags','Search visibility and previews',Icons.travel_explore_rounded,()=>_editor('SEO Settings','seo')),
       FutureBuilder<EntitlementState>(future:_entitlement,builder:(context,snapshot){
        final premium=snapshot.data?.isPremium==true||snapshot.data?.isAdmin==true;
        return row('Multi-Language${premium?'':' (Locked)'}','Manage portfolio translations',
         premium?Icons.translate_rounded:Icons.lock_outline_rounded,()async{
          final allowed=await EntitlementService().ensurePremiumAccess(context,featureName:'Multi-Language Translation');
          if(allowed&&mounted)_open(const LanguageListScreen());
         });
       }),
      ]),
     ]))),
   ]));
 }
}
