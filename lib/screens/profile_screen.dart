import 'package:flutter/material.dart';
import '../widgets/studio_route.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../widgets/action_dialog.dart';
import 'domain_settings_screen.dart';
import '../services/firestore_service.dart';
import 'payment_screen.dart';
import '../widgets/atom_section_navigation.dart';
import '../widgets/atom_surface.dart';
import '../widgets/atom_workspace.dart';
import '../widgets/atom_project_gallery.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'projects_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool showTabBar;
  const ProfileScreen({super.key,this.showTabBar=false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _portfolioService=FirestoreService();
  late final Stream<QuerySnapshot> _projectStream;
  final _emailController = TextEditingController();
  bool _isLoading = false;
  bool _isNameEditing = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _projectStream=_portfolioService.streamProjects();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _loadUserData() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _nameController.text =
          (user.displayName != null && user.displayName!.isNotEmpty)
              ? user.displayName!
              : 'Saikumar';
      _emailController.text = user.email ?? '';
    }
  }

  Future<void> _updateProfile() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.updateDisplayName(_nameController.text);

        // Also sync to Firestore
        await FirestoreService().ensureUserProfile();

        if (mounted) {
          setState(() => _isNameEditing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Profile updated successfully!")),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to update profile: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await ActionDialog.show(
      context,
      title: "Sign Out",
      message: "Are you sure you want to sign out?",
      confirmLabel: "SIGN OUT",
      type: ActionDialogType.danger,
      onConfirm: () {},
    );

    if (confirm == true) {
      try {
        await GoogleSignIn().signOut();
        await FirebaseAuth.instance.signOut();

        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('onboarding_complete');
        await prefs.remove('tutorial_complete');
      } catch (e) {
        debugPrint("Error during sign out: $e");
        await FirebaseAuth.instance.signOut();
      }
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  Future<void> _clearDatabase() async {
    final confirm = await ActionDialog.show(
      context,
      title: "Clear Portfolio Data",
      message:
          "WARNING: This will permanently DELETE all your portfolio content, projects, and customizations. This action cannot be undone. Are you sure?",
      confirmLabel: "DELETE EVERYTHING",
      type: ActionDialogType.danger,
      onConfirm: () {},
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        await FirestoreService().clearPortfolioData();

        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('onboarding_complete');
        await prefs.remove('tutorial_complete');

        if (mounted) {
          ActionDialog.show(
            context,
            title: "Portfolio Cleared",
            message:
                "All portfolio data has been deleted. You can now use Resume Upload to create a fresh portfolio.",
            type: ActionDialogType.success,
            onConfirm: () {},
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to clear data: $e")),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not launch $urlString')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      bottomNavigationBar:widget.showTabBar?const AtomSectionNavigation(selectedIndex:3):null,
      backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_rounded,
                  color: AppTheme.of(context).textPrimary),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text('Profile',style:AppTheme.screenTitle(context)),
            titleSpacing:AppTheme.of(context).rowGap,
            centerTitle: false,
          ),
          SliverPadding(
            padding: EdgeInsets.all(AppTheme.of(context).inset),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                AtomSurface(padding:EdgeInsets.all(AppTheme.of(context).inset),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppTheme.of(context).iconRadius),
                          color: AppTheme.of(context).accentColor,
                        ),
                        child: ClipRRect(borderRadius:BorderRadius.circular(AppTheme.of(context).iconRadius),child: Center(
                          child: (user?.photoURL??'').startsWith('https://')?Image.network(user!.photoURL!,width:58,height:58,fit:BoxFit.cover,errorBuilder:(_,__,___)=>Text(_nameController.text.isEmpty?'?':_nameController.text[0].toUpperCase(),style:AppTheme.sectionTitle(context))):Text(
                            (_nameController.text.isNotEmpty
                                    ? _nameController.text[0]
                                    : 'S')
                                .toUpperCase(),
                            style: AppTheme.display(context, fontSize: 25,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.of(context).accentForeground,
                            ),
                          ),
                        )),
                      ),
                      SizedBox(width:AppTheme.of(context).rowGap*1.5),
                      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                        Text(_nameController.text.isEmpty?'Your profile':_nameController.text,style:AppTheme.sectionTitle(context),maxLines:1,overflow:TextOverflow.ellipsis),
                        SizedBox(height:AppTheme.of(context).rowGap*.35),
                        Text(user?.email??'Signed in',style:AppTheme.meta(context),maxLines:2,overflow:TextOverflow.ellipsis),
                      ])),
                    ],
                  ),
                ),
                SizedBox(height:AppTheme.of(context).space),
                StreamBuilder<QuerySnapshot>(stream:_projectStream,builder:(context,snapshot){
                  final p=AppTheme.of(context);
                  final docs=(snapshot.data?.docs??[]).where((doc){
                    final d=doc.data() as Map<String,dynamic>;
                    return d['userId']!=null?d['userId']==user?.uid:_portfolioService.isCurrentUserAdmin;
                  }).take(4).toList();
                  if(!snapshot.hasData||docs.isEmpty)return const SizedBox.shrink();
                  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                    AtomSectionHeading(title:'Portfolio works',detail:'View all',onTap:()=>Navigator.push(context,studioRoute(context,builder:(_)=>const ProjectsScreen()))),
                    LayoutBuilder(builder:(context,box){
                       final cols=AtomGalleryLayout.columns(context,box.maxWidth),width=(box.maxWidth-(cols-1)*p.rowGap)/cols;
                       return Wrap(spacing:p.rowGap,runSpacing:p.rowGap,children:[
                         for(final doc in docs)SizedBox(width:width,child:Builder(builder:(context){
                           final d=doc.data() as Map<String,dynamic>;
                           return AtomGalleryCard(title:(d['title']??'Untitled').toString(),category:(d['category']??'Project').toString(),
                             imageUrl:(d['imageUrl']??'').toString(),linked:(d['liveLink']??'').toString().trim().isNotEmpty,
                             onTap:()=>Navigator.push(context,studioRoute(context,builder:(_)=>ProjectEditorScreen(docId:doc.id,initialData:d))));
                         })),
                       ]);
                    }),
                    SizedBox(height:p.space),
                  ]);
                }),
                _buildSectionHeader("Personal info"),
                SizedBox(height:AppTheme.of(context).rowGap),
                _buildTextField(
                  label: "Display Name",
                  controller: _nameController,
                  icon: Icons.person_outline_rounded,
                  isEditing: _isNameEditing,
                  onEditPressed: () {
                    setState(() {
                      if (_isNameEditing) {
                        final user = FirebaseAuth.instance.currentUser;
                        _nameController.text = (user?.displayName != null &&
                                user!.displayName!.isNotEmpty)
                            ? user.displayName!
                            : 'Saikumar';
                      }
                      _isNameEditing = !_isNameEditing;
                    });
                  },
                ),
                SizedBox(height:AppTheme.of(context).rowGap),
                _buildTextField(
                  label: "Email Address",
                  controller: _emailController,
                  icon: Icons.email_outlined,
                  isEditing: false,
                ),
                SizedBox(height:AppTheme.of(context).space*.75),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _updateProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.of(context).primaryColor,
                      disabledBackgroundColor:
                          AppTheme.of(context).primaryColor.withValues(alpha: 0.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.of(context).buttonRadius),
                      ),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: AppTheme.of(context).primaryForeground,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            "Save changes",
                            style: AppTheme.display(context, fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.of(context).primaryForeground,
                              letterSpacing: 0,
                            ),
                          ),
                  ),
                ),
                SizedBox(height:AppTheme.of(context).space),
                _buildSectionHeader("App settings"),
                SizedBox(height:AppTheme.of(context).rowGap),
                _buildActionCard(
                  title: "Domain Settings",
                  subtitle: "Configure public link and custom domain",
                  icon: Icons.language_rounded,
                  color: AppTheme.of(context).primaryColor,
                  onTap: () => Navigator.push(
                    context,
                    studioRoute(context,
                        builder: (_) => const DomainSettingsScreen()),
                  ),
                ),
                SizedBox(height:AppTheme.of(context).rowGap),
                _buildActionCard(
                  title: "Upgrade to Premium",
                  subtitle: "Unlock AI tools, custom domain and translations",
                  icon: Icons.workspace_premium_rounded,
                  color: AppTheme.of(context).primaryColor,
                  onTap: () => Navigator.push(
                    context,
                    studioRoute(context,
                      builder: (_) => const PaymentScreen(
                        featureName: "Premium Features",
                      ),
                    ),
                  ),
                ),
                SizedBox(height:AppTheme.of(context).rowGap),
                _buildActionCard(
                  title: "Reset Database",
                  subtitle: "Permanently delete all data to start fresh",
                  icon: Icons.delete_forever_rounded,
                  color: AppTheme.of(context).errorColor,
                  onTap: _clearDatabase,
                ),
                SizedBox(height:AppTheme.of(context).rowGap),
                _buildActionCard(
                  title: "Sign Out",
                  subtitle: "Log out of your account",
                  icon: Icons.logout_rounded,
                  color: AppTheme.of(context).errorColor,
                  onTap: _handleLogout,
                ),
                SizedBox(height:AppTheme.of(context).space),
                _buildSectionHeader("Legal"),
                SizedBox(height:AppTheme.of(context).rowGap),
                _buildActionCard(
                  title: "Privacy Policy",
                  subtitle: "Read our privacy policy",
                  icon: Icons.privacy_tip_rounded,
                  color: AppTheme.of(context).textSecondary,
                  onTap: () =>
                      _launchUrl('https://atom.anithix.com/privacy-policy'),
                ),
                SizedBox(height:AppTheme.of(context).rowGap),
                _buildActionCard(
                  title: "Terms of Service",
                  subtitle: "Read our terms of service",
                  icon: Icons.description_rounded,
                  color: AppTheme.of(context).textSecondary,
                  onTap: () =>
                      _launchUrl('https://atom.anithix.com/terms-of-service'),
                ),
                const SizedBox(height: 80),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: AppTheme.sectionTitle(context),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required bool isEditing,
    VoidCallback? onEditPressed,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppTheme.of(context).inset, vertical: AppTheme.of(context).rowGap*.75),
      decoration: BoxDecoration(
        color: AppTheme.of(context).inputFillColor,
        borderRadius: BorderRadius.circular(AppTheme.of(context).fieldRadius),
        border: Border.all(
          color: isEditing ? AppTheme.of(context).primaryColor : AppTheme.of(context).borderColor,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.of(context).textSecondary, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTheme.meta(context,weight:FontWeight.w500),
                ),
                TextField(
                  controller: controller,
                  enabled: isEditing,
                  style: AppTheme.body(context, fontSize: 16,
                    color: AppTheme.of(context).textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
              ],
            ),
          ),
          if (onEditPressed != null)
            IconButton(
              icon: Icon(
                isEditing ? Icons.close_rounded : Icons.edit_rounded,
                color: isEditing ? AppTheme.of(context).errorColor : AppTheme.of(context).primaryColor,
                size: 20,
              ),
              onPressed: onEditPressed,
            ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AtomSurface(
      padding:EdgeInsets.all(AppTheme.of(context).rowGap*.75),
      child:AtomWorkspaceRow(title:title,subtitle:subtitle,icon:icon,tone:color,onTap:onTap),
    );
  }
}
