import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/complaint_model.dart';
import '../../models/hostel_model.dart';
import '../../models/member_model.dart';
import '../../models/phone_change_request_model.dart';
import '../../services/app_state.dart';
import '../../services/network_service.dart';
import '../../services/payment_service.dart';
import '../../services/whatsapp_service.dart';
import '../../widgets/ad_banner_widget.dart';
import '../shared/complaint_chat_screen.dart';
import 'admin_appearance_sheet.dart';
import 'admin_member_detail_screen.dart';
import 'admin_profit_tab.dart';
import 'admin_upgrade_sheet.dart';
import 'hostel_detail_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pendingPhoneCount = state.phoneRequests
        .where((r) => r.status == RequestStatus.pending)
        .length;
    final openComplaintsCount = state.complaints
        .where((c) => c.status != ComplaintStatus.resolved)
        .length;

    final pages = [
      _AdminOverviewTab(
        onNavigateTab: (idx) => setState(() => _tabIndex = idx),
      ),
      const _AdminHostelsMembersTab(),
      const _AdminPaymentsTab(),
      const AdminProfitTab(),
      const _AdminComplaintsTab(),
    ];

    final biz = state.currentBusiness;
    final lang = state.activeLanguage;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(AppTheme.iconFor(state.activeIconKey),
                color: Colors.amber, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(biz?.businessName ?? 'PG Admin',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16)),
                  if (biz != null)
                    Text(
                      'Code: ${biz.joinCode} • ${biz.isFreePlan ? '${state.members.length}/15 Free' : 'Pro'}',
                      style:
                          const TextStyle(fontSize: 11, color: Colors.amber),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(lang, 'customize_app'),
            icon: const Icon(Icons.palette_outlined),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => const AdminAppearanceSheet(),
              );
            },
          ),
          _NetworkStatusChip(),
          IconButton(
            tooltip: 'Upgrade / Contact ${AppState.platformCompanyName}',
            icon: const Icon(Icons.workspace_premium, color: Colors.amber),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => const AdminUpgradeSheet(),
              );
            },
          ),
          IconButton(
            tooltip: 'Change Admin Password (DB)',
            icon: const Icon(Icons.key_outlined),
            onPressed: () => _showChangeAdminPasswordDialog(context, state),
          ),
          if (state.isSimulatingDate)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                backgroundColor: AppTheme.accentLight,
                label: Text(
                  'Sim: ${DateFormat('dd MMM').format(state.effectiveDate)}',
                  style: const TextStyle(fontSize: 12, color: AppTheme.primary),
                ),
                onPressed: () => state.setSimulatedDate(null),
              ),
            ),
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
            icon: Badge(
              isLabelVisible: pendingPhoneCount > 0,
              label: Text('$pendingPhoneCount'),
              child: const Icon(Icons.dashboard_outlined),
            ),
            label: AppStrings.tr(lang, 'overview'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.groups_outlined),
            label: AppStrings.tr(lang, 'hostels'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.payments_outlined),
            label: AppStrings.tr(lang, 'payments'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.analytics_outlined),
            label: AppStrings.tr(lang, 'profit'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: openComplaintsCount > 0,
              label: Text('$openComplaintsCount'),
              child: const Icon(Icons.support_agent_outlined),
            ),
            label: AppStrings.tr(lang, 'issues'),
          ),
        ],
      ),
    );
  }

  Future<void> _showChangeAdminPasswordDialog(
      BuildContext context, AppState state) async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Admin Password'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'New Admin Password'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().length < 4) return;
              await state.updateAdminPasswordInDb(ctrl.text.trim());
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Admin password updated in database!'),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _NetworkStatusChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final net = context.watch<NetworkService>();
    final (label, color, icon) = switch (net.quality) {
      NetworkQuality.online => ('Online', AppTheme.success, Icons.wifi),
      NetworkQuality.weak => ('Weak Net', AppTheme.warning, Icons.wifi_1_bar),
      NetworkQuality.offline => ('Offline', AppTheme.danger, Icons.wifi_off),
    };

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: PopupMenuButton<NetworkQuality>(
        tooltip: 'Network Status (${net.lastLatencyMs}ms)',
        onSelected: (q) => net.setManualQuality(q),
        itemBuilder: (_) => const [
          PopupMenuItem(
            value: NetworkQuality.online,
            child: Text('Simulate: Online'),
          ),
          PopupMenuItem(
            value: NetworkQuality.weak,
            child: Text('Simulate: Weak / Slow Net'),
          ),
          PopupMenuItem(
            value: NetworkQuality.offline,
            child: Text('Simulate: Offline Mode'),
          ),
        ],
        child: Chip(
          backgroundColor: color.withValues(alpha: 0.18),
          side: BorderSide(color: color),
          avatar: Icon(icon, size: 15, color: color),
          label: Text(
            label,
            style: TextStyle(
                fontSize: 11, color: color, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}

class _AdminOverviewTab extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;
  const _AdminOverviewTab({required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final totalCollected =
        state.payments.fold<double>(0, (sum, p) => sum + p.amount);

    double totalPendingAmount = 0;
    int pendingMembersCount = 0;
    int multiMonthDefaulters = 0;

    for (final m in state.members) {
      final summary = state.rentSummaryFor(m);
      if (summary.pendingMonths > 0) {
        pendingMembersCount++;
        totalPendingAmount += summary.totalPendingAmount;
      }
      if (summary.pendingMonths >= 2) {
        multiMonthDefaulters++;
      }
    }

    final pendingPhoneRequests = state.phoneRequests
        .where((r) => r.status == RequestStatus.pending)
        .toList();
    final unverifiedMembers =
        state.members.where((m) => !m.isVerifiedByAdmin).toList();
    final delayedMembers = state.members
        .where((m) => (m.delayReason ?? '').isNotEmpty)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary KPI Cards
        GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _kpiCard('Hostels / PGs', '${state.hostels.length}',
                Icons.apartment_rounded, AppTheme.primary,
                onTap: () => onNavigateTab(1)),
            _kpiCard('Collected Rent', '₹${totalCollected.toStringAsFixed(0)}',
                Icons.check_circle_outline, AppTheme.success,
                onTap: () => onNavigateTab(2)),
            _kpiCard(
                'Pending ($pendingMembersCount)',
                '₹${totalPendingAmount.toStringAsFixed(0)}',
                Icons.pending_actions,
                AppTheme.warning,
                onTap: () => onNavigateTab(2)),
            _kpiCard('2+ Months Due', '$multiMonthDefaulters Boys',
                Icons.warning_amber_rounded, AppTheme.danger,
                onTap: () => onNavigateTab(2)),
          ],
        ),
        const SizedBox(height: 20),

        // New Member Verification Alerts
        if (unverifiedMembers.isNotEmpty) ...[
          const Text(
            'New Member Verification Alerts',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final um in unverifiedMembers)
            Card(
              color: const Color(0xFFFEF3C7),
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.accent,
                  child: Icon(Icons.notification_important, color: Colors.white),
                ),
                title: Text('New Member in ${um.hostelName}!'),
                subtitle: Text(
                    '${um.name} (+91 ${um.phone})\nRent: ${um.monthlyRent <= 0 ? 'Not Assigned' : '₹${um.monthlyRent.toStringAsFixed(0)}'} • Tap to assign rent & verify'),
                isThreeLine: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => AdminMemberDetailScreen(memberId: um.id)),
                ),
                trailing: ElevatedButton(
                  onPressed: () async {
                    if (um.monthlyRent <= 0) {
                      final rentCtrl = TextEditingController();
                      final assigned = await showDialog<double>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('Assign Monthly Rent for ${um.name}'),
                          content: TextField(
                            controller: rentCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Monthly Rent (₹)'),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                final val = double.tryParse(rentCtrl.text);
                                if (val != null && val > 0) {
                                  Navigator.pop(ctx, val);
                                }
                              },
                              child: const Text('Assign & Verify'),
                            ),
                          ],
                        ),
                      );
                      if (assigned == null) return;
                      await state.adminUpdateMember(
                        um.copyWith(
                          monthlyRent: assigned,
                          isVerifiedByAdmin: true,
                        ),
                      );
                    } else {
                      await state.verifyMemberByAdmin(um.id);
                    }
                  },
                  child: const Text('Verify'),
                ),
              ),
            ),
          const SizedBox(height: 14),
        ],

        if (delayedMembers.isNotEmpty) ...[
          const Text(
            'Rent Delay Reasons from Members',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final dm in delayedMembers)
            Card(
              color: const Color(0xFFFEE2E2),
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.schedule, color: AppTheme.danger),
                title: Text('${dm.name} (${dm.hostelName})'),
                subtitle: Text('Reason: ${dm.delayReason}'),
                trailing: IconButton(
                  tooltip: 'Message on WhatsApp',
                  icon: const Icon(Icons.chat, color: AppTheme.success),
                  onPressed: () => WhatsAppService.sendRentReminder(
                    memberPhone: dm.phone,
                    memberName: dm.name,
                    message: state.rentSummaryFor(dm).reminderMessage,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
        ],

        // Pending Phone Change Requests (Admin Approval)
        if (pendingPhoneRequests.isNotEmpty) ...[
          const Text(
            'Mobile Number Change Requests (Approval Needed)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final req in pendingPhoneRequests)
            Card(
              color: const Color(0xFFFFFBEB),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.accent,
                  child: Icon(Icons.phone_locked, color: Colors.white),
                ),
                title: Text('${req.memberName} (${req.uniqueId})'),
                subtitle: Text(
                  'Old: ${req.oldPhone}  →  New: ${req.newPhone}\nReason: ${req.reason}',
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Reject',
                      icon: const Icon(Icons.close, color: AppTheme.danger),
                      onPressed: () => state.reviewPhoneChangeRequest(
                        requestId: req.id,
                        approve: false,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Approve (OK)',
                      icon: const Icon(Icons.check_circle,
                          color: AppTheme.success),
                      onPressed: () => state.reviewPhoneChangeRequest(
                        requestId: req.id,
                        approve: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
        ],

        // Hostel-wise Breakdown with direct Add Homestay icon
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Hostels / Homestays',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            IconButton.filledTonal(
              tooltip: 'Create New Homestay',
              onPressed: () => _showQuickAddHostelDialog(context),
              icon: const Icon(Icons.add_business),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (state.hostels.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No hostels added yet. Go to the Hostels tab to add your first homestay!',
              ),
            ),
          )
        else
          for (final hostel in state.hostels) ...[
            Builder(builder: (context) {
              final hostelMembers = state.members
                  .where((m) => m.hostelId == hostel.id)
                  .toList();
              int paidCount = 0;
              int pendingCount = 0;
              double hostelPending = 0;
              for (final m in hostelMembers) {
                final s = state.rentSummaryFor(m);
                if (s.isFullyPaid) {
                  paidCount++;
                } else {
                  pendingCount++;
                  hostelPending += s.totalPendingAmount;
                }
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                    child: const Icon(Icons.home_work, color: AppTheme.primary),
                  ),
                  title: Text(hostel.name,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    '${hostel.location} • ${hostelMembers.length} Boys\nPaid: $paidCount  |  Pending: $pendingCount (₹${hostelPending.toStringAsFixed(0)})',
                  ),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit PG',
                        icon: const Icon(Icons.edit_outlined,
                            color: AppTheme.primary),
                        onPressed: () =>
                            _showEditHostelDialog(context, state, hostel),
                      ),
                      IconButton(
                        tooltip: 'Delete PG',
                        icon: const Icon(Icons.delete_outline,
                            color: AppTheme.danger),
                        onPressed: () =>
                            _confirmDeleteHostel(context, state, hostel),
                      ),
                    ],
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HostelDetailScreen(hostel: hostel),
                    ),
                  ),
                ),
              );
            }),
          ],
      ],
    );
  }

  Future<void> _showEditHostelDialog(
      BuildContext context, AppState state, Hostel hostel) async {
    final nameCtrl = TextEditingController(text: hostel.name);
    final locCtrl = TextEditingController(text: hostel.location);
    final rentCtrl = TextEditingController(
        text: hostel.defaultMonthlyRent.toStringAsFixed(0));

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit PG / Hostel'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'PG / Hostel Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(labelText: 'Area / Location'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: rentCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Default Monthly Rent (₹)'),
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
              if (nameCtrl.text.trim().isEmpty) return;
              await state.updateHostel(
                hostel.copyWith(
                  name: nameCtrl.text.trim(),
                  location: locCtrl.text.trim(),
                  defaultMonthlyRent:
                      double.tryParse(rentCtrl.text) ?? hostel.defaultMonthlyRent,
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteHostel(
      BuildContext context, AppState state, Hostel hostel) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete PG / Hostel?'),
        content: Text('Are you sure you want to delete "${hostel.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await state.deleteHostel(hostel.id);
    }
  }

  Future<void> _showQuickAddHostelDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final rentCtrl = TextEditingController(text: '4000');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create New Homestay'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                  labelText: 'Homestay Name (e.g. Nakshatra Kowdiar)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(
                  labelText: 'Area / Location (e.g. Kowdiar, Vellayambalam)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: rentCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Default Monthly Rent (₹)'),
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
              if (nameCtrl.text.trim().isEmpty) return;
              await context.read<AppState>().addHostel(
                    Hostel(
                      id: const Uuid().v4(),
                      name: nameCtrl.text.trim(),
                      location: locCtrl.text.trim(),
                      totalRooms: 10,
                      defaultMonthlyRent: double.tryParse(rentCtrl.text) ?? 4000,
                      createdAt: DateTime.now(),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Widget _kpiCard(String title, String value, IconData icon, Color color,
      {VoidCallback? onTap}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: 0.25)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  Icon(Icons.arrow_forward_ios,
                      size: 12, color: color.withValues(alpha: 0.7)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminHostelsMembersTab extends StatefulWidget {
  const _AdminHostelsMembersTab();

  @override
  State<_AdminHostelsMembersTab> createState() =>
      _AdminHostelsMembersTabState();
}

class _AdminHostelsMembersTabState extends State<_AdminHostelsMembersTab> {
  String? _selectedHostelId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filteredMembers = _selectedHostelId == null
        ? state.members
        : state.members.where((m) => m.hostelId == _selectedHostelId).toList();

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Hostels / PGs',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              TextButton.icon(
                onPressed: () => _showAddHostelDialog(context),
                icon: const Icon(Icons.add_business),
                label: const Text('Add Hostel'),
              ),
            ],
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All Hostels'),
                    selected: _selectedHostelId == null,
                    onSelected: (_) => setState(() => _selectedHostelId = null),
                  ),
                ),
                for (final h in state.hostels)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(h.name),
                      selected: _selectedHostelId == h.id,
                      onSelected: (_) =>
                          setState(() => _selectedHostelId = h.id),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Members (${filteredMembers.length})',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: state.hostels.isEmpty
                    ? null
                    : () {
                        if (!state.canAddMoreMembers) {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) =>
                                const AdminUpgradeSheet(limitReached: true),
                          );
                        } else {
                          _showAddMemberDialog(context);
                        }
                      },
                icon: const Icon(Icons.person_add, size: 18),
                label: const Text('Add Member'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final m in filteredMembers) ...[
            Builder(builder: (context) {
              final summary = state.rentSummaryFor(m);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: summary.isFullyPaid
                        ? AppTheme.success.withValues(alpha: 0.15)
                        : AppTheme.danger.withValues(alpha: 0.15),
                    child: Text(
                      m.name.isNotEmpty ? m.name[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: summary.isFullyPaid
                            ? AppTheme.success
                            : AppTheme.danger,
                      ),
                    ),
                  ),
                  title: Text('${m.name} (${m.uniqueId})'),
                  subtitle: Text(
                    '${m.hostelName} • Room ${m.roomNumber} • ${m.phone}\nJoined: ${DateFormat('dd MMM yyyy').format(m.joinDate)} • ${summary.pendingMonths > 0 ? '${summary.pendingMonths} mo due (₹${summary.totalPendingAmount.toStringAsFixed(0)})' : 'Paid'}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminMemberDetailScreen(memberId: m.id),
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Future<void> _showAddHostelDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final roomsCtrl = TextEditingController(text: '10');
    final rentCtrl = TextEditingController(text: '4000');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Hostel / Homestay'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Hostel Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(labelText: 'Location'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: roomsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Total Rooms'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: rentCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Default Monthly Rent (₹)'),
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
              if (nameCtrl.text.trim().isEmpty) return;
              await context.read<AppState>().addHostel(
                    Hostel(
                      id: const Uuid().v4(),
                      name: nameCtrl.text.trim(),
                      location: locCtrl.text.trim(),
                      totalRooms: int.tryParse(roomsCtrl.text) ?? 10,
                      defaultMonthlyRent: double.tryParse(rentCtrl.text) ?? 4000,
                      createdAt: DateTime.now(),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Hostel'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddMemberDialog(BuildContext context) async {
    final state = context.read<AppState>();
    Hostel selectedHostel = state.hostels.first;
    DateTime joinDate = DateTime.now();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController(text: '1234');
    final addressCtrl = TextEditingController();
    final stayReasonCtrl = TextEditingController();
    final rentCtrl = TextEditingController(
        text: selectedHostel.defaultMonthlyRent.toStringAsFixed(0));
    final pendingMonthsCtrl = TextEditingController(text: '0');
    final pendingAmtCtrl = TextEditingController(text: '0');
    final aadhaarCtrl = TextEditingController();
    final panCtrl = TextEditingController();
    String? optionalPhotoDataUrl;

    void recalcPendingAmount() {
      final months = int.tryParse(pendingMonthsCtrl.text) ?? 0;
      final rent = double.tryParse(rentCtrl.text) ?? 0;
      pendingAmtCtrl.text = (months * rent).toStringAsFixed(0);
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Member (Manual)'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Optional Profile Photo
                  GestureDetector(
                    onTap: () async {
                      final picker = ImagePicker();
                      final file = await picker.pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 480,
                        imageQuality: 55,
                      );
                      if (file != null) {
                        final bytes = await file.readAsBytes();
                        setState(() {
                          optionalPhotoDataUrl =
                              'data:image/jpeg;base64,${base64Encode(bytes)}';
                        });
                      }
                    },
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppTheme.accentLight,
                          backgroundImage: optionalPhotoDataUrl != null
                              ? MemoryImage(base64Decode(
                                  optionalPhotoDataUrl!.split(',').last))
                              : null,
                          child: optionalPhotoDataUrl == null
                              ? const Icon(Icons.add_a_photo,
                                  size: 20, color: AppTheme.accent)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          optionalPhotoDataUrl == null
                              ? 'Upload Photo (Optional)'
                              : 'Photo Added ✓',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<Hostel>(
                    value: selectedHostel,
                    decoration: const InputDecoration(labelText: 'PG / Hostel'),
                    items: state.hostels
                        .map((h) => DropdownMenuItem(
                              value: h,
                              child: Text(h.name),
                            ))
                        .toList(),
                    onChanged: (h) {
                      if (h != null) {
                        setState(() {
                          selectedHostel = h;
                          rentCtrl.text =
                              h.defaultMonthlyRent.toStringAsFixed(0);
                          recalcPendingAmount();
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number *',
                      prefixText: '+91 ',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Member Login Password'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: 'Address'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: stayReasonCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Stay Reason (Optional)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: rentCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => recalcPendingAmount(),
                    decoration:
                        const InputDecoration(labelText: 'Monthly Rent (₹)'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: pendingMonthsCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => recalcPendingAmount(),
                          decoration: const InputDecoration(
                              labelText: 'Pending Months'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: pendingAmtCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Pending Amount (₹)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Join Date'),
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
                  const Divider(),
                  TextField(
                    controller: aadhaarCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Aadhaar Number (Optional)',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: panCtrl,
                    decoration: const InputDecoration(
                      labelText: 'PAN Number (Optional)',
                      prefixIcon: Icon(Icons.credit_card),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().length != 10) {
                  return;
                }
                final uid = state.generateUniqueId(selectedHostel.name);
                final pMonths = int.tryParse(pendingMonthsCtrl.text) ?? 0;
                final pAmount = double.tryParse(pendingAmtCtrl.text) ?? 0;

                await state.addMember(
                  Member(
                    id: const Uuid().v4(),
                    uniqueId: uid,
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    password: passCtrl.text.trim().isEmpty
                        ? '1234'
                        : passCtrl.text.trim(),
                    address: addressCtrl.text.trim(),
                    stayReason: stayReasonCtrl.text.trim(),
                    hostelId: selectedHostel.id,
                    hostelName: selectedHostel.name,
                    roomNumber: '-',
                    joinDate: joinDate,
                    monthlyRent: double.tryParse(rentCtrl.text) ?? 4000,
                    photoUrl: optionalPhotoDataUrl,
                    aadhaarNumber: aadhaarCtrl.text.trim().isEmpty
                        ? null
                        : aadhaarCtrl.text.trim(),
                    panNumber: panCtrl.text.trim().isEmpty
                        ? null
                        : panCtrl.text.trim(),
                    isVerifiedByAdmin: true,
                    manualPendingMonths: pMonths,
                    manualPendingAmount: pAmount,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Member'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAdminMemberKycSheet(
      BuildContext context, Member member) async {
    final state = context.read<AppState>();
    final aadhaarCtrl = TextEditingController(text: member.aadhaarNumber ?? '');
    final panCtrl = TextEditingController(text: member.panNumber ?? '');
    final roomCtrl = TextEditingController(text: member.roomNumber);
    final rentCtrl =
        TextEditingController(text: member.monthlyRent.toStringAsFixed(0));

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${member.name} (${member.uniqueId})',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    tooltip: 'Delete Member',
                    icon: const Icon(Icons.delete_forever,
                        color: AppTheme.danger),
                    onPressed: () async {
                      await state.adminDeleteMember(member.id);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
              Text('Phone: ${member.phone} • Address: ${member.address}'),
              const SizedBox(height: 14),
              const Text('Admin KYC Vault (View / Edit / Delete)',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: AppTheme.accent)),
              const SizedBox(height: 10),
              TextField(
                controller: aadhaarCtrl,
                decoration: InputDecoration(
                  labelText: 'Aadhaar Number',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => aadhaarCtrl.clear(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: panCtrl,
                decoration: InputDecoration(
                  labelText: 'PAN Number',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => panCtrl.clear(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: roomCtrl,
                      decoration: const InputDecoration(labelText: 'Room No'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: rentCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Monthly Rent (₹)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    await state.adminUpdateMember(
                      member.copyWith(
                        aadhaarNumber: aadhaarCtrl.text.trim(),
                        panNumber: panCtrl.text.trim(),
                        roomNumber: roomCtrl.text.trim(),
                        monthlyRent:
                            double.tryParse(rentCtrl.text) ?? member.monthlyRent,
                      ),
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Update Member & KYC'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminPaymentsTab extends StatelessWidget {
  const _AdminPaymentsTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pendingMembers = state.members
        .where((m) => state.rentSummaryFor(m).pendingMonths > 0)
        .toList();

    final pendingClearance =
        state.payments.where((p) => !p.isVerified).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (pendingClearance.isNotEmpty) ...[
          const Text('Payment Clearance (Verify Member Payments)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final p in pendingClearance)
            Card(
              color: const Color(0xFFFFFBEB),
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.accent,
                  child: Icon(Icons.verified_outlined, color: Colors.white),
                ),
                title: Text('${p.memberName} • ₹${p.amount.toStringAsFixed(0)}'),
                subtitle: Text('${p.cycleLabel}\n${p.gateway} • ${p.transactionId}'),
                isThreeLine: true,
                trailing: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.success,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => state.clearPaymentByAdmin(p.id),
                  icon: const Icon(Icons.check_circle, size: 16),
                  label: const Text('Clear'),
                ),
              ),
            ),
          const SizedBox(height: 16),
        ],
        Card(
          child: ListTile(
            leading: const Icon(Icons.payment, color: AppTheme.accent),
            title: Text(
              PaymentService.hasLiveRazorpayKey
                  ? 'Razorpay Key Active (${PaymentService.razorpayKey})'
                  : 'Razorpay Key (Test Mode)',
            ),
            subtitle: const Text(
                'Set your Razorpay Key ID (rzp_test_... / rzp_live_...) for live Web & Mobile checkout.'),
            trailing: TextButton(
              onPressed: () async {
                final ctrl = TextEditingController(
                  text: PaymentService.hasLiveRazorpayKey
                      ? PaymentService.razorpayKey
                      : '',
                );
                await showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Razorpay Key ID'),
                    content: TextField(
                      controller: ctrl,
                      decoration: const InputDecoration(
                        labelText: 'Key ID (e.g. rzp_test_...)',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          await PaymentService.saveRazorpayKey(ctrl.text);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Configure'),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Pending Dues (Multi-Month Included)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (pendingMembers.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('All members are up to date on rent!'),
            ),
          )
        else
          for (final m in pendingMembers) ...[
            Builder(builder: (context) {
              final s = state.rentSummaryFor(m);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.danger.withValues(alpha: 0.12),
                    child: Text('${s.pendingMonths}m',
                        style: const TextStyle(
                            color: AppTheme.danger,
                            fontWeight: FontWeight.bold)),
                  ),
                  title: Text('${m.name} (${m.hostelName})'),
                  subtitle: Text(
                    'Due: ₹${s.totalPendingAmount.toStringAsFixed(0)} (${s.pendingMonths} month(s))\nNext Cycle: ${DateFormat('dd MMM yyyy').format(s.nextDueDate)}',
                  ),
                  isThreeLine: true,
                  trailing: TextButton(
                    onPressed: () => state.recordPayment(
                      member: m,
                      cycleIndex: s.unpaidCycleIndices.first,
                      gateway: 'Cash (Admin Marked)',
                      transactionId:
                          'cash_${DateTime.now().millisecondsSinceEpoch}',
                    ),
                    child: const Text('Mark 1 Mo Paid'),
                  ),
                ),
              );
            }),
          ],
        const SizedBox(height: 20),
        const Text('Recent Payments',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        for (final p in state.payments)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(
                p.isVerified ? Icons.check_circle : Icons.hourglass_bottom,
                color: p.isVerified ? AppTheme.success : AppTheme.warning,
              ),
              title: Text('${p.memberName} • ₹${p.amount.toStringAsFixed(0)}'),
              subtitle: Text('${p.cycleLabel}\n${p.gateway} • ${p.transactionId}'),
              isThreeLine: true,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(DateFormat('dd MMM').format(p.paidAt)),
                  IconButton(
                    tooltip: 'Delete Payment',
                    icon: const Icon(Icons.delete_outline,
                        color: AppTheme.danger),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete Payment?'),
                          content: Text(
                              'Remove ₹${p.amount.toStringAsFixed(0)} payment for ${p.memberName}?'),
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
                      if (ok == true) {
                        await state.deletePayment(p.id);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AdminComplaintsTab extends StatelessWidget {
  const _AdminComplaintsTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Room Issues & Complaints',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (state.complaints.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No complaints raised yet.'),
            ),
          )
        else
          for (final c in state.complaints)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: c.status == ComplaintStatus.resolved
                      ? AppTheme.success.withValues(alpha: 0.15)
                      : AppTheme.warning.withValues(alpha: 0.15),
                  child: Icon(
                    Icons.build_outlined,
                    color: c.status == ComplaintStatus.resolved
                        ? AppTheme.success
                        : AppTheme.warning,
                  ),
                ),
                title: Text(c.title),
                subtitle: Text(
                  '${c.memberName} • ${c.hostelName} (Room ${c.roomNumber})\nStatus: ${c.status.name.toUpperCase()}',
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chat_bubble_outline),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ComplaintChatScreen(
                      complaintId: c.id,
                      isAdmin: true,
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
