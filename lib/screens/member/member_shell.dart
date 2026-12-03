import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/member_model.dart';
import '../../models/phone_change_request_model.dart';
import '../../services/app_state.dart';
import '../../services/network_service.dart';
import '../../services/notification_service.dart';
import '../../services/payment_service.dart';
import '../../services/whatsapp_service.dart';
import '../../widgets/ad_banner_widget.dart';
import '../shared/complaint_chat_screen.dart';
import 'member_chatbot_sheet.dart';

class MemberShell extends StatefulWidget {
  const MemberShell({super.key});

  @override
  State<MemberShell> createState() => _MemberShellState();
}

class _MemberShellState extends State<MemberShell> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoRequestWebPermissions());
  }

  Future<void> _autoRequestWebPermissions() async {
    final state = context.read<AppState>();
    final member = state.currentMember;
    if (member != null && member.fcmToken == null) {
      final token = await NotificationService.instance
          .requestPermissionAndGetToken(firebaseReady: state.firebaseReady);
      if (token != null) {
        await state.saveMemberFcmToken(member.id, token);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final member = state.currentMember;
    if (member == null) {
      return const Scaffold(body: Center(child: Text('Session expired')));
    }

    final pages = [
      _MemberHomeRentTab(member: member),
      _MemberPaymentHistoryTab(member: member),
      _MemberComplaintsTab(member: member),
      _MemberProfileKycTab(member: member),
    ];

    final lang = state.activeLanguage;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(AppTheme.iconFor(state.activeIconKey),
                color: Colors.amber, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hi, ${member.name}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16)),
                  Text(
                    '${member.hostelName} (${member.uniqueId})',
                    style:
                        const TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'PG Help Assistant',
            icon: const Icon(Icons.smart_toy_outlined),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (_) => MemberChatbotSheet(member: member),
              );
            },
          ),
          Builder(builder: (context) {
            final net = context.watch<NetworkService>();
            final (label, color) = switch (net.quality) {
              NetworkQuality.online => ('Online', AppTheme.success),
              NetworkQuality.weak => ('Weak Net', AppTheme.warning),
              NetworkQuality.offline => ('Offline', AppTheme.danger),
            };
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Chip(
                backgroundColor: color.withValues(alpha: 0.18),
                side: BorderSide(color: color),
                label: Text(label,
                    style: TextStyle(
                        fontSize: 11,
                        color: color,
                        fontWeight: FontWeight.bold)),
              ),
            );
          }),
          IconButton(
            tooltip: 'Logout',
            onPressed: state.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: pages[_tabIndex]),
          const AdBannerWidget(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: AppStrings.tr(lang, 'home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            label: AppStrings.tr(lang, 'payments'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_outlined),
            label: AppStrings.tr(lang, 'issues'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.badge_outlined),
            label: AppStrings.tr(lang, 'profile'),
          ),
        ],
      ),
    );
  }
}

class _MemberHomeRentTab extends StatelessWidget {
  final Member member;
  const _MemberHomeRentTab({required this.member});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final summary = state.rentSummaryFor(member);
    final payments = state.paymentsForMember(member.id);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!member.isVerifiedByAdmin)
          const Card(
            color: Color(0xFFFEF3C7),
            margin: EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: Icon(Icons.verified_outlined, color: AppTheme.accent),
              title: Text('Pending Owner Verification',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                  'Your KYC & details are sent to the Owner for verification.'),
            ),
          ),

        // Dynamic Rent Status Card (Hidden/Idle until Admin verifies & assigns rent)
        if (!member.isVerifiedByAdmin || member.monthlyRent <= 0)
          Card(
            color: AppTheme.primary,
            child: const Padding(
              padding: EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.hourglass_top, color: Colors.amber),
                      SizedBox(width: 10),
                      Text(
                        'ACCOUNT UNDER REVIEW',
                        style: TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Welcome to Nakshatra PG!',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Your profile & ID proof are submitted. Once the Owner verifies your details and assigns your room rent, your payment details will appear here.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            color: summary.isFullyPaid ? AppTheme.primary : const Color(0xFF7C2D12),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.isFullyPaid
                        ? 'RENT UP TO DATE'
                        : summary.pendingMonths >= 2
                            ? '${summary.pendingMonths} MONTHS RENT PENDING'
                            : 'RENT DUE',
                    style: const TextStyle(
                      color: Colors.amber,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    summary.isFullyPaid
                        ? '₹0 Due'
                        : '₹${summary.totalPendingAmount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    summary.reminderMessage,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Join Date: ${DateFormat('dd MMM yyyy').format(member.joinDate)}',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  if (!summary.isFullyPaid) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accent,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () async {
                            final result = await PaymentService.startCheckout(
                              context: context,
                              amount: member.monthlyRent,
                              memberName: member.name,
                              phone: member.phone,
                              description:
                                  'Rent for Cycle #${summary.unpaidCycleIndices.first}',
                            );
                            if (result.success) {
                              final cycleIdx = summary.unpaidCycleIndices.first;
                              await state.recordPayment(
                                member: member,
                                cycleIndex: cycleIdx,
                                gateway: result.gateway,
                                transactionId: result.transactionId,
                                status: 'pending_verification',
                              );
                              if (context.mounted) {
                                await showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Row(
                                      children: [
                                        Icon(Icons.hourglass_bottom,
                                            color: AppTheme.accent),
                                        SizedBox(width: 8),
                                        Text('Payment Submitted'),
                                      ],
                                    ),
                                    content: Text(
                                      'Amount: ₹${member.monthlyRent.toStringAsFixed(0)}\n'
                                      'Txn ID: ${result.transactionId}\n\n'
                                      'Sent to Owner for verification. Once cleared, it will show as Payment Success.',
                                    ),
                                    actions: [
                                      ElevatedButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text('Done'),
                                      ),
                                    ],
                                  ),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.payment),
                          label: Text(
                              'Pay 1 Month (₹${member.monthlyRent.toStringAsFixed(0)})'),
                        ),
                        if (summary.pendingMonths > 1)
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                            ),
                            onPressed: () async {
                              final result = await PaymentService.startCheckout(
                                context: context,
                                amount: summary.totalPendingAmount,
                                memberName: member.name,
                                phone: member.phone,
                                description:
                                    'All ${summary.pendingMonths} Pending Months Rent',
                              );
                              if (result.success) {
                                for (final cycleIdx
                                    in summary.unpaidCycleIndices) {
                                  await state.recordPayment(
                                    member: member,
                                    cycleIndex: cycleIdx,
                                    gateway: result.gateway,
                                    transactionId: result.transactionId,
                                    status: 'pending_verification',
                                  );
                                }
                              }
                            },
                            child: Text(
                                'Pay All (${summary.pendingMonths} Mo: ₹${summary.totalPendingAmount.toStringAsFixed(0)})'),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),

        if (!summary.isFullyPaid) ...[
          Card(
            color: const Color(0xFFFFF7ED),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Unable to Pay Today? Send Delay Reason',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: AppTheme.warning)),
                  const SizedBox(height: 4),
                  Text(
                    member.delayReason != null
                        ? 'Last submitted: ${member.delayReason}'
                        : 'Inform the Owner why your rent payment is delayed (also notifies Owner on WhatsApp).',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final ctrl =
                          TextEditingController(text: member.delayReason ?? '');
                      await showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Reason for Rent Delay'),
                          content: TextField(
                            controller: ctrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              hintText:
                                  'e.g. Salary credited on 10th, will pay by 11th',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () async {
                                if (ctrl.text.trim().isEmpty) return;
                                await state.submitDelayReason(
                                  memberId: member.id,
                                  reason: ctrl.text.trim(),
                                );
                                if (state.ownerWhatsAppPhone.isNotEmpty) {
                                  await WhatsAppService.sendDelayReasonToOwner(
                                    ownerPhone: state.ownerWhatsAppPhone,
                                    memberName: member.name,
                                    hostelName: member.hostelName,
                                    roomNumber: member.roomNumber,
                                    dueAmount: summary.totalPendingAmount,
                                    delayReason: ctrl.text.trim(),
                                  );
                                }
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              child: const Text('Send to Owner'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.schedule_send, size: 18),
                    label: const Text('Submit Delay Reason'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        const Text('Payment History',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (payments.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No payments recorded yet.'),
            ),
          )
        else
          for (final p in payments)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading:
                    const Icon(Icons.check_circle, color: AppTheme.success),
                title: Text('₹${p.amount.toStringAsFixed(0)} • ${p.cycleLabel}'),
                subtitle: Text('${p.gateway} • ${p.transactionId}'),
                trailing: Text(DateFormat('dd MMM yyyy').format(p.paidAt)),
              ),
            ),
      ],
    );
  }
}

class _MemberPaymentHistoryTab extends StatelessWidget {
  final Member member;
  const _MemberPaymentHistoryTab({required this.member});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final payments = state.paymentsForMember(member.id);
    final summary = state.rentSummaryFor(member);
    final totalPaid = payments
        .where((p) => p.isVerified)
        .fold<double>(0, (sum, p) => sum + p.amount);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Verified Paid',
                          style: TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                      const SizedBox(height: 4),
                      Text(
                        '₹${totalPaid.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pending Amount',
                          style: TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                      const SizedBox(height: 4),
                      Text(
                        member.monthlyRent <= 0
                            ? 'Not Assigned'
                            : '₹${summary.totalPendingAmount.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: summary.totalPendingAmount > 0
                              ? AppTheme.danger
                              : AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Payment History',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (payments.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No payments recorded yet.'),
            ),
          )
        else
          for (final p in payments)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(
                  p.isVerified ? Icons.verified : Icons.hourglass_bottom,
                  color: p.isVerified ? AppTheme.success : AppTheme.warning,
                ),
                title: Text('₹${p.amount.toStringAsFixed(0)} • ${p.cycleLabel}'),
                subtitle: Text(
                  '${p.gateway} • ${p.transactionId}\n'
                  '${p.isVerified ? 'Verified & Payment Success ✓' : 'Awaiting Admin Clearance'}',
                ),
                isThreeLine: true,
                trailing: Text(DateFormat('dd MMM yyyy').format(p.paidAt)),
              ),
            ),
      ],
    );
  }
}

class _MemberComplaintsTab extends StatelessWidget {
  final Member member;
  const _MemberComplaintsTab({required this.member});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final myComplaints =
        state.complaints.where((c) => c.memberId == member.id).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showNewComplaintDialog(context, member),
        icon: const Icon(Icons.add_comment),
        label: const Text('Report Issue'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('My Room Issues & Owner Replies',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          if (myComplaints.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                    'No room issues reported. Tap "Report Issue" if anything needs fixing!'),
              ),
            )
          else
            for (final c in myComplaints)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(Icons.build_circle_outlined,
                      color: AppTheme.accent),
                  title: Text(c.title),
                  subtitle: Text(
                      '${c.category} • Status: ${c.status.name.toUpperCase()}'),
                  trailing: const Icon(Icons.chat_bubble_outline),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ComplaintChatScreen(
                        complaintId: c.id,
                        isAdmin: false,
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _showNewComplaintDialog(
      BuildContext context, Member member) async {
    String category = 'Water';
    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Report Room Issue'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: ['Water', 'Wi-Fi', 'Electricity', 'Cleaning', 'Other']
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => category = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Issue Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: msgCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Describe the issue for Owner'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await context.read<AppState>().createComplaint(
                      member: member,
                      category: category,
                      title: titleCtrl.text.trim(),
                      initialMessage: msgCtrl.text.trim().isEmpty
                          ? titleCtrl.text.trim()
                          : msgCtrl.text.trim(),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberProfileKycTab extends StatefulWidget {
  final Member member;
  const _MemberProfileKycTab({required this.member});

  @override
  State<_MemberProfileKycTab> createState() => _MemberProfileKycTabState();
}

class _MemberProfileKycTabState extends State<_MemberProfileKycTab> {
  bool _revealIds = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final m = widget.member;
    final myPhoneReqs = state.phoneRequests
        .where((r) => r.memberId == m.id)
        .toList();
    final hasPendingPhoneReq =
        myPhoneReqs.any((r) => r.status == RequestStatus.pending);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!m.isVerifiedByAdmin)
          const Card(
            color: Color(0xFFFEF3C7),
            margin: EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: Icon(Icons.verified_outlined, color: AppTheme.accent),
              title: Text('Pending Owner Verification',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                  'Your KYC & details are sent to the Owner. You will receive a Welcome message on WhatsApp once verified.'),
            ),
          ),
        // Profile Header
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final picker = ImagePicker();
                    final img = await picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 800,
                      imageQuality: 75,
                    );
                    if (img != null && mounted) {
                      final bytes = await img.readAsBytes();
                      final dataUrl =
                          'data:image/jpeg;base64,${base64Encode(bytes)}';
                      await state.memberUpdateProfile(
                        memberId: m.id,
                        address: m.address,
                        photoUrl: dataUrl,
                      );
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Profile photo updated!')),
                      );
                    }
                  },
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: AppTheme.primary,
                        backgroundImage: (m.photoUrl != null &&
                                m.photoUrl!.startsWith('data:image'))
                            ? MemoryImage(
                                base64Decode(m.photoUrl!.split(',').last))
                            : null,
                        child: (m.photoUrl == null ||
                                !m.photoUrl!.startsWith('data:image'))
                            ? Text(
                                m.name.isNotEmpty
                                    ? m.name[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                    fontSize: 26, color: Colors.white),
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: AppTheme.accent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt,
                              size: 14, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.name,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('ID: ${m.uniqueId} • Room ${m.roomNumber}',
                          style:
                              const TextStyle(color: AppTheme.textSecondary)),
                      Text(m.hostelName,
                          style: const TextStyle(
                              color: AppTheme.accent,
                              fontWeight: FontWeight.w600)),
                      if (m.stayReason.isNotEmpty)
                        Text('Stay: ${m.stayReason}',
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Contact & Address (Editable Rules)
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.phone_android),
                title: const Text('Mobile Number'),
                subtitle: Text(
                  hasPendingPhoneReq
                      ? '${m.phone} (Change Pending Admin Approval)'
                      : m.phone,
                ),
                trailing: TextButton(
                  onPressed: hasPendingPhoneReq
                      ? null
                      : () => _showPhoneChangeDialog(context, m),
                  child: Text(hasPendingPhoneReq ? 'Pending' : 'Request Edit'),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('Address'),
                subtitle: Text(m.address),
                trailing: TextButton(
                  onPressed: () => _showEditAddressDialog(context, m),
                  child: const Text('Edit'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Hidden / Masked KYC ID Proofs (Read-Only for Member, Admin controls Edit/Delete)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.verified_user, color: AppTheme.primary),
                        SizedBox(width: 8),
                        Text('My KYC ID Proofs',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          setState(() => _revealIds = !_revealIds),
                      icon: Icon(_revealIds
                          ? Icons.visibility_off
                          : Icons.visibility),
                      label: Text(_revealIds ? 'Hide' : 'View ID'),
                    ),
                  ],
                ),
                const Text(
                  'Secured & hidden by default. Only Admin can edit or delete KYC documents.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                if (m.idProofType != null) ...[
                  Text(
                    'ID Proof: ${m.idProofType}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  if (_revealIds)
                    Row(
                      children: [
                        if (m.idProofFrontUrl != null &&
                            m.idProofFrontUrl!.startsWith('data:image'))
                          Expanded(
                            child: Column(
                              children: [
                                const Text('Front Side',
                                    style: TextStyle(fontSize: 11)),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(
                                    base64Decode(
                                        m.idProofFrontUrl!.split(',').last),
                                    height: 100,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (m.idProofBackUrl != null &&
                            m.idProofBackUrl!.startsWith('data:image')) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              children: [
                                const Text('Back Side',
                                    style: TextStyle(fontSize: 11)),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(
                                    base64Decode(
                                        m.idProofBackUrl!.split(',').last),
                                    height: 100,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    )
                  else
                    const Text(
                      'Front & Back ID images are hidden. Tap "View ID" to view.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  const Divider(height: 20),
                ],
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Aadhaar Card'),
                  subtitle: Text(
                    m.aadhaarNumber == null
                        ? 'Not uploaded'
                        : (_revealIds ? m.aadhaarNumber! : m.maskedAadhaar),
                  ),
                  trailing: Icon(
                    _revealIds ? Icons.lock_open : Icons.lock_outline,
                    size: 18,
                    color: Colors.grey,
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.credit_card),
                  title: const Text('PAN Card'),
                  subtitle: Text(
                    m.panNumber == null
                        ? 'Not uploaded'
                        : (_revealIds ? m.panNumber! : m.maskedPan),
                  ),
                  trailing: Icon(
                    _revealIds ? Icons.lock_open : Icons.lock_outline,
                    size: 18,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showEditAddressDialog(
      BuildContext context, Member member) async {
    final ctrl = TextEditingController(text: member.address);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Address'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'New Address'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await context.read<AppState>().memberUpdateProfile(
                    memberId: member.id,
                    address: ctrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showPhoneChangeDialog(
      BuildContext context, Member member) async {
    final phoneCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request Mobile Number Change'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'For security, your mobile number will only change after Admin approves this request.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration:
                  const InputDecoration(labelText: 'New Mobile Number'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Reason'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (phoneCtrl.text.trim().length < 10) return;
              await context.read<AppState>().requestPhoneChange(
                    member: member,
                    newPhone: phoneCtrl.text.trim(),
                    reason: reasonCtrl.text.trim(),
                  );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Request sent to Admin! Number will update once approved.'),
                  ),
                );
              }
            },
            child: const Text('Send Request'),
          ),
        ],
      ),
    );
  }
}
