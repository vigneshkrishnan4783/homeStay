import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/hostel_expense_model.dart';
import '../../services/app_state.dart';
import '../../services/pdf_report_service.dart';

class AdminProfitTab extends StatefulWidget {
  const AdminProfitTab({super.key});

  @override
  State<AdminProfitTab> createState() => _AdminProfitTabState();
}

class _AdminProfitTabState extends State<AdminProfitTab> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  String get _monthKey =>
      '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}';

  String get _monthLabel => DateFormat('MMMM yyyy').format(_selectedMonth);

  void _shiftMonth(int delta) {
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final reports = state.hostels
        .map((h) => state.monthlyProfitFor(h, _monthKey))
        .toList();

    final totalMembers =
        reports.fold<int>(0, (sum, r) => sum + r.memberCount);
    final totalRent =
        reports.fold<double>(0, (sum, r) => sum + r.rentCollected);
    final totalExp =
        reports.fold<double>(0, (sum, r) => sum + r.totalExpenses);
    final overallProfit = totalRent - totalExp;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Month Selector
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => _shiftMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  _monthLabel,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () => _shiftMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Overall Monthly Profit Card
        Card(
          color: AppTheme.primary,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'OVERALL MONTHLY PROFIT',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
                      onPressed: reports.isEmpty
                          ? null
                          : () => PdfReportService.openPdfPreview(
                                context: context,
                                reports: reports,
                                monthLabel: _monthLabel,
                              ),
                      icon: const Icon(Icons.picture_as_pdf, size: 16),
                      label: const Text('Overall PDF'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${overallProfit.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: overallProfit >= 0
                        ? const Color(0xFF4ADE80)
                        : const Color(0xFFF87171),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    Text('Members: $totalMembers',
                        style: const TextStyle(color: Colors.white70)),
                    Text('Rent Collected: ₹${totalRent.toStringAsFixed(0)}',
                        style: const TextStyle(color: Colors.white70)),
                    Text('Expenses: ₹${totalExp.toStringAsFixed(0)}',
                        style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        const Text(
          'PG-wise Expenses & Profit',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),

        if (reports.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Add a PG / Hostel first to calculate profit.'),
            ),
          )
        else
          for (final r in reports)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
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
                                r.hostel.name,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${r.hostel.location} • ${r.memberCount} Members',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: (r.netProfit >= 0
                                    ? AppTheme.success
                                    : AppTheme.danger)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Profit: ₹${r.netProfit.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: r.netProfit >= 0
                                  ? AppTheme.success
                                  : AppTheme.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    _row('Rent Collected', r.rentCollected,
                        color: AppTheme.success),
                    _row('Water Bill', r.expense.waterBill),
                    _row('Current / Electricity Bill',
                        r.expense.electricityBill),
                    _row('Maintenance', r.expense.maintenanceCost),
                    _row('Building Rent & Other',
                        r.expense.buildingRent + r.expense.otherExpense),
                    _row('Total Expenses', r.totalExpenses,
                        color: AppTheme.danger, bold: true),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _showEditExpenseDialog(context, state, r),
                            icon: const Icon(Icons.edit_note, size: 18),
                            label: const Text('Enter Bills'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => PdfReportService.openPdfPreview(
                              context: context,
                              reports: [r],
                              monthLabel: _monthLabel,
                              title:
                                  '${r.hostel.name} - Monthly Profit Report',
                            ),
                            icon: const Icon(Icons.picture_as_pdf, size: 18),
                            label: const Text('Export PDF'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _row(String label, double amount, {Color? color, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              )),
          Text(
            '₹${amount.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              color: color ?? AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditExpenseDialog(
      BuildContext context, AppState state, HostelMonthlyProfit r) async {
    final e = r.expense;
    final waterCtrl =
        TextEditingController(text: e.waterBill.toStringAsFixed(0));
    final currentCtrl =
        TextEditingController(text: e.electricityBill.toStringAsFixed(0));
    final maintCtrl =
        TextEditingController(text: e.maintenanceCost.toStringAsFixed(0));
    final bldgCtrl =
        TextEditingController(text: e.buildingRent.toStringAsFixed(0));
    final otherCtrl =
        TextEditingController(text: e.otherExpense.toStringAsFixed(0));

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${r.hostel.name} • $_monthLabel Bills'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: waterCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Water Bill (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: currentCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Current / Electricity Bill (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: maintCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Maintenance (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bldgCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Building Rent (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: otherCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Other Expenses (₹)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await state.saveHostelExpense(
                HostelExpense(
                  id: '${r.hostel.id}_$_monthKey',
                  hostelId: r.hostel.id,
                  monthKey: _monthKey,
                  waterBill: double.tryParse(waterCtrl.text) ?? 0,
                  electricityBill: double.tryParse(currentCtrl.text) ?? 0,
                  maintenanceCost: double.tryParse(maintCtrl.text) ?? 0,
                  buildingRent: double.tryParse(bldgCtrl.text) ?? 0,
                  otherExpense: double.tryParse(otherCtrl.text) ?? 0,
                  updatedAt: DateTime.now(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Bills'),
          ),
        ],
      ),
    );
  }
}
