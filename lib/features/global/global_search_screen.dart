import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_components.dart';

class GlobalSearchScreen extends ConsumerStatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  ConsumerState<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends ConsumerState<GlobalSearchScreen> {
  final _queryCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final q = _query.trim().toLowerCase();

    final flocks = (ref.watch(flocksStreamProvider).value ?? [])
        .where((f) =>
            q.isNotEmpty &&
            (f.batchName.toLowerCase().contains(q) ||
                f.breed.toLowerCase().contains(q)))
        .toList();
    final inventory = (ref.watch(inventoryStreamProvider).value ?? [])
        .where((i) =>
            q.isNotEmpty &&
            (i.name.toLowerCase().contains(q) ||
                i.category.toLowerCase().contains(q)))
        .toList();
    final meds = (ref.watch(healthStreamProvider).value ?? [])
        .where((m) =>
            q.isNotEmpty && m.medicineName.toLowerCase().contains(q))
        .toList();
    final tasks = (ref.watch(tasksStreamProvider).value ?? [])
        .where((t) => q.isNotEmpty && t.title.toLowerCase().contains(q))
        .toList();
    final expenses = (ref.watch(expensesStreamProvider).value ?? [])
        .where((e) => q.isNotEmpty && e.title.toLowerCase().contains(q))
        .toList();

    final hasResults = flocks.isNotEmpty ||
        inventory.isNotEmpty ||
        meds.isNotEmpty ||
        tasks.isNotEmpty ||
        expenses.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: TextField(
          controller: _queryCtrl,
          autofocus: true,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: strings.searchHint,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ),
      body: q.isEmpty
          ? const EmptyStateView(
              icon: LucideIcons.search,
              title: 'Search PoultryOS',
              subtitle:
                  'Find flocks, batch IDs, inventory items, medicines, tasks, or expenses.',
            )
          : !hasResults
              ? const EmptyStateView(
                  icon: LucideIcons.searchX,
                  title: 'No matching records',
                  subtitle: 'Try a different keyword or batch name.',
                )
              : ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    if (flocks.isNotEmpty) ...[
                      Text('Flocks (${flocks.length})',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      ...flocks.map((f) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: SolidCard(
                              onTap: () => context.push('/flocks/${f.id}'),
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  const Icon(LucideIcons.bird,
                                      size: 18, color: AppColors.primary),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text('${f.batchName} (${f.breed})'),
                                  ),
                                  Text('${f.currentLiveBirds} live'),
                                ],
                              ),
                            ),
                          )),
                      const SizedBox(height: 12),
                    ],
                    if (inventory.isNotEmpty) ...[
                      Text('Inventory (${inventory.length})',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      ...inventory.map((i) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: SolidCard(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  const Icon(LucideIcons.package,
                                      size: 18, color: AppColors.accent),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(i.name)),
                                  Text(
                                      '${i.quantity.toStringAsFixed(1)} ${i.unit}'),
                                ],
                              ),
                            ),
                          )),
                      const SizedBox(height: 12),
                    ],
                    if (meds.isNotEmpty) ...[
                      Text('Medicines (${meds.length})',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      ...meds.map((m) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: SolidCard(
                              padding: const EdgeInsets.all(14),
                              child: Text('${m.medicineName} — ${m.reason}'),
                            ),
                          )),
                      const SizedBox(height: 12),
                    ],
                    if (tasks.isNotEmpty) ...[
                      Text('Tasks (${tasks.length})',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      ...tasks.map((t) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: SolidCard(
                              padding: const EdgeInsets.all(14),
                              child: Text('${t.title} (${t.status})'),
                            ),
                          )),
                      const SizedBox(height: 12),
                    ],
                    if (expenses.isNotEmpty) ...[
                      Text('Expenses (${expenses.length})',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      ...expenses.map((e) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: SolidCard(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(e.title),
                                  Text(e.amount.toStringAsFixed(0)),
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
