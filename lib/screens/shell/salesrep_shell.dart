import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/salesrep_api.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/theme/bee2bix_theme.dart';
import '../../core/utils/alert_sound.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/barcode_scanner_sheet.dart';
import '../../widgets/bee2bix_widgets.dart';
import '../dashboard/dashboard_tab.dart';
import '../deliveries/deliveries_tab.dart';
import '../payments/payments_tab.dart';
import '../profile/profile_tab.dart';
import '../shared/invoice_preview_screen.dart';
import '../stock/stock_tab.dart';

class SalesRepShell extends StatefulWidget {
  const SalesRepShell({super.key, required this.authController});

  final AuthController authController;

  @override
  State<SalesRepShell> createState() => _SalesRepShellState();
}

class _SalesRepShellState extends State<SalesRepShell> {
  int _currentIndex = 0;

  final _dashboardKey = GlobalKey<DashboardTabState>();
  final _deliveriesKey = GlobalKey<DeliveriesTabState>();
  final _paymentsKey = GlobalKey<PaymentsTabState>();
  final _stockKey = GlobalKey<StockTabState>();

  Timer? _pulseTimer;
  Set<int> _knownOutForDeliveryIds = {};
  Set<int> _knownPendingPaymentIds = {};
  bool _pulseInitialized = false;
  int _outForDeliveryCount = 0;
  int _pendingPaymentsCount = 0;
  bool _soundEnabled = true;

  @override
  void initState() {
    super.initState();
    _pollRoutePulse();
    _pulseTimer = Timer.periodic(const Duration(seconds: 20), (_) => _pollRoutePulse());
  }

  @override
  void dispose() {
    _pulseTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollRoutePulse() async {
    try {
      final results = await Future.wait([
        SalesRepApi.instance.orders(status: 'out_for_delivery'),
        SalesRepApi.instance.shopPayments(status: 'pending'),
      ]);
      if (!mounted) return;

      final outOrders = asMapList(results[0]['orders']);
      final pendingPayments = asMapList(results[1]['payments']);
      final currentOrderIds = outOrders.map((o) => asInt(o['id'])).toSet();
      final currentPayIds = pendingPayments.map((p) => asInt(p['id'])).toSet();

      if (_pulseInitialized) {
        final newOrderIds = currentOrderIds.difference(_knownOutForDeliveryIds);
        final newPayIds = currentPayIds.difference(_knownPendingPaymentIds);

        if (newOrderIds.isNotEmpty) {
          final latest = outOrders.firstWhere(
            (o) => newOrderIds.contains(asInt(o['id'])),
            orElse: () => outOrders.first,
          );
          BeeAlertSound.playDispatchChime();
          showBeeSnack(
            context,
            'New delivery assigned: ${asString(latest['order_number'])} (${asString(latest['shop_name'])})',
          );
          _refreshAllTabs();
        } else if (newPayIds.isNotEmpty) {
          final latestPay = pendingPayments.firstWhere(
            (p) => newPayIds.contains(asInt(p['id'])),
            orElse: () => pendingPayments.first,
          );
          BeeAlertSound.playDispatchChime();
          showBeeSnack(
            context,
            'New payment slip from ${asString(latestPay['shop_name'])} (${formatLkr(asDouble(latestPay['amount']), compact: true)})',
          );
          _refreshAllTabs();
        }
      }

      setState(() {
        _knownOutForDeliveryIds = currentOrderIds;
        _knownPendingPaymentIds = currentPayIds;
        _pulseInitialized = true;
        _outForDeliveryCount = outOrders.length;
        _pendingPaymentsCount = pendingPayments.length;
      });
    } catch (_) {}
  }

  void _refreshAllTabs() {
    _dashboardKey.currentState?.refresh();
    _deliveriesKey.currentState?.refresh();
    _paymentsKey.currentState?.refresh();
    _stockKey.currentState?.refresh();
    _pollRoutePulse();
  }

  void _openTab(
    int index, {
    String? deliveriesFilter,
    String? deliveriesPeriod,
    String? paymentsFilter,
  }) {
    setState(() => _currentIndex = index);
    if (index == 1 && deliveriesFilter != null) {
      _deliveriesKey.currentState?.setFilter(
        deliveriesFilter,
        period: deliveriesPeriod ?? 'all',
      );
    }
    if (index == 2 && paymentsFilter != null) {
      _paymentsKey.currentState?.setFilter(paymentsFilter);
    }
  }

  void _openInvoice(Map<String, dynamic> order) {
    final user = widget.authController.user;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvoicePreviewScreen(
          order: order,
          distributorName: user?.displayDistributor ?? 'Bee2Bix Distributor',
          salesRepName: user?.name,
        ),
      ),
    );
  }

  /// Global 1-Tap Delivery QR Scanner: scans Shop Owner's Delivery QR
  /// ("BEE2BIX-DELIVERY|ORD-...|123456"), matches the assigned order, and confirms delivery!
  Future<void> _scanAndConfirmAnyDelivery() async {
    final scanned = await openCameraScanner(
      context,
      title: 'Scan Shop Delivery QR',
      hint: 'Scan the Shop Owner Delivery QR code to confirm handover instantly',
    );
    if (scanned == null || scanned.trim().isEmpty || !mounted) return;

    final parsed = parseDeliveryQrOrOtp(scanned);
    try {
      final res = await SalesRepApi.instance.orders(status: 'out_for_delivery');
      final activeOrders = asMapList(res['orders']);

      if (activeOrders.isEmpty) {
        if (!mounted) return;
        showBeeSnack(context, 'No Out for Delivery orders assigned to you right now.', isError: true);
        return;
      }

      Map<String, dynamic>? matched;
      if (parsed.orderNumber != null && parsed.orderNumber!.isNotEmpty) {
        matched = activeOrders
            .where((o) =>
                asString(o['order_number']).toLowerCase() ==
                parsed.orderNumber!.toLowerCase())
            .firstOrNull;
      } else if (activeOrders.length == 1) {
        matched = activeOrders.first;
      }

      if (matched == null) {
        if (!mounted) return;
        showBeeSnack(
          context,
          parsed.orderNumber != null
              ? 'Order ${parsed.orderNumber} is not in your active Out for Delivery stops.'
              : 'Could not identify order from QR. Open the order card and tap Scan QR.',
          isError: true,
        );
        return;
      }

      final confirmRes = await SalesRepApi.instance.confirmDelivery(
        asInt(matched['id']),
        otpOrQr: scanned,
      );
      if (!mounted) return;
      showBeeSnack(
        context,
        asString(confirmRes['message'], 'Delivery confirmed & synced to shop inventory!'),
      );
      _refreshAllTabs();
    } catch (e) {
      if (!mounted) return;
      showBeeSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authController.user;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: BeeColors.white,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 14,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: BeeColors.navy,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.local_shipping_rounded, color: BeeColors.honey, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.name ?? 'Sales Representative',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BeeTypography.heading(size: 15.5, weight: FontWeight.w800),
                  ),
                  Text(
                    '${user?.displayDistributor ?? 'Distributor'} • Sales Rep',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BeeTypography.body(size: 11, color: BeeColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _soundEnabled ? 'Mute Dispatch Alerts' : 'Enable Dispatch Alerts',
            onPressed: () {
              setState(() {
                _soundEnabled = !_soundEnabled;
                BeeAlertSound.enabled = _soundEnabled;
              });
              if (_soundEnabled) {
                BeeAlertSound.playDispatchChime(force: true);
                showBeeSnack(context, 'Dispatch sound alerts ON');
              } else {
                showBeeSnack(context, 'Dispatch sound alerts muted');
              }
            },
            icon: Icon(
              _soundEnabled ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
              size: 21,
              color: _soundEnabled ? BeeColors.amber : BeeColors.textMuted,
            ),
          ),
          IconButton(
            tooltip: 'Scan Delivery QR Code',
            onPressed: _scanAndConfirmAnyDelivery,
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: BeeColors.honeySoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: BeeColors.honey),
              ),
              child: const Icon(Icons.qr_code_scanner_rounded, size: 18, color: BeeColors.navyDark),
            ),
          ),
          IconButton(
            tooltip: 'Refresh Data',
            onPressed: _refreshAllTabs,
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardTab(
            key: _dashboardKey,
            authController: widget.authController,
            onOpenTab: _openTab,
            onScanDeliveryQr: _scanAndConfirmAnyDelivery,
            onViewInvoice: _openInvoice,
            onDataChanged: _refreshAllTabs,
          ),
          DeliveriesTab(
            key: _deliveriesKey,
            onViewInvoice: _openInvoice,
            onGlobalScanQr: _scanAndConfirmAnyDelivery,
            onDataChanged: _refreshAllTabs,
          ),
          PaymentsTab(
            key: _paymentsKey,
            onDataChanged: _refreshAllTabs,
          ),
          StockTab(key: _stockKey),
          ProfileTab(
            authController: widget.authController,
            outForDeliveryCount: _outForDeliveryCount,
            pendingPaymentsCount: _pendingPaymentsCount,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: BeeColors.white,
          border: Border(top: BorderSide(color: BeeColors.border)),
        ),
        child: NavigationBar(
          height: 68,
          backgroundColor: BeeColors.white,
          indicatorColor: BeeColors.honeySoft,
          selectedIndex: _currentIndex,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (idx) {
            setState(() => _currentIndex = idx);
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded, color: BeeColors.navy),
              label: 'Home',
            ),
            NavigationDestination(
              icon: _NavBadgeIcon(
                icon: Icons.local_shipping_outlined,
                count: _outForDeliveryCount,
                badgeColor: BeeColors.honey,
                badgeTextColor: BeeColors.navyDark,
              ),
              selectedIcon: _NavBadgeIcon(
                icon: Icons.local_shipping_rounded,
                color: BeeColors.navy,
                count: _outForDeliveryCount,
                badgeColor: BeeColors.honey,
                badgeTextColor: BeeColors.navyDark,
              ),
              label: 'Deliveries',
            ),
            NavigationDestination(
              icon: _NavBadgeIcon(
                icon: Icons.payments_outlined,
                count: _pendingPaymentsCount,
                badgeColor: BeeColors.rose,
                badgeTextColor: Colors.white,
              ),
              selectedIcon: _NavBadgeIcon(
                icon: Icons.payments_rounded,
                color: BeeColors.navy,
                count: _pendingPaymentsCount,
                badgeColor: BeeColors.rose,
                badgeTextColor: Colors.white,
              ),
              label: 'Payments',
            ),
            const NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2_rounded, color: BeeColors.navy),
              label: 'Stock',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: BeeColors.navy),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _NavBadgeIcon extends StatelessWidget {
  const _NavBadgeIcon({
    required this.icon,
    required this.count,
    required this.badgeColor,
    required this.badgeTextColor,
    this.color,
  });

  final IconData icon;
  final int count;
  final Color badgeColor;
  final Color badgeTextColor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return Icon(icon, color: color);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, color: color),
        Positioned(
          right: -8,
          top: -6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              count > 99 ? '99+' : '$count',
              style: BeeTypography.heading(size: 9.5, color: badgeTextColor),
            ),
          ),
        ),
      ],
    );
  }
}
