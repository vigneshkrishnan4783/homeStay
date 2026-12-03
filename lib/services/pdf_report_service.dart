import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/theme/app_theme.dart';
import 'app_state.dart';
import 'pdf_downloader_stub.dart'
    if (dart.library.js_interop) 'pdf_downloader_web.dart';

class PdfReportService {
  static String _currency(double v) => 'Rs. ${v.toStringAsFixed(0)}';

  static Future<Uint8List> _buildReportBytes({
    required List<HostelMonthlyProfit> reports,
    required String monthLabel,
    required String title,
  }) async {
    final doc = pw.Document();

    final totalMembers =
        reports.fold<int>(0, (sum, r) => sum + r.memberCount);
    final totalRent =
        reports.fold<double>(0, (sum, r) => sum + r.rentCollected);
    final totalExpenses =
        reports.fold<double>(0, (sum, r) => sum + r.totalExpenses);
    final overallProfit = totalRent - totalExpenses;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#0F172A'),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Nakshatra PG',
                      style: pw.TextStyle(
                        color: PdfColors.amber,
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      title,
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Month: $monthLabel',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Generated: ${DateFormat('dd MMM yyyy').format(DateTime.now())}',
                      style: const pw.TextStyle(
                        color: PdfColors.grey300,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Row(
            children: [
              _summaryBox('Total Members', '$totalMembers'),
              pw.SizedBox(width: 10),
              _summaryBox('Rent Collected', _currency(totalRent)),
              pw.SizedBox(width: 10),
              _summaryBox('Total Expenses', _currency(totalExpenses)),
              pw.SizedBox(width: 10),
              _summaryBox('Net Profit', _currency(overallProfit),
                  highlight: true),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'PG-wise Financial Breakdown',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            headerDecoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#0F172A'),
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerLeft,
            headers: const [
              'PG / Location',
              'Members',
              'Rent Collected',
              'Water',
              'Current',
              'Maint.',
              'Bldg Rent',
              'Total Exp',
              'Net Profit',
            ],
            data: reports.map((r) {
              final e = r.expense;
              return [
                '${r.hostel.name}\n(${r.hostel.location})',
                '${r.memberCount}',
                _currency(r.rentCollected),
                _currency(e.waterBill),
                _currency(e.electricityBill),
                _currency(e.maintenanceCost),
                _currency(e.buildingRent + e.otherExpense),
                _currency(r.totalExpenses),
                _currency(r.netProfit),
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Confidential - Admin Only Financial Report',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// Opens a clean in-app Document Preview with direct Download PDF & Print buttons.
  static Future<void> openPdfPreview({
    required BuildContext context,
    required List<HostelMonthlyProfit> reports,
    required String monthLabel,
    String title = 'Nakshatra PG - Overall Monthly Profit Report',
  }) async {
    final filename =
        'Nakshatra_PG_Profit_${monthLabel.replaceAll(' ', '_')}.pdf';

    final totalMembers =
        reports.fold<int>(0, (sum, r) => sum + r.memberCount);
    final totalRent =
        reports.fold<double>(0, (sum, r) => sum + r.rentCollected);
    final totalExpenses =
        reports.fold<double>(0, (sum, r) => sum + r.totalExpenses);
    final overallProfit = totalRent - totalExpenses;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: Text(title, style: const TextStyle(fontSize: 15)),
            actions: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final bytes = await _buildReportBytes(
                    reports: reports,
                    monthLabel: monthLabel,
                    title: title,
                  );
                  await downloadPdfFile(bytes, filename);
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('Downloaded $filename')),
                    );
                  }
                },
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Download PDF'),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Print / Save PDF',
                icon: const Icon(Icons.print),
                onPressed: () async {
                  await Printing.layoutPdf(
                    onLayout: (_) => _buildReportBytes(
                      reports: reports,
                      monthLabel: monthLabel,
                      title: title,
                    ),
                    name: filename,
                  );
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppTheme.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Nakshatra PG',
                                    style: TextStyle(
                                      color: Colors.amber,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    title,
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 13),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    monthLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Date: ${DateFormat('dd MMM yyyy').format(DateTime.now())}',
                                    style: const TextStyle(
                                        color: Colors.white60, fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _docStat('Total Members', '$totalMembers',
                                AppTheme.primary),
                            _docStat('Rent Collected',
                                '₹${totalRent.toStringAsFixed(0)}',
                                AppTheme.success),
                            _docStat('Total Expenses',
                                '₹${totalExpenses.toStringAsFixed(0)}',
                                AppTheme.danger),
                            _docStat(
                                'Net Profit',
                                '₹${overallProfit.toStringAsFixed(0)}',
                                overallProfit >= 0
                                    ? AppTheme.success
                                    : AppTheme.danger),
                          ],
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'PG-wise Financial Breakdown',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                                const Color(0xFFF1F5F9)),
                            columns: const [
                              DataColumn(label: Text('PG / Location')),
                              DataColumn(label: Text('Members')),
                              DataColumn(label: Text('Rent')),
                              DataColumn(label: Text('Water')),
                              DataColumn(label: Text('Current')),
                              DataColumn(label: Text('Maint.')),
                              DataColumn(label: Text('Bldg Rent')),
                              DataColumn(label: Text('Total Exp')),
                              DataColumn(label: Text('Net Profit')),
                            ],
                            rows: reports.map((r) {
                              final e = r.expense;
                              return DataRow(cells: [
                                DataCell(Text(
                                    '${r.hostel.name} (${r.hostel.location})')),
                                DataCell(Text('${r.memberCount}')),
                                DataCell(Text(
                                    '₹${r.rentCollected.toStringAsFixed(0)}')),
                                DataCell(
                                    Text('₹${e.waterBill.toStringAsFixed(0)}')),
                                DataCell(Text(
                                    '₹${e.electricityBill.toStringAsFixed(0)}')),
                                DataCell(Text(
                                    '₹${e.maintenanceCost.toStringAsFixed(0)}')),
                                DataCell(Text(
                                    '₹${(e.buildingRent + e.otherExpense).toStringAsFixed(0)}')),
                                DataCell(Text(
                                    '₹${r.totalExpenses.toStringAsFixed(0)}')),
                                DataCell(Text(
                                  '₹${r.netProfit.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: r.netProfit >= 0
                                        ? AppTheme.success
                                        : AppTheme.danger,
                                  ),
                                )),
                              ]);
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _docStat(String label, String value, Color color) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  static pw.Widget _summaryBox(String label, String value,
      {bool highlight = false}) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: highlight
              ? PdfColor.fromHex('#FEF3C7')
              : PdfColor.fromHex('#F8FAFC'),
          border: pw.Border.all(color: PdfColor.fromHex('#CBD5E1')),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style:
                    const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
