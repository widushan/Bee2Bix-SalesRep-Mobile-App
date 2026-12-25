import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../core/theme/bee2bix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/invoice_pdf.dart';

class InvoicePreviewScreen extends StatelessWidget {
  const InvoicePreviewScreen({
    super.key,
    required this.order,
    required this.distributorName,
    this.salesRepName,
  });

  final Map<String, dynamic> order;
  final String distributorName;
  final String? salesRepName;

  @override
  Widget build(BuildContext context) {
    final invoiceNo = asString(order['invoice_number']).isNotEmpty
        ? asString(order['invoice_number'])
        : asString(order['order_number'], 'Invoice');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(invoiceNo, style: BeeTypography.heading(size: 16)),
            Text(
              asString(order['shop_name'], 'Delivery Invoice'),
              style: BeeTypography.body(size: 11.5, color: BeeColors.textSecondary),
            ),
          ],
        ),
      ),
      body: PdfPreview(
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        pdfFileName: '$invoiceNo.pdf',
        loadingWidget: const Center(
          child: CircularProgressIndicator(color: BeeColors.navy),
        ),
        build: (_) => SalesRepInvoicePdf.buildDeliveryInvoicePdf(
          order,
          distributorName: distributorName,
          salesRepName: salesRepName,
        ),
      ),
    );
  }
}
