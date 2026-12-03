import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/business_model.dart';
import '../../services/app_state.dart';

class SuperAdminShell extends StatefulWidget {
  const SuperAdminShell({super.key});

  @override
  State<SuperAdminShell> createState() => _SuperAdminShellState();
}

class _SuperAdminShellState extends State<SuperAdminShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pendingReqs =
        state.supportRequests.where((r) => r.status == 'pending').length;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${AppState.platformCompanyName} • SaaS Console',
                style: TextStyle(fontSize: 16)),
            Text('Monitor PG Clients, Sales & Subscriptions',
                style: TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: state.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _tab == 0 ? _buildBusinessesTab(state) : _buildRequestsTab(state),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            label: 'Clients & Sales',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingReqs > 0,
              label: Text('$pendingReqs'),
              child: const Icon(Icons.support_agent),
            ),
            label: 'Requests',
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessesTab(AppState state) {
    final businesses = state.allBusinesses;
    final paidCount =
        businesses.where((b) => b.plan != SubscriptionPlan.free).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            _kpi('Registered PGs', '${businesses.length}', AppTheme.primary),
            _kpi('Platform Sales',
                '₹${state.totalPlatformRevenue.toStringAsFixed(0)}',
                AppTheme.success),
            _kpi('Paid Clients', '$paidCount', AppTheme.accent),
            _kpi('Total App Users', '${state.allPlatformMembers.length}',
                const Color(0xFF0284C7)),
          ],
        ),
        const SizedBox(height: 18),
        const Text('All PG Businesses',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (businesses.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No PG businesses registered yet.'),
            ),
          )
        else
          for (final b in businesses) ...[
            Builder(builder: (context) {
              final count = state.allPlatformMembers
                  .where((m) => m.businessId == b.id)
                  .length;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: b.isFreePlan
                        ? AppTheme.accentLight
                        : AppTheme.success.withValues(alpha: 0.15),
                    child: Icon(
                      b.isFreePlan ? Icons.store : Icons.workspace_premium,
                      color: b.isFreePlan ? AppTheme.accent : AppTheme.success,
                    ),
                  ),
                  title: Text('${b.businessName} (${b.joinCode})',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    'Owner: ${b.ownerName} • +91 ${b.ownerPhone}\n'
                    'Plan: ${b.planLabel} • Members: $count • Paid: ₹${b.totalPaidToPlatform.toStringAsFixed(0)}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<SubscriptionPlan>(
                    tooltip: 'Change Plan',
                    onSelected: (plan) async {
                      final price = switch (plan) {
                        SubscriptionPlan.free => 0.0,
                        SubscriptionPlan.growthMonthly => 2500.0,
                        SubscriptionPlan.proAdFreeMonthly => 3500.0,
                        SubscriptionPlan.proAdFreeSixMonth => 18000.0,
                      };
                      await state.updateBusinessPlan(
                        businessId: b.id,
                        plan: plan,
                        amountPaid: price,
                      );
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: SubscriptionPlan.free,
                        child: Text('Set Free (15 Members + Ads)'),
                      ),
                      PopupMenuItem(
                        value: SubscriptionPlan.growthMonthly,
                        child: Text('Activate Growth (₹2,500/mo)'),
                      ),
                      PopupMenuItem(
                        value: SubscriptionPlan.proAdFreeMonthly,
                        child: Text('Activate Pro Ad-Free (₹3,500/mo)'),
                      ),
                      PopupMenuItem(
                        value: SubscriptionPlan.proAdFreeSixMonth,
                        child: Text('Activate 6-Mo Ad-Free (₹18,000)'),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
      ],
    );
  }

  Widget _buildRequestsTab(AppState state) {
    final reqs = state.supportRequests;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Owner Upgrade & Support Requests',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (reqs.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No upgrade requests yet.'),
            ),
          )
        else
          for (final r in reqs)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(
                  r.status == 'approved'
                      ? Icons.check_circle
                      : Icons.pending_actions,
                  color: r.status == 'approved'
                      ? AppTheme.success
                      : AppTheme.warning,
                ),
                title: Text('${r.businessName} • ${r.ownerName}'),
                subtitle: Text(
                  '+91 ${r.ownerPhone} • ${r.requestedPlan}\n'
                  '${r.message} • ${DateFormat('dd MMM').format(r.createdAt)}',
                ),
                isThreeLine: true,
                trailing: r.status == 'approved'
                    ? const Text('Approved',
                        style: TextStyle(
                            color: AppTheme.success,
                            fontWeight: FontWeight.bold))
                    : ElevatedButton(
                        onPressed: () => state.resolveSupportRequest(r.id),
                        child: const Text('Mark Done'),
                      ),
              ),
            ),
      ],
    );
  }

  Widget _kpi(String label, String value, Color color) {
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
}
