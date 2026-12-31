import 'package:flutter/material.dart';
import '../widgets/studio_route.dart';
import '../theme/app_theme.dart';
import '../studio_ui/studio_ui_host.dart';
import 'projects_screen.dart';
import 'resume_upload_screen.dart';
import 'design_engine_screen.dart';
import 'content_management_screen.dart';
import 'profile_screen.dart';
import 'inquiries_screen.dart';
import '../services/firestore_service.dart';
import '../widgets/brand_logo.dart';
import '../widgets/atom_navigation.dart';
import '../widgets/atom_surface.dart';
import '../widgets/signal_workspace.dart';
import '../widgets/atom_workspace.dart';
import '../widgets/atom_project_gallery.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/notification_service.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/tutorial_overlay.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final FirestoreService _service = FirestoreService();
  late final Stream<QuerySnapshot> _projectStream;
  late final Stream<DocumentSnapshot<Map<String,dynamic>>> _profileStream;
  late final Stream<int> _messagesStream,_visitsStream,_unreadStream,_projectCountStream;
  StreamSubscription? _notificationSubscription;
  Timer? _tutorialCheckTimer;
  bool _showTutorial = false;
  final GlobalKey<TutorialOverlayState> _tutorialKey = GlobalKey();

  // Tutorial Discovery Keys
  final GlobalKey _projectsKey = GlobalKey();
  final GlobalKey _designKey = GlobalKey();
  final GlobalKey _resumeKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _notificationSubscription = NotificationService.onMessage.listen((message) {
      if (mounted) {
        debugPrint(
            "Message received in foreground: ${message.notification?.title}");
      }
    });
    _service.ensureUserProfile();
    _projectStream=_service.streamProjects();
    _profileStream=_service.streamCurrentUserProfile();
    _messagesStream=_service.streamTotalMessagesCount();
    _visitsStream=_service.streamTotalVisitsCount();
    _unreadStream=_service.streamUnreadMessagesCount();
    _projectCountStream=_service.streamTotalProjectsCount();
    _checkTutorial();
    // Start a periodic timer to re-enable tutorial if needed
    _tutorialCheckTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _checkTutorial();
    });
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    _tutorialCheckTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _checkTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    final bool isPermanentlyComplete =
        prefs.getBool('tutorial_permanently_complete') ?? false;
    if (isPermanentlyComplete) return;

    final List<String> completedKeys =
        prefs.getStringList('tutorial_completed_task_keys') ?? [];
    final int completedTasks = completedKeys.length;
    final String? dismissedAtStr = prefs.getString('tutorial_dismissed_at');

    bool shouldShow = false;

    if (completedTasks < 3) {
      // If tasks not done, check if it's been at least 2 minutes since last dismiss
      if (dismissedAtStr == null) {
        shouldShow = true;
      } else {
        final dismissedAt = DateTime.parse(dismissedAtStr);
        final difference = DateTime.now().difference(dismissedAt);
        if (difference.inMinutes >= 2) {
          shouldShow = true;
        }
      }
    } else {
      // 3 or more tasks done, mark as permanently complete if it wasn't already
      await prefs.setBool('tutorial_permanently_complete', true);
    }

    if (shouldShow && !_showTutorial) {
      if (mounted) setState(() => _showTutorial = true);
    }
  }

  void _dismissTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> completedKeys =
        prefs.getStringList('tutorial_completed_task_keys') ?? [];
    final int completedTasks = completedKeys.length;

    if (completedTasks >= 3) {
      await prefs.setBool('tutorial_permanently_complete', true);
    } else {
      // Just snooze it
      await prefs.setString(
          'tutorial_dismissed_at', DateTime.now().toIso8601String());
    }

    if (mounted) setState(() => _showTutorial = false);
  }

  String get _greeting {
    final hour=DateTime.now().hour;
    return hour<12?'Good morning':hour<17?'Good afternoon':'Good evening';
  }

  void _open(Widget page,{String? tutorialStep}) {
    if(_showTutorial&&tutorialStep!=null){
      _tutorialKey.currentState?.completeStep(tutorialStep);
      Future.delayed(const Duration(milliseconds:500),(){
        if(mounted)Navigator.push(context,studioRoute(context,builder:(_)=>page));
      });
    }else{
      Navigator.push(context,studioRoute(context,builder:(_)=>page));
    }
  }

  @override Widget build(BuildContext context){
    final palette=AppTheme.of(context),ui=StudioUiHost.of(context),gap=ui.spacing(palette.space);
    final inset=palette.inset;
    return Stack(children:[
      Scaffold(backgroundColor:palette.backgroundColor,
        bottomNavigationBar:AtomNavigation(selectedIndex:0,onSelected:(i){
          switch(i){case 1:_open(const ProjectsScreen(showTabBar:true),tutorialStep:'projects');break;
            case 2:_open(const ContentManagementScreen(showTabBar:true));break;case 3:_open(const ProfileScreen(showTabBar:true));break;}
        }),
        body:CustomScrollView(controller:_scrollController,slivers:[
          SliverAppBar(pinned:true,backgroundColor:palette.backgroundColor,surfaceTintColor:Colors.transparent,automaticallyImplyLeading:false,
            title:Row(children:[Container(width:38,height:38,padding:EdgeInsets.all(palette.rowGap*.65),decoration:BoxDecoration(color:palette.primaryColor,borderRadius:BorderRadius.circular(palette.iconRadius)),child:const BrandLogo(size:26)),SizedBox(width:palette.rowGap),Flexible(child:Text((StudioUiHost.brandOf(context).displayName??'Atom').toUpperCase(),maxLines:1,overflow:TextOverflow.ellipsis,style:AppTheme.display(context,fontSize:19,fontWeight:FontWeight.w700,letterSpacing:.65)))]),
            actions:[AtomRoundAction(tooltip:'Search projects',onTap:()=>_open(const ProjectsScreen(showTabBar:true,startSearch:true)),icon:Icons.search_rounded),SizedBox(width:palette.rowGap*.5),StreamBuilder<int>(stream:_unreadStream,builder:(context,snapshot){
              final count=snapshot.data??0;
              return Material(color:palette.surfaceColor,borderRadius:BorderRadius.circular(palette.iconRadius),child:IconButton(tooltip:count>0?'Inquiries, $count unread':'Inquiries',onPressed:()=>_open(const InquiriesScreen()),icon:Badge(isLabelVisible:count>0, label:Text(count>99?'99+':'$count'),child:const Icon(Icons.notifications_none_rounded))));
            }),SizedBox(width:palette.rowGap),AtomRoundAction(tooltip:'Profile',onTap:()=>_open(const ProfileScreen(showTabBar:true)),icon:Icons.person_outline_rounded),SizedBox(width:gap*.4)]),
          SliverPadding(padding:EdgeInsets.fromLTRB(inset,palette.rowGap,inset,gap),sliver:SliverToBoxAdapter(
            child:StreamBuilder<QuerySnapshot>(stream:_projectStream,builder:(context,snapshot){
              final uid=FirebaseAuth.instance.currentUser?.uid;
              final docs=(snapshot.data?.docs??[]).where((doc){
                final data=doc.data() as Map<String,dynamic>;
                return data['userId']!=null?data['userId']==uid:_service.isCurrentUserAdmin;
              }).take(3).toList();
              return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                AtomSectionHeading(title:'Your work',detail:'View all',onTap:()=>_open(const ProjectsScreen(showTabBar:true),tutorialStep:'projects')),
                if(snapshot.hasError)AtomSurface(padding:EdgeInsets.all(palette.inset),child:Text('Projects unavailable. Open Projects to retry.',style:AppTheme.meta(context)),onTap:()=>_open(const ProjectsScreen(showTabBar:true)))
                else if(snapshot.connectionState==ConnectionState.waiting&&!snapshot.hasData)
                    AtomSurface(padding:EdgeInsets.all(palette.space),child:const Center(child:CircularProgressIndicator()))
                else if(docs.isEmpty)
                  AtomSurface(padding:EdgeInsets.all(palette.inset),onTap:()=>_open(const ProjectEditorScreen()),child:Row(children:[
                    const AtomIconTile(icon:Icons.add_rounded),SizedBox(width:palette.rowGap),
                    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                      Text('Your first project',style:AppTheme.sectionTitle(context)),
                      Text('Add a cover and showcase your work.',style:AppTheme.meta(context)),
                    ])),const Icon(Icons.arrow_outward_rounded),
                  ]))
                else Builder(builder:(context){
                  final doc=docs.first,d=doc.data() as Map<String,dynamic>;
                  return AtomGalleryCard(title:(d['title']??'Untitled').toString(),category:(d['category']??'Project').toString(),
                    imageUrl:(d['imageUrl']??'').toString(),linked:(d['liveLink']??'').toString().trim().isNotEmpty,
                    featured:true,onTap:()=>_open(ProjectEditorScreen(docId:doc.id,initialData:d)));
                }),
                if(docs.length>1)...[
                  SizedBox(height:palette.rowGap),
                  LayoutBuilder(builder:(context,box){
                    final cols=AtomGalleryLayout.columns(context,box.maxWidth);
                    final width=(box.maxWidth-(cols-1)*palette.rowGap)/cols;
                    return Wrap(spacing:palette.rowGap,runSpacing:palette.rowGap,children:[
                      for(final doc in docs.skip(1))SizedBox(width:width,child:Builder(builder:(context){
                        final d=doc.data() as Map<String,dynamic>;
                        return AtomGalleryCard(title:(d['title']??'Untitled').toString(),category:(d['category']??'Project').toString(),
                          imageUrl:(d['imageUrl']??'').toString(),linked:(d['liveLink']??'').toString().trim().isNotEmpty,
                          onTap:()=>_open(ProjectEditorScreen(docId:doc.id,initialData:d)));
                      })),
                    ]);
                  }),
                ],
              ]);
            }))),
          SliverPadding(padding:EdgeInsets.fromLTRB(inset,palette.rowGap,inset,gap),sliver:SliverToBoxAdapter(
            child:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_profileStream,builder:(context,snapshot){
              final data=snapshot.data?.data()??{};
              final name=(data['displayName']??data['username']??'').toString();
              final url=_service.buildPublicPortfolioUrl(data);
              final displayUrl=url.replaceFirst(RegExp(r'^https?://'),'');
              return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(name.isEmpty?_greeting:'$_greeting, $name',style:AppTheme.meta(context,weight:FontWeight.w500)),
                SizedBox(height:gap*.5),Text('Portfolio overview',style:AppTheme.sectionTitle(context)),
                SizedBox(height:gap),SignalPortfolioPanel(name:name.isEmpty?'Your portfolio':name,url:displayUrl,onOpen:url.isEmpty?null:()=>_service.launchURL(url)),
              ]);
            }))),
          SliverPadding(padding:EdgeInsets.symmetric(horizontal:inset),sliver:SliverToBoxAdapter(child:AtomSurface(
            padding:EdgeInsets.all(palette.inset),
            child:Row(children:[
              Expanded(child:SignalMetric(label:'Projects',icon:Icons.folder_outlined,count:_projectCountStream)),
              Container(height:38,width:1,color:palette.borderColor),SizedBox(width:gap*.5),
              Expanded(child:SignalMetric(label:'Messages',icon:Icons.chat_bubble_outline,count:_messagesStream)),
              Container(height:38,width:1,color:palette.borderColor),SizedBox(width:gap*.5),
              Expanded(child:SignalMetric(label:'Visits',icon:Icons.bar_chart_rounded,count:_visitsStream)),
            ])))),
          SliverPadding(padding:EdgeInsets.fromLTRB(inset,gap,inset,gap),sliver:SliverToBoxAdapter(
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              const AtomSectionHeading(title:'Workspace'),
              SizedBox(height:gap*.55),
              LayoutBuilder(builder:(context,box){
                final width=box.maxWidth<300?box.maxWidth:(box.maxWidth-gap*.6)/2;
                return Wrap(spacing:gap*.6,runSpacing:gap*.6,children:[
                  SizedBox(width:width,child:SignalActionTile(key:_projectsKey,title:'Manage projects',subtitle:'Your portfolio work',icon:Icons.folder_outlined,onTap:()=>_open(const ProjectsScreen(showTabBar:true),tutorialStep:'projects'))),
                  SizedBox(width:width,child:SignalActionTile(title:'Edit content',subtitle:'Update website information',icon:Icons.edit_note_rounded,onTap:()=>_open(const ContentManagementScreen(showTabBar:true)))),
                  SizedBox(width:width,child:SignalActionTile(key:_resumeKey,title:'Resume & CV',subtitle:'Upload documents',icon:Icons.description_outlined,onTap:()=>_open(const ResumeUploadScreen(),tutorialStep:'resume'))),
                  SizedBox(width:width,child:SignalActionTile(key:_designKey,title:'Portfolio appearance',subtitle:'Your public website design',icon:Icons.palette_outlined,onTap:()=>_open(const DesignEngineScreen(),tutorialStep:'design'))),
                ]);
              }),
            ]))),
        ])),
      if(_showTutorial)Positioned.fill(child:TutorialOverlay(key:_tutorialKey,currentScreen:'home',onDismiss:_dismissTutorial,
        targets:{'resume':_resumeKey,'projects':_projectsKey,'design':_designKey})),
    ]);
  }
}
