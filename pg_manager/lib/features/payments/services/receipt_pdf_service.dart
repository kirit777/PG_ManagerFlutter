import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pg_manager/core/utils/formatters.dart';
import 'package:pg_manager/domain/entities/rent_record.dart';
import 'package:printing/printing.dart';

abstract final class ReceiptPdfService {
  static Future<Uint8List> buildRentReceiptBytes({
    required String businessName,
    required RentRecord record,
    PaymentTransaction? latestTransaction,
  }) async {
    final doc = pw.Document();
    final receiptDate =
        latestTransaction?.paymentDate ?? record.updatedAt;
    final receiptId = (latestTransaction?.id ?? record.id).toUpperCase();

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
                          'RENT RECEIPT',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Date: ${AppFormatters.date(receiptDate)}',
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
              pw.Text(
                'Receipt Ref: $receiptId',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
              pw.SizedBox(height: 12),
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  children: [
                    _pdfRow('Tenant Name', record.tenantName),
                    _pdfRow('Accommodation', record.roomBedLabel),
                    _pdfRow('Billing Month', record.billingMonth),
                    _pdfRow(
                      'Payment Mode',
                      (latestTransaction?.method ?? record.paymentMethod)?.label ??
                          'Recorded',
                    ),
                    _pdfRow('Status', record.status.label),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  _tableHeader(),
                  _tableRow('Monthly Base Rent', _rs(record.baseRent)),
                  if (record.discountAmount > 0)
                    _tableRow('Discount Applied', '- ${_rs(record.discountAmount)}'),
                  if (record.lateFeeAmount > 0)
                    _tableRow('Late Fee', '+ ${_rs(record.lateFeeAmount)}'),
                  _tableRow('Total Paid', _rs(record.paidAmount), bold: true),
                  _tableRow('Balance Due', _rs(record.dueAmount), bold: true),
                ],
              ),
              if (record.notes != null && record.notes!.isNotEmpty) ...[
                pw.SizedBox(height: 16),
                pw.Text(
                  'Notes: ${record.notes}',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ],
              pw.Spacer(),
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 6),
              pw.Text(
                'Generated digitally by PG Manager • Commercial PG & Hostel Management',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static Future<void> shareReceipt({
    required String businessName,
    required RentRecord record,
    PaymentTransaction? latestTransaction,
  }) async {
    final bytes = await buildRentReceiptBytes(
      businessName: businessName,
      record: record,
      latestTransaction: latestTransaction,
    );
    final safeName = record.tenantName.replaceAll(RegExp(r'\s+'), '_');
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'Rent_Receipt_${safeName}_${record.billingMonth}.pdf',
    );
  }

  static String _rs(double amount) => 'Rs. ${amount.toStringAsFixed(0)}';

  static pw.Widget _pdfRow(String label, String value) {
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

  static pw.TableRow _tableHeader() {
    return pw.TableRow(
      decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F1ECFC')),
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            'Description',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            'Amount',
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        ),
      ],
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
