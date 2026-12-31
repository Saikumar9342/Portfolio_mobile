import 'package:flutter/material.dart';
import '../widgets/studio_route.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_card.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import 'skill_detail_screen.dart';

class SkillsManagerScreen extends StatelessWidget {
  final String? languageCode;
  const SkillsManagerScreen({super.key, this.languageCode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirestoreService()
            .streamContent('skills', languageCode: languageCode),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return Center(
                child: CircularProgressIndicator(color: AppTheme.of(context).primaryColor));
          }

          final data = snapshot.data!.data() ?? {};
          final sections = _parseSections(data);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar.large(
                pinned: true,
                backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
                surfaceTintColor: Colors.transparent,
                leading: IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppTheme.of(context).textPrimary),
                  onPressed: () => Navigator.pop(context),
                ),
                title: Text(
                  'Manage Skills',
                  style: AppTheme.display(context, fontWeight: FontWeight.bold,
                  ),
                ),
                centerTitle: false,
              ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildHeaderSection(context, data),
                    const SizedBox(height: 32),
                    Text(
                      "SKILL SECTIONS",
                      style: AppTheme.display(context, fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.of(context).textSecondary.withValues(alpha: 0.5),
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (sections.isEmpty)
                      Center(
                          child: Text("No skill sections found",
                              style: TextStyle(color: AppTheme.of(context).textSecondary))),
                    ...sections
                        .map((section) => _buildSectionCard(context, section)),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      text: "ADD NEW SECTION",
                      icon: Icons.add,
                      onPressed: () => _addNewSection(context),
                    ),
                    const SizedBox(height: 40),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<_SkillSection> _parseSections(Map<String, dynamic> data) {
    final sections = <_SkillSection>[];
    data.forEach((key, value) {
      if (value is List) {
        final titleKey = '${key}Title';
        final title = data[titleKey] as String? ?? key;
        sections.add(_SkillSection(
            id: key,
            titleKey: titleKey,
            title: title,
            itemCount: value.length,
            isCustom: !['frontend', 'backend', 'mobile', 'tools', 'frameworks']
                .contains(key)));
      }
    });
    return sections;
  }

  Widget _buildHeaderSection(BuildContext context, Map<String, dynamic> data) {
    return GradientCard(
      onTap: () => _editHeader(context, data),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Page Header",
                  style: AppTheme.display(context, fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.of(context).textPrimary)),
              Icon(Icons.edit, color: AppTheme.of(context).primaryColor, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            data['title'] ?? 'Technical Expertise',
            style: AppTheme.display(context, fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.of(context).textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            data['description'] ?? 'No description set',
            style: AppTheme.body(context, fontSize: 14, color: AppTheme.of(context).textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(BuildContext context, _SkillSection section) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GradientCard(
        onTap: () => Navigator.push(
          context,
          studioRoute(context,
            builder: (_) => SkillDetailScreen(
                sectionId: section.id,
                sectionTitleKey: section.titleKey,
                languageCode: languageCode),
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.of(context).primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.of(context).iconRadius),
              ),
              child: Icon(Icons.code, color: AppTheme.of(context).primaryColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section.title,
                    style: AppTheme.display(context, fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.of(context).textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${section.itemCount} items • Key: ${section.id}',
                    style: AppTheme.body(context, fontSize: 12,
                      color: AppTheme.of(context).textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppTheme.of(context).textSecondary),
          ],
        ),
      ),
    );
  }

  Future<void> _editHeader(
      BuildContext context, Map<String, dynamic> data) async {
    final titleCtrl = TextEditingController(text: data['title'] ?? '');
    final descCtrl = TextEditingController(text: data['description'] ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.of(context).surfaceColor,
        title: Text("Edit Page Header",
            style: AppTheme.display(context, color: AppTheme.of(context).textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(label: "PAGE TITLE", controller: titleCtrl),
            const SizedBox(height: 16),
            CustomTextField(
                label: "DESCRIPTION", controller: descCtrl, isMultiline: true),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              await FirestoreService().updateContent(
                  'skills',
                  {
                    'title': titleCtrl.text,
                    'description': descCtrl.text,
                  },
                  languageCode: languageCode);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text("Save",
                style: TextStyle(color: AppTheme.of(context).primaryColor)),
          )
        ],
      ),
    );
  }

  Future<void> _addNewSection(BuildContext context) async {
    final keyCtrl = TextEditingController();
    final titleCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.of(context).surfaceColor,
        title: Text("Add New Section",
            style: AppTheme.display(context, color: AppTheme.of(context).textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(
                label: "KEY (e.g. devops)",
                controller: keyCtrl,
                hint: "Lowercase, no spaces"),
            const SizedBox(height: 16),
            CustomTextField(
                label: "TITLE (e.g. DevOps)",
                controller: titleCtrl,
                hint: "Display Title"),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              final key = keyCtrl.text.trim().toLowerCase();
              final title = titleCtrl.text.trim();
              if (key.isNotEmpty && title.isNotEmpty) {
                await FirestoreService().updateContent(
                    'skills', {key: [], '${key}Title': title},
                    languageCode: languageCode);
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: Text("Create",
                style: TextStyle(color: AppTheme.of(context).primaryColor)),
          )
        ],
      ),
    );
  }
}

class _SkillSection {
  final String id;
  final String titleKey;
  final String title;
  final int itemCount;
  final bool isCustom;

  _SkillSection({
    required this.id,
    required this.titleKey,
    required this.title,
    required this.itemCount,
    required this.isCustom,
  });
}
