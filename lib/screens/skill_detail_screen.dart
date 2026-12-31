import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/action_dialog.dart';

class SkillDetailScreen extends StatefulWidget {
  final String sectionId;
  final String sectionTitleKey;
  final String? languageCode;

  const SkillDetailScreen({
    super.key,
    required this.sectionId,
    required this.sectionTitleKey,
    this.languageCode,
  });

  @override
  State<SkillDetailScreen> createState() => _SkillDetailScreenState();
}

class _SkillDetailScreenState extends State<SkillDetailScreen> {
  final FirestoreService _service = FirestoreService();
  bool _isLoading = true;
  List<dynamic> _items = [];
  String _currentTitle = "";

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final doc = await _service
          .streamContent('skills', languageCode: widget.languageCode)
          .first;
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _items = List.from(data[widget.sectionId] ?? []);
          _currentTitle = data[widget.sectionTitleKey] ?? widget.sectionId;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading skill section: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveChanges(List<dynamic> newItems, {String? newTitle}) async {
    try {
      final updates = <String, dynamic>{
        widget.sectionId: newItems,
      };
      if (newTitle != null) {
        updates[widget.sectionTitleKey] = newTitle;
      }

      await _service.updateContent('skills', updates,
          languageCode: widget.languageCode);

      if (mounted) {
        setState(() {
          _items = newItems;
          if (newTitle != null) {
            _currentTitle = newTitle;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Changes saved"),
              backgroundColor: AppTheme.of(context).surfaceColor),
        );
      }
    } catch (e) {
      if (mounted) {
        ActionDialog.show(context,
            title: "Error",
            message: "Failed to save: $e",
            type: ActionDialogType.danger,
            onConfirm: () {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_currentTitle,
            style: AppTheme.display(context, fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: Icon(Icons.edit, color: AppTheme.of(context).primaryColor),
            onPressed: _editSectionTitle,
            tooltip: "Edit Section Title",
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: AppTheme.of(context).errorColor),
            onPressed: () => _confirmDeleteSection(context),
            tooltip: "Delete Section",
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: AppTheme.of(context).primaryColor))
          : Column(
              children: [
                Expanded(
                  child: _items.isEmpty
                      ? Center(
                          child: Text("No skills in this section yet.",
                              style: TextStyle(
                                  color: AppTheme.of(context).textSecondary
                                      .withValues(alpha: 0.5))))
                      : ReorderableListView(
                          padding: const EdgeInsets.all(20),
                          onReorder: (oldIndex, newIndex) {
                            if (oldIndex < newIndex) {
                              newIndex -= 1;
                            }
                            final item = _items.removeAt(oldIndex);
                            _items.insert(newIndex, item);
                            _saveChanges(_items); // Auto-save on reorder
                          },
                          children: [
                            for (int i = 0; i < _items.length; i++)
                              _buildSkillTile(i, _items[i])
                          ],
                        ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: PrimaryButton(
                      text: "ADD SKILL",
                      icon: Icons.add,
                      onPressed: () => _addOrEditItem(),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSkillTile(int index, dynamic item) {
    // Determine if it's a simple string or an object {name, level}
    final isObject = item is Map;
    final name = isObject ? (item['name'] ?? item.toString()) : item.toString();
    final level = isObject ? item['level'] : null;
    final iconName = isObject ? item['icon'] : null;

    return Container(
      key: ValueKey(item), // Important for ReorderableListView
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.of(context).inputFillColor,
        borderRadius: BorderRadius.circular(AppTheme.of(context).nestedRadius),
        border: Border.all(color: AppTheme.of(context).borderColor),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: iconName != null
            ? Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.of(context).iconRadius),
                ),
                child: Icon(_getIconData(iconName as String),
                    color: AppTheme.of(context).primaryColor, size: 20),
              )
            : Icon(Icons.drag_indicator, color: AppTheme.of(context).textSecondary),
        title: Text(name.toString(),
            style: TextStyle(
                color: AppTheme.of(context).textPrimary, fontWeight: FontWeight.bold)),
        subtitle: level != null
            ? Text("$level%",
                style: TextStyle(color: AppTheme.of(context).primaryColor))
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.edit, color: AppTheme.of(context).textSecondary),
              onPressed: () => _addOrEditItem(index: index, currentItem: item),
            ),
            IconButton(
              icon: Icon(Icons.delete, color: AppTheme.of(context).errorColor),
              onPressed: () {
                final newItems = List.from(_items)..removeAt(index);
                _saveChanges(newItems);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editSectionTitle() async {
    final ctrl = TextEditingController(text: _currentTitle);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.of(context).surfaceColor,
        title: Text("Edit Section Title",
            style: AppTheme.display(context, color: AppTheme.of(context).textPrimary)),
        content: CustomTextField(label: "TITLE", controller: ctrl),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              if (ctrl.text.isNotEmpty) {
                _saveChanges(_items, newTitle: ctrl.text);
                Navigator.pop(ctx);
              }
            },
            child: Text("Save",
                style: TextStyle(color: AppTheme.of(context).primaryColor)),
          )
        ],
      ),
    );
  }

  Future<void> _addOrEditItem({int? index, dynamic currentItem}) async {
    // Detect type preference based on existing items, or default to Object for "Frontend" etc.
    // Ideally we ask user, or infer.
    // If list is empty, we default to "Simple Tag" unless it's a known section like 'frontend' which uses levels.

    // Heuristic: If existing items are Maps, use Map editor. Else use String editor.
    // If empty: Check common keys.
    bool useRichEditor = false;
    if (_items.isNotEmpty) {
      useRichEditor = _items.first is Map;
    } else {
      // Known rich sections
      if (['frontend', 'items'].contains(widget.sectionId)) {
        useRichEditor = true;
      }
    }

    final nameCtrl = TextEditingController();
    final levelCtrl = TextEditingController(); // For rich editor

    String selectedIcon = 'Code2';

    if (currentItem != null) {
      if (currentItem is Map) {
        nameCtrl.text = currentItem['name'] ?? '';
        levelCtrl.text = (currentItem['level'] ?? '').toString();
        selectedIcon = currentItem['icon'] ?? 'Code2';
        useRichEditor = true;
      } else {
        nameCtrl.text = currentItem.toString();
        useRichEditor = false;
      }
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.of(context).surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.of(context).radius)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          // Wrap in Padding for keyboard avoidance
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
              left: 20,
              right: 20,
              top: 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      index == null ? "Add Skill" : "Edit Skill",
                      style: AppTheme.display(context, color: AppTheme.of(context).textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(Icons.close, color: AppTheme.of(context).textSecondary))
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_items.isEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Include Proficiency %?",
                                  style: TextStyle(color: AppTheme.of(context).textSecondary)),
                              Switch(
                                value: useRichEditor,
                                onChanged: (val) {
                                  setDialogState(() => useRichEditor = val);
                                },
                                activeTrackColor: AppTheme.of(context).primaryColor
                                    .withValues(alpha: 0.5),
                                activeThumbColor: AppTheme.of(context).primaryColor,
                              )
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                        CustomTextField(
                            label: "SKILL NAME",
                            controller: nameCtrl,
                            hint: "e.g. React"),
                        if (useRichEditor) ...[
                          const SizedBox(height: 24),
                          Text("ICON",
                              style: AppTheme.body(context, fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.of(context).textSecondary)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              'Code2',
                              'Layout',
                              'Maximize2',
                              'Globe',
                              'Database',
                              'Cpu',
                              'Layers',
                              'Smartphone',
                              'Terminal',
                              'Shield',
                              'Workflow',
                              'Palette'
                            ].map((iconName) {
                              final isSelected = selectedIcon == iconName;
                              return GestureDetector(
                                onTap: () => setDialogState(
                                    () => selectedIcon = iconName),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.of(context).primaryColor
                                        : AppTheme.of(context).inputFillColor,
                                    borderRadius: BorderRadius.circular(AppTheme.of(context).nestedRadius),
                                    border: Border.all(
                                        color: isSelected
                                            ? AppTheme.of(context).primaryColor
                                            : AppTheme.of(context).borderColor),
                                  ),
                                  child: Icon(_getIconData(iconName),
                                      color: isSelected
                                          ? AppTheme.of(context).textPrimary
                                          : AppTheme.of(context).textSecondary,
                                      size: 20),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 24),
                          CustomTextField(
                              label: "PROFICIENCY (%)",
                              controller: levelCtrl,
                              hint: "e.g. 90",
                              keyboardType: TextInputType.number),
                        ],
                        const SizedBox(height: 24),
                        PrimaryButton(
                          text: "Save Skill",
                          onPressed: () {
                            if (nameCtrl.text.isEmpty) {
                              return;
                            }

                            dynamic newItem;
                            if (useRichEditor) {
                              newItem = {
                                'name': nameCtrl.text,
                                'level': int.tryParse(levelCtrl.text) ?? 80,
                                'icon': selectedIcon,
                                'id': index != null &&
                                        _items[index] is Map &&
                                        _items[index]['id'] != null
                                    ? _items[index]['id']
                                    : DateTime.now()
                                        .millisecondsSinceEpoch
                                        .toString(), // Ensure unique ID
                              };
                            } else {
                              newItem = nameCtrl.text;
                            }

                            final newItems = List.from(_items);
                            if (index == null) {
                              newItems.add(newItem);
                            } else {
                              newItems[index] = newItem;
                            }

                            _saveChanges(newItems);
                            Navigator.pop(ctx);
                          },
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _confirmDeleteSection(BuildContext context) {
    ActionDialog.show(
      context,
      title: "Delete Section?",
      message:
          "This will effectively hide this section. You can delete the data permanently or just remove the title ref.",
      confirmLabel: "DELETE PERMANENTLY",
      type: ActionDialogType.danger,
      onConfirm: () async {
        // We delete both the Key and the KeyTitle
        await _service.updateContent('skills', {
          widget.sectionId: FieldValue.delete(),
          widget.sectionTitleKey: FieldValue.delete(),
        });
        if (context.mounted) {
          Navigator.pop(context); // Close dialog
          Navigator.pop(context); // Go back to manager
        }
      },
      onCancel: () {},
    );
  }

  IconData _getIconData(String name) {
    switch (name) {
      case 'Code2':
        return Icons.code_rounded;
      case 'Layout':
        return Icons.dashboard_customize_rounded;
      case 'Maximize2':
        return Icons.zoom_out_map_rounded;
      case 'Globe':
        return Icons.public_rounded;
      case 'Database':
        return Icons.storage_rounded;
      case 'Cpu':
        return Icons.memory_rounded;
      case 'Layers':
        return Icons.layers_rounded;
      case 'Smartphone':
        return Icons.smartphone_rounded;
      case 'Terminal':
        return Icons.terminal_rounded;
      case 'Shield':
        return Icons.security_rounded;
      case 'Workflow':
        return Icons.account_tree_rounded;
      case 'Palette':
        return Icons.palette_rounded;
      default:
        return Icons.code_rounded;
    }
  }
}
