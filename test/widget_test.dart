import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bee2bix_salesrep_mobile_app/core/auth/auth_controller.dart';
import 'package:bee2bix_salesrep_mobile_app/core/utils/formatters.dart';
import 'package:bee2bix_salesrep_mobile_app/core/utils/invoice_pdf.dart';
import 'package:bee2bix_salesrep_mobile_app/main.dart';

void main() {
  testWidgets('SalesRep Landing page shows Bee2Bix branding and navigates to SalesRep Login',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = AuthController();
    await controller.initialize();

    await tester.pumpWidget(Bee2BixSalesRepApp(authController: controller));
    await tester.pumpAndSettle();

    expect(find.text('FIELD SALES & DELIVERY COMPANION'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Route Deliveries'), findsOneWidget);
    expect(find.text('QR & OTP Verify'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('SALES REP LOGIN'), findsOneWidget);
    expect(find.text('Sign In to Sales Rep Portal'), findsOneWidget);
  });

  test('parseDeliveryQrOrOtp extracts order number and OTP from Bee2Bix QR payload', () {
    final parsed = parseDeliveryQrOrOtp('BEE2BIX-DELIVERY|ORD-261225-0014|482910');
    expect(parsed.orderNumber, 'ORD-261225-0014');
    expect(parsed.otp, '482910');

    final rawOtp = parseDeliveryQrOrOtp('912345');
    expect(rawOtp.orderNumber, isNull);
    expect(rawOtp.otp, '912345');
  });

  test('SalesRep Delivery Invoice PDF generates valid PDF bytes', () async {
    TestWidgetsFlutterBinding.ensureInitialized();

    final pdfBytes = await SalesRepInvoicePdf.buildDeliveryInvoicePdf(
      {
        'invoice_number': 'INV-261225-0014',
        'order_number': 'ORD-261225-0014',
        'shop_name': 'Jude Grocery Mart',
        'shop_contact': '0775612000',
        'shop_location': 'Welipennagahamulla',
        'payment_method': 'cod',
        'payment_status': 'unpaid',
        'status': 'out_for_delivery',
        'subtotal': 12500.0,
        'discount_total': 0.0,
        'total_amount': 12500.0,
        'created_at': '2026-12-25T10:30:00+05:30',
        'items': [
          {
            'product_name': 'Araliya Nadu White Rice 5Kg',
            'quantity': 10,
            'unit_price': 1250.0,
            'discount_percentage': 0,
            'line_total': 12500.0,
          },
        ],
      },
      distributorName: 'Go Cart',
      salesRepName: 'Imasha Sandaruwan',
    );

    expect(pdfBytes.length, greaterThan(500));
    expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');
  });
}
