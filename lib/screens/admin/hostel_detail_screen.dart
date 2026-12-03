import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/hostel_model.dart';
import '../../services/app_state.dart';
import 'admin_member_detail_screen.dart';

class HostelDetailScreen extends StatefulWidget {
  final Hostel hostel;
  const HostelDetailScreen({super.key, required this.hostel});

  @override
  State<HostelDetailScreen> createState() => _HostelDetailScreenState();
}

class _HostelDetailScreenState extends State<HostelDetailScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final hostelMembers = state.members
        .where((m) => m.hostelId == widget.hostel.id)
        .where((m) =>
            _search.isEmpty ||
            m.name.toLowerCase().contains(_search) ||
            m.phone.contains(_search) ||
            m.uniqueId.toLowerCase().contains(_search))
        .toList();

    int paidCount = 0;
    int pendingCount = 0;
    double totalPending = 0;
    for (final m in hostelMembers) {
      final s = state.rentSummaryFor(m);
      if (s.isFullyPaid) {
        paidCount++;
      } else {
        pendingCount++;
        totalPending += s.totalPendingAmount;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.hostel.name, style: const TextStyle(fontSize: 17)),
            Text(
              '${widget.hostel.location} • ${hostelMembers.length} Members',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: AppTheme.primary,
            child: Row(
              children: [
                _statPill('Paid', '$paidCount', AppTheme.success),
                const SizedBox(width: 10),
                _statPill('Pending', '$pendingCount', AppTheme.warning),
                const SizedBox(width: 10),
                _statPill(
                  'Due Amount',
                  '₹${totalPending.toStringAsFixed(0)}',
                  AppTheme.danger,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search boy by name, phone, or Unique ID...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: hostelMembers.isEmpty
                ? const Center(
                    child: Text('No members found in this homestay.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: hostelMembers.length,
                    itemBuilder: (context, idx) {
                      final m = hostelMembers[idx];
                      final s = state.rentSummaryFor(m);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: s.isFullyPaid
                                ? AppTheme.success.withValues(alpha: 0.15)
                                : AppTheme.danger.withValues(alpha: 0.15),
                            child: Text(
                              m.name.isNotEmpty ? m.name[0].toUpperCase() : '?',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: s.isFullyPaid
                                    ? AppTheme.success
                                    : AppTheme.danger,
                              ),
                            ),
                          ),
                          title: Text(
                            '${m.name} (${m.uniqueId})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Room ${m.roomNumber} • ${m.phone}\nJoined: ${DateFormat('dd MMM yyyy').format(m.joinDate)}',
                          ),
                          isThreeLine: true,
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: s.isFullyPaid
                                      ? AppTheme.success.withValues(alpha: 0.12)
                                      : AppTheme.danger.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  s.isFullyPaid
                                      ? 'PAID'
                                      : '${s.pendingMonths} MO DUE',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: s.isFullyPaid
                                        ? AppTheme.success
                                        : AppTheme.danger,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.isFullyPaid
                                    ? '₹${m.monthlyRent.toStringAsFixed(0)}/mo'
                                    : '₹${s.totalPendingAmount.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  AdminMemberDetailScreen(memberId: m.id),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statPill(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
            const SizedBox(height: 2),
            Text(value,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
