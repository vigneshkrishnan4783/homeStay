import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/member_model.dart';
import '../../services/app_state.dart';

class _BotMsg {
  final bool fromBot;
  final String text;
  const _BotMsg({required this.fromBot, required this.text});
}

class MemberChatbotSheet extends StatefulWidget {
  final Member member;
  const MemberChatbotSheet({super.key, required this.member});

  @override
  State<MemberChatbotSheet> createState() => _MemberChatbotSheetState();
}

class _MemberChatbotSheetState extends State<MemberChatbotSheet> {
  final _inputCtrl = TextEditingController();
  final List<_BotMsg> _messages = [];

  @override
  void initState() {
    super.initState();
    _messages.add(_BotMsg(
      fromBot: true,
      text:
          'Hi ${widget.member.name}! I am your Nakshatra PG Assistant. Tap a question below or type anything about your rent, due date, profile, or room issues.',
    ));
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  void _ask(String query) {
    final q = query.trim();
    if (q.isEmpty) return;

    final state = context.read<AppState>();
    final m = widget.member;
    final summary = state.rentSummaryFor(m);
    final lower = q.toLowerCase();

    String reply;
    if (lower.contains('rent') || lower.contains('pending') || lower.contains('due')) {
      if (m.monthlyRent <= 0) {
        reply =
            'Your monthly rent has not been assigned yet. The PG Owner will set your monthly rent shortly.';
      } else if (summary.isFullyPaid) {
        reply =
            'Great news! Your rent is completely up to date. Your next due date is ${DateFormat('dd MMM yyyy').format(summary.nextDueDate)}.';
      } else {
        reply =
            'You currently have ${summary.pendingMonths} month(s) pending, totaling ₹${summary.totalPendingAmount.toStringAsFixed(0)}. Tap "Pay 1 Month" on the Rent & Pay tab to pay via Razorpay.';
      }
    } else if (lower.contains('pay') || lower.contains('razorpay') || lower.contains('upi')) {
      reply =
          'Go to the "Rent & Pay" tab and tap the Pay button. You can pay securely via UPI (GPay / PhonePe), Card, or NetBanking using Razorpay.';
    } else if (lower.contains('issue') || lower.contains('complaint') || lower.contains('room') || lower.contains('water') || lower.contains('wifi')) {
      reply =
          'Open the "Room Issues" tab and tap "Report Issue" to message the Owner directly about Water, Wi-Fi, Electricity, or Cleaning.';
    } else if (lower.contains('phone') || lower.contains('mobile') || lower.contains('number')) {
      reply =
          'For security, mobile number changes require Owner approval. Go to "Profile & KYC" -> tap "Request Edit" next to your mobile number.';
    } else if (lower.contains('address') || lower.contains('photo') || lower.contains('kyc') || lower.contains('id')) {
      reply =
          'You can edit your Address and Profile Photo directly in the "Profile & KYC" tab. Your uploaded ID proof (Front & Back) can be viewed using "View ID".';
    } else if (lower.contains('pg') || lower.contains('hostel') || lower.contains('detail')) {
      reply =
          'You are staying at ${m.hostelName} (Unique ID: ${m.uniqueId}). Joined on ${DateFormat('dd MMM yyyy').format(m.joinDate)}.';
    } else {
      reply =
          'I can help you with:\n• Pending Rent & Due Date\n• Paying via Razorpay\n• Reporting Room Issues\n• Updating Address, Photo or Mobile Number';
    }

    setState(() {
      _messages.add(_BotMsg(fromBot: false, text: q));
      _messages.add(_BotMsg(fromBot: true, text: reply));
    });
    _inputCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final quickPrompts = [
      'My pending rent?',
      'Next due date?',
      'How to pay?',
      'Report room issue',
      'Change mobile number',
    ];

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: const BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppTheme.accentLight,
                    child: Icon(Icons.smart_toy_outlined, color: AppTheme.accent),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PG Help Assistant',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16)),
                        Text('Instant answers for members',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  for (final q in quickPrompts)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(q, style: const TextStyle(fontSize: 12)),
                        onPressed: () => _ask(q),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: _messages.length,
                itemBuilder: (_, i) {
                  final msg = _messages[i];
                  return Align(
                    alignment: msg.fromBot
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      constraints: const BoxConstraints(maxWidth: 300),
                      decoration: BoxDecoration(
                        color: msg.fromBot ? Colors.white : AppTheme.primary,
                        borderRadius: BorderRadius.circular(14),
                        border: msg.fromBot
                            ? Border.all(color: const Color(0xFFE2E8F0))
                            : null,
                      ),
                      child: Text(
                        msg.text,
                        style: TextStyle(
                          fontSize: 13,
                          color: msg.fromBot
                              ? AppTheme.textPrimary
                              : Colors.white,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                  12, 8, 12, MediaQuery.of(context).viewInsets.bottom + 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Ask a question...',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                      onSubmitted: _ask,
                    ),
                  ),
                  IconButton.filled(
                    onPressed: () => _ask(_inputCtrl.text),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
