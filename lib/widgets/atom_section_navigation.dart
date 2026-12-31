import 'package:flutter/material.dart';
import 'studio_route.dart';
import '../screens/projects_screen.dart';
import '../screens/content_management_screen.dart';
import '../screens/profile_screen.dart';
import 'atom_navigation.dart';

/// Only the three root-level section routes request the persistent dock.
class AtomSectionNavigation extends StatelessWidget {
 final int selectedIndex;
 const AtomSectionNavigation({super.key,required this.selectedIndex});
 @override Widget build(BuildContext context)=>AtomNavigation(selectedIndex:selectedIndex,onSelected:(index){
   if(index==selectedIndex)return;
   if(index==0){Navigator.maybePop(context);return;}
   final Widget page=switch(index){
     1=>const ProjectsScreen(showTabBar:true),
     2=>const ContentManagementScreen(showTabBar:true),
     _=>const ProfileScreen(showTabBar:true),
   };
   Navigator.pushReplacement(context,studioRoute(context,builder:(_)=>page));
 });
}
