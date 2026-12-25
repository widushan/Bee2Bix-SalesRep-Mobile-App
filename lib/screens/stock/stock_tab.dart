import 'package:flutter/material.dart';

import '../../core/api/salesrep_api.dart';
import '../../core/theme/bee2bix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/barcode_scanner_sheet.dart';
import '../../widgets/bee2bix_widgets.dart';

class StockTab extends StatefulWidget {
  const StockTab({super.key});

  @override
  State<StockTab> createState() => StockTabState();
}

class StockTabState extends State<StockTab> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  String _stockFilter = 'all'; // all | in_stock | low | out
  List<Map<String, dynamic>> _products = [];

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    if (_products.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final res = await SalesRepApi.instance.stock();
      if (!mounted) return;
      setState(() {
        _products = asMapList(res['products']);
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

  Future<void> _scanProductBarcode() async {
    final code = await openCameraScanner(
      context,
      title: 'Scan Product Barcode',
      hint: 'Align the product barcode inside the frame to look up warehouse stock & wholesale price',
      squareReticle: false,
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    _searchCtrl.text = code.trim();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _products.where((p) {
      final qty = asDouble(p['stock_quantity']);
      final isLow = asBool(p['is_low_stock']);
      if (_stockFilter == 'in_stock' && qty <= 0) return false;
      if (_stockFilter == 'low' && !(qty > 0 && isLow)) return false;
      if (_stockFilter == 'out' && qty > 0) return false;

      if (q.isEmpty) return true;
      return asString(p['name']).toLowerCase().contains(q) ||
          asString(p['product_code']).toLowerCase().contains(q) ||
          asString(p['barcode']).toLowerCase().contains(q) ||
          asString(p['brand']).toLowerCase().contains(q) ||
          asString(p['category']).toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Container(
          color: BeeColors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search product, brand, code, or barcode...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 46,
                    width: 46,
                    child: IconButton(
                      tooltip: 'Scan Product Barcode',
                      onPressed: _scanProductBarcode,
                      style: IconButton.styleFrom(
                        backgroundColor: BeeColors.honey,
                        foregroundColor: BeeColors.navyDark,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 21),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ('all', 'All (${_products.length})'),
                    ('in_stock', 'In Stock'),
                    ('low', 'Low Stock'),
                    ('out', 'Out of Stock'),
                  ].map((f) {
                    final sel = _stockFilter == f.$1;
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
                        onSelected: (_) => setState(() => _stockFilter = f.$1),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading && _products.isEmpty
              ? const Center(child: CircularProgressIndicator(color: BeeColors.navy))
              : _error != null && _products.isEmpty
                  ? ErrorRetryView(message: _error!, onRetry: refresh)
                  : RefreshIndicator(
                      color: BeeColors.navy,
                      onRefresh: refresh,
                      child: filtered.isEmpty
                          ? ListView(
                              children: const [
                                EmptyStateView(
                                  icon: Icons.inventory_2_outlined,
                                  title: 'No matching warehouse products',
                                  subtitle:
                                      'Try searching another product name, code, or clear your stock filter.',
                                ),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                              itemCount: filtered.length,
                              itemBuilder: (context, idx) {
                                final p = filtered[idx];
                                final qty = asDouble(p['stock_quantity']);
                                final isLow = asBool(p['is_low_stock']);
                                final isOut = qty <= 0;
                                final unitPrice = asDouble(p['wholesale_price']);
                                final discPct = asDouble(p['discount_percentage']);
                                final packType = asString(p['selling_packaging_type'], 'unit');
                                final itemsPerPack = asDouble(p['items_per_pack'], 1);
                                final packPrice = asDouble(p['pack_selling_price']);
                                final hasPack = packType != 'unit' && itemsPerPack > 1 && packPrice > 0;
                                final code = asString(p['product_code']);
                                final barcode = asString(p['barcode']);
                                final meta = [
                                  if (asString(p['brand']).isNotEmpty) asString(p['brand']),
                                  if (asString(p['category']).isNotEmpty) asString(p['category']),
                                  if (asString(p['size']).isNotEmpty) asString(p['size']),
                                ].join(' • ');

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: BeeCard(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    asString(p['name']),
                                                    style: BeeTypography.heading(size: 14.5),
                                                  ),
                                                  if (meta.isNotEmpty) ...[
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      meta,
                                                      style: BeeTypography.body(
                                                        size: 11.5,
                                                        color: BeeColors.textSecondary,
                                                      ),
                                                    ),
                                                  ],
                                                  if (code.isNotEmpty || barcode.isNotEmpty) ...[
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      [
                                                        if (code.isNotEmpty) 'Code: $code',
                                                        if (barcode.isNotEmpty) 'Bar: $barcode',
                                                      ].join(' | '),
                                                      style: BeeTypography.body(
                                                        size: 10.5,
                                                        color: BeeColors.textMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 10, vertical: 5),
                                              decoration: BoxDecoration(
                                                color: isOut
                                                    ? BeeColors.roseSoft
                                                    : isLow
                                                        ? BeeColors.amberSoft
                                                        : BeeColors.emeraldSoft,
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                isOut
                                                    ? 'Out of Stock'
                                                    : 'Qty: ${formatQty(qty)}',
                                                style: BeeTypography.heading(
                                                  size: 12,
                                                  color: isOut
                                                      ? BeeColors.rose
                                                      : isLow
                                                          ? BeeColors.amber
                                                          : BeeColors.emerald,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 11, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: BeeColors.surface,
                                            borderRadius: BorderRadius.circular(11),
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Wholesale Unit Price',
                                                      style: BeeTypography.body(
                                                        size: 10.5,
                                                        color: BeeColors.textMuted,
                                                      ),
                                                    ),
                                                    Row(
                                                      children: [
                                                        Text(
                                                          formatLkr(unitPrice),
                                                          style: BeeTypography.heading(
                                                            size: 14,
                                                            color: BeeColors.navy,
                                                          ),
                                                        ),
                                                        if (discPct > 0) ...[
                                                          const SizedBox(width: 6),
                                                          Container(
                                                            padding: const EdgeInsets.symmetric(
                                                                horizontal: 6, vertical: 2),
                                                            decoration: BoxDecoration(
                                                              color: BeeColors.emeraldSoft,
                                                              borderRadius: BorderRadius.circular(6),
                                                            ),
                                                            child: Text(
                                                              '-${formatQty(discPct)}%',
                                                              style: BeeTypography.heading(
                                                                size: 10,
                                                                color: BeeColors.emerald,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (hasPack)
                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment.end,
                                                  children: [
                                                    Text(
                                                      '${humanizeStatus(packType)} (${formatQty(itemsPerPack)} units)',
                                                      style: BeeTypography.body(
                                                        size: 10.5,
                                                        color: BeeColors.textMuted,
                                                      ),
                                                    ),
                                                    Text(
                                                      formatLkr(packPrice),
                                                      style: BeeTypography.heading(
                                                        size: 13.5,
                                                        color: BeeColors.honeyDark,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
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
