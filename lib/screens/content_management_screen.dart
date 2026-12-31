import 'package:flutter/material.dart';
import '../widgets/studio_route.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_card.dart';
import 'content_editor_screen.dart';
import 'skills_manager_screen.dart';
import 'language_list_screen.dart';
import '../services/entitlement_service.dart';
import '../widgets/atom_section_navigation.dart';

class ContentManagementScreen extends StatelessWidget {
  final bool showTabBar;
  const ContentManagementScreen({super.key,this.showTabBar=false});

  @override
  Widget build(BuildContext context) {
    final entitlementFuture = EntitlementService().getCurrentEntitlement();
    return Scaffold(
      bottomNavigationBar:showTabBar?const AtomSectionNavigation(selectedIndex:2):null,
      backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [

          CustomScrollView(
            slivers: [
              SliverAppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppTheme.of(context).textPrimary),
                  onPressed: () => Navigator.pop(context),
                ),
                title: Text(
                  "Content",
                  style: AppTheme.display(context, fontWeight: FontWeight.bold,
                    color: AppTheme.of(context).textPrimary,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(AppTheme.of(context).inset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Manage every detail of your portfolio from one place.",
                        style: AppTheme.body(context, color: AppTheme.of(context).textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: AppTheme.of(context).space),
                      FutureBuilder(
                        future: entitlementFuture,
                        builder: (context, snapshot) {
                          final canUsePremium =
                              snapshot.data?.isPremium == true ||
                                  snapshot.data?.isAdmin == true;
                          return GradientCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              children: [
                                _buildItem(
                                  context,
                                  "Hero Section",
                                  "Manage your intro text and hero image display.",
                                  Icons.monitor_rounded,
                                  () => _navToEditor(
                                      context, 'Hero Section', 'hero'),
                                ),
                                _buildItem(
                                  context,
                                  "About & Socials",
                                  "Update your bio, profile picture, and social links.",
                                  Icons.person_outline_rounded,
                                  () => _navToEditor(
                                      context, 'About & Socials', 'about'),
                                ),
                                _buildItem(
                                  context,
                                  "Work Expertise",
                                  "Showcase your services and key achievements.",
                                  Icons.lightbulb_outline_rounded,
                                  () => _navToEditor(
                                      context, 'Expertise', 'expertise'),
                                ),
                                _buildItem(
                                  context,
                                  "Tech Stack & Skills",
                                  "Organize your skills into categories.",
                                  Icons.code_rounded,
                                  () => Navigator.push(
                                      context,
                                      studioRoute(context,
                                          builder: (_) =>
                                              const SkillsManagerScreen())),
                                ),
                                _buildItem(
                                  context,
                                  "Multi-Language${canUsePremium ? '' : ' (Locked)'}",
                                  "Manage translations for your global audience.",
                                  canUsePremium
                                      ? Icons.translate_rounded
                                      : Icons.lock_rounded,
                                  () async {
                                    final allowed = await EntitlementService()
                                        .ensurePremiumAccess(
                                      context,
                                      featureName: "Multi-Language Translation",
                                    );
                                    if (!allowed || !context.mounted) return;
                                    Navigator.push(
                                      context,
                                      studioRoute(context,
                                        builder: (_) =>
                                            const LanguageListScreen(),
                                      ),
                                    );
                                  },
                                ),
                                _buildItem(
                                  context,
                                  "Contact Details",
                                  "Update your email and contact form settings.",
                                  Icons.email_outlined,
                                  () => _navToEditor(
                                      context, 'Contact Info', 'contact'),
                                ),
                                _buildItem(
                                    context,
                                    "Navigation Menu",
                                    "Configure your website navigation items.",
                                    Icons.menu_rounded,
                                    () => _navToEditor(
                                        context, 'Navbar', 'navbar')),
                                _buildItem(
                                  context,
                                  "SEO & Meta Tags",
                                  "Enhance your search visibility and link previews.",
                                  Icons.travel_explore_rounded,
                                  () => _navToEditor(
                                      context, 'SEO Settings', 'seo'),
                                ),
                                _buildItem(
                                  context,
                                  "Projects Page",
                                  "Configure the dedicated projects gallery.",
                                  Icons.work_outline_rounded,
                                  () => _navToEditor(
                                      context, 'Projects Page', 'projects_page'),
                                  isLast: true,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, String title, String subtitle,
      IconData icon, VoidCallback onTap,
      {bool isLast = false}) {
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          contentPadding:
              EdgeInsets.symmetric(horizontal: AppTheme.of(context).inset, vertical: AppTheme.of(context).rowGap),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.of(context).primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.of(context).iconRadius),
            ),
            child: Icon(icon, color: AppTheme.of(context).primaryColor, size: 24),
          ),
          title: Text(
            title,
            style: AppTheme.display(context, fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.of(context).textPrimary,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: AppTheme.body(context, fontSize: 12,
              color: AppTheme.of(context).textSecondary,
            ),
          ),
          trailing: Icon(Icons.chevron_right_rounded,
              color: AppTheme.of(context).textSecondary),
        ),
        if (!isLast)
          Divider(
            color: AppTheme.of(context).textPrimary.withValues(alpha: 0.05),
            height: 1,
            indent: 70,
            endIndent: 20,
          ),
      ],
    );
  }

  void _navToEditor(BuildContext context, String title, String docId) {
    Navigator.push(
      context,
      studioRoute(context,
        builder: (_) => ContentEditorScreen(docId: docId, title: title),
      ),
    );
  }
}
