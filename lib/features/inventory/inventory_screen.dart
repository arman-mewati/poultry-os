import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_components.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String _selectedCategory = 'All';
  bool _showTransactions = false;

  static const categories = [
    'All',
    'Poultry Feed',
    'Medicines',
    'Vaccines',
    'Supplements',
    'Disinfectants',
    'Bedding Material',
    'Equipment',
    'Other Supplies',
  ];

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final farm = ref.watch(farmStreamProvider).value;
    final currency = farm?.currencySymbol ?? '₹';
    final items = ref.watch(inventoryStreamProvider).value ?? [];
    final transactions = ref.watch(stockTransactionsStreamProvider).value ?? [];
    final itemMap = {for (final i in items) i.id: i.name};

    final lowStockCount =
        items.where((i) => i.quantity > 0 && i.quantity <= i.minThreshold).length;
    final outOfStockCount = items.where((i) => i.quantity <= 0).length;

    final filtered = _selectedCategory == 'All'
        ? items
        : items.where((i) => i.category == _selectedCategory).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.inventoryTitle,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Transactions',
                    onPressed: () =>
                        setState(() => _showTransactions = !_showTransactions),
                    style: IconButton.styleFrom(
                      backgroundColor: _showTransactions
                          ? AppColors.primary
                          : AppColors.surface,
                      foregroundColor: _showTransactions
                          ? Colors.white
                          : AppColors.textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.divider),
                      ),
                    ),
                    icon: const Icon(LucideIcons.history, size: 19),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showAddInventorySheet(context, ref),
                    icon: const Icon(LucideIcons.plus, size: 17),
                    label: Text(strings.addStock),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),

            // Stock Overview strip
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: _MiniOverviewTile(
                      label: 'Total Items',
                      value: '${items.length}',
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniOverviewTile(
                      label: strings.lowStock,
                      value: '$lowStockCount',
                      color: AppColors.warning,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniOverviewTile(
                      label: strings.outOfStock,
                      value: '$outOfStockCount',
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            if (!_showTransactions) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: categories.map((cat) {
                    final selected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedCategory = cat),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color:
                                selected ? AppColors.primary : AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.divider,
                            ),
                          ),
                          child: Text(
                            cat,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
            ],

            Expanded(
              child: _showTransactions
                  ? (transactions.isEmpty
                      ? const EmptyStateView(
                          icon: LucideIcons.history,
                          title: 'No stock transactions',
                          subtitle:
                              'Purchases, feed consumption, and adjustments appear here.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
                          itemCount: transactions.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (ctx, i) {
                            final tx = transactions[i];
                            final isPositive = tx.quantityDelta >= 0;
                            return SolidCard(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Icon(
                                    isPositive
                                        ? LucideIcons.arrowDownLeft
                                        : LucideIcons.arrowUpRight,
                                    color: isPositive
                                        ? AppColors.success
                                        : AppColors.accent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          itemMap[tx.inventoryItemId] ?? 'Item',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600),
                                        ),
                                        Text(
                                          '${tx.transactionType} • ${DateFormat('dd MMM yyyy').format(tx.date)}',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${isPositive ? '+' : ''}${tx.quantityDelta.toStringAsFixed(1)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: isPositive
                                          ? AppColors.success
                                          : AppColors.danger,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ))
                  : (filtered.isEmpty
                      ? EmptyStateView(
                          icon: LucideIcons.boxes,
                          title: 'No inventory items',
                          subtitle:
                              'Add feed bags, medicines, vaccines, and farm supplies.',
                          actionLabel: strings.addStock,
                          onAction: () => _showAddInventorySheet(context, ref),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (ctx, i) {
                            final item = filtered[i];
                            final isOut = item.quantity <= 0;
                            final isLow =
                                !isOut && item.quantity <= item.minThreshold;
                            final statusColor = isOut
                                ? AppColors.danger
                                : (isLow
                                    ? AppColors.warning
                                    : AppColors.success);
                            final statusText = isOut
                                ? 'OUT'
                                : (isLow ? 'LOW' : 'IN STOCK');

                            return SolidCard(
                              onTap: () => _showAdjustStockSheet(
                                  context, ref, item, currency),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color:
                                          statusColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Icon(LucideIcons.package,
                                        color: statusColor, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        Text(
                                          '${item.category}${item.expiryDate != null ? ' • Exp ${DateFormat('dd MMM yy').format(item.expiryDate!)}' : ''}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${item.quantity.toStringAsFixed(1)} ${item.unit}',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      StatusPill(
                                        label: statusText,
                                        color: statusColor,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        )),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddInventorySheet(
      BuildContext context, WidgetRef ref) async {
    final farm = ref.read(farmStreamProvider).value;
    if (farm == null) return;

    String category = 'Poultry Feed';
    String unit = 'bags';
    DateTime purchaseDate = DateTime.now();
    DateTime? expiryDate;
    final nameCtrl = TextEditingController();
    final skuCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    final minCtrl = TextEditingController(text: '5');
    final priceCtrl = TextEditingController();
    final supplierCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showGlassBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Add Inventory Item',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Item Name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration:
                            const InputDecoration(labelText: 'Category'),
                        items: categories
                            .where((c) => c != 'All')
                            .map((c) =>
                                DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => category = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: unit,
                        decoration: const InputDecoration(labelText: 'Unit'),
                        items: ['bags', 'kg', 'litres', 'ml', 'doses', 'pcs']
                            .map((u) =>
                                DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Quantity'),
                        validator: (v) =>
                            (double.tryParse(v ?? '') ?? -1) < 0
                                ? 'Invalid'
                                : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: minCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Min Threshold'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                            labelText: 'Purchase Price (${farm.currencySymbol})'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: supplierCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Supplier'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: skuCtrl,
                        decoration:
                            const InputDecoration(labelText: 'SKU (optional)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final d = await showDatePicker(
                            context: ctx,
                            initialDate: DateTime.now()
                                .add(const Duration(days: 90)),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now()
                                .add(const Duration(days: 1825)),
                          );
                          if (d != null) setState(() => expiryDate = d);
                        },
                        child: InputDecorator(
                          decoration:
                              const InputDecoration(labelText: 'Expiry Date'),
                          child: Text(
                            expiryDate != null
                                ? DateFormat('dd MMM yy').format(expiryDate!)
                                : 'Optional',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      await ref.read(farmRepoProvider).addInventoryItem(
                            farmId: farm.id,
                            name: nameCtrl.text.trim(),
                            category: category,
                            sku: skuCtrl.text.trim(),
                            quantity: double.parse(qtyCtrl.text.trim()),
                            unit: unit,
                            minThreshold:
                                double.tryParse(minCtrl.text.trim()) ?? 5.0,
                            purchasePrice:
                                double.tryParse(priceCtrl.text.trim()) ?? 0.0,
                            supplierName: supplierCtrl.text.trim(),
                            purchaseDate: purchaseDate,
                            expiryDate: expiryDate,
                            notes: notesCtrl.text.trim(),
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save Inventory Item'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAdjustStockSheet(
    BuildContext context,
    WidgetRef ref,
    InventoryItem item,
    String currency,
  ) async {
    String txType = 'purchase';
    final qtyCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showGlassBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Update Stock: ${item.name}',
                    style: Theme.of(ctx).textTheme.titleLarge),
                Text(
                  'Current balance: ${item.quantity.toStringAsFixed(1)} ${item.unit}',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: txType,
                  decoration:
                      const InputDecoration(labelText: 'Transaction Type'),
                  items: const [
                    DropdownMenuItem(
                        value: 'purchase', child: Text('Stock Purchase (+)')),
                    DropdownMenuItem(
                        value: 'adjustment', child: Text('Adjustment (+/-)')),
                    DropdownMenuItem(
                        value: 'wastage', child: Text('Stock Wastage (-)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => txType = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true, signed: true),
                        decoration: InputDecoration(
                            labelText: 'Quantity (${item.unit})'),
                        validator: (v) =>
                            double.tryParse(v ?? '') == null ? 'Invalid' : null,
                      ),
                    ),
                    if (txType == 'purchase') ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: amtCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                              labelText: 'Cost ($currency)'),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final raw = double.parse(qtyCtrl.text.trim());
                      final delta = txType == 'wastage' ? -raw.abs() : raw;
                      await ref.read(farmRepoProvider).adjustStock(
                            item: item,
                            transactionType: txType,
                            quantityDelta: delta,
                            totalAmount:
                                double.tryParse(amtCtrl.text.trim()) ?? 0,
                            notes: notesCtrl.text.trim(),
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Update Stock Balance'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniOverviewTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniOverviewTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SolidCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
