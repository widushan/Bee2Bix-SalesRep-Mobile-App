import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'formatters.dart';

class SalesRepInvoicePdf {
  static final PdfColor _navy = PdfColor.fromHex('#142B3B');
  static final PdfColor _navyDark = PdfColor.fromHex('#0D1E2A');
  static final PdfColor _honey = PdfColor.fromHex('#F5B942');
  static final PdfColor _muted = PdfColor.fromHex('#64748B');
  static final PdfColor _border = PdfColor.fromHex('#DCE5EA');
  static final PdfColor _surface = PdfColor.fromHex('#F4F7F9');
  static final PdfColor _emerald = PdfColor.fromHex('#047857');
  static final PdfColor _emeraldSoft = PdfColor.fromHex('#ECFDF5');
  static final PdfColor _amber = PdfColor.fromHex('#B45309');
  static final PdfColor _amberSoft = PdfColor.fromHex('#FFFBEB');

  static pw.Font? _headingBold;
  static pw.Font? _bodyRegular;
  static pw.Font? _bodyBold;
  static pw.MemoryImage? _beeLogo;

  static Future<void> _ensureAssets() async {
    _headingBold ??= pw.Font.ttf(await rootBundle.load('assets/fonts/Saira-ExtraBold.ttf'));
    _bodyRegular ??= pw.Font.ttf(await rootBundle.load('assets/fonts/Lexend-Regular.ttf'));
    _bodyBold ??= pw.Font.ttf(await rootBundle.load('assets/fonts/Lexend-Bold.ttf'));
    if (_beeLogo == null) {
      final bytes = await rootBundle.load('assets/images/bee2bix-logo.png');
      _beeLogo = pw.MemoryImage(bytes.buffer.asUint8List());
    }
  }

  static Future<Uint8List> buildDeliveryInvoicePdf(
    Map<String, dynamic> order, {
    required String distributorName,
    String? salesRepName,
  }) async {
    await _ensureAssets();

    final doc = pw.Document();
    final items = asMapList(order['items']);
    final invoiceNo = asString(order['invoice_number']).isNotEmpty
        ? asString(order['invoice_number'])
        : asString(order['order_number'], 'INVOICE');
    final orderNo = asString(order['order_number']);
    final shopName = asString(order['shop_name'], 'Retail Shop');
    final shopPhone = asString(order['shop_contact']);
    final shopLocation = asString(order['shop_location']);
    final paymentStatus = asString(order['payment_status'], 'unpaid').toLowerCase();
    final isPaid = paymentStatus == 'paid';
    final totalUnits = items.fold<double>(0, (s, i) => s + asDouble(i['quantity']));

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(30, 26, 30, 26),
        theme: pw.ThemeData.withFont(base: _bodyRegular, bold: _bodyBold),
        footer: (ctx) => pw.Column(
          children: [
            pw.Divider(color: _border, thickness: 0.7),
            pw.SizedBox(height: 6),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Row(
                  children: [
                    if (_beeLogo != null) pw.Image(_beeLogo!, height: 14),
                    pw.SizedBox(width: 6),
                    pw.Text(
                      'Bee2Bix SalesRep Delivery Copy',
                      style: pw.TextStyle(fontSize: 8.5, color: _muted),
                    ),
                  ],
                ),
                pw.Text(
                  '© 2026 Bee2Bix. All rights reserved. • Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                  style: pw.TextStyle(fontSize: 8.5, color: _muted),
                ),
              ],
            ),
          ],
        ),
        build: (ctx) => [
          // Top Navy & Honey Accent Bar
          pw.Container(height: 4, color: _navy),
          pw.Container(height: 2.5, color: _honey),
          pw.SizedBox(height: 16),

          // Header Row
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      distributorName,
                      style: pw.TextStyle(font: _headingBold, fontSize: 19, color: _navy),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Bee2Bix Verified Wholesale Distributor',
                      style: pw.TextStyle(fontSize: 9.5, color: _amber, fontWeight: pw.FontWeight.bold),
                    ),
                    if ((salesRepName ?? '').isNotEmpty) ...[
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Assigned Sales Rep: $salesRepName',
                        style: pw.TextStyle(fontSize: 9, color: _muted),
                      ),
                    ],
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: pw.BoxDecoration(
                      color: _honey,
                      borderRadius: pw.BorderRadius.circular(5),
                    ),
                    child: pw.Text(
                      'WHOLESALE DELIVERY INVOICE',
                      style: pw.TextStyle(font: _headingBold, fontSize: 9, color: _navyDark),
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    invoiceNo,
                    style: pw.TextStyle(font: _headingBold, fontSize: 15, color: _navy),
                  ),
                  pw.Text('Order No: $orderNo', style: pw.TextStyle(fontSize: 9, color: _muted)),
                  pw.Text(
                    'Date: ${formatIsoDate(order['created_at'])}',
                    style: pw.TextStyle(fontSize: 8.5, color: _muted),
                  ),
                  pw.SizedBox(height: 6),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.code128(),
                    data: invoiceNo,
                    width: 145,
                    height: 28,
                    drawText: false,
                  ),
                ],
              ),
            ],
          ),

          pw.SizedBox(height: 16),

          // Bill & Deliver To Card
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: _surface,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: _border),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'BILL & DELIVER TO (RETAIL SHOP)',
                        style: pw.TextStyle(font: _headingBold, fontSize: 8, color: _muted),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        shopName,
                        style: pw.TextStyle(font: _headingBold, fontSize: 12.5, color: _navy),
                      ),
                      if (shopLocation.isNotEmpty)
                        pw.Text(shopLocation, style: pw.TextStyle(fontSize: 9, color: _muted)),
                      if (shopPhone.isNotEmpty)
                        pw.Text('Tel: $shopPhone', style: pw.TextStyle(fontSize: 9, color: _muted)),
                    ],
                  ),
                ),
                pw.SizedBox(width: 14),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'DELIVERY & PAYMENT DETAILS',
                        style: pw.TextStyle(font: _headingBold, fontSize: 8, color: _muted),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Payment Method: ${humanizeStatus(asString(order['payment_method']))}',
                        style: const pw.TextStyle(fontSize: 9.5),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Row(
                        children: [
                          pw.Text('Payment Status: ', style: const pw.TextStyle(fontSize: 9.5)),
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: pw.BoxDecoration(
                              color: isPaid ? _emeraldSoft : _amberSoft,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              paymentStatus.toUpperCase(),
                              style: pw.TextStyle(
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold,
                                color: isPaid ? _emerald : _amber,
                              ),
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Order Status: ${humanizeStatus(asString(order['status']))}',
                        style: const pw.TextStyle(fontSize: 9.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 14),

          // Line Items Table
          pw.Table(
            border: pw.TableBorder(
              horizontalInside: pw.BorderSide(color: _border, width: 0.6),
              bottom: pw.BorderSide(color: _border, width: 0.8),
            ),
            columnWidths: {
              0: const pw.FixedColumnWidth(26),
              1: const pw.FlexColumnWidth(4.2),
              2: const pw.FixedColumnWidth(54),
              3: const pw.FixedColumnWidth(84),
              4: const pw.FixedColumnWidth(44),
              5: const pw.FixedColumnWidth(90),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: _navy),
                children: [
                  _th('#', align: pw.TextAlign.left),
                  _th('PRODUCT DESCRIPTION', align: pw.TextAlign.left),
                  _th('QTY', align: pw.TextAlign.center),
                  _th('UNIT PRICE', align: pw.TextAlign.right),
                  _th('DISC', align: pw.TextAlign.right),
                  _th('LINE TOTAL', align: pw.TextAlign.right),
                ],
              ),
              ...items.asMap().entries.map((entry) {
                final idx = entry.key + 1;
                final it = entry.value;
                return pw.TableRow(
                  children: [
                    _td('$idx', align: pw.TextAlign.left),
                    _td(asString(it['product_name']), align: pw.TextAlign.left, bold: true),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                      child: pw.Center(
                        child: pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: pw.BoxDecoration(
                            color: _emeraldSoft,
                            borderRadius: pw.BorderRadius.circular(4),
                            border: pw.Border.all(color: _emerald, width: 0.5),
                          ),
                          child: pw.Text(
                            formatQty(asDouble(it['quantity'])),
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: _emerald,
                            ),
                          ),
                        ),
                      ),
                    ),
                    _td(formatLkr(asDouble(it['unit_price'])).replaceAll('LKR ', ''), align: pw.TextAlign.right),
                    _td('${formatQty(asDouble(it['discount_percentage']))}%', align: pw.TextAlign.right),
                    _td(
                      formatLkr(asDouble(it['line_total'])).replaceAll('LKR ', ''),
                      align: pw.TextAlign.right,
                      bold: true,
                    ),
                  ],
                );
              }),
            ],
          ),

          pw.SizedBox(height: 14),

          // Totals Box
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 5,
                child: pw.Text(
                  'Please inspect all delivered items upon receipt before confirming delivery OTP / QR code.',
                  style: pw.TextStyle(fontSize: 8.5, color: _muted),
                ),
              ),
              pw.SizedBox(width: 24),
              pw.Expanded(
                flex: 4,
                child: pw.Column(
                  children: [
                    _totalLine('Total Units', formatQty(totalUnits)),
                    _totalLine('Subtotal', formatLkr(asDouble(order['subtotal']))),
                    if (asDouble(order['discount_total']) > 0)
                      _totalLine('Discount', '- ${formatLkr(asDouble(order['discount_total']))}'),
                    pw.SizedBox(height: 6),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: pw.BoxDecoration(
                        color: _navy,
                        borderRadius: pw.BorderRadius.circular(7),
                      ),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'Total Payable',
                            style: pw.TextStyle(font: _headingBold, fontSize: 11, color: PdfColors.white),
                          ),
                          pw.Text(
                            formatLkr(asDouble(order['total_amount'])),
                            style: pw.TextStyle(font: _headingBold, fontSize: 13, color: _honey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 40),

          // Signatures
          pw.Row(
            children: [
              _sigLine('Prepared By (Warehouse)'),
              pw.SizedBox(width: 24),
              _sigLine('Delivered By (Sales Rep)'),
              pw.SizedBox(width: 24),
              _sigLine('Received By (Shop Owner)'),
            ],
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _th(String text, {required pw.TextAlign align}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: pw.Text(
          text,
          textAlign: align,
          style: pw.TextStyle(font: _headingBold, fontSize: 8, color: PdfColors.white),
        ),
      );

  static pw.Widget _td(String text, {required pw.TextAlign align, bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: pw.Text(
          text,
          textAlign: align,
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      );

  static pw.Widget _totalLine(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: pw.TextStyle(fontSize: 9, color: _muted)),
            pw.Text(value, style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      );

  static pw.Widget _sigLine(String caption) => pw.Expanded(
        child: pw.Column(
          children: [
            pw.Container(height: 0.7, color: _muted),
            pw.SizedBox(height: 4),
            pw.Text(
              caption,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 8, color: _muted),
            ),
          ],
        ),
      );
}
