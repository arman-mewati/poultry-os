import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_components.dart';
import '../care/widgets/quick_entry_sheets.dart';

class FlockDetailScreen extends ConsumerWidget {
  final String flockId;
  const FlockDetailScreen({super.key, required this.flockId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flocks = ref.watch(flocksStreamProvider).value ?? [];
    final flock = flocks.where((f) => f.id == flockId).firstOrNull;
    final farm = ref.watch(farmStreamProvider).value;
    final currency = farm?.currencySymbol ?? '₹';

    if (flock == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Flock Details')),
        body: const EmptyStateView(
          icon: LucideIcons.bird,
          title: 'Flock not found',
          subtitle: 'This batch may have been removed or restored.',
        ),
      );
    }

    final sheds = ref.watch(shedsStreamProvider).value ?? [];
    final shedName = sheds
            .where((s) => s.id == flock.shedId)
            .map((s) => s.name)
            .firstOrNull ??
        'Shed';

    final mortalities = (ref.watch(mortalityStreamProvider).value ?? [])
        .where((m) => m.flockId == flock.id)
        .toList();
    final feeds = (ref.watch(feedStreamProvider).value ?? [])
        .where((f) => f.flockId == flock.id)
        .toList();
    final waters = (ref.watch(waterStreamProvider).value ?? [])
        .where((w) => w.flockId == flock.id)
        .toList();
    final weights = (ref.watch(weightStreamProvider).value ?? [])
        .where((w) => w.flockId == flock.id)
        .toList();
    final vaccinations = (ref.watch(vaccinationsStreamProvider).value ?? [])
        .where((v) => v.flockId == flock.id)
        .toList();
    final healths = (ref.watch(healthStreamProvider).value ?? [])
        .where((h) => h.flockId == flock.id)
        .toList();
    final expenses = (ref.watch(expensesStreamProvider).value ?? [])
        .where((e) => e.flockId == flock.id)
        .toList();
    final sales = (ref.watch(salesStreamProvider).value ?? [])
        .where((s) => s.flockId == flock.id)
        .toList();

    final ageDays = DateTime.now().difference(flock.placementDate).inDays + 1;
    final totalMortality = flock.initialQuantity - flock.currentLiveBirds;
    final totalFeedKg = feeds.fold<double>(0, (s, f) => s + f.quantityKg);
    final avgWeightKg =
        weights.isNotEmpty ? weights.first.avgWeightKg : flock.initialWeightKg;
    final biomassKg = flock.currentLiveBirds * avgWeightKg;

    final chickCost = flock.purchaseCost;
    final feedCost = expenses
        .where((e) => e.category == 'feed')
        .fold<double>(0, (s, e) => s + e.amount);
    final medCost = expenses
        .where((e) => e.category == 'medicine')
        .fold<double>(0, (s, e) => s + e.amount);
    final otherCost = expenses
        .where((e) =>
            e.category != 'chickPurchase' &&
            e.category != 'feed' &&
            e.category != 'medicine')
        .fold<double>(0, (s, e) => s + e.amount);
    final totalExp = expenses.fold<double>(0, (s, e) => s + e.amount);
    final totalSales = sales.fold<double>(0, (s, e) => s + e.totalAmount);
    final netPL = totalSales - totalExp;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(flock.batchName),
              Text(
                '${flock.breed} • $shedName • $ageDays days',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            if (flock.status == 'active')
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'complete') {
                    await _showCompleteFlockSheet(context, ref, flock, currency);
                  } else if (v == 'archive') {
                    final ok = await showConfirmDialog(
                      context: context,
                      title: 'Archive Flock?',
                      message:
                          'Historical records will be preserved. Archive ${flock.batchName}?',
                    );
                    if (ok) {
                      await ref.read(farmRepoProvider).archiveFlock(flock);
                    }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                      value: 'complete', child: Text('Complete Batch')),
                  PopupMenuItem(value: 'archive', child: Text('Archive Batch')),
                ],
              ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.accent,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Daily Records'),
              Tab(text: 'Health'),
              Tab(text: 'Finance'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // 1. Overview
            ListView(
              padding: const EdgeInsets.all(18),
              children: [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    MetricCard(
                      label: 'Birds Placed',
                      value: '${flock.initialQuantity}',
                      icon: LucideIcons.package,
                      iconColor: AppColors.primary,
                    ),
                    MetricCard(
                      label: 'Current Live',
                      value: '${flock.currentLiveBirds}',
                      icon: LucideIcons.bird,
                      iconColor: AppColors.success,
                    ),
                    MetricCard(
                      label: 'Mortality',
                      value: '$totalMortality',
                      icon: LucideIcons.heartCrack,
                      iconColor: AppColors.danger,
                    ),
                    MetricCard(
                      label: 'Avg Weight',
                      value: '${avgWeightKg.toStringAsFixed(3)} kg',
                      icon: LucideIcons.scale,
                      iconColor: AppColors.accent,
                    ),
                    MetricCard(
                      label: 'Feed Consumed',
                      value: '${totalFeedKg.toStringAsFixed(1)} kg',
                      icon: LucideIcons.wheat,
                      iconColor: AppColors.warning,
                    ),
                    MetricCard(
                      label: 'Est. Biomass',
                      value: '${biomassKg.toStringAsFixed(1)} kg',
                      icon: LucideIcons.activity,
                      iconColor: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (flock.status == 'active')
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => showAddFeedSheet(
                              context, ref,
                              preselectedFlock: flock),
                          icon: const Icon(LucideIcons.wheat, size: 16),
                          label: const Text('Log Feed'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                          ),
                          onPressed: () => showRecordWeightSheet(
                              context, ref,
                              preselectedFlock: flock),
                          icon: const Icon(LucideIcons.scale, size: 16),
                          label: const Text('Log Weight'),
                        ),
                      ),
                    ],
                  ),
              ],
            ),

            // 2. Daily Records
            ListView(
              padding: const EdgeInsets.all(18),
              children: [
                if (mortalities.isEmpty &&
                    feeds.isEmpty &&
                    waters.isEmpty &&
                    weights.isEmpty)
                  const EmptyStateView(
                    icon: LucideIcons.clipboardList,
                    title: 'No daily records yet',
                    subtitle: 'Record feed, water, mortality, or weight.',
                  )
                else ...[
                  if (feeds.isNotEmpty) ...[
                    Text('Feed Logs (${feeds.length})',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    ...feeds.take(15).map((f) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: SolidCard(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${f.feedType} (${f.feedCategory})'),
                                Text('${f.quantityKg.toStringAsFixed(1)} kg',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        )),
                  ],
                  if (mortalities.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('Mortality Logs (${mortalities.length})',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    ...mortalities.take(15).map((m) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: SolidCard(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(DateFormat('dd MMM').format(m.date)),
                                Text('${m.quantity} birds',
                                    style: const TextStyle(
                                        color: AppColors.danger,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        )),
                  ],
                  if (waters.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('Water Logs (${waters.length})',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    ...waters.take(15).map((w) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: SolidCard(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(DateFormat('dd MMM').format(w.date)),
                                Text(
                                    '${w.quantityLiters.toStringAsFixed(0)} L',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        )),
                  ],
                ],
              ],
            ),

            // 3. Health
            ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Text('Vaccinations (${vaccinations.length})',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (vaccinations.isEmpty)
                  const SolidCard(
                    child: Text('No vaccinations scheduled for this batch.',
                        style: TextStyle(color: AppColors.textSecondary)),
                  )
                else
                  ...vaccinations.map((v) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SolidCard(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(v.vaccineName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600)),
                                    Text(
                                      DateFormat('dd MMM yyyy')
                                          .format(v.scheduledDate),
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              StatusPill(
                                label: v.status.toUpperCase(),
                                color: v.status == 'completed'
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                            ],
                          ),
                        ),
                      )),
                const SizedBox(height: 16),
                Text('Medicine & Treatments (${healths.length})',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (healths.isEmpty)
                  const SolidCard(
                    child: Text('No medicine records logged.',
                        style: TextStyle(color: AppColors.textSecondary)),
                  )
                else
                  ...healths.map((h) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SolidCard(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(h.medicineName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  Text(h.reason,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary)),
                                ],
                              ),
                              Text('${h.quantityUsed} ${h.unit}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      )),
              ],
            ),

            // 4. Finance
            ListView(
              padding: const EdgeInsets.all(18),
              children: [
                SolidCard(
                  child: Column(
                    children: [
                      _FinRow('Chick Purchase Cost',
                          '$currency${chickCost.toStringAsFixed(0)}'),
                      _FinRow('Feed Cost',
                          '$currency${feedCost.toStringAsFixed(0)}'),
                      _FinRow('Medicine Cost',
                          '$currency${medCost.toStringAsFixed(0)}'),
                      _FinRow('Other Expenses',
                          '$currency${otherCost.toStringAsFixed(0)}'),
                      const Divider(height: 20),
                      _FinRow('Total Expenses',
                          '$currency${totalExp.toStringAsFixed(0)}',
                          bold: true),
                      _FinRow('Sales Income',
                          '$currency${totalSales.toStringAsFixed(0)}',
                          bold: true, color: AppColors.success),
                      const Divider(height: 20),
                      _FinRow(
                        'Estimated Profit / Loss',
                        '${netPL >= 0 ? '+' : ''}$currency${netPL.toStringAsFixed(0)}',
                        bold: true,
                        color: netPL >= 0
                            ? AppColors.success
                            : AppColors.danger,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCompleteFlockSheet(
    BuildContext context,
    WidgetRef ref,
    Flock flock,
    String currency,
  ) async {
    final finalCountCtrl =
        TextEditingController(text: '${flock.currentLiveBirds}');
    final weightCtrl = TextEditingController();
    final saleAmtCtrl = TextEditingController();
    final buyerCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showGlassBottomSheet(
      context: context,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Complete Batch: ${flock.batchName}',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: finalCountCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Final Bird Quantity'),
                validator: (v) =>
                    (int.tryParse(v ?? '') ?? -1) < 0 ? 'Invalid' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: weightCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Total Sale Wt (kg)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: saleAmtCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                          labelText: 'Sale Income ($currency)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: buyerCtrl,
                decoration:
                    const InputDecoration(labelText: 'Buyer Name (optional)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Closing Notes'),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    await ref.read(farmRepoProvider).completeFlock(
                          flock: flock,
                          finalBirdCount:
                              int.parse(finalCountCtrl.text.trim()),
                          saleWeightKg: double.tryParse(weightCtrl.text.trim()),
                          saleAmount: double.tryParse(saleAmtCtrl.text.trim()),
                          buyerName: buyerCtrl.text.trim(),
                          notes: notesCtrl.text.trim(),
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Complete & Save Batch'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? color;

  const _FinRow(this.label, this.value, {this.bold = false, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              color: bold ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: color ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
