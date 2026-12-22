import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_components.dart';

Future<void> showAddMortalitySheet(
  BuildContext context,
  WidgetRef ref, {
  Flock? preselectedFlock,
}) async {
  final flocks = ref
      .read(flocksStreamProvider)
      .value
      ?.where((f) => f.status == 'active')
      .toList() ?? [];
  if (flocks.isEmpty) {
    _showNoFlockSnack(context);
    return;
  }

  Flock selectedFlock = preselectedFlock ?? flocks.first;
  DateTime selectedDate = DateTime.now();
  bool isCulling = false;
  final qtyCtrl = TextEditingController();
  final reasonCtrl = TextEditingController();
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
              Text('Record Mortality / Culling',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              DropdownButtonFormField<Flock>(
                initialValue: selectedFlock,
                decoration: const InputDecoration(labelText: 'Batch / Flock'),
                items: flocks
                    .map((f) => DropdownMenuItem(
                          value: f,
                          child: Text(
                              '${f.batchName} (${f.currentLiveBirds} live)'),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => selectedFlock = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n <= 0) return 'Enter > 0';
                        if (n > selectedFlock.currentLiveBirds) {
                          return 'Exceeds live (${selectedFlock.currentLiveBirds})';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final d = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (d != null) setState(() => selectedDate = d);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Date'),
                        child: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mark as Culling'),
                value: isCulling,
                activeTrackColor: AppColors.warning,
                onChanged: (v) => setState(() => isCulling = v),
              ),
              TextFormField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'Reason (optional)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    await ref.read(farmRepoProvider).recordMortality(
                          flock: selectedFlock,
                          date: selectedDate,
                          quantity: int.parse(qtyCtrl.text.trim()),
                          isCulling: isCulling,
                          reason: reasonCtrl.text.trim(),
                          notes: notesCtrl.text.trim(),
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Mortality Record'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showAddFeedSheet(
  BuildContext context,
  WidgetRef ref, {
  Flock? preselectedFlock,
}) async {
  final flocks = ref
          .read(flocksStreamProvider)
          .value
          ?.where((f) => f.status == 'active')
          .toList() ??
      [];
  if (flocks.isEmpty) {
    _showNoFlockSnack(context);
    return;
  }

  final feedInventory = ref
          .read(inventoryStreamProvider)
          .value
          ?.where((i) => i.category == 'Poultry Feed' && i.quantity > 0)
          .toList() ??
      [];
  final bagSize = ref.read(farmStreamProvider).value?.bagSizeKg ?? 50.0;

  Flock selectedFlock = preselectedFlock ?? flocks.first;
  InventoryItem? selectedInv =
      feedInventory.isNotEmpty ? feedInventory.first : null;
  String feedCategory = 'Starter';
  String unit = 'kg';
  bool deductInventory = selectedInv != null;
  DateTime selectedDate = DateTime.now();
  final feedTypeCtrl = TextEditingController(
      text: selectedInv?.name ?? 'Broiler Starter Mash');
  final qtyCtrl = TextEditingController();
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
              Text('Record Feed Consumption',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              DropdownButtonFormField<Flock>(
                initialValue: selectedFlock,
                decoration: const InputDecoration(labelText: 'Batch / Flock'),
                items: flocks
                    .map((f) =>
                        DropdownMenuItem(value: f, child: Text(f.batchName)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => selectedFlock = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: feedCategory,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: ['Starter', 'Grower', 'Finisher', 'Layer']
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => feedCategory = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: unit,
                      decoration: const InputDecoration(labelText: 'Unit'),
                      items: [
                        const DropdownMenuItem(value: 'kg', child: Text('kg')),
                        DropdownMenuItem(
                          value: 'bag',
                          child: Text('bags (${bagSize.toStringAsFixed(0)}kg)'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => unit = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: feedTypeCtrl,
                decoration: const InputDecoration(labelText: 'Feed Type / Brand'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: qtyCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: 'Quantity ($unit)'),
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        return (n == null || n <= 0) ? 'Enter > 0' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final d = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (d != null) setState(() => selectedDate = d);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Date'),
                        child: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                      ),
                    ),
                  ),
                ],
              ),
              if (feedInventory.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<InventoryItem?>(
                  initialValue: selectedInv,
                  decoration: const InputDecoration(labelText: 'Inventory Stock'),
                  items: [
                    const DropdownMenuItem<InventoryItem?>(
                      value: null,
                      child: Text('Do not link to stock'),
                    ),
                    ...feedInventory.map((item) => DropdownMenuItem(
                          value: item,
                          child: Text(
                              '${item.name} (${item.quantity.toStringAsFixed(1)} ${item.unit})'),
                        )),
                  ],
                  onChanged: (v) => setState(() {
                    selectedInv = v;
                    deductInventory = v != null;
                    if (v != null) feedTypeCtrl.text = v.name;
                  }),
                ),
                if (selectedInv != null)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Deduct from Feed Inventory'),
                    value: deductInventory,
                    activeTrackColor: AppColors.accent,
                    onChanged: (v) => setState(() => deductInventory = v),
                  ),
              ],
              TextFormField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    await ref.read(farmRepoProvider).recordFeed(
                          flock: selectedFlock,
                          feedType: feedTypeCtrl.text.trim(),
                          feedCategory: feedCategory,
                          inputQuantity: double.parse(qtyCtrl.text.trim()),
                          inputUnit: unit,
                          bagSizeKg: bagSize,
                          date: selectedDate,
                          inventoryItem: selectedInv,
                          deductFromInventory: deductInventory,
                          notes: notesCtrl.text.trim(),
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Feed Record'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showAddWaterSheet(
  BuildContext context,
  WidgetRef ref, {
  Flock? preselectedFlock,
}) async {
  final flocks = ref
          .read(flocksStreamProvider)
          .value
          ?.where((f) => f.status == 'active')
          .toList() ??
      [];
  if (flocks.isEmpty) {
    _showNoFlockSnack(context);
    return;
  }

  Flock selectedFlock = preselectedFlock ?? flocks.first;
  DateTime selectedDate = DateTime.now();
  final qtyCtrl = TextEditingController();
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
              Text('Record Water Consumption',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              DropdownButtonFormField<Flock>(
                initialValue: selectedFlock,
                decoration: const InputDecoration(labelText: 'Batch / Flock'),
                items: flocks
                    .map((f) =>
                        DropdownMenuItem(value: f, child: Text(f.batchName)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => selectedFlock = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: qtyCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Water (Litres)'),
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        return (n == null || n <= 0) ? 'Enter > 0' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final d = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (d != null) setState(() => selectedDate = d);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Date'),
                        child: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    await ref.read(farmRepoProvider).recordWater(
                          flock: selectedFlock,
                          date: selectedDate,
                          quantityLiters: double.parse(qtyCtrl.text.trim()),
                          notes: notesCtrl.text.trim(),
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Water Record'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showRecordWeightSheet(
  BuildContext context,
  WidgetRef ref, {
  Flock? preselectedFlock,
}) async {
  final flocks = ref
          .read(flocksStreamProvider)
          .value
          ?.where((f) => f.status == 'active')
          .toList() ??
      [];
  if (flocks.isEmpty) {
    _showNoFlockSnack(context);
    return;
  }

  Flock selectedFlock = preselectedFlock ?? flocks.first;
  DateTime selectedDate = DateTime.now();
  final sampleCtrl = TextEditingController(text: '20');
  final totalWeightCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();

  await showGlassBottomSheet(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final s = int.tryParse(sampleCtrl.text) ?? 0;
        final w = double.tryParse(totalWeightCtrl.text) ?? 0;
        final avg = (s > 0 && w > 0) ? w / s : 0.0;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Record Bird Weight Sample',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                DropdownButtonFormField<Flock>(
                  initialValue: selectedFlock,
                  decoration: const InputDecoration(labelText: 'Batch / Flock'),
                  items: flocks
                      .map((f) =>
                          DropdownMenuItem(value: f, child: Text(f.batchName)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => selectedFlock = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: sampleCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Sample Size (birds)'),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          return (n == null || n <= 0) ? 'Enter > 0' : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: totalWeightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Total Weight (kg)'),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final n = double.tryParse(v ?? '');
                          return (n == null || n <= 0) ? 'Enter > 0' : null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Calculated Avg Bird Weight',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${avg.toStringAsFixed(3)} kg',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notesCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Notes (optional)'),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      await ref.read(farmRepoProvider).recordWeight(
                            flock: selectedFlock,
                            date: selectedDate,
                            sampleSize: int.parse(sampleCtrl.text.trim()),
                            totalSampleWeightKg:
                                double.parse(totalWeightCtrl.text.trim()),
                            notes: notesCtrl.text.trim(),
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save Weight Sample'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Future<void> showAddExpenseSheet(BuildContext context, WidgetRef ref) async {
  final farm = ref.read(farmStreamProvider).value;
  if (farm == null) return;
  final flocks = ref.read(flocksStreamProvider).value ?? [];

  String category = 'feed';
  String? flockId;
  DateTime selectedDate = DateTime.now();
  final titleCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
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
              Text('Add Farm Expense',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(value: 'chickPurchase', child: Text('Chick Purchase')),
                  DropdownMenuItem(value: 'feed', child: Text('Feed')),
                  DropdownMenuItem(value: 'medicine', child: Text('Medicine / Vaccine')),
                  DropdownMenuItem(value: 'labour', child: Text('Labour')),
                  DropdownMenuItem(value: 'electricity', child: Text('Electricity / Utilities')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => category = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Expense Title'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: amountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                          labelText: 'Amount (${farm.currencySymbol})'),
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        return (n == null || n <= 0) ? 'Enter > 0' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final d = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (d != null) setState(() => selectedDate = d);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Date'),
                        child: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                      ),
                    ),
                  ),
                ],
              ),
              if (flocks.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: flockId,
                  decoration:
                      const InputDecoration(labelText: 'Related Batch (optional)'),
                  items: [
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('General Farm Expense')),
                    ...flocks.map((f) => DropdownMenuItem<String?>(
                        value: f.id, child: Text(f.batchName))),
                  ],
                  onChanged: (v) => setState(() => flockId = v),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: supplierCtrl,
                decoration:
                    const InputDecoration(labelText: 'Supplier (optional)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    await ref.read(farmRepoProvider).addExpense(
                          farmId: farm.id,
                          flockId: flockId,
                          category: category,
                          title: titleCtrl.text.trim(),
                          amount: double.parse(amountCtrl.text.trim()),
                          date: selectedDate,
                          supplierName: supplierCtrl.text.trim(),
                          notes: notesCtrl.text.trim(),
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Expense'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showAddTaskSheet(BuildContext context, WidgetRef ref) async {
  final farm = ref.read(farmStreamProvider).value;
  if (farm == null) return;
  final flocks = ref.read(flocksStreamProvider).value ?? [];
  final sheds = ref.read(shedsStreamProvider).value ?? [];

  String? flockId;
  String? shedId = sheds.isNotEmpty ? sheds.first.id : null;
  String priority = 'medium';
  String repeat = 'none';
  DateTime dueDate = DateTime.now().add(const Duration(hours: 1));
  final titleCtrl = TextEditingController();
  final assignedCtrl = TextEditingController();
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
              Text('Create Farm Task',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                    labelText: 'Task Title (e.g. Feed Check)'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: priority,
                      decoration: const InputDecoration(labelText: 'Priority'),
                      items: const [
                        DropdownMenuItem(value: 'low', child: Text('Low')),
                        DropdownMenuItem(value: 'medium', child: Text('Medium')),
                        DropdownMenuItem(value: 'high', child: Text('High')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => priority = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: repeat,
                      decoration: const InputDecoration(labelText: 'Repeat'),
                      items: const [
                        DropdownMenuItem(value: 'none', child: Text('One-time')),
                        DropdownMenuItem(value: 'daily', child: Text('Daily')),
                        DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => repeat = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: dueDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null && ctx.mounted) {
                    final t = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.fromDateTime(dueDate),
                    );
                    setState(() {
                      dueDate = DateTime(
                        d.year,
                        d.month,
                        d.day,
                        t?.hour ?? dueDate.hour,
                        t?.minute ?? dueDate.minute,
                      );
                    });
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Due Date & Time'),
                  child: Text(DateFormat('dd MMM yyyy, hh:mm a').format(dueDate)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: assignedCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Assigned Person'),
                    ),
                  ),
                  if (flocks.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: flockId,
                        decoration: const InputDecoration(labelText: 'Batch'),
                        items: [
                          const DropdownMenuItem<String?>(
                              value: null, child: Text('All')),
                          ...flocks.map((f) => DropdownMenuItem<String?>(
                              value: f.id, child: Text(f.batchName))),
                        ],
                        onChanged: (v) => setState(() => flockId = v),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    await ref.read(farmRepoProvider).addTask(
                          farmId: farm.id,
                          title: titleCtrl.text.trim(),
                          dueDateTime: dueDate,
                          flockId: flockId,
                          shedId: shedId,
                          assignedPerson: assignedCtrl.text.trim(),
                          priority: priority,
                          repeatFrequency: repeat,
                          notes: notesCtrl.text.trim(),
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Task'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void _showNoFlockSnack(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Please create an active flock first in the Flocks tab.'),
    ),
  );
}
