import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'app_state.dart';

class PdfReportService {
  static String _currency(double v) => 'Rs. ${v.toStringAsFixed(0)}';

  /// Exports a single PG / Hostel Monthly Profit & Expense PDF report.
  static Future<void> exportSingleHostelReport({
    required HostelMonthlyProfit report,
    required String monthLabel,
  }) async {
    await exportOverallReport(
      reports: [report],
      monthLabel: monthLabel,
      title: '${report.hostel.name} - Monthly Profit Report',
    );
  }

  /// Exports an Overall Monthly Profit & Expense PDF across all PGs.
  static Future<void> exportOverallReport({
    required List<HostelMonthlyProfit> reports,
    required String monthLabel,
    String title = 'Nakshatra PG - Overall Monthly Profit Report',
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

          // Overall Summary Strip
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
            'Hostel-wise Breakdown',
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

    await Printing.layoutPdf(
      onLayout: (format) async => doc.save(),
      name: 'Nakshatra_PG_Profit_${monthLabel.replaceAll(' ', '_')}.pdf',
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
