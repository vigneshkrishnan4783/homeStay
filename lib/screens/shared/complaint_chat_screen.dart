import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/complaint_model.dart';
import '../../services/app_state.dart';

class ComplaintChatScreen extends StatefulWidget {
  final String complaintId;
  final bool isAdmin;

  const ComplaintChatScreen({
    super.key,
    required this.complaintId,
    required this.isAdmin,
  });

  @override
  State<ComplaintChatScreen> createState() => _ComplaintChatScreenState();
}

class _ComplaintChatScreenState extends State<ComplaintChatScreen> {
  final _msgCtrl = TextEditingController();

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final complaint = state.complaints.firstWhere(
      (c) => c.id == widget.complaintId,
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(complaint.title, style: const TextStyle(fontSize: 16)),
            Text(
              '${complaint.hostelName} • Room ${complaint.roomNumber} • ${complaint.category}',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          if (widget.isAdmin)
            PopupMenuButton<ComplaintStatus>(
              icon: const Icon(Icons.more_vert),
              onSelected: (status) =>
                  state.updateComplaintStatus(complaint.id, status),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: ComplaintStatus.open,
                  child: Text('Mark Open'),
                ),
                PopupMenuItem(
                  value: ComplaintStatus.inProgress,
                  child: Text('Mark In Progress'),
                ),
                PopupMenuItem(
                  value: ComplaintStatus.resolved,
                  child: Text('Mark Resolved'),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppTheme.accentLight,
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    size: 16, color: AppTheme.accent),
                const SizedBox(width: 8),
                Text(
                  'Status: ${complaint.status.name.toUpperCase()}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: complaint.messages.length,
              itemBuilder: (context, idx) {
                final m = complaint.messages[idx];
                final isMe = widget.isAdmin
                    ? m.senderRole == 'admin'
                    : m.senderRole == 'member';

                return Align(
                  alignment:
                      isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    constraints: const BoxConstraints(maxWidth: 320),
                    decoration: BoxDecoration(
                      color: isMe
                          ? AppTheme.primary
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: isMe
                          ? null
                          : Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.senderName,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isMe ? Colors.amber : AppTheme.accent,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          m.text,
                          style: TextStyle(
                            color: isMe ? Colors.white : AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('dd MMM, hh:mm a').format(m.sentAt),
                          style: TextStyle(
                            fontSize: 10,
                            color: isMe ? Colors.white60 : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Type a reply...',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    onPressed: () {
                      final text = _msgCtrl.text.trim();
                      if (text.isEmpty) return;
                      state.sendComplaintReply(
                        complaintId: complaint.id,
                        senderRole: widget.isAdmin ? 'admin' : 'member',
                        senderName: widget.isAdmin
                            ? 'Owner (Admin)'
                            : complaint.memberName,
                        text: text,
                      );
                      _msgCtrl.clear();
                    },
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
