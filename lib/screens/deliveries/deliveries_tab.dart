import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/salesrep_api.dart';
import '../../core/theme/bee2bix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/barcode_scanner_sheet.dart';
import '../../widgets/bee2bix_widgets.dart';
import '../payments/payments_tab.dart';

/// Shared helper to confirm delivery for a specific assigned order via 6-digit OTP dialog.
Future<bool> showDeliveryOtpDialog(
  BuildContext context, {
  required Map<String, dynamic> order,
}) async {
  final otpCtrl = TextEditingController();
  bool submitting = false;
  String? errorText;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlgState) => AlertDialog(
        backgroundColor: BeeColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: BeeColors.honeySoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: BeeColors.honey),
              ),
              child: Text(
                'CONFIRM HANDOVER',
                style: BeeTypography.heading(
                  size: 10,
                  color: BeeColors.honeyDark,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(asString(order['order_number']), style: BeeTypography.heading(size: 18)),
            Text(
              '${asString(order['shop_name'])} • ${formatLkr(asDouble(order['total_amount']))}',
              style: BeeTypography.body(size: 12, color: BeeColors.textSecondary),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ask the Shop Owner for the 6-digit Delivery OTP shown in their portal/app.',
              style: BeeTypography.body(size: 12.5, color: BeeColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: otpCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: BeeTypography.heading(size: 24, letterSpacing: 6),
              decoration: InputDecoration(
                counterText: '',
                hintText: '000000',
                errorText: errorText,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: submitting ? null : () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: submitting
                ? null
                : () async {
                    final code = otpCtrl.text.trim();
                    if (code.length < 4) {
                      setDlgState(() => errorText = 'Enter the 6-digit Delivery OTP.');
                      return;
                    }
                    setDlgState(() {
                      submitting = true;
                      errorText = null;
                    });
                    try {
                      final res = await SalesRepApi.instance.confirmDelivery(
                        asInt(order['id']),
                        otpOrQr: code,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx, true);
                      if (context.mounted) {
                        showBeeSnack(
                          context,
                          asString(res['message'], 'Delivery confirmed & synced to shop stock!'),
                        );
                      }
                    } catch (e) {
                      if (!ctx.mounted) return;
                      setDlgState(() {
                        submitting = false;
                        errorText = e.toString();
                      });
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: BeeColors.emerald,
              foregroundColor: Colors.white,
            ),
            child: submitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Verify & Deliver'),
          ),
        ],
      ),
    ),
  );

  return ok == true;
}

/// Shared helper to scan a Shop Owner's Delivery QR code for a specific assigned order.
Future<bool> scanQrForSpecificOrder(
  BuildContext context, {
  required Map<String, dynamic> order,
}) async {
  final scanned = await openCameraScanner(
    context,
    title: 'Scan QR • ${asString(order['order_number'])}',
    hint: 'Scan the Shop Owner Delivery QR code for ${asString(order['shop_name'])}',
  );
  if (scanned == null || scanned.trim().isEmpty || !context.mounted) return false;

  try {
    final res = await SalesRepApi.instance.confirmDelivery(
      asInt(order['id']),
      otpOrQr: scanned,
    );
    if (!context.mounted) return false;
    showBeeSnack(
      context,
      asString(res['message'], 'Delivery verified via QR & synced to shop inventory!'),
    );
    return true;
  } catch (e) {
    if (!context.mounted) return false;
    showBeeSnack(context, e.toString(), isError: true);
    return false;
  }
}

class DeliveriesTab extends StatefulWidget {
  const DeliveriesTab({
    super.key,
    required this.onViewInvoice,
    required this.onGlobalScanQr,
    required this.onDataChanged,
  });

  final void Function(Map<String, dynamic> order) onViewInvoice;
  final VoidCallback onGlobalScanQr;
  final VoidCallback onDataChanged;

  @override
  State<DeliveriesTab> createState() => DeliveriesTabState();
}

class DeliveriesTabState extends State<DeliveriesTab> {
  bool _loading = true;
  String? _error;
  String _statusFilter = 'out_for_delivery';
  String _periodFilter = 'all';
  DateTimeRange? _customRange;
  String _search = '';
  List<Map<String, dynamic>> _orders = [];

  static const _filters = [
    ('out_for_delivery', 'Out for Delivery'),
    ('all', 'All Assigned'),
    ('delivered', 'Delivered'),
    ('ready_for_delivery', 'Ready'),
  ];

  Future<void> _pickCustomRange() async {
    final picked = await pickBeeDateRange(
      context,
      initialRange: _customRange,
      helpText: 'Filter Deliveries by Date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _customRange = picked;
      _periodFilter = 'custom';
    });
    refresh();
  }

  @override
  void initState() {
    super.initState();
    refresh();
  }

  void setFilter(String status, {String? period}) {
    setState(() {
      _statusFilter = status;
      if (period != null) {
        _periodFilter = period;
      }
    });
    refresh();
  }

  Future<void> refresh() async {
    if (_orders.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final fmt = DateFormat('yyyy-MM-dd');
      final res = await SalesRepApi.instance.orders(
        status: _statusFilter,
        period: _periodFilter,
        from: _periodFilter == 'custom' && _customRange != null
            ? fmt.format(_customRange!.start)
            : null,
        to: _periodFilter == 'custom' && _customRange != null
            ? fmt.format(_customRange!.end)
            : null,
      );
      if (!mounted) return;
      setState(() {
        _orders = asMapList(res['orders']);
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

  Future<void> _collectPayment(Map<String, dynamic> order) async {
    final method = asString(order['payment_method']) == 'cod' ? 'cash' : 'bank_transfer';
    final ok = await showRecordShopPaymentModal(
      context,
      initialShopId: asInt(order['shop_id']),
      initialShopName: asString(order['shop_name']),
      initialOrderId: asInt(order['id']),
      initialOrderNumber: asString(order['order_number']),
      initialAmount: asDouble(order['total_amount']),
      initialMethod: method,
    );
    if (ok) {
      widget.onDataChanged();
      refresh();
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
    final q = _search.trim().toLowerCase();
    final filtered = _orders.where((o) {
      final orderDate = parseAnyDate(
        asString(o['status']) == 'delivered' && asString(o['delivered_at']).isNotEmpty
            ? o['delivered_at']
            : o['created_at'],
      );
      if (!matchesTimePeriod(orderDate, _periodFilter, _customRange)) {
        return false;
      }
      if (q.isEmpty) return true;
      return asString(o['order_number']).toLowerCase().contains(q) ||
          asString(o['invoice_number']).toLowerCase().contains(q) ||
          asString(o['shop_name']).toLowerCase().contains(q) ||
          asString(o['shop_location']).toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        // Top Search + Filter Bar
        Container(
          color: BeeColors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: const InputDecoration(
                        hintText: 'Search order no, shop, or location...',
                        prefixIcon: Icon(Icons.search_rounded, size: 20),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: widget.onGlobalScanQr,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BeeColors.honey,
                        foregroundColor: BeeColors.navyDark,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
                      label: Text(
                        'Scan QR',
                        style: BeeTypography.heading(size: 12.5, color: BeeColors.navyDark),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: _filters.map((f) {
                    final sel = _statusFilter == f.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(
                          f.$2,
                          style: BeeTypography.body(
                            size: 12,
                            weight: FontWeight.w600,
                            color: sel ? Colors.white : BeeColors.navy,
                          ),
                        ),
                        selected: sel,
                        selectedColor: BeeColors.navy,
                        backgroundColor: BeeColors.surface,
                        onSelected: (_) {
                          setState(() => _statusFilter = f.$1);
                          refresh();
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: beeTimePeriods.map((p) {
                    final sel = _periodFilter == p.$1;
                    final isCustom = p.$1 == 'custom';
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        avatar: isCustom
                            ? Icon(
                                Icons.date_range_rounded,
                                size: 14,
                                color: sel ? BeeColors.navyDark : BeeColors.navy,
                              )
                            : null,
                        label: Text(
                          p.$2,
                          style: BeeTypography.body(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: sel ? BeeColors.navyDark : BeeColors.textSecondary,
                          ),
                        ),
                        selected: sel,
                        selectedColor: BeeColors.honey,
                        backgroundColor: BeeColors.surface,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) {
                          if (isCustom) {
                            _pickCustomRange();
                          } else {
                            setState(() => _periodFilter = p.$1);
                            refresh();
                          }
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (_periodFilter == 'custom' && _customRange != null) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickCustomRange,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: BeeColors.honeySoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: BeeColors.honey),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            size: 13, color: BeeColors.navyDark),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${DateFormat('MMM d, yyyy').format(_customRange!.start)}  –  ${DateFormat('MMM d, yyyy').format(_customRange!.end)}',
                            style: BeeTypography.heading(size: 11.5, color: BeeColors.navyDark),
                          ),
                        ),
                        Text(
                          'Change',
                          style: BeeTypography.body(
                            size: 11,
                            weight: FontWeight.w700,
                            color: BeeColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Orders List
        Expanded(
          child: _loading && _orders.isEmpty
              ? const Center(child: CircularProgressIndicator(color: BeeColors.navy))
              : _error != null && _orders.isEmpty
                  ? ErrorRetryView(message: _error!, onRetry: refresh)
                  : RefreshIndicator(
                      color: BeeColors.navy,
                      onRefresh: refresh,
                      child: filtered.isEmpty
                          ? ListView(
                              children: [
                                EmptyStateView(
                                  icon: Icons.local_shipping_outlined,
                                  title: _statusFilter == 'out_for_delivery'
                                      ? 'No active lorry deliveries'
                                      : 'No assigned orders found',
                                  subtitle: _statusFilter == 'out_for_delivery'
                                      ? 'All your assigned deliveries have been completed. Pull down to refresh for new dispatches.'
                                      : 'Try switching the status filter or clearing the search box.',
                                  actionLabel: _statusFilter != 'all' ? 'View All Assigned' : null,
                                  onAction: _statusFilter != 'all'
                                      ? () => setFilter('all')
                                      : null,
                                ),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                              itemCount: filtered.length,
                              itemBuilder: (context, idx) {
                                final order = filtered[idx];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _DeliveryOrderCard(
                                    order: order,
                                    onScanQr: () => _confirmViaQr(order),
                                    onEnterOtp: () => _confirmViaOtp(order),
                                    onCollectPayment: () => _collectPayment(order),
                                    onViewInvoice: () => widget.onViewInvoice(order),
                                  ),
                                );
                              },
                            ),
                    ),
        ),
      ],
    );
  }
}

class _DeliveryOrderCard extends StatefulWidget {
  const _DeliveryOrderCard({
    required this.order,
    required this.onScanQr,
    required this.onEnterOtp,
    required this.onCollectPayment,
    required this.onViewInvoice,
  });

  final Map<String, dynamic> order;
  final VoidCallback onScanQr;
  final VoidCallback onEnterOtp;
  final VoidCallback onCollectPayment;
  final VoidCallback onViewInvoice;

  @override
  State<_DeliveryOrderCard> createState() => _DeliveryOrderCardState();
}

class _DeliveryOrderCardState extends State<_DeliveryOrderCard> {
  bool _expanded = false;

  Future<void> _callShop(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'\s+'), ''));
    try {
      final launched = await launchUrl(uri);
      if (!launched && mounted) {
        await Clipboard.setData(ClipboardData(text: phone));
        if (mounted) showBeeSnack(context, 'Copied shop phone: $phone');
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: phone));
      if (mounted) showBeeSnack(context, 'Copied shop phone: $phone');
    }
  }

  Future<void> _openMaps(String shopName, String location) async {
    final query = Uri.encodeComponent('$shopName, $location');
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        await Clipboard.setData(ClipboardData(text: location));
        if (mounted) showBeeSnack(context, 'Copied address: $location');
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: location));
      if (mounted) showBeeSnack(context, 'Copied address: $location');
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final status = asString(o['status']);
    final isOut = status == 'out_for_delivery';
    final items = asMapList(o['items']);
    final phone = asString(o['shop_contact']);
    final location = asString(o['shop_location']);
    final invoiceNo = asString(o['invoice_number']);

    return BeeCard(
      padding: const EdgeInsets.all(14),
      borderColor: isOut ? BeeColors.honey : BeeColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asString(o['order_number']),
                      style: BeeTypography.heading(size: 15.5),
                    ),
                    if (invoiceNo.isNotEmpty)
                      Text(
                        'Invoice: $invoiceNo',
                        style: BeeTypography.body(size: 11, color: BeeColors.textMuted),
                      ),
                  ],
                ),
              ),
              StatusBadge(status: status),
            ],
          ),

          const SizedBox(height: 10),

          // Shop Details Box
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: BeeColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.storefront_rounded, size: 16, color: BeeColors.navy),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        asString(o['shop_name'], 'Retail Shop'),
                        style: BeeTypography.heading(size: 14),
                      ),
                    ),
                    StatusBadge(
                      status: asString(o['payment_status']),
                      label:
                          '${asString(o['payment_method']).toUpperCase()} • ${asString(o['payment_status']).toUpperCase()}',
                    ),
                  ],
                ),
                if (location.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () => _openMaps(asString(o['shop_name']), location),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on_rounded, size: 15, color: BeeColors.rose),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            location,
                            style: BeeTypography.body(
                              size: 12,
                              color: BeeColors.navyLight,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Maps →',
                          style: BeeTypography.heading(size: 10.5, color: BeeColors.sky),
                        ),
                      ],
                    ),
                  ),
                ],
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _callShop(phone),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.call_rounded, size: 15, color: BeeColors.emerald),
                              const SizedBox(width: 6),
                              Text(
                                'Call $phone',
                                style: BeeTypography.body(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: BeeColors.emerald,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: phone));
                          showBeeSnack(context, 'Copied shop phone: $phone');
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.copy_rounded, size: 14, color: BeeColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Total + Expand Items Toggle
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${items.length} product(s)',
                        style: BeeTypography.body(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: BeeColors.navyLight,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                        size: 18,
                        color: BeeColors.navyLight,
                      ),
                    ],
                  ),
                ),
              ),
              Text(
                formatLkr(asDouble(o['total_amount'])),
                style: BeeTypography.heading(size: 16, color: BeeColors.navy),
              ),
            ],
          ),

          if (_expanded && items.isNotEmpty) ...[
            const Divider(height: 16),
            ...items.map((it) => Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${asString(it['product_name'])} × ${formatQty(asDouble(it['quantity']))}',
                          style: BeeTypography.body(size: 12.5),
                        ),
                      ),
                      Text(
                        formatLkr(asDouble(it['line_total'])),
                        style: BeeTypography.body(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: BeeColors.navy,
                        ),
                      ),
                    ],
                  ),
                )),
          ],

          const SizedBox(height: 12),

          // Action Buttons
          if (isOut) ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: widget.onScanQr,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BeeColors.navy,
                      foregroundColor: BeeColors.honey,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 17),
                    label: Text(
                      'Scan QR',
                      style: BeeTypography.heading(size: 12.5, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: widget.onEnterOtp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BeeColors.emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    icon: const Icon(Icons.pin_outlined, size: 17),
                    label: Text(
                      'Enter OTP',
                      style: BeeTypography.heading(size: 12.5, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'View Invoice PDF',
                  onPressed: widget.onViewInvoice,
                  style: IconButton.styleFrom(
                    backgroundColor: BeeColors.surface,
                    side: const BorderSide(color: BeeColors.border),
                  ),
                  icon: const Icon(Icons.description_outlined, size: 20, color: BeeColors.navy),
                ),
              ],
            ),
            if (asString(o['payment_status']) != 'paid') ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: widget.onCollectPayment,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BeeColors.navy,
                    backgroundColor: BeeColors.honeySoft,
                    side: const BorderSide(color: BeeColors.honey),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  icon: const Icon(Icons.payments_outlined, size: 16, color: BeeColors.navyDark),
                  label: Text(
                    asString(o['payment_method']) == 'cod'
                        ? 'Collect COD Cash (${formatLkr(asDouble(o['total_amount']), compact: true)})'
                        : 'Record Shop Payment',
                    style: BeeTypography.heading(size: 12, color: BeeColors.navyDark),
                  ),
                ),
              ),
            ],
          ] else
            Row(
              children: [
                Expanded(
                  child: Text(
                    status == 'delivered' && asString(o['delivered_at']).isNotEmpty
                        ? 'Delivered: ${formatIsoDate(o['delivered_at'])}'
                        : 'Created: ${formatIsoDate(o['created_at'])}',
                    style: BeeTypography.body(size: 11.5, color: BeeColors.textMuted),
                  ),
                ),
                if (asString(o['payment_status']) != 'paid' && status != 'cancelled') ...[
                  OutlinedButton.icon(
                    onPressed: widget.onCollectPayment,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: BeeColors.honeySoft,
                      side: const BorderSide(color: BeeColors.honey),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      minimumSize: Size.zero,
                    ),
                    icon: const Icon(Icons.payments_outlined, size: 14, color: BeeColors.navyDark),
                    label: Text(
                      'Collect',
                      style: BeeTypography.heading(size: 11.5, color: BeeColors.navyDark),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                OutlinedButton.icon(
                  onPressed: widget.onViewInvoice,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    minimumSize: Size.zero,
                  ),
                  icon: const Icon(Icons.description_outlined, size: 15),
                  label: Text('Invoice', style: BeeTypography.heading(size: 11.5)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
