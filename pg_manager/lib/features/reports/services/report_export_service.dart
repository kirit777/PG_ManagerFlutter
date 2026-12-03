import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/domain/entities/report_analytics.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

abstract final class ReportExportService {
  static Future<Uint8List> buildPdfReportBytes({
    required String businessName,
    required String locationLabel,
    required ReportAnalyticsSummary summary,
  }) async {
    final doc = pw.Document();
    final generatedOn = AppFormatters.date(DateTime.now());

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#7047D7'),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      businessName,
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Financial & Occupancy Report • $locationLabel',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      summary.period.label.toUpperCase(),
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Generated: $generatedOn',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Executive Financial Summary',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            children: [
              _kvRow('Total Revenue Collected', _rs(summary.totalRevenueCollected)),
              _kvRow('Pending Rent Dues', _rs(summary.totalPendingDues)),
              _kvRow('Operational Expenses', _rs(summary.totalOperationalExpenses)),
              _kvRow('Staff Payroll Paid', _rs(summary.totalPayrollCost)),
              _kvRow(
                'Net Operating Profit',
                _rs(summary.netOperatingProfit),
                bold: true,
              ),
              _kvRow(
                'Bed Occupancy',
                '${summary.occupiedBeds} / ${summary.totalBeds} (${AppFormatters.percentage(summary.occupancyRatio)})',
              ),
            ],
          ),
          if (summary.propertyBreakdown.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'Property-Wise Profit & Loss Breakdown',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration:
                      pw.BoxDecoration(color: PdfColor.fromHex('#F1ECFC')),
                  children: [
                    _cell('PG Location', bold: true),
                    _cell('Occupancy', bold: true),
                    _cell('Revenue', bold: true),
                    _cell('Outflow', bold: true),
                    _cell('Net Profit', bold: true),
                  ],
                ),
                ...summary.propertyBreakdown.map((row) {
                  return pw.TableRow(
                    children: [
                      _cell(row.propertyName),
                      _cell('${row.occupiedBeds}/${row.totalBeds}'),
                      _cell(_rs(row.revenueCollected)),
                      _cell(_rs(row.totalOutflow)),
                      _cell(_rs(row.netProfit), bold: true),
                    ],
                  );
                }),
              ],
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static String buildCsvContent({
    required String businessName,
    required ReportAnalyticsSummary summary,
  }) {
    final buffer = StringBuffer()
      ..writeln('Business,$businessName')
      ..writeln('Period,${summary.period.label}')
      ..writeln('Generated On,${AppFormatters.date(DateTime.now())}')
      ..writeln()
      ..writeln(
        'PG Location,Occupied Beds,Total Beds,Revenue Collected (INR),Pending Dues (INR),Operational Expenses (INR),Payroll Cost (INR),Net Profit (INR)',
      );

    for (final row in summary.propertyBreakdown) {
      buffer.writeln(
        '"${row.propertyName}",${row.occupiedBeds},${row.totalBeds},${row.revenueCollected.toStringAsFixed(0)},${row.pendingDues.toStringAsFixed(0)},${row.operationalExpenses.toStringAsFixed(0)},${row.payrollCost.toStringAsFixed(0)},${row.netProfit.toStringAsFixed(0)}',
      );
    }

    return buffer.toString();
  }

  static Future<void> sharePdfReport({
    required String businessName,
    required String locationLabel,
    required ReportAnalyticsSummary summary,
  }) async {
    final bytes = await buildPdfReportBytes(
      businessName: businessName,
      locationLabel: locationLabel,
      summary: summary,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'PG_Financial_Report_${summary.period.value}.pdf',
    );
  }

  static Future<void> shareCsvReport({
    required String businessName,
    required ReportAnalyticsSummary summary,
  }) async {
    final csv = buildCsvContent(
      businessName: businessName,
      summary: summary,
    );
    final dir = await getTemporaryDirectory();
    final file =
        File('${dir.path}/PG_Financial_Report_${summary.period.value}.csv');
    await file.writeAsString(csv);
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: '$businessName Financial Report (${summary.period.label})',
    );
  }

  static String _rs(double amount) => 'Rs. ${amount.toStringAsFixed(0)}';

  static pw.TableRow _kvRow(String label, String value, {bool bold = false}) {
    return pw.TableRow(
      children: [
        _cell(label, bold: bold),
        _cell(value, bold: bold, alignRight: true),
      ],
    );
  }

  static pw.Widget _cell(
    String text, {
    bool bold = false,
    bool alignRight = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(7),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
}
