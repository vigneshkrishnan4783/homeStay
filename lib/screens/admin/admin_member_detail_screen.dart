import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/member_model.dart';
import '../../services/app_state.dart';

class AdminMemberDetailScreen extends StatelessWidget {
  final String memberId;
  const AdminMemberDetailScreen({super.key, required this.memberId});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    Member? member;
    try {
      member = state.members.firstWhere((m) => m.id == memberId);
    } catch (_) {
      return Scaffold(
        appBar: AppBar(title: const Text('Member Details')),
        body: const Center(child: Text('Member not found or deleted.')),
      );
    }

    final m = member;
    final summary = state.rentSummaryFor(m);
    final payments = state.paymentsForMember(m.id);
    final oneYearAgo = DateTime.now().subtract(const Duration(days: 365));
    final paidInOneYear = payments
        .where((p) => p.paidAt.isAfter(oneYearAgo))
        .fold<double>(0, (sum, p) => sum + p.amount);
    final totalPaidSoFar =
        payments.fold<double>(0, (sum, p) => sum + p.amount);
    final delayDays = summary.isOverdue
        ? state.effectiveDate.difference(summary.nextDueDate).inDays
        : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text('${m.name} • Admin View'),
        actions: [
          IconButton(
            tooltip: 'Edit KYC & Details',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _showEditDialog(context, state, m),
          ),
          IconButton(
            tooltip: 'Delete Member',
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Member?'),
                  content: Text('Remove ${m.name} (${m.uniqueId}) permanently?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.danger),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await state.adminDeleteMember(m.id);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Member Header Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppTheme.primary,
                    backgroundImage: (m.photoUrl != null &&
                            m.photoUrl!.startsWith('data:image'))
                        ? MemoryImage(base64Decode(m.photoUrl!.split(',').last))
                        : null,
                    child: (m.photoUrl == null ||
                            !m.photoUrl!.startsWith('data:image'))
                        ? Text(
                            m.name.isNotEmpty ? m.name[0].toUpperCase() : '?',
                            style: const TextStyle(
                                fontSize: 24, color: Colors.white),
                          )
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.name,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('${m.uniqueId} • ${m.hostelName} (Room ${m.roomNumber})',
                            style: const TextStyle(color: AppTheme.accent)),
                        Text('Phone: +91 ${m.phone}'),
                        if (m.password.isNotEmpty)
                          Text('Password: ${m.password}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppTheme.textSecondary)),
                        if (m.stayReason.isNotEmpty)
                          Text('Stay Reason: ${m.stayReason}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primary)),
                        Text('Address: ${m.address}',
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary)),
                        Text(
                            'Joined: ${DateFormat('dd MMM yyyy').format(m.joinDate)} • Rent: ₹${m.monthlyRent.toStringAsFixed(0)}/mo',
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

          // 1-Year, Lifetime & Delay Summary (Admin Exclusive)
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 650 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.65,
            children: [
              _metricCard(
                'Paid (1 Year)',
                '₹${paidInOneYear.toStringAsFixed(0)}',
                AppTheme.success,
              ),
              _metricCard(
                'Total Paid So Far',
                '₹${totalPaidSoFar.toStringAsFixed(0)}',
                AppTheme.primary,
              ),
              _metricCard(
                'Pending (${summary.pendingMonths} Mo)',
                '₹${summary.totalPendingAmount.toStringAsFixed(0)}',
                summary.pendingMonths > 0 ? AppTheme.danger : AppTheme.success,
              ),
              _metricCard(
                'Delay Status',
                delayDays > 0 ? '$delayDays Days Late' : 'On Time',
                delayDays > 0 ? AppTheme.warning : AppTheme.success,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Admin-Only KYC Vault
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.admin_panel_settings, color: AppTheme.accent),
                      SizedBox(width: 8),
                      Text('Admin-Only KYC ID Proofs',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (m.idProofType != null) ...[
                    Text(
                      'Primary ID: ${m.idProofType} (${m.idProofNumber ?? ''})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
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
                                    height: 110,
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
                                    height: 110,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const Divider(height: 20),
                  ],
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Aadhaar Card'),
                    subtitle: Text(m.aadhaarNumber ?? 'Not provided'),
                    trailing: m.aadhaarNumber != null
                        ? IconButton(
                            tooltip: 'Delete Aadhaar',
                            icon: const Icon(Icons.delete_outline,
                                color: AppTheme.danger),
                            onPressed: () => state.adminUpdateMember(
                              Member(
                                id: m.id,
                                uniqueId: m.uniqueId,
                                name: m.name,
                                phone: m.phone,
                                address: m.address,
                                hostelId: m.hostelId,
                                hostelName: m.hostelName,
                                roomNumber: m.roomNumber,
                                joinDate: m.joinDate,
                                monthlyRent: m.monthlyRent,
                                photoUrl: m.photoUrl,
                                aadhaarNumber: null,
                                aadhaarDocUrl: null,
                                panNumber: m.panNumber,
                                panDocUrl: m.panDocUrl,
                                fcmToken: m.fcmToken,
                                authUid: m.authUid,
                                isActive: m.isActive,
                              ),
                            ),
                          )
                        : null,
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.credit_card),
                    title: const Text('PAN Card'),
                    subtitle: Text(m.panNumber ?? 'Not provided'),
                    trailing: m.panNumber != null
                        ? IconButton(
                            tooltip: 'Delete PAN',
                            icon: const Icon(Icons.delete_outline,
                                color: AppTheme.danger),
                            onPressed: () => state.adminUpdateMember(
                              Member(
                                id: m.id,
                                uniqueId: m.uniqueId,
                                name: m.name,
                                phone: m.phone,
                                address: m.address,
                                hostelId: m.hostelId,
                                hostelName: m.hostelName,
                                roomNumber: m.roomNumber,
                                joinDate: m.joinDate,
                                monthlyRent: m.monthlyRent,
                                photoUrl: m.photoUrl,
                                aadhaarNumber: m.aadhaarNumber,
                                aadhaarDocUrl: m.aadhaarDocUrl,
                                panNumber: null,
                                panDocUrl: null,
                                fcmToken: m.fcmToken,
                                authUid: m.authUid,
                                isActive: m.isActive,
                              ),
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Payment History
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Payment History (${payments.length})',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              if (summary.pendingMonths > 0)
                ElevatedButton(
                  onPressed: () => state.recordPayment(
                    member: m,
                    cycleIndex: summary.unpaidCycleIndices.first,
                    gateway: 'Cash (Admin)',
                    transactionId:
                        'cash_${DateTime.now().millisecondsSinceEpoch}',
                  ),
                  child: const Text('Mark 1 Mo Paid'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (payments.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No payments recorded yet for this member.'),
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
      ),
    );
  }

  Widget _metricCard(String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary)),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDialog(
      BuildContext context, AppState state, Member m) async {
    final aadhaarCtrl = TextEditingController(text: m.aadhaarNumber ?? '');
    final panCtrl = TextEditingController(text: m.panNumber ?? '');
    final roomCtrl = TextEditingController(text: m.roomNumber);
    final rentCtrl = TextEditingController(text: m.monthlyRent.toStringAsFixed(0));
    DateTime joinDate = m.joinDate;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Edit Member & Rent Date'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: aadhaarCtrl,
                decoration: const InputDecoration(labelText: 'Aadhaar Number'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: panCtrl,
                decoration: const InputDecoration(labelText: 'PAN Number'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: roomCtrl,
                decoration: const InputDecoration(labelText: 'Room No'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: rentCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Monthly Rent (₹)'),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Join / Rent Cycle Date'),
                subtitle: Text(DateFormat('dd MMM yyyy').format(joinDate)),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: joinDate,
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2028),
                  );
                  if (picked != null) setState(() => joinDate = picked);
                },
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
                await state.adminUpdateMember(
                  m.copyWith(
                    aadhaarNumber: aadhaarCtrl.text.trim(),
                    panNumber: panCtrl.text.trim(),
                    roomNumber: roomCtrl.text.trim(),
                    monthlyRent: double.tryParse(rentCtrl.text) ?? m.monthlyRent,
                    joinDate: joinDate,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
