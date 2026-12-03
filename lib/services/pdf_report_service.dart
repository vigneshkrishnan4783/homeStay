import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/theme/app_theme.dart';
import 'app_state.dart';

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
            'Confidential — Admin Only Financial Report',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// Opens an in-app PDF Preview screen with direct Download & Print buttons.
  static Future<void> openPdfPreview({
    required BuildContext context,
    required List<HostelMonthlyProfit> reports,
    required String monthLabel,
    String title = 'Nakshatra PG - Overall Monthly Profit Report',
  }) async {
    final filename =
        'Nakshatra_PG_Profit_${monthLabel.replaceAll(' ', '_')}.pdf';

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text(title, style: const TextStyle(fontSize: 15)),
            actions: [
              IconButton(
                tooltip: 'Download PDF',
                icon: const Icon(Icons.download),
                onPressed: () async {
                  final bytes = await _buildReportBytes(
                    reports: reports,
                    monthLabel: monthLabel,
                    title: title,
                  );
                  await Printing.sharePdf(bytes: bytes, filename: filename);
                },
              ),
            ],
          ),
          body: PdfPreview(
            canChangeOrientation: false,
            canChangePageFormat: false,
            pdfFileName: filename,
            loadingWidget: const Center(child: CircularProgressIndicator()),
            actionBarTheme: const PdfActionBarTheme(
              backgroundColor: AppTheme.primary,
            ),
            build: (_) => _buildReportBytes(
              reports: reports,
              monthLabel: monthLabel,
              title: title,
            ),
          ),
        ),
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
