import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_components.dart';
import 'widgets/quick_entry_sheets.dart';

class CareScreen extends ConsumerStatefulWidget {
  const CareScreen({super.key});

  @override
  ConsumerState<CareScreen> createState() => _CareScreenState();
}

class _CareScreenState extends ConsumerState<CareScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);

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
                      strings.careTitle,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      switch (_tabIndex) {
                        case 0:
                          _showAddDailyLogSheet(context, ref);
                          break;
                        case 1:
                          _showAddVaccinationSheet(context, ref);
                          break;
                        case 2:
                          _showAddMedicineSheet(context, ref);
                          break;
                        case 3:
                          showAddTaskSheet(context, ref);
                          break;
                      }
                    },
                    icon: const Icon(LucideIcons.plus, size: 17),
                    label: Text(
                      _tabIndex == 0
                          ? 'Daily Log'
                          : (_tabIndex == 1
                              ? 'Vaccine'
                              : (_tabIndex == 2 ? 'Medicine' : 'Task')),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  _CarePill(
                    label: strings.dailyLogs,
                    selected: _tabIndex == 0,
                    onTap: () => setState(() => _tabIndex = 0),
                  ),
                  const SizedBox(width: 8),
                  _CarePill(
                    label: strings.vaccinations,
                    selected: _tabIndex == 1,
                    onTap: () => setState(() => _tabIndex = 1),
                  ),
                  const SizedBox(width: 8),
                  _CarePill(
                    label: strings.medicine,
                    selected: _tabIndex == 2,
                    onTap: () => setState(() => _tabIndex = 2),
                  ),
                  const SizedBox(width: 8),
                  _CarePill(
                    label: strings.tasks,
                    selected: _tabIndex == 3,
                    onTap: () => setState(() => _tabIndex = 3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: IndexedStack(
                index: _tabIndex,
                children: const [
                  _DailyLogsTab(),
                  _VaccinationsTab(),
                  _MedicineTab(),
                  _TasksTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddDailyLogSheet(
      BuildContext context, WidgetRef ref) async {
    final flocks = (ref.read(flocksStreamProvider).value ?? [])
        .where((f) => f.status == 'active')
        .toList();
    if (flocks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create an active flock first.')),
      );
      return;
    }

    Flock selectedFlock = flocks.first;
    DateTime date = DateTime.now();
    final mortCtrl = TextEditingController(text: '0');
    final cullCtrl = TextEditingController(text: '0');
    final feedCtrl = TextEditingController(text: '0');
    final waterCtrl = TextEditingController(text: '0');
    final wtCtrl = TextEditingController();
    final tempCtrl = TextEditingController();
    final humCtrl = TextEditingController();
    final obsCtrl = TextEditingController();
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
                Text('New Daily Farm Log',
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
                        controller: mortCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Mortality'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: cullCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Culling'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: feedCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Feed (kg)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: waterCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Water (L)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: wtCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Avg Wt (kg)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: tempCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Temp (°C)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: humCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Humidity %'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: obsCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Observations (e.g. Active, good appetite)'),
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
                      await ref.read(farmRepoProvider).recordDailyLog(
                            flock: selectedFlock,
                            date: date,
                            mortalityCount: int.tryParse(mortCtrl.text) ?? 0,
                            cullingCount: int.tryParse(cullCtrl.text) ?? 0,
                            feedConsumedKg: double.tryParse(feedCtrl.text) ?? 0,
                            waterConsumedLiters:
                                double.tryParse(waterCtrl.text) ?? 0,
                            avgWeightKg: double.tryParse(wtCtrl.text),
                            temperatureC: double.tryParse(tempCtrl.text),
                            humidityPct: double.tryParse(humCtrl.text),
                            observations: obsCtrl.text.trim(),
                            notes: notesCtrl.text.trim(),
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save Daily Log'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAddVaccinationSheet(
      BuildContext context, WidgetRef ref) async {
    final flocks = (ref.read(flocksStreamProvider).value ?? [])
        .where((f) => f.status == 'active')
        .toList();
    if (flocks.isEmpty) return;

    Flock selectedFlock = flocks.first;
    DateTime schedDate = DateTime.now().add(const Duration(days: 1));
    final nameCtrl = TextEditingController();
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
                Text('Schedule Vaccination',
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
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Vaccine Name (e.g. Lasota / IBD)'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: schedDate,
                      firstDate:
                          DateTime.now().subtract(const Duration(days: 7)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => schedDate = d);
                  },
                  child: InputDecorator(
                    decoration:
                        const InputDecoration(labelText: 'Scheduled Date'),
                    child: Text(DateFormat('dd MMM yyyy').format(schedDate)),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: qtyCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Quantity / Doses (optional)'),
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
                      await ref.read(farmRepoProvider).addVaccination(
                            flock: selectedFlock,
                            vaccineName: nameCtrl.text.trim(),
                            scheduledDate: schedDate,
                            quantity: qtyCtrl.text.trim(),
                            notes: notesCtrl.text.trim(),
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save Vaccination Schedule'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAddMedicineSheet(
      BuildContext context, WidgetRef ref) async {
    final flocks = (ref.read(flocksStreamProvider).value ?? [])
        .where((f) => f.status == 'active')
        .toList();
    if (flocks.isEmpty) return;

    Flock selectedFlock = flocks.first;
    DateTime date = DateTime.now();
    final medCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'ml');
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
                Text('Record Medicine / Treatment',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 4),
                const Text(
                  'Log veterinarian-approved treatments and medicines.',
                  style:
                      TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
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
                TextFormField(
                  controller: medCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Medicine / Supplement'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Reason / Observation'),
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
                            const InputDecoration(labelText: 'Quantity Used'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(labelText: 'Unit'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(labelText: 'Expense'),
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
                      await ref.read(farmRepoProvider).addHealthRecord(
                            flock: selectedFlock,
                            medicineName: medCtrl.text.trim(),
                            date: date,
                            reason: reasonCtrl.text.trim(),
                            quantityUsed: double.tryParse(qtyCtrl.text) ?? 0,
                            unit: unitCtrl.text.trim(),
                            relatedExpense: double.tryParse(costCtrl.text) ?? 0,
                            notes: notesCtrl.text.trim(),
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save Medicine Record'),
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

class _DailyLogsTab extends ConsumerWidget {
  const _DailyLogsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(dailyLogsStreamProvider).value ?? [];
    final flocks = ref.watch(flocksStreamProvider).value ?? [];
    final flockMap = {for (final f in flocks) f.id: f.batchName};

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
      children: [
        // Quick 4-button strip for individual records
        Row(
          children: [
            Expanded(
              child: _MiniQuickBtn(
                icon: LucideIcons.heartCrack,
                label: 'Mortality',
                color: AppColors.danger,
                onTap: () => showAddMortalitySheet(context, ref),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniQuickBtn(
                icon: LucideIcons.wheat,
                label: 'Feed',
                color: AppColors.accent,
                onTap: () => showAddFeedSheet(context, ref),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniQuickBtn(
                icon: LucideIcons.droplets,
                label: 'Water',
                color: const Color(0xFF3A7CA5),
                onTap: () => showAddWaterSheet(context, ref),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniQuickBtn(
                icon: LucideIcons.scale,
                label: 'Weight',
                color: AppColors.success,
                onTap: () => showRecordWeightSheet(context, ref),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (logs.isEmpty)
          const EmptyStateView(
            icon: LucideIcons.clipboardList,
            title: 'No daily logs yet',
            subtitle:
                'Tap "+ Daily Log" above or use the quick entry buttons to log today’s farm operations.',
          )
        else
          ...logs.map((log) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SolidCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            flockMap[log.flockId] ?? 'Batch',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            DateFormat('dd MMM yyyy').format(log.date),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          Text('Mortality: ${log.mortalityCount}'),
                          Text(
                              'Feed: ${log.feedConsumedKg.toStringAsFixed(1)} kg'),
                          Text(
                              'Water: ${log.waterConsumedLiters.toStringAsFixed(0)} L'),
                          if (log.temperatureC != null)
                            Text('Temp: ${log.temperatureC}°C'),
                        ],
                      ),
                      if (log.observations.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          log.observations,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              )),
      ],
    );
  }
}

class _VaccinationsTab extends ConsumerWidget {
  const _VaccinationsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vaxList = ref.watch(vaccinationsStreamProvider).value ?? [];
    final flocks = ref.watch(flocksStreamProvider).value ?? [];
    final flockMap = {for (final f in flocks) f.id: f.batchName};

    if (vaxList.isEmpty) {
      return const EmptyStateView(
        icon: LucideIcons.syringe,
        title: 'No vaccinations scheduled',
        subtitle: 'Schedule upcoming vaccinations to receive timely reminders.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
      itemCount: vaxList.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final v = vaxList[i];
        final isDone = v.status == 'completed';
        final color = isDone
            ? AppColors.success
            : (v.status == 'overdue' ? AppColors.danger : AppColors.warning);

        return SolidCard(
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(LucideIcons.syringe, color: color, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.vaccineName,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      '${flockMap[v.flockId] ?? 'Batch'} • ${DateFormat('dd MMM yyyy').format(v.scheduledDate)}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              if (!isDone)
                TextButton(
                  onPressed: () =>
                      ref.read(farmRepoProvider).completeVaccination(v),
                  child: const Text('Mark Done'),
                )
              else
                StatusPill(label: 'COMPLETED', color: AppColors.success),
            ],
          ),
        );
      },
    );
  }
}

class _MedicineTab extends ConsumerWidget {
  const _MedicineTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meds = ref.watch(healthStreamProvider).value ?? [];
    final flocks = ref.watch(flocksStreamProvider).value ?? [];
    final flockMap = {for (final f in flocks) f.id: f.batchName};

    if (meds.isEmpty) {
      return const EmptyStateView(
        icon: LucideIcons.pill,
        title: 'No medicine records',
        subtitle:
            'Record veterinarian-prescribed medicines, supplements, and treatments.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
      itemCount: meds.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final m = meds[i];
        return SolidCard(
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(LucideIcons.pill,
                    color: AppColors.primary, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.medicineName,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      '${flockMap[m.flockId] ?? 'Batch'} • ${m.reason.isNotEmpty ? m.reason : 'Treatment'}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${m.quantityUsed} ${m.unit}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(DateFormat('dd MMM').format(m.date),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TasksTab extends ConsumerWidget {
  const _TasksTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksStreamProvider).value ?? [];
    if (tasks.isEmpty) {
      return const EmptyStateView(
        icon: LucideIcons.check,
        title: 'No tasks created',
        subtitle:
            'Add daily farm tasks like feed check, temperature check, or shed cleaning.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
      itemCount: tasks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final t = tasks[i];
        final done = t.status == 'completed';
        final overdue = !done && t.dueDateTime.isBefore(DateTime.now());
        return SolidCard(
          onTap: () => ref.read(farmRepoProvider).toggleTaskStatus(t),
          child: Row(
            children: [
              Icon(
                done ? LucideIcons.circleCheck : LucideIcons.circle,
                color: done
                    ? AppColors.success
                    : (overdue ? AppColors.danger : AppColors.textSecondary),
                size: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    Text(
                      '${DateFormat('dd MMM, hh:mm a').format(t.dueDateTime)}${t.assignedPerson.isNotEmpty ? ' • ${t.assignedPerson}' : ''}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              StatusPill(
                label: done
                    ? 'COMPLETED'
                    : (overdue ? 'OVERDUE' : t.priority.toUpperCase()),
                color: done
                    ? AppColors.success
                    : (overdue ? AppColors.danger : AppColors.warning),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CarePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CarePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _MiniQuickBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MiniQuickBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SolidCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
