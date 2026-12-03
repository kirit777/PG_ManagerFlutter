import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/domain/entities/pg_employee.dart';
import 'package:printing/printing.dart';

abstract final class SalarySlipPdfService {
  static Future<Uint8List> buildSalarySlipBytes({
    required String businessName,
    required SalaryRecord record,
  }) async {
    final doc = pw.Document();
    final payDate = record.paidDate ?? record.updatedAt;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.all(18),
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
                          record.propertyName,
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
                          'SALARY SLIP',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Month: ${record.salaryMonth}',
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  children: [
                    _row('Employee Name', record.employeeName),
                    _row('Role / Designation', record.employeeRole.label),
                    _row('Assigned PG', record.propertyName),
                    _row('Payment Date', AppFormatters.date(payDate)),
                    _row(
                      'Payment Mode',
                      record.paymentMethod?.label ?? 'Recorded',
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  _tableRow('Monthly Base Salary', _rs(record.baseSalary)),
                  _tableRow(
                    'Less: Salary Advance',
                    '- ${_rs(record.advancePaid)}',
                  ),
                  _tableRow(
                    'Less: Deductions',
                    '- ${_rs(record.deductions)}',
                  ),
                  _tableRow(
                    'Net Salary Paid',
                    _rs(record.paidAmount),
                    bold: true,
                  ),
                ],
              ),
              if (record.notes != null && record.notes!.isNotEmpty) ...[
                pw.SizedBox(height: 16),
                pw.Text('Notes: ${record.notes}'),
              ],
              pw.Spacer(),
              pw.Divider(color: PdfColors.grey300),
              pw.Text(
                'Generated digitally by PG Manager • Staff Payroll Management',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static Future<void> shareSalarySlip({
    required String businessName,
    required SalaryRecord record,
  }) async {
    final bytes = await buildSalarySlipBytes(
      businessName: businessName,
      record: record,
    );
    final safeName = record.employeeName.replaceAll(RegExp(r'\s+'), '_');
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'Salary_Slip_${safeName}_${record.salaryMonth}.pdf',
    );
  }

  static String _rs(double amount) => 'Rs. ${amount.toStringAsFixed(0)}';

  static pw.Widget _row(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(color: PdfColors.grey700)),
          pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  static pw.TableRow _tableRow(
    String description,
    String amount, {
    bool bold = false,
  }) {
    final style = bold
        ? pw.TextStyle(fontWeight: pw.FontWeight.bold)
        : const pw.TextStyle();
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(description, style: style),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(amount, textAlign: pw.TextAlign.right, style: style),
        ),
      ],
    );
  }
}
