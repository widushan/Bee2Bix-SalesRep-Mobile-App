import 'package:flutter/material.dart';

import '../../core/api/salesrep_api.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/theme/bee2bix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/bee2bix_widgets.dart';
import '../deliveries/deliveries_tab.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({
    super.key,
    required this.authController,
    required this.onOpenTab,
    required this.onScanDeliveryQr,
    required this.onViewInvoice,
    required this.onDataChanged,
  });

  final AuthController authController;
  final void Function(
    int index, {
    String? deliveriesFilter,
    String? deliveriesPeriod,
    String? paymentsFilter,
  }) onOpenTab;
  final VoidCallback onScanDeliveryQr;
  final void Function(Map<String, dynamic> order) onViewInvoice;
  final VoidCallback onDataChanged;

  @override
  State<DashboardTab> createState() => DashboardTabState();
}

class DashboardTabState extends State<DashboardTab> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _dash = {};
  List<Map<String, dynamic>> _activeDeliveries = [];
  List<Map<String, dynamic>> _pendingPayments = [];
  int _totalDeliveredCount = 0;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    if (_dash.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        SalesRepApi.instance.dashboard(),
        SalesRepApi.instance.orders(status: 'out_for_delivery'),
        SalesRepApi.instance.shopPayments(status: 'pending'),
        SalesRepApi.instance.orders(status: 'delivered'),
      ]);
      if (!mounted) return;
      final dashSummary = asMap(results[0]['summary']);
      final deliveredOrders = asMapList(results[3]['orders']);
      setState(() {
        _dash = results[0];
        _activeDeliveries = asMapList(results[1]['orders']);
        _pendingPayments = asMapList(results[2]['payments']);
        _totalDeliveredCount = dashSummary.containsKey('total_delivered')
            ? asInt(dashSummary['total_delivered'])
            : deliveredOrders.length;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _confirmViaQr(Map<String, dynamic> order) async {
    final ok = await scanQrForSpecificOrder(context, order: order);
    if (ok) {
      widget.onDataChanged();
      refresh();
    }
  }

  Future<void> _confirmViaOtp(Map<String, dynamic> order) async {
    final ok = await showDeliveryOtpDialog(context, order: order);
    if (ok) {
      widget.onDataChanged();
      refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _dash.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: BeeColors.navy));
    }

    if (_error != null && _dash.isEmpty) {
      return ErrorRetryView(message: _error!, onRetry: refresh);
    }

    final summary = asMap(_dash['summary']);
    final dist = asMap(_dash['distributor']);
    final outCount = asInt(summary['out_for_delivery']);
    final deliveredToday = asInt(summary['delivered_today']);
    final pendingPayments = asInt(summary['pending_payments']);
    final inStockCount = asInt(summary['in_stock_products']);

    return RefreshIndicator(
      color: BeeColors.navy,
      backgroundColor: BeeColors.white,
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          // Field Route Command Banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [BeeColors.navyDark, BeeColors.navy, BeeColors.navyLight],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: BeeColors.honey.withValues(alpha: 0.75), width: 1.3),
              boxShadow: [
                BoxShadow(
                  color: BeeColors.navy.withValues(alpha: 0.16),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: BeeColors.honey,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'LIVE ROUTE DISPATCH',
                        style: BeeTypography.heading(
                          size: 10,
                          color: BeeColors.navyDark,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      asString(dist['business_name'], widget.authController.user?.displayDistributor ?? ''),
                      style: BeeTypography.body(size: 11.5, color: BeeColors.honeyLight, weight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  outCount > 0
                      ? '$outCount Delivery Stop${outCount == 1 ? '' : 's'} Ready on Your Route'
                      : 'All Assigned Deliveries Completed!',
                  style: BeeTypography.heading(size: 19, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  outCount > 0
                      ? 'Scan the Shop Owner Delivery QR code or enter their 6-digit OTP upon handover.'
                      : 'You will get an instant chime alert when your distributor dispatches a new order to you.',
                  style: BeeTypography.body(
                    size: 12,
                    color: BeeColors.lightGrey.withValues(alpha: 0.9),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: widget.onScanDeliveryQr,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: BeeColors.honey,
                          foregroundColor: BeeColors.navyDark,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
                        label: Text(
                          'Scan Delivery QR',
                          style: BeeTypography.heading(size: 13.5, color: BeeColors.navyDark),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => widget.onOpenTab(1, deliveriesFilter: 'out_for_delivery'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.list_alt_rounded, size: 18),
                      label: Text('Route', style: BeeTypography.heading(size: 13, color: Colors.white)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 2x2 KPI Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.24,
            children: [
              KpiTile(
                label: 'Out for Delivery',
                value: '$outCount Stops',
                subtitle: 'Active lorry orders',
                valueColor: outCount > 0 ? BeeColors.amber : BeeColors.navy,
                icon: Icons.local_shipping_rounded,
                iconBg: BeeColors.honeySoft,
                iconColor: BeeColors.honeyDark,
                onTap: () => widget.onOpenTab(1, deliveriesFilter: 'out_for_delivery'),
              ),
              KpiTile(
                label: 'Delivered Today',
                value: '$deliveredToday Done',
                secondaryLabel: 'Total: $_totalDeliveredCount Deliveries',
                subtitle: 'Verified handovers',
                valueColor: BeeColors.emerald,
                icon: Icons.check_circle_rounded,
                iconBg: BeeColors.emeraldSoft,
                iconColor: BeeColors.emerald,
                onTap: () => widget.onOpenTab(
                  1,
                  deliveriesFilter: 'delivered',
                  deliveriesPeriod: 'today',
                ),
              ),
              KpiTile(
                label: 'Pending Slips',
                value: '$pendingPayments Slips',
                subtitle: 'Waiting approval',
                valueColor: pendingPayments > 0 ? BeeColors.rose : BeeColors.navy,
                icon: Icons.payments_rounded,
                iconBg: pendingPayments > 0 ? BeeColors.roseSoft : BeeColors.lightGrey,
                iconColor: pendingPayments > 0 ? BeeColors.rose : BeeColors.navy,
                onTap: () => widget.onOpenTab(2, paymentsFilter: 'pending'),
              ),
              KpiTile(
                label: 'In-Stock SKUs',
                value: '$inStockCount Items',
                subtitle: 'Warehouse catalog',
                valueColor: BeeColors.navy,
                icon: Icons.inventory_2_rounded,
                iconBg: BeeColors.skySoft,
                iconColor: BeeColors.sky,
                onTap: () => widget.onOpenTab(3),
              ),
            ],
          ),

          // Active Delivery Stops Preview
          const SizedBox(height: 22),
          SectionHeader(
            title: 'Active Delivery Stops (${_activeDeliveries.length})',
            actionLabel: 'See All',
            onAction: () => widget.onOpenTab(1, deliveriesFilter: 'out_for_delivery'),
          ),
          const SizedBox(height: 10),
          if (_activeDeliveries.isEmpty)
            BeeCard(
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: BeeColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.task_alt_rounded, color: BeeColors.emerald),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No pending deliveries on your lorry right now. Pull down to check for new dispatches.',
                      style: BeeTypography.body(size: 12.5, color: BeeColors.textSecondary),
                    ),
                  ),
                ],
              ),
            )
          else
            ..._activeDeliveries.take(4).map((o) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BeeCard(
                    padding: const EdgeInsets.all(14),
                    borderColor: BeeColors.honey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${asString(o['order_number'])} • ${asString(o['shop_name'])}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: BeeTypography.heading(size: 14.5),
                              ),
                            ),
                            StatusBadge(status: asString(o['payment_method'])),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${asString(o['shop_location'], 'Retail Shop')} • ${formatLkr(asDouble(o['total_amount']))}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BeeTypography.body(size: 12, color: BeeColors.textSecondary),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _confirmViaQr(o),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: BeeColors.navy,
                                  foregroundColor: BeeColors.honey,
                                  padding: const EdgeInsets.symmetric(vertical: 9),
                                ),
                                icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
                                label: Text(
                                  'Scan QR',
                                  style: BeeTypography.heading(size: 12, color: Colors.white),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _confirmViaOtp(o),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: BeeColors.emerald,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 9),
                                ),
                                icon: const Icon(Icons.pin_outlined, size: 16),
                                label: Text(
                                  'Enter OTP',
                                  style: BeeTypography.heading(size: 12, color: Colors.white),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Invoice PDF',
                              onPressed: () => widget.onViewInvoice(o),
                              style: IconButton.styleFrom(
                                backgroundColor: BeeColors.surface,
                                side: const BorderSide(color: BeeColors.border),
                              ),
                              icon: const Icon(Icons.description_outlined,
                                  size: 18, color: BeeColors.navy),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),

          // Pending Shop Payments Preview
          if (_pendingPayments.isNotEmpty) ...[
            const SizedBox(height: 14),
            SectionHeader(
              title: 'Pending Payment Slips (${_pendingPayments.length})',
              actionLabel: 'Review All',
              onAction: () => widget.onOpenTab(2, paymentsFilter: 'pending'),
            ),
            const SizedBox(height: 10),
            ..._pendingPayments.take(3).map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: BeeCard(
                    padding: const EdgeInsets.all(12),
                    onTap: () => widget.onOpenTab(2, paymentsFilter: 'pending'),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: BeeColors.amberSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.receipt_long_rounded,
                              color: BeeColors.amber, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                asString(p['shop_name'], 'Retail Shop'),
                                style: BeeTypography.heading(size: 14),
                              ),
                              Text(
                                '${asString(p['payment_reference'])} • ${humanizeStatus(asString(p['payment_method']))}',
                                style: BeeTypography.body(size: 11.5, color: BeeColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              formatLkr(asDouble(p['amount']), compact: true),
                              style: BeeTypography.heading(size: 14, color: BeeColors.navy),
                            ),
                            Text(
                              'Review →',
                              style: BeeTypography.body(
                                size: 11,
                                weight: FontWeight.w700,
                                color: BeeColors.amber,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}
