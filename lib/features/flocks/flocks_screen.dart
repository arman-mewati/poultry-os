import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_components.dart';

class FlocksScreen extends ConsumerStatefulWidget {
  const FlocksScreen({super.key});

  @override
  ConsumerState<FlocksScreen> createState() => _FlocksScreenState();
}

class _FlocksScreenState extends ConsumerState<FlocksScreen> {
  String _statusFilter = 'active';

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final flocks = ref.watch(flocksStreamProvider).value ?? [];
    final sheds = ref.watch(shedsStreamProvider).value ?? [];
    final shedMap = {for (final s in sheds) s.id: s.name};

    final filtered =
        flocks.where((f) => f.status == _statusFilter).toList();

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
                      strings.flocksTitle,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showAddFlockSheet(context, ref),
                    icon: const Icon(LucideIcons.plus, size: 17),
                    label: const Text('New Batch'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    _SegmentTab(
                      label: strings.active,
                      selected: _statusFilter == 'active',
                      onTap: () => setState(() => _statusFilter = 'active'),
                    ),
                    _SegmentTab(
                      label: strings.completed,
                      selected: _statusFilter == 'completed',
                      onTap: () => setState(() => _statusFilter = 'completed'),
                    ),
                    _SegmentTab(
                      label: strings.archived,
                      selected: _statusFilter == 'archived',
                      onTap: () => setState(() => _statusFilter = 'archived'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? EmptyStateView(
                      icon: LucideIcons.bird,
                      title: 'No $_statusFilter flocks',
                      subtitle: _statusFilter == 'active'
                          ? 'Place your first poultry batch to track mortality, feed, weight, and profit.'
                          : 'Completed or archived batches will appear here with full historical records.',
                      actionLabel:
                          _statusFilter == 'active' ? strings.addFlock : null,
                      onAction: _statusFilter == 'active'
                          ? () => _showAddFlockSheet(context, ref)
                          : null,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (ctx, i) {
                        final flock = filtered[i];
                        final ageDays = DateTime.now()
                                .difference(flock.placementDate)
                                .inDays +
                            1;
                        final mortality =
                            flock.initialQuantity - flock.currentLiveBirds;
                        final survivalPct = flock.initialQuantity > 0
                            ? (flock.currentLiveBirds / flock.initialQuantity) *
                                100
                            : 0.0;
                        final statusColor = flock.status == 'active'
                            ? AppColors.success
                            : (flock.status == 'completed'
                                ? AppColors.primary
                                : AppColors.textSecondary);

                        return SolidCard(
                          onTap: () => context.push('/flocks/${flock.id}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryTint,
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: const Icon(LucideIcons.bird,
                                        color: AppColors.primary, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          flock.batchName,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        Text(
                                          '${flock.breed} • ${shedMap[flock.shedId] ?? 'Shed'}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusPill(
                                    label: flock.status.toUpperCase(),
                                    color: statusColor,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 1),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _FlockStat(
                                    label: 'Live Birds',
                                    value:
                                        '${flock.currentLiveBirds}/${flock.initialQuantity}',
                                  ),
                                  _FlockStat(
                                    label: 'Age',
                                    value: '$ageDays days',
                                  ),
                                  _FlockStat(
                                    label: 'Mortality',
                                    value: '$mortality',
                                  ),
                                  _FlockStat(
                                    label: 'Survival',
                                    value: '${survivalPct.toStringAsFixed(1)}%',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Placed ${DateFormat('dd MMM yyyy').format(flock.placementDate)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddFlockSheet(BuildContext context, WidgetRef ref) async {
    final farm = ref.read(farmStreamProvider).value;
    if (farm == null) return;
    final sheds = ref.read(shedsStreamProvider).value ?? [];
    if (sheds.isEmpty) return;

    Shed selectedShed = sheds.first;
    String birdType = 'Broiler';
    DateTime placementDate = DateTime.now();
    final batchCtrl = TextEditingController();
    final breedCtrl = TextEditingController(text: 'Cobb 400');
    final qtyCtrl = TextEditingController();
    final weightCtrl = TextEditingController(text: '0.042');
    final supplierCtrl = TextEditingController();
    final costCtrl = TextEditingController();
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
                Text('Add New Flock',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                TextFormField(
                  controller: batchCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Batch Name / ID (e.g. Batch B-102)'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: birdType,
                        decoration:
                            const InputDecoration(labelText: 'Bird Type'),
                        items: ['Broiler', 'Layer', 'Breeder', 'Deshi']
                            .map((e) =>
                                DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => birdType = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: breedCtrl,
                        decoration: const InputDecoration(labelText: 'Breed'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Required'
                            : null,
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
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Initial Birds'),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          return (n == null || n <= 0) ? 'Enter > 0' : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Initial Wt (kg)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<Shed>(
                        initialValue: selectedShed,
                        decoration: const InputDecoration(labelText: 'Shed'),
                        items: sheds
                            .map((s) => DropdownMenuItem(
                                value: s, child: Text(s.name)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => selectedShed = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final d = await showDatePicker(
                            context: ctx,
                            initialDate: placementDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (d != null) setState(() => placementDate = d);
                        },
                        child: InputDecorator(
                          decoration:
                              const InputDecoration(labelText: 'Placement Date'),
                          child: Text(
                              DateFormat('dd MMM yy').format(placementDate)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: supplierCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Supplier'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                            labelText: 'Cost (${farm.currencySymbol})'),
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
                      await ref.read(farmRepoProvider).addFlock(
                            farmId: farm.id,
                            shedId: selectedShed.id,
                            batchName: batchCtrl.text.trim(),
                            breed: breedCtrl.text.trim(),
                            birdType: birdType,
                            initialQuantity: int.parse(qtyCtrl.text.trim()),
                            placementDate: placementDate,
                            initialWeightKg:
                                double.tryParse(weightCtrl.text.trim()) ??
                                    0.042,
                            supplierName: supplierCtrl.text.trim(),
                            purchaseCost:
                                double.tryParse(costCtrl.text.trim()) ?? 0.0,
                            notes: notesCtrl.text.trim(),
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Create Flock'),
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

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _FlockStat extends StatelessWidget {
  final String label;
  final String value;
  const _FlockStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
