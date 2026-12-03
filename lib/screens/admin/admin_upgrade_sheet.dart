import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/app_state.dart';

class AdminUpgradeSheet extends StatefulWidget {
  final bool limitReached;
  const AdminUpgradeSheet({super.key, this.limitReached = false});

  @override
  State<AdminUpgradeSheet> createState() => _AdminUpgradeSheetState();
}

class _AdminUpgradeSheetState extends State<AdminUpgradeSheet> {
  String _selectedPlan = 'Growth Plan (₹2,500/mo • Unlimited Members)';
  final _msgCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final biz = state.currentBusiness;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppTheme.accentLight,
                  child: Icon(Icons.workspace_premium, color: AppTheme.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.limitReached
                            ? '15-Member Free Limit Reached'
                            : 'Upgrade Plan & Contact Support',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Current: ${biz?.planLabel ?? 'Free Starter'}',
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Select a Plan to Request Activation:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            for (final plan in [
              'Growth Plan (₹2,500/mo • Unlimited Members)',
              'Pro Ad-Free (₹3,500/mo • Unlimited + No Ads)',
              '6-Month Pro Ad-Free (No Ads + Priority Support)',
            ])
              RadioListTile<String>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(plan, style: const TextStyle(fontSize: 13)),
                value: plan,
                groupValue: _selectedPlan,
                onChanged: (v) {
                  if (v != null) setState(() => _selectedPlan = v);
                },
              ),
            const SizedBox(height: 10),
            TextField(
              controller: _msgCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Message to ${AppState.platformCompanyName}',
                hintText: 'e.g. Need to add 30 members & remove ads',
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Powered by ${AppState.platformCompanyName}',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 12)),
                  Text('Contact Email: ${AppState.platformSupportEmail}',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _sending
                    ? null
                    : () async {
                        setState(() => _sending = true);
                        await state.submitSupportRequest(
                          requestedPlan: _selectedPlan,
                          message: _msgCtrl.text.trim().isEmpty
                              ? 'Requesting upgrade to $_selectedPlan'
                              : _msgCtrl.text.trim(),
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Upgrade request sent to ${AppState.platformCompanyName}!'),
                            ),
                          );
                        }
                      },
                icon: const Icon(Icons.send),
                label: const Text('Send Upgrade Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
