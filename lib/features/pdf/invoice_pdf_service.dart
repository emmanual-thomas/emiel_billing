import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/business_profile.dart';
import '../../data/models/invoice.dart';

class InvoicePdfService {
  static Future<pw.ThemeData?> _loadOfflineTheme() async {
    try {
      final regularData =
          await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
      final boldData = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
      final regular = pw.Font.ttf(regularData);
      final bold = pw.Font.ttf(boldData);
      return pw.ThemeData.withFont(base: regular, bold: bold);
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List> buildInvoicePdf({
    required Invoice invoice,
    required BusinessProfile profile,
  }) async {
    final pdfTheme = await _loadOfflineTheme();
    final hasUnicodeFont = pdfTheme != null;
    final pdf = pw.Document(theme: pdfTheme);

    final primary = PdfColor.fromInt(profile.primaryColorHex);
    final secondary = PdfColor.fromInt(profile.secondaryColorHex);
    final lightTint = PdfColor.fromInt(
      (0x14 << 24) | (profile.primaryColorHex & 0x00FFFFFF),
    );
    const darkText = PdfColor.fromInt(0xFF0F172A);
    const mutedText = PdfColor.fromInt(0xFF475569);
    const borderColor = PdfColor.fromInt(0xFFE2E8F0);

    pw.MemoryImage? logoImage;
    if (profile.logoPath != null && profile.logoPath!.isNotEmpty) {
      final logoFile = File(profile.logoPath!);
      if (await logoFile.exists()) {
        logoImage = pw.MemoryImage(await logoFile.readAsBytes());
      }
    }
    if (logoImage == null) {
      try {
        final assetBytes =
            await rootBundle.load('assets/images/emiel_logo.png');
        logoImage = pw.MemoryImage(assetBytes.buffer.asUint8List());
      } catch (_) {
        // Ignore if asset not bundled in isolated unit tests
      }
    }

    String fmtMoney(num amount) {
      final formatted = CurrencyFormatter.format(amount);
      return hasUnicodeFont ? formatted : formatted.replaceAll('₹', 'Rs. ');
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: borderColor)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  invoice.footer.isNotEmpty
                      ? invoice.footer
                      : profile.invoiceFooter,
                  style: const pw.TextStyle(fontSize: 8.5, color: mutedText),
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 8.5, color: mutedText),
              ),
            ],
          ),
        ),
        build: (context) => [
          // Header
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: lightTint,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: secondary, width: 0.8),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (logoImage != null) ...[
                        pw.Container(
                          width: 54,
                          height: 54,
                          decoration: pw.BoxDecoration(
                            borderRadius: pw.BorderRadius.circular(8),
                          ),
                          child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                        ),
                        pw.SizedBox(width: 12),
                      ],
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              profile.businessName,
                              style: pw.TextStyle(
                                fontSize: 18,
                                fontWeight: pw.FontWeight.bold,
                                color: primary,
                              ),
                            ),
                            if (profile.phone.isNotEmpty)
                              pw.Text(
                                'Phone: ${profile.phone}',
                                style: const pw.TextStyle(
                                  fontSize: 9,
                                  color: mutedText,
                                ),
                              ),
                            if (profile.email.isNotEmpty)
                              pw.Text(
                                'Email: ${profile.email}',
                                style: const pw.TextStyle(
                                  fontSize: 9,
                                  color: mutedText,
                                ),
                              ),
                            if (profile.website.isNotEmpty)
                              pw.Text(
                                profile.website,
                                style: const pw.TextStyle(
                                  fontSize: 9,
                                  color: mutedText,
                                ),
                              ),
                            if (profile.address.isNotEmpty)
                              pw.Text(
                                profile.address,
                                style: const pw.TextStyle(
                                  fontSize: 9,
                                  color: mutedText,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 16),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      invoice.status == 'draft' ? 'QUOTATION' : 'INVOICE',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: primary,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      invoice.invoiceNumber,
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Date: ${DateFormatter.formatIso(invoice.invoiceDate)}',
                      style: const pw.TextStyle(
                        fontSize: 9.5,
                        color: mutedText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),

          // Customer & Event Details
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: borderColor),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'BILL TO',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: primary,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        invoice.customerName,
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          color: darkText,
                        ),
                      ),
                      if (invoice.customerPhone.isNotEmpty)
                        pw.Text(
                          invoice.customerPhone,
                          style: const pw.TextStyle(
                            fontSize: 9.5,
                            color: mutedText,
                          ),
                        ),
                      if (invoice.customerEmail.isNotEmpty)
                        pw.Text(
                          invoice.customerEmail,
                          style: const pw.TextStyle(
                            fontSize: 9.5,
                            color: mutedText,
                          ),
                        ),
                      if (invoice.customerAddress.isNotEmpty)
                        pw.Text(
                          invoice.customerAddress,
                          style: const pw.TextStyle(
                            fontSize: 9.5,
                            color: mutedText,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: borderColor),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'EVENT DETAILS',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: primary,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        invoice.eventName.isNotEmpty
                            ? invoice.eventName
                            : invoice.eventType,
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          color: darkText,
                        ),
                      ),
                      if (invoice.eventType.isNotEmpty)
                        pw.Text(
                          'Type: ${invoice.eventType}',
                          style: const pw.TextStyle(
                            fontSize: 9.5,
                            color: mutedText,
                          ),
                        ),
                      if (invoice.eventDate.isNotEmpty)
                        pw.Text(
                          'Event Date: ${DateFormatter.formatIso(invoice.eventDate)}',
                          style: const pw.TextStyle(
                            fontSize: 9.5,
                            color: mutedText,
                          ),
                        ),
                      if (invoice.eventVenue.isNotEmpty)
                        pw.Text(
                          'Venue: ${invoice.eventVenue}',
                          style: const pw.TextStyle(
                            fontSize: 9.5,
                            color: mutedText,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 18),

          // Service Breakdown Table
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9.5,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: primary),
            cellStyle: const pw.TextStyle(fontSize: 9.5, color: darkText),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 7,
            ),
            rowDecoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: borderColor, width: 0.6),
              ),
            ),
            oddRowDecoration: pw.BoxDecoration(
              color: lightTint,
              border: const pw.Border(
                bottom: pw.BorderSide(color: borderColor, width: 0.6),
              ),
            ),
            columnWidths: {
              0: const pw.FixedColumnWidth(34),
              1: const pw.FlexColumnWidth(4),
              2: const pw.FixedColumnWidth(54),
              3: const pw.FixedColumnWidth(80),
              4: const pw.FixedColumnWidth(84),
            },
            cellAlignments: {
              0: pw.Alignment.center,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
            headers: const [
              'Sl.',
              'Service Description',
              'Qty',
              'Unit Price',
              'Total Price',
            ],
            data: invoice.items.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final item = entry.value;
              final pkgTag = (item.packageName != null &&
                      item.packageName!.isNotEmpty &&
                      !item.isPackageDiscountLine)
                  ? ' [${item.packageName}]'
                  : '';
              final descText = item.description.isNotEmpty
                  ? '${item.serviceName}$pkgTag\n${item.description}'
                  : '${item.serviceName}$pkgTag';
              final qtyText = item.quantity
                  .toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1);
              return [
                '$idx',
                descText,
                qtyText,
                fmtMoney(item.unitPrice),
                fmtMoney(item.totalPrice),
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 16),

          // Summary Box (NO GST)
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Container(
                width: 230,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: lightTint,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: secondary, width: 0.8),
                ),
                child: pw.Column(
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'Subtotal',
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: mutedText,
                          ),
                        ),
                        pw.Text(
                          fmtMoney(invoice.subtotal),
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: darkText,
                          ),
                        ),
                      ],
                    ),
                    if (invoice.discountAmount > 0) ...[
                      pw.SizedBox(height: 6),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            invoice.discountType == 'percentage'
                                ? 'Discount (${invoice.discountValue.toStringAsFixed(0)}%)'
                                : 'Discount',
                            style: const pw.TextStyle(
                              fontSize: 10,
                              color: mutedText,
                            ),
                          ),
                          pw.Text(
                            '- ${fmtMoney(invoice.discountAmount)}',
                            style: pw.TextStyle(
                              fontSize: 10,
                              color: PdfColor.fromInt(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                    ],
                    pw.Divider(color: secondary, height: 14),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'Grand Total',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: primary,
                          ),
                        ),
                        pw.Text(
                          fmtMoney(invoice.grandTotal),
                          style: pw.TextStyle(
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (invoice.notes.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Notes',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: primary,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              invoice.notes,
              style: const pw.TextStyle(fontSize: 9.5, color: mutedText),
            ),
          ],

          if (invoice.terms.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              'Terms & Conditions',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: primary,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              invoice.terms,
              style: const pw.TextStyle(fontSize: 9, color: mutedText),
            ),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  static Future<File> savePdfFile({
    required Invoice invoice,
    required Uint8List bytes,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final pdfDir = Directory(p.join(dir.path, 'invoices'));
    if (!await pdfDir.exists()) {
      await pdfDir.create(recursive: true);
    }
    final safeNum =
        invoice.invoiceNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File(p.join(pdfDir.path, '$safeNum.pdf'));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
