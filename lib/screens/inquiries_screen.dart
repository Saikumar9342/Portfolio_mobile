import '../preview/preview_backend.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/inquiry.dart';
import '../theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/firestore_service.dart';

class InquiriesScreen extends StatefulWidget {
  const InquiriesScreen({super.key});

  @override
  State<InquiriesScreen> createState() => _InquiriesScreenState();
}

class _InquiriesScreenState extends State<InquiriesScreen> {
  final FirestoreService _service = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('LEADS & INQUIRIES'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _service.streamMessages(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
                child: CircularProgressIndicator(color: AppTheme.of(context).primaryColor));
          }

          final inquiries = snapshot.data!.docs
              .map((doc) => Inquiry.fromFirestore(doc))
              .toList();

          if (inquiries.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: inquiries.length,
            itemBuilder: (context, index) {
              final inq = inquiries[index];
              return Dismissible(
                key: Key(inq.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (direction) =>
                    _showDeleteConfirmation(context, inq),
                onDismissed: (direction) => _deleteInquiry(inq),
                background: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.of(context).radius),
                    border:
                        Border.all(color: Colors.red.withValues(alpha: 0.2)),
                  ),
                  child: const Icon(Icons.delete_sweep_rounded,
                      color: Colors.redAccent),
                ),
                child: _InquiryCard(
                  inquiry: inq,
                  onDelete: (item) async {
                    final confirmed =
                        await _showDeleteConfirmation(context, item);
                    if (confirmed == true) {
                      _deleteInquiry(item);
                    }
                  },
                  onReply: _replyViaEmail,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.of(context).primaryColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(AppTheme.of(context).iconRadius),
            ),
            child: Icon(Icons.inbox_rounded,
                size: 48, color: AppTheme.of(context).primaryColor.withValues(alpha: 0.5)),
          ),
          const SizedBox(height: 24),
          Text(
            "NO PENDING INQUIRIES",
            style: AppTheme.display(context, fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.of(context).textPrimary.withValues(alpha: 0.8),
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "New leads and messages will appear here.",
            textAlign: TextAlign.center,
            style: AppTheme.body(context, fontSize: 13,
              color: AppTheme.of(context).textSecondary.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation(
      BuildContext context, Inquiry inquiry) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.of(context).scaffoldBackgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.of(context).radius),
          side: BorderSide(color: AppTheme.of(context).borderColor),
        ),
        title: Text(
          "DELETE INQUIRY",
          style: AppTheme.display(context, fontWeight: FontWeight.bold,
            color: AppTheme.of(context).textPrimary,
            letterSpacing: 1.2,
          ),
        ),
        content: Text(
          "Are you sure you want to delete the message from ${inquiry.name}?\nThis action cannot be undone.",
          style: AppTheme.body(context, color: AppTheme.of(context).textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("CANCEL",
                style: AppTheme.body(context, color: AppTheme.of(context).textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text("DELETE",
                style: AppTheme.body(context, color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteInquiry(Inquiry inquiry) async {
    try {
      await _service.deleteMessage(inquiry.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to delete message: $e")),
        );
      }
    }
  }

  void _replyViaEmail(Inquiry inquiry) async {
    final String firstName = inquiry.name.split(' ').first;
    final String body = "Hi $firstName,\n\n"
        "\n\n"
        "Best regards,\n"
        "Saikumar Pasumarthi\n"
        "Anthrix\n\n"
        "--\n"
        "Response to inquiry via Portfolio Mobile:\n"
        "From: ${inquiry.name} (${inquiry.email})\n"
        "Date: ${DateFormat('MMM dd, yyyy - hh:mm a').format(inquiry.timestamp)}\n\n"
        "> ${inquiry.message.replaceAll('\n', '\n> ')}";

    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: inquiry.email,
      query: _encodeQueryParameters(<String, String>{
        'subject': 'RE: Portfolio Inquiry - ${inquiry.name}',
        'body': body,
      }),
    );

    try {
      if (await canLaunchUrl(emailLaunchUri)) {
        if(!PreviewBackend.enabled) await launchUrl(emailLaunchUri);
      }
    } catch (e) {
      debugPrint("Could not launch email: $e");
    }
  }

  String? _encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((MapEntry<String, String> e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }
}

class _InquiryCard extends StatelessWidget {
  final Inquiry inquiry;
  final Function(Inquiry) onDelete;
  final Function(Inquiry) onReply;

  const _InquiryCard({
    required this.inquiry,
    required this.onDelete,
    required this.onReply,
  });

  @override
  Widget build(BuildContext context) {
    final bool isUnread = inquiry.status == 'unread';

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.of(context).radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.of(context).textPrimary.withValues(alpha: 0.05),
              AppTheme.of(context).textPrimary.withValues(alpha: 0.02),
            ],
          ),
          border: Border.all(
            color: isUnread
                ? AppTheme.of(context).primaryColor.withValues(alpha: 0.3)
                : AppTheme.of(context).textPrimary.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.of(context).radius),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _showDetail(context),
              child: Stack(
                children: [
                  if (isUnread)
                    Positioned(
                      left: 0,
                      top: 20,
                      bottom: 20,
                      width: 4,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.of(context).primaryColor,
                          borderRadius: BorderRadius.horizontal(
                              right: Radius.circular(AppTheme.of(context).rowGap/2)),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    inquiry.name.toUpperCase(),
                                    style: AppTheme.display(context, fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.of(context).textPrimary,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    inquiry.email,
                                    style: AppTheme.body(context, fontSize: 12,
                                      color: AppTheme.of(context).primaryColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isUnread)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.of(context).primaryColor,
                                  borderRadius: BorderRadius.circular(AppTheme.of(context).nestedRadius),
                                ),
                                child: Text(
                                  "NEW",
                                  style: AppTheme.body(context, fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.of(context).primaryForeground,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          inquiry.message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(context, fontSize: 14,
                            color: AppTheme.of(context).textSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              DateFormat('MMM dd, hh:mm a')
                                  .format(inquiry.timestamp),
                              style: AppTheme.body(context, fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.of(context).textSecondary
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color:
                                  AppTheme.of(context).textSecondary.withValues(alpha: 0.3),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    if (inquiry.status == 'unread') {
      FirestoreService().markMessageAsRead(inquiry.id).catchError((e) {
        debugPrint("Error marking message as read: $e");
      });
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: BoxDecoration(
          color: AppTheme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.of(context).radius)),
          border: Border(top: BorderSide(color: AppTheme.of(context).borderColor, width: 0.5)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.of(context).textSecondary,
                  borderRadius: BorderRadius.circular(AppTheme.of(context).rowGap/4),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Container(width:44,height:44,alignment:Alignment.center,
                  decoration:BoxDecoration(color:AppTheme.of(context).accentColor,
                    borderRadius:BorderRadius.circular(AppTheme.of(context).iconRadius)),
                  child:Text(inquiry.name.isEmpty?'?':inquiry.name[0].toUpperCase(),
                    style:AppTheme.display(context,color:AppTheme.of(context).accentForeground,fontWeight:FontWeight.bold))),

                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inquiry.name,
                      style: AppTheme.display(context, fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.of(context).textPrimary),
                    ),
                    Text(inquiry.email,
                        style:
                            AppTheme.body(context, color: AppTheme.of(context).textSecondary)),
                  ],
                ),
              ],
            ),
            Divider(height: 48, color: AppTheme.of(context).borderColor),
            if (inquiry.subject != null) ...[
              Text("SUBJECT",
                  style: AppTheme.body(context, fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.of(context).primaryColor,
                      letterSpacing: 1.5)),
              const SizedBox(height: 8),
              Text(inquiry.subject!,
                  style: AppTheme.body(context, fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.of(context).textPrimary)),
              const SizedBox(height: 24),
            ],
            Text("MESSAGE",
                style: AppTheme.body(context, fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.of(context).primaryColor,
                    letterSpacing: 1.5)),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  inquiry.message,
                  style: AppTheme.body(context, fontSize: 16, color: AppTheme.of(context).textSecondary, height: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onReply(inquiry);
                    },
                    icon: const Icon(Icons.reply_rounded),
                    label: const Text("REPLY"),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.of(context).fieldRadius),
                    border:
                        Border.all(color: Colors.red.withValues(alpha: 0.2)),
                  ),
                  child: IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                      onDelete(inquiry);
                    },
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Colors.redAccent),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
