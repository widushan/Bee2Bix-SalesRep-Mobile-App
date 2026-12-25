import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../core/api/salesrep_api.dart';
import '../../core/theme/bee2bix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/bee2bix_widgets.dart';

/// Reusable bottom sheet allowing Sales Reps to record a Cash / Bank Slip / Cheque
/// payment collected from a retail shop (callable from PaymentsTab OR any Delivery card).
Future<bool> showRecordShopPaymentModal(
  BuildContext context, {
  int? initialShopId,
  String? initialShopName,
  int? initialOrderId,
  String? initialOrderNumber,
  double? initialAmount,
  String initialMethod = 'cash',
}) async {
  List<Map<String, dynamic>> shops = [];
  try {
    final res = await SalesRepApi.instance.shops();
    shops = asMapList(res['shops']);
  } catch (_) {}

  if (shops.isEmpty && initialShopId != null) {
    shops = [
      {
        'id': initialShopId,
        'shop_name': initialShopName ?? 'Retail Shop',
        'credit_balance': initialAmount ?? 0,
      },
    ];
  }

  if (!context.mounted) return false;
  if (shops.isEmpty) {
    showBeeSnack(
      context,
      'Could not load retail shops list. Make sure the latest Bee2Bix server is deployed.',
      isError: true,
    );
    return false;
  }

  int selectedShopId = initialShopId ?? asInt(shops.first['id']);
  if (!shops.any((s) => asInt(s['id']) == selectedShopId)) {
    selectedShopId = asInt(shops.first['id']);
  }

  String method = initialMethod;
  final amountCtrl = TextEditingController(
    text: (initialAmount != null && initialAmount > 0) ? formatQty(initialAmount) : '',
  );
  final dateCtrl = TextEditingController(
    text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
  );
  final refCtrl = TextEditingController();
  final notesCtrl = TextEditingController();

  Uint8List? slipBytes;
  String? slipName;
  bool submitting = false;

  final submitted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: BeeColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.viewInsetsOf(ctx).bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: BeeColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('Record Shop Payment', style: BeeTypography.heading(size: 18)),
              const SizedBox(height: 4),
              Text(
                initialOrderNumber != null
                    ? 'Recording collection linked to order $initialOrderNumber. Shop credit balance updates immediately.'
                    : 'Record COD cash, cheque, or bank deposit collected from a retail shop.',
                style: BeeTypography.body(size: 12, color: BeeColors.textSecondary),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: selectedShopId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Retail Shop *'),
                items: shops
                    .map((s) => DropdownMenuItem<int>(
                          value: asInt(s['id']),
                          child: Text(
                            '${asString(s['shop_name'])}${asDouble(s['credit_balance']) > 0 ? ' (Due: ${formatLkr(asDouble(s['credit_balance']), compact: true)})' : ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: initialOrderId != null
                    ? null
                    : (v) {
                        if (v != null) setModalState(() => selectedShopId = v);
                      },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Amount (LKR) *'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: method,
                      decoration: const InputDecoration(labelText: 'Method *'),
                      items: const [
                        DropdownMenuItem(value: 'cash', child: Text('Cash')),
                        DropdownMenuItem(value: 'bank_transfer', child: Text('Bank Slip')),
                        DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                      ],
                      onChanged: (v) => setModalState(() => method = v ?? 'cash'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: dateCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Payment Date *',
                        hintText: 'YYYY-MM-DD',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: refCtrl,
                      decoration: const InputDecoration(labelText: 'Ref / Slip No'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picker = ImagePicker();
                    final picked = await picker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 80,
                    );
                    if (picked != null) {
                      final bytes = await picked.readAsBytes();
                      setModalState(() {
                        slipBytes = bytes;
                        slipName = picked.name;
                      });
                    }
                  },
                  icon: Icon(
                    slipBytes != null ? Icons.check_circle_rounded : Icons.upload_file_rounded,
                    size: 18,
                    color: slipBytes != null ? BeeColors.emerald : BeeColors.navy,
                  ),
                  label: Text(
                    slipName != null
                        ? 'Attached: $slipName'
                        : 'Attach Bank Slip / Receipt Photo (Optional)',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes (Optional)'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                          if (amt < 1) {
                            showBeeSnack(context, 'Enter a valid amount (minimum LKR 1).',
                                isError: true);
                            return;
                          }
                          setModalState(() => submitting = true);
                          try {
                            final res = await SalesRepApi.instance.recordShopPayment(
                              shopId: selectedShopId,
                              orderId: initialOrderId,
                              amount: amt,
                              paymentMethod: method,
                              paymentDate: dateCtrl.text.trim().isEmpty
                                  ? DateFormat('yyyy-MM-dd').format(DateTime.now())
                                  : dateCtrl.text.trim(),
                              paymentReference: refCtrl.text,
                              notes: notesCtrl.text,
                              bankSlipBytes: slipBytes,
                              bankSlipName: slipName,
                            );
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx, true);
                            if (context.mounted) {
                              showBeeSnack(
                                context,
                                asString(res['message'], 'Payment recorded successfully!'),
                              );
                            }
                          } catch (e) {
                            if (!ctx.mounted) return;
                            setModalState(() => submitting = false);
                            if (context.mounted) {
                              showBeeSnack(context, e.toString(), isError: true);
                            }
                          }
                        },
                  child: submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: BeeColors.honey),
                        )
                      : const Text('Save & Approve Payment'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  return submitted == true;
}

class PaymentsTab extends StatefulWidget {
  const PaymentsTab({super.key, required this.onDataChanged});

  final VoidCallback onDataChanged;

  @override
  State<PaymentsTab> createState() => PaymentsTabState();
}

class PaymentsTabState extends State<PaymentsTab> {
  bool _loading = true;
  String? _error;
  String _statusFilter = 'pending';
  String _periodFilter = 'all';
  DateTimeRange? _customRange;
  List<Map<String, dynamic>> _payments = [];
  int? _processingId;

  static const _filters = [
    ('pending', 'Pending Approval'),
    ('all', 'All Payments'),
    ('approved', 'Approved'),
    ('rejected', 'Rejected'),
  ];

  Future<void> _pickCustomRange() async {
    final picked = await pickBeeDateRange(
      context,
      initialRange: _customRange,
      helpText: 'Filter Payments by Date',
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
      if (period != null) _periodFilter = period;
    });
    refresh();
  }

  Future<void> refresh() async {
    if (_payments.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final fmt = DateFormat('yyyy-MM-dd');
      final res = await SalesRepApi.instance.shopPayments(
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
        _payments = asMapList(res['payments']);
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

  Future<void> _openRecordPayment() async {
    final ok = await showRecordShopPaymentModal(context);
    if (ok) {
      widget.onDataChanged();
      refresh();
    }
  }

  Future<void> _approve(Map<String, dynamic> payment) async {
    final id = asInt(payment['id']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve Shop Payment?'),
        content: Text(
          'Approve ${formatLkr(asDouble(payment['amount']))} from ${asString(payment['shop_name'])} (${asString(payment['payment_reference'])})?\n\nThis will immediately reduce the shop\'s credit balance.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: BeeColors.emerald),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Approve Payment'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _processingId = id);
    try {
      final res = await SalesRepApi.instance.approvePayment(id);
      if (!mounted) return;
      showBeeSnack(context, asString(res['message'], 'Payment approved!'));
      widget.onDataChanged();
      refresh();
    } catch (e) {
      if (!mounted) return;
      showBeeSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  Future<void> _reject(Map<String, dynamic> payment) async {
    final id = asInt(payment['id']);
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Shop Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reject ${formatLkr(asDouble(payment['amount']))} from ${asString(payment['shop_name'])}?',
              style: BeeTypography.body(size: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Reason (Optional)',
                hintText: 'e.g. Slip unreadable / amount mismatch',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: BeeColors.rose),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _processingId = id);
    try {
      final res = await SalesRepApi.instance.rejectPayment(id, notes: noteCtrl.text);
      if (!mounted) return;
      showBeeSnack(context, asString(res['message'], 'Payment rejected.'));
      widget.onDataChanged();
      refresh();
    } catch (e) {
      if (!mounted) return;
      showBeeSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  void _openBankSlipViewer(Map<String, dynamic> payment) {
    final slipUrl = asString(payment['bank_slip_url']);
    if (slipUrl.isEmpty) return;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                color: BeeColors.navyDark,
                child: Row(
                  children: [
                    const Icon(Icons.receipt_long_rounded, color: BeeColors.honey, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            asString(payment['payment_reference'], 'Bank Slip'),
                            style: BeeTypography.heading(size: 15, color: Colors.white),
                          ),
                          Text(
                            '${asString(payment['shop_name'])} • ${formatLkr(asDouble(payment['amount']))}',
                            style: BeeTypography.body(size: 11.5, color: BeeColors.honeyLight),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.5,
                  child: Center(
                    child: Image.network(
                      slipUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: CircularProgressIndicator(color: BeeColors.honey),
                        );
                      },
                      errorBuilder: (_, _, _) => const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image_outlined, size: 48, color: Colors.white54),
                          SizedBox(height: 10),
                          Text(
                            'Could not load bank slip image.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: BeeColors.navyDark,
                child: Row(
                  children: [
                    const Icon(Icons.pinch_rounded, size: 16, color: BeeColors.honey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pinch to zoom • ${humanizeStatus(asString(payment['payment_method']))} • ${asString(payment['payment_date'])}',
                        style: BeeTypography.body(size: 11.5, color: BeeColors.lightGrey),
                      ),
                    ),
                    StatusBadge(status: asString(payment['status'])),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredPayments = _payments.where((p) {
      final dt = parseAnyDate(p['payment_date']);
      return matchesTimePeriod(dt, _periodFilter, _customRange);
    }).toList();
    final totalShown = filteredPayments.fold<double>(0, (s, p) => s + asDouble(p['amount']));

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BeeColors.navy,
        foregroundColor: BeeColors.honey,
        onPressed: _openRecordPayment,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'Record Payment',
          style: BeeTypography.heading(size: 13, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: BeeColors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              children: [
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
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: BeeColors.navy,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_rounded,
                          size: 18, color: BeeColors.honey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${filteredPayments.length} payment(s) in view',
                          style: BeeTypography.body(size: 12, color: BeeColors.lightGrey),
                        ),
                      ),
                      Text(
                        formatLkr(totalShown),
                        style: BeeTypography.heading(size: 15, color: BeeColors.honey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading && _payments.isEmpty
                ? const Center(child: CircularProgressIndicator(color: BeeColors.navy))
                : _error != null && _payments.isEmpty
                    ? ErrorRetryView(message: _error!, onRetry: refresh)
                    : RefreshIndicator(
                        color: BeeColors.navy,
                        onRefresh: refresh,
                        child: filteredPayments.isEmpty
                            ? ListView(
                                children: [
                                  EmptyStateView(
                                    icon: Icons.payments_outlined,
                                    title: _statusFilter == 'pending'
                                        ? 'No pending payment slips'
                                        : 'No shop payments found',
                                    subtitle: _periodFilter != 'all'
                                        ? 'No payments match the selected date period. Try switching to All Time.'
                                        : 'Shop bank slip submissions or cash collections recorded by you appear here.',
                                    actionLabel: _periodFilter != 'all'
                                        ? 'Show All Time'
                                        : (_statusFilter != 'all' ? 'View All Payments' : null),
                                    onAction: _periodFilter != 'all'
                                        ? () {
                                            setState(() => _periodFilter = 'all');
                                            refresh();
                                          }
                                        : (_statusFilter != 'all'
                                            ? () => setFilter('all')
                                            : null),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                                itemCount: filteredPayments.length,
                                itemBuilder: (context, idx) {
                                  final p = filteredPayments[idx];
                                  final id = asInt(p['id']);
                                  final isPending = asString(p['status']) == 'pending';
                                  final slipUrl = asString(p['bank_slip_url']);
                                  final orderNo = asString(p['order_number']);
                                  final notes = asString(p['notes']);
                                  final busy = _processingId == id;

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: BeeCard(
                                      padding: const EdgeInsets.all(14),
                                      borderColor: isPending ? BeeColors.amber : BeeColors.border,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              if (slipUrl.isNotEmpty) ...[
                                                GestureDetector(
                                                  onTap: () => _openBankSlipViewer(p),
                                                  child: ClipRRect(
                                                    borderRadius: BorderRadius.circular(10),
                                                    child: Container(
                                                      width: 48,
                                                      height: 48,
                                                      color: BeeColors.surface,
                                                      child: Image.network(
                                                        slipUrl,
                                                        fit: BoxFit.cover,
                                                        errorBuilder: (_, _, _) => const Icon(
                                                          Icons.receipt_long_rounded,
                                                          color: BeeColors.navy,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                              ],
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            asString(p['shop_name'], 'Retail Shop'),
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: BeeTypography.heading(size: 14.5),
                                                          ),
                                                        ),
                                                        StatusBadge(status: asString(p['status'])),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      '${asString(p['payment_reference'])}${orderNo.isNotEmpty ? ' • $orderNo' : ''}',
                                                      style: BeeTypography.body(
                                                        size: 11.5,
                                                        color: BeeColors.textSecondary,
                                                      ),
                                                    ),
                                                    Text(
                                                      '${humanizeStatus(asString(p['payment_method']))} • ${asString(p['payment_date'])}',
                                                      style: BeeTypography.body(
                                                        size: 11,
                                                        color: BeeColors.textMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Text(
                                                formatLkr(asDouble(p['amount'])),
                                                style: BeeTypography.heading(
                                                    size: 17, color: BeeColors.navy),
                                              ),
                                              const Spacer(),
                                              if (slipUrl.isNotEmpty)
                                                OutlinedButton.icon(
                                                  onPressed: () => _openBankSlipViewer(p),
                                                  style: OutlinedButton.styleFrom(
                                                    padding: const EdgeInsets.symmetric(
                                                        horizontal: 10, vertical: 6),
                                                    minimumSize: Size.zero,
                                                  ),
                                                  icon: const Icon(Icons.zoom_in_rounded, size: 16),
                                                  label: Text('View Slip',
                                                      style: BeeTypography.heading(size: 11.5)),
                                                ),
                                            ],
                                          ),
                                          if (notes.isNotEmpty) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              'Note: $notes',
                                              style: BeeTypography.body(
                                                  size: 11.5, color: BeeColors.textSecondary),
                                            ),
                                          ],
                                          if (isPending) ...[
                                            const SizedBox(height: 12),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: ElevatedButton.icon(
                                                    onPressed: busy ? null : () => _approve(p),
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor: BeeColors.emerald,
                                                      foregroundColor: Colors.white,
                                                      padding:
                                                          const EdgeInsets.symmetric(vertical: 10),
                                                    ),
                                                    icon: busy
                                                        ? const SizedBox(
                                                            width: 14,
                                                            height: 14,
                                                            child: CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color: Colors.white,
                                                            ),
                                                          )
                                                        : const Icon(
                                                            Icons.check_circle_outline_rounded,
                                                            size: 17),
                                                    label: Text(
                                                      'Approve',
                                                      style: BeeTypography.heading(
                                                          size: 13, color: Colors.white),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: OutlinedButton.icon(
                                                    onPressed: busy ? null : () => _reject(p),
                                                    style: OutlinedButton.styleFrom(
                                                      foregroundColor: BeeColors.rose,
                                                      side: const BorderSide(color: BeeColors.rose),
                                                      padding:
                                                          const EdgeInsets.symmetric(vertical: 10),
                                                    ),
                                                    icon: const Icon(Icons.cancel_outlined,
                                                        size: 17),
                                                    label: Text(
                                                      'Reject',
                                                      style: BeeTypography.heading(
                                                          size: 13, color: BeeColors.rose),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}
