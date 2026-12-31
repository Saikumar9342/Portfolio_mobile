import 'package:flutter/material.dart';
import '../studio_ui/studio_ui_theme.dart';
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
import '../widgets/signal_workspace.dart';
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
        if(mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>page));
      });
    }else{
      Navigator.push(context,MaterialPageRoute(builder:(_)=>page));
    }
  }

  @override Widget build(BuildContext context){
    final palette=AppTheme.of(context),ui=StudioUiHost.of(context),gap=ui.spacing(palette.space),radius=ui.radius(palette.radius);
    final compact=MediaQuery.sizeOf(context).width<350;
    return Stack(children:[
      Scaffold(backgroundColor:palette.backgroundColor,
        bottomNavigationBar:NavigationBar(selectedIndex:0,onDestinationSelected:(i){
          switch(i){case 1:_open(const ProjectsScreen(),tutorialStep:'projects');break;
            case 2:_open(const ContentManagementScreen());break;case 3:_open(const ProfileScreen());break;}
        },destinations:const [
          NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home_rounded),label:'Home'),
          NavigationDestination(icon:Icon(Icons.folder_outlined),label:'Projects'),
          NavigationDestination(icon:Icon(Icons.edit_outlined),label:'Content'),
          NavigationDestination(icon:Icon(Icons.person_outline_rounded),label:'Profile'),
        ]),
        body:CustomScrollView(controller:_scrollController,slivers:[
          SliverAppBar(pinned:true,backgroundColor:palette.backgroundColor,surfaceTintColor:Colors.transparent,automaticallyImplyLeading:false,
            title:Row(children:[const BrandLogo(size:30),SizedBox(width:gap*.5),Text((StudioUiHost.brandOf(context).displayName??'Atom').toUpperCase(),style:AppTheme.display(context,fontSize:20,fontWeight:FontWeight.w900,letterSpacing:1.6))]),
            actions:[StreamBuilder<int>(stream:_service.streamUnreadMessagesCount(),builder:(context,snapshot){
              final count=snapshot.data??0;
              return IconButton(tooltip:count>0?'Inquiries, $count unread':'Inquiries',onPressed:()=>_open(const InquiriesScreen()),icon:Badge(isLabelVisible:count>0, label:Text(count>99?'99+':'$count'),child:const Icon(Icons.notifications_none_rounded)));
            }),IconButton(tooltip:'Profile',onPressed:()=>_open(const ProfileScreen()),icon:const Icon(Icons.person_outline_rounded)),SizedBox(width:gap*.4)]),
          SliverPadding(padding:EdgeInsets.fromLTRB(gap,gap*.7,gap,gap),sliver:SliverToBoxAdapter(
            child:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_service.streamCurrentUserProfile(),builder:(context,snapshot){
              final data=snapshot.data?.data()??{};
              final name=(data['displayName']??data['username']??'').toString();
              final url=_service.buildPublicPortfolioUrl(data);
              final displayUrl=url.replaceFirst(RegExp(r'^https?://'),'');
              return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(name.isEmpty?_greeting:'$_greeting, $name',style:AppTheme.body(context,fontSize:13,fontWeight:FontWeight.w600,color:palette.textSecondary)),
                SizedBox(height:gap*.5),Text('Your workspace',style:AppTheme.display(context,fontSize:compact?34:39,fontWeight:FontWeight.w900,letterSpacing:-1.5,height:1.05)),
                SizedBox(height:gap*.35),Text('BUILD  /  UPDATE  /  PUBLISH',style:AppTheme.body(context,fontSize:11,fontWeight:FontWeight.w700,letterSpacing:1.6,color:palette.primaryColor)),
                SizedBox(height:gap),SignalPortfolioPanel(name:name.isEmpty?'Your portfolio':name,url:displayUrl,onOpen:url.isEmpty?null:()=>_service.launchURL(url)),
              ]);
            }))),
          SliverPadding(padding:EdgeInsets.symmetric(horizontal:gap),sliver:SliverToBoxAdapter(child:Container(
            padding:EdgeInsets.all(gap*.8),decoration:studioUiCard(context:context,radius:radius,original:BoxDecoration(color:palette.surfaceColor,borderRadius:BorderRadius.circular(radius),border:Border.all(color:palette.borderColor))),
            child:Row(children:[
              Expanded(child:SignalMetric(label:'Projects',icon:Icons.folder_outlined,count:_service.streamTotalProjectsCount())),
              Container(height:38,width:1,color:palette.borderColor),SizedBox(width:gap*.5),
              Expanded(child:SignalMetric(label:'Messages',icon:Icons.chat_bubble_outline,count:_service.streamTotalMessagesCount())),
              Container(height:38,width:1,color:palette.borderColor),SizedBox(width:gap*.5),
              Expanded(child:SignalMetric(label:'Visits',icon:Icons.bar_chart_rounded,count:_service.streamTotalVisitsCount())),
            ])))),
          SliverPadding(padding:EdgeInsets.fromLTRB(gap,gap,gap,gap),sliver:SliverToBoxAdapter(
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('Manage',style:AppTheme.display(context,fontSize:24,fontWeight:FontWeight.w800)),
              SizedBox(height:gap*.6),
              LayoutBuilder(builder:(context,box){
                final width=box.maxWidth<300?box.maxWidth:(box.maxWidth-gap*.6)/2;
                return Wrap(spacing:gap*.6,runSpacing:gap*.6,children:[
                  SizedBox(width:width,child:SignalActionTile(key:_projectsKey,title:'Manage projects',subtitle:'Your portfolio work',icon:Icons.folder_outlined,onTap:()=>_open(const ProjectsScreen(),tutorialStep:'projects'))),
                  SizedBox(width:width,child:SignalActionTile(title:'Edit content',subtitle:'Update website information',icon:Icons.edit_note_rounded,onTap:()=>_open(const ContentManagementScreen()))),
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
