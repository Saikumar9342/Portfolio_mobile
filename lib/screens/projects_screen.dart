import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/firestore_service.dart';
import '../services/cloudinary_service.dart';
import '../theme/app_theme.dart';
import '../studio_ui/studio_ui_host.dart';
import '../studio_ui/studio_ui_theme.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/gradient_card.dart';
import '../widgets/action_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/tutorial_overlay.dart';

class ProjectsScreen extends StatefulWidget {
  final String? languageCode;
  const ProjectsScreen({super.key, this.languageCode});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final FirestoreService _service = FirestoreService();
  final Set<String> _selectedProjectIds = {};
  bool _isSelectionMode = false;
  bool _showTutorial = false;
  final GlobalKey<TutorialOverlayState> _tutorialKey = GlobalKey();
  final GlobalKey _addProjectKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _checkTutorial();
  }

  Future<void> _checkTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> completedKeys =
        prefs.getStringList('tutorial_completed_task_keys') ?? [];

    if (!completedKeys.contains('projects') && mounted) {
      setState(() => _showTutorial = true);
    }
  }

  void _dismissTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> completedKeys =
        prefs.getStringList('tutorial_completed_task_keys') ?? [];

    if (!completedKeys.contains('projects')) {
      completedKeys.add('projects');
      await prefs.setStringList('tutorial_completed_task_keys', completedKeys);
      await prefs.setInt('tutorial_tasks_completed', completedKeys.length);
    }

    if (mounted) setState(() => _showTutorial = false);
  }

  void _enterSelectionMode(String docId) {
    setState(() {
      _isSelectionMode = true;
      _selectedProjectIds.add(docId);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedProjectIds.clear();
    });
  }

  void _toggleSelection(String docId) {
    setState(() {
      if (_selectedProjectIds.contains(docId)) {
        _selectedProjectIds.remove(docId);
        if (_selectedProjectIds.isEmpty) {
          _exitSelectionMode();
        }
      } else {
        _selectedProjectIds.add(docId);
      }
    });
  }

  Future<void> _deleteSelectedProjects() async {
    ActionDialog.show(
      context,
      title: "Delete Projects?",
      message:
          "Are you sure you want to delete ${_selectedProjectIds.length} projects? This action cannot be undone.",
      confirmLabel: "DELETE ALL",
      type: ActionDialogType.danger,
      onConfirm: () async {
        final idsToDelete = List<String>.from(_selectedProjectIds);
        for (final id in idsToDelete) {
          await _service.deleteProject(id, languageCode: widget.languageCode);
        }

        if (mounted) {
          _exitSelectionMode();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${idsToDelete.length} projects deleted'),
              backgroundColor: AppTheme.of(context).primaryColor,
            ),
          );
        }
      },
      onCancel: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _buildScaffold(context),
        if (_showTutorial)
          Positioned.fill(
            child: TutorialOverlay(
              key: _tutorialKey,
              currentScreen: 'projects',
              onDismiss: _dismissTutorial,
              targets: {
                'add_project': _addProjectKey,
              },
            ),
          ),
      ],
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isAdmin = _service.isCurrentUserAdmin;

    return Scaffold(
      backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            pinned: true,
            snap: true,
            centerTitle: false,
            title: Text(
              _isSelectionMode
                  ? '${_selectedProjectIds.length} Selected'
                  : 'Projects',
              style: AppTheme.display(context, fontWeight: FontWeight.bold),
            ),
            backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            leading: _isSelectionMode
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _exitSelectionMode,
                  )
                : null,
            actions: [
              if (_isSelectionMode)
                IconButton(
                  icon: Icon(Icons.delete_outline,
                      size: 28, color: AppTheme.of(context).errorColor),
                  onPressed: _deleteSelectedProjects,
                )
              else
                IconButton(
                  key: _addProjectKey,
                  icon: Icon(Icons.add_circle_outline,
                      size: 32, color: AppTheme.of(context).primaryColor),
                  onPressed: () {
                    if (_showTutorial) {
                      _tutorialKey.currentState?.completeStep('add_project');
                      Future.delayed(const Duration(milliseconds: 500), () {
                        if (context.mounted) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ProjectEditorScreen(
                                    languageCode: widget.languageCode)),
                          );
                        }
                      });
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ProjectEditorScreen(
                                languageCode: widget.languageCode)),
                      );
                    }
                  },
                ),
              const SizedBox(width: 16),
            ],
          ),
          StreamBuilder<QuerySnapshot>(
            stream: _service.streamProjects(languageCode: widget.languageCode),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildErrorView(snapshot.error);
              }
              if (!snapshot.hasData) {
                return SliverFillRemaining(
                  child: Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.of(context).primaryColor)),
                );
              }

              final allDocs = snapshot.data!.docs;
              final docs = allDocs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final docUserId = data['userId'];
                if (docUserId != null) {
                  return docUserId == user?.uid;
                }
                if (isAdmin) {
                  return true;
                }
                return false;
              }).toList();

              if (docs.isEmpty) {
                return _buildEmptyView();
              }

              return _buildProjectList(docs);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(Object? error) {
    return SliverFillRemaining(
      child: Center(
        child: Text(
          'Error: $error',
          style: TextStyle(color: AppTheme.of(context).errorColor),
        ),
      ),
    );
  }

  Widget _buildEmptyView() {
    return SliverFillRemaining(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_open,
                size: 64, color: AppTheme.of(context).textSecondary.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text('No projects found',
                style: AppTheme.body(context, fontSize: 18, color: AppTheme.of(context).textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectList(List<QueryDocumentSnapshot> docs) {
    final palette=AppTheme.of(context),gap=StudioUiHost.of(context).spacing(palette.space);
    return SliverPadding(padding:EdgeInsets.all(gap),sliver:SliverLayoutBuilder(
      builder:(context,constraints){
        final largeText=MediaQuery.textScalerOf(context).scale(1)>1.3;
        final width=constraints.crossAxisExtent;
        final cols=largeText||width<315?1:width>=810?3:2;
        return SliverGrid(delegate:SliverChildBuilderDelegate((context,index){
          final doc=docs[index],data=doc.data() as Map<String,dynamic>,selected=_selectedProjectIds.contains(doc.id);
          return _ProjectCard(docId:doc.id,data:data,isSelected:selected,selectionMode:_isSelectionMode,
            onTap:(){if(_isSelectionMode){_toggleSelection(doc.id);}else{
              Navigator.push(context,MaterialPageRoute(builder:(_)=>ProjectEditorScreen(
                docId:doc.id,initialData:data,languageCode:widget.languageCode)));}},
            onLongPress:()=>_enterSelectionMode(doc.id),onDelete:()=>_confirmDelete(context,doc.id));
        },childCount:docs.length),gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount:cols,crossAxisSpacing:gap*.75,mainAxisSpacing:gap*.75,
          mainAxisExtent:cols==1?290:242));
      }));
  }

  void _confirmDelete(BuildContext context, String docId) {
    ActionDialog.show(
      context,
      title: "Delete Project?",
      message:
          "This action cannot be undone. Are you sure you want to delete this project?",
      confirmLabel: "DELETE",
      type: ActionDialogType.danger,
      onConfirm: () async {
        await _service.deleteProject(docId, languageCode: widget.languageCode);
        if (context.mounted) {
          ActionDialog.show(
            context,
            title: "Project Deleted",
            message: "The project has been permanently removed.",
            onConfirm: () {},
          );
        }
      },
      onCancel: () {},
    );
  }
}

class _ProjectCard extends StatelessWidget {
 final String docId;
 final Map<String,dynamic> data;
 final VoidCallback onTap,onLongPress,onDelete;
 final bool isSelected,selectionMode;
 const _ProjectCard({required this.docId,required this.data,required this.onTap,required this.onLongPress,required this.onDelete,required this.selectionMode,this.isSelected=false});
 String _text(String key)=>(data[key]??'').toString();
 @override Widget build(BuildContext context){
   final p=AppTheme.of(context),ui=StudioUiHost.of(context),radius=ui.radius(p.radius),gap=ui.spacing(p.space);
   final image=_text('imageUrl'),title=_text('title').isEmpty?'Untitled':_text('title');
   final tags=(data['techStack'] is List?data['techStack'] as List:const []).map((tag)=>tag.toString()).where((tag)=>tag.isNotEmpty).take(2).join(' · ');
   return Semantics(selected:isSelected,button:true,label:title,child:Material(color:p.surfaceColor,borderRadius:BorderRadius.circular(radius),child:InkWell(
    onTap:onTap,onLongPress:onLongPress,borderRadius:BorderRadius.circular(radius),
    child:Container(decoration:studioUiCard(context:context,radius:radius,original:BoxDecoration(color:p.surfaceColor,borderRadius:BorderRadius.circular(radius),border:Border.all(color:isSelected?p.primaryColor:p.borderColor,width:isSelected?2:1))),
      clipBehavior:Clip.antiAlias,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Expanded(child:Stack(fit:StackFit.expand,children:[
          if(image.startsWith('http'))Hero(tag:'project_image_$docId',child:LayoutBuilder(builder:(context,box)=>Image.network(image,
            fit:BoxFit.cover,cacheWidth:(box.maxWidth*MediaQuery.devicePixelRatioOf(context)).round().clamp(180,1200).toInt(),
            errorBuilder:(_,__,___)=>_placeholder(context),frameBuilder:(context,child,frame,sync)=>sync||frame!=null?child:_placeholder(context))))
          else _placeholder(context),
          if(isSelected)Positioned(top:8,right:8,child:CircleAvatar(radius:15,backgroundColor:p.primaryColor,foregroundColor:p.primaryForeground,child:const Icon(Icons.check,size:18))),
        ])),
        Padding(padding:EdgeInsets.fromLTRB(gap*.65,gap*.5,gap*.25,gap*.5),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
            Text(title,maxLines:2,overflow:TextOverflow.ellipsis,style:AppTheme.display(context,fontSize:15,fontWeight:FontWeight.w800)),
            const SizedBox(height:4),Text(_text('category').isNotEmpty?_text('category'):(tags.isEmpty?'Project':tags),
              maxLines:1,overflow:TextOverflow.ellipsis,style:AppTheme.body(context,fontSize:11,color:p.textSecondary)),
          ])),
          if(!selectionMode)PopupMenuButton<String>(tooltip:'Project actions',icon:Icon(Icons.more_horiz,color:p.textSecondary),onSelected:(action){
            switch(action){case 'live':_launchURL(_text('liveLink'));break;case 'github':_launchURL(_text('githubLink'));break;case 'delete':onDelete();break;}
          },itemBuilder:(_)=>[
            if(_text('liveLink').isNotEmpty)const PopupMenuItem(value:'live',child:Text('Visit site')),
            if(_text('githubLink').isNotEmpty)const PopupMenuItem(value:'github',child:Text('GitHub')),
            PopupMenuItem(value:'delete',child:Text('Delete',style:TextStyle(color:p.errorColor))),
          ]),
        ])),
      ])))));
 }
 Widget _placeholder(BuildContext context){final p=AppTheme.of(context);return Container(color:p.accentColor,child:Center(child:Icon(Icons.grid_view_rounded,size:42,color:p.accentForeground.withValues(alpha:.65))));}
 void _launchURL(String url) async {
   final uri=Uri.tryParse(url);
   if(uri==null||!(uri.scheme=='https'||uri.scheme=='http'))return;
   try {if(await canLaunchUrl(uri))await launchUrl(uri,mode:LaunchMode.externalApplication);}catch(e){debugPrint('Could not launch project link: $e');}
 }
}

class ProjectEditorScreen extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? initialData;
  final String? languageCode;

  const ProjectEditorScreen(
      {super.key, this.docId, this.initialData, this.languageCode});

  @override
  State<ProjectEditorScreen> createState() => _ProjectEditorScreenState();
}

class _ProjectEditorScreenState extends State<ProjectEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _techStackController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _categoryController = TextEditingController();
  final _roleController = TextEditingController();
  final _fullDescController = TextEditingController();
  final _liveLinkController = TextEditingController();
  final _githubLinkController = TextEditingController();
  final CloudinaryService _cloudinaryService = CloudinaryService();
  bool _isSaving = false;
  bool _isUploadingImage = false;
  bool _isDirty = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _titleController.text = widget.initialData!['title'] ?? '';
      _descController.text = widget.initialData!['description'] ?? '';
      _techStackController.text =
          (widget.initialData!['techStack'] as List<dynamic>?)?.join(', ') ??
              '';
      _imageUrlController.text = widget.initialData!['imageUrl'] ?? '';
      _categoryController.text = widget.initialData!['category'] ?? '';
      _roleController.text = widget.initialData!['role'] ?? '';
      _fullDescController.text = widget.initialData!['fullDescription'] ?? '';
      _liveLinkController.text = widget.initialData!['liveLink'] ?? '';
      _githubLinkController.text = widget.initialData!['githubLink'] ?? '';
    }

    if (widget.languageCode != null &&
        widget.languageCode != 'en' &&
        widget.docId != null) {
      _loadBaseProjectData();
    }

    void setDirty() {
      if (!_isDirty) setState(() => _isDirty = true);
    }

    _titleController.addListener(setDirty);
    _descController.addListener(setDirty);
    _techStackController.addListener(setDirty);
    _imageUrlController.addListener(setDirty);
    _categoryController.addListener(setDirty);
    _roleController.addListener(setDirty);
    _fullDescController.addListener(setDirty);
    _liveLinkController.addListener(setDirty);
    _githubLinkController.addListener(setDirty);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _techStackController.dispose();
    _imageUrlController.dispose();
    _categoryController.dispose();
    _roleController.dispose();
    _fullDescController.dispose();
    _liveLinkController.dispose();
    _githubLinkController.dispose();
    super.dispose();
  }

  Future<void> _loadBaseProjectData() async {
    try {
      final baseDoc = await FirestoreService()
          .getProject(widget.docId!, languageCode: 'en');
      if (baseDoc.exists && baseDoc.data() != null) {
        final data = baseDoc.data()!;
        if (_imageUrlController.text.isEmpty && data['imageUrl'] != null) {
          if (mounted) {
            setState(() {
              _imageUrlController.text = data['imageUrl'];
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error loading base project data: $e");
    }
  }

  Future<void> _save() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);
      final data = {
        'title': _titleController.text,
        'description': _descController.text,
        'fullDescription': _fullDescController.text,
        'role': _roleController.text,
        'category': _categoryController.text,
        'techStack': _techStackController.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        'imageUrl': _imageUrlController.text,
        'liveLink': _liveLinkController.text,
        'githubLink': _githubLinkController.text,
      };

      try {
        if (widget.docId != null) {
          await FirestoreService().updateProject(widget.docId!, data,
              languageCode: widget.languageCode);
        } else {
          await FirestoreService()
              .addProject(data, languageCode: widget.languageCode);
        }
        if (mounted) {
          setState(() => _isDirty = false);
          ActionDialog.show(
            context,
            title: "Success",
            message: widget.docId == null
                ? "Your new project has been added successfully!"
                : "Project details have been updated.",
            onConfirm: () => Navigator.pop(context),
          );
        }
      } catch (e) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: AppTheme.of(context).surfaceColor,
              title: Text('Error',
                  style: AppTheme.display(context, fontWeight: FontWeight.bold, color: AppTheme.of(context).textPrimary)),
              content: Text('Could not save project: $e',
                  style: AppTheme.body(context, color: AppTheme.of(context).textSecondary)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('OK',
                      style: TextStyle(color: AppTheme.of(context).primaryColor)),
                ),
              ],
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _pickImage() async {
    setState(() => _isUploadingImage = true);
    try {
      final url = await _cloudinaryService.pickAndUploadImage();
      if (url != null) {
        setState(() {
          _imageUrlController.text = url;
        });
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDirty || _isSaving,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final shouldPop = await ActionDialog.show(
          context,
          title: "Unsaved Changes",
          message:
              "You have unsaved changes. Are you sure you want to discard them?",
          confirmLabel: "DISCARD",
          type: ActionDialogType.warning,
          onConfirm: () {},
        );

        if (shouldPop == true && mounted) {
          Navigator.pop(this.context);
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(widget.docId == null ? 'Add Project' : 'Edit Project'),
          backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text("Project cover",
                  style: AppTheme.body(context, fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.of(context).textSecondary)),
              const SizedBox(height: 8),
              Builder(builder: (context) {
                final isDefaultLanguage =
                    widget.languageCode == null || widget.languageCode == 'en';
                if (!isDefaultLanguage) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.of(context).inputFillColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.of(context).borderColor),
                    ),
                    child: Column(
                      children: [
                        if (_imageUrlController.text.isNotEmpty)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              _imageUrlController.text,
                              height: 176,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(Icons.info_outline,
                                size: 20, color: AppTheme.of(context).primaryColor),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                "Images are shared across all languages. Switch to English to change this project's cover.",
                                style: AppTheme.body(context, fontSize: 13,
                                  color: AppTheme.of(context).textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }
                return Hero(
                  tag: widget.docId != null
                      ? 'project_image_${widget.docId}'
                      : 'new_project_image',
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 176,
                      width: double.infinity,
                      decoration: BoxDecoration(
                          color: AppTheme.of(context).inputFillColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.of(context).borderColor),
                          image: !_isUploadingImage &&
                                  _imageUrlController.text.isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(_imageUrlController.text),
                                  fit: BoxFit.cover)
                              : null),
                      child: _isUploadingImage
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircularProgressIndicator(
                                      color: AppTheme.of(context).primaryColor),
                                  SizedBox(height: 12),
                                  Text("Uploading...",
                                      style: TextStyle(
                                          color: AppTheme.of(context).textSecondary)),
                                ],
                              ),
                            )
                          : _imageUrlController.text.isEmpty
                              ? Center(
                                  child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                      Icon(Icons.add_photo_alternate_outlined,
                                          size: 32,
                                          color: AppTheme.of(context).primaryColor),
                                      SizedBox(height: 8),
                                      Text("Tap to upload image",
                                          style: TextStyle(
                                              color: AppTheme.of(context).textSecondary))
                                    ]))
                              : null,
                    ),
                  ),
                );
              }),
              if ((widget.languageCode == null ||
                      widget.languageCode == 'en') &&
                  _imageUrlController.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: TextButton(
                      onPressed: () =>
                          setState(() => _imageUrlController.clear()),
                      child: Text("Remove Image",
                          style: TextStyle(color: AppTheme.of(context).errorColor))),
                ),
              const SizedBox(height: 20),
              CustomTextField(
                  label: "Project title",
                  controller: _titleController,
                  hint: "E.g. E-Commerce App"),
              const SizedBox(height: 20),
              CustomTextField(
                  label: "Short description",
                  controller: _descController,
                  isMultiline: true,
                  hint: "A brief summary for the gallery..."),
              const SizedBox(height: 20),
              CustomTextField(
                  label: "Full description",
                  controller: _fullDescController,
                  isMultiline: true,
                  hint: "Detailed narrative for the case study..."),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                        label: "CATEGORY",
                        controller: _categoryController,
                        hint: "Design + Dev"),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                        label: "ROLE",
                        controller: _roleController,
                        hint: "Lead Designer"),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              CustomTextField(
                  label: "Tech stack",
                  controller: _techStackController,
                  hint: "Flutter, Firebase, React..."),
              const SizedBox(height: 20),
              CustomTextField(
                  label: "Live link",
                  controller: _liveLinkController,
                  hint: "https://myapp.com",
                  prefixIcon: Icons.link),
              const SizedBox(height: 20),
              CustomTextField(
                  label: "GitHub link",
                  controller: _githubLinkController,
                  hint: "https://github.com/...",
                  prefixIcon: Icons.code),
              const SizedBox(height: 12),
            ],
          ),
        ),
        bottomNavigationBar:SafeArea(top:false,child:Padding(
          padding:EdgeInsets.fromLTRB(AppTheme.of(context).space,8,AppTheme.of(context).space,8),
          child:PrimaryButton(text:'Save project',onPressed:_save,isLoading:_isSaving),
        )),
      ),
    );
  }
}
