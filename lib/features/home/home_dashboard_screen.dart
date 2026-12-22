import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/farm_charts.dart';
import '../../core/widgets/glass_components.dart';
import '../care/widgets/quick_entry_sheets.dart';

class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() =>
      _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen> {
  int _selectedChartIndex = 0;

  @override
  Widget build(BuildContext context) {
    final farm = ref.watch(farmStreamProvider).value;
    final strings = ref.watch(stringsProvider);
    final sheds = ref.watch(shedsStreamProvider).value ?? [];
    final flocks = ref.watch(flocksStreamProvider).value ?? [];
    final mortalities = ref.watch(mortalityStreamProvider).value ?? [];
    final feeds = ref.watch(feedStreamProvider).value ?? [];
    final waters = ref.watch(waterStreamProvider).value ?? [];
    final weights = ref.watch(weightStreamProvider).value ?? [];
    final inventory = ref.watch(inventoryStreamProvider).value ?? [];
    final tasks = ref.watch(tasksStreamProvider).value ?? [];
    final vaccinations = ref.watch(vaccinationsStreamProvider).value ?? [];
    final notifications = ref.watch(notificationsStreamProvider).value ?? [];

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final activeFlocks = flocks.where((f) => f.status == 'active').toList();
    final activeSheds = sheds.where((s) => s.isActive).toList();

    final totalLiveBirds =
        activeFlocks.fold<int>(0, (s, f) => s + f.currentLiveBirds);

    final todayMortality = mortalities
        .where((m) => !m.date.isBefore(todayStart))
        .fold<int>(0, (s, m) => s + m.quantity);

    final todayFeedKg = feeds
        .where((f) => !f.date.isBefore(todayStart))
        .fold<double>(0, (s, f) => s + f.quantityKg);

    final todayWaterL = waters
        .where((w) => !w.date.isBefore(todayStart))
        .fold<double>(0, (s, w) => s + w.quantityLiters);

    final latestWeightKg =
        weights.isNotEmpty ? weights.first.avgWeightKg : 0.0;

    final feedStockItems =
        inventory.where((i) => i.category == 'Poultry Feed').toList();
    final totalFeedStock =
        feedStockItems.fold<double>(0, (s, i) => s + i.quantity);
    final feedStockUnit =
        feedStockItems.isNotEmpty ? feedStockItems.first.unit : 'bags';

    final avgAgeDays = activeFlocks.isEmpty
        ? 0
        : (activeFlocks
                    .map((f) => now.difference(f.placementDate).inDays + 1)
                    .reduce((a, b) => a + b) /
                activeFlocks.length)
            .round();

    // Dynamic alerts
    final alerts = <_DashboardAlert>[];
    for (final item in inventory) {
      if (item.quantity <= item.minThreshold) {
        alerts.add(_DashboardAlert(
          title: item.quantity <= 0
              ? '${item.name} is out of stock'
              : '${item.name} running low',
          subtitle:
              'Current stock: ${item.quantity.toStringAsFixed(1)} ${item.unit}',
          isDanger: item.quantity <= 0,
          icon: LucideIcons.packageMinus,
        ));
      }
      if (item.expiryDate != null &&
          item.expiryDate!.difference(now).inDays <= 14) {
        alerts.add(_DashboardAlert(
          title: '${item.name} expiring soon',
          subtitle:
              'Expires ${DateFormat('dd MMM yyyy').format(item.expiryDate!)}',
          isDanger: item.expiryDate!.isBefore(now),
          icon: LucideIcons.calendarClock,
        ));
      }
    }
    for (final v in vaccinations.where((v) => v.status != 'completed')) {
      if (!v.scheduledDate.isAfter(todayStart.add(const Duration(days: 1)))) {
        final overdue = v.scheduledDate.isBefore(todayStart);
        alerts.add(_DashboardAlert(
          title: overdue
              ? 'Overdue Vaccination: ${v.vaccineName}'
              : 'Vaccination Due: ${v.vaccineName}',
          subtitle: DateFormat('dd MMM yyyy').format(v.scheduledDate),
          isDanger: overdue,
          icon: LucideIcons.syringe,
        ));
      }
    }
    final thresholdPct = farm?.mortalityAlertThresholdPct ?? 2.0;
    if (totalLiveBirds > 0 &&
        (todayMortality / totalLiveBirds) * 100 >= thresholdPct) {
      alerts.add(_DashboardAlert(
        title: 'Mortality above threshold',
        subtitle: '$todayMortality birds recorded today',
        isDanger: true,
        icon: LucideIcons.triangleAlert,
      ));
    }
    if (activeFlocks.isNotEmpty && todayFeedKg == 0 && todayWaterL == 0) {
      alerts.add(_DashboardAlert(
        title: 'Daily farm log pending',
        subtitle: 'No feed or water entries logged yet today',
        isDanger: false,
        icon: LucideIcons.clipboardList,
      ));
    }

    final unreadNotifs = notifications.where((n) => !n.isRead).length;
    final healthHealthy =
        alerts.where((a) => a.isDanger).isEmpty && alerts.length <= 1;

    final greeting = now.hour < 12
        ? strings.goodMorning
        : (now.hour < 17 ? strings.goodAfternoon : strings.goodEvening);

    final todayTasks = tasks.where((t) {
      final d = DateTime(
          t.dueDateTime.year, t.dueDateTime.month, t.dueDateTime.day);
      return d == todayStart || (t.status != 'completed' && d.isBefore(todayStart));
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // A. Header
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              greeting,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              farm?.name ?? 'PoultryOS Farm',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            Text(
                              DateFormat('EEEE, dd MMM yyyy').format(now),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => context.push('/search'),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(color: AppColors.divider),
                          ),
                        ),
                        icon: const Icon(LucideIcons.search, size: 19),
                      ),
                      const SizedBox(width: 8),
                      Stack(
                        children: [
                          IconButton(
                            onPressed: () => context.push('/notifications'),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side:
                                    const BorderSide(color: AppColors.divider),
                              ),
                            ),
                            icon: const Icon(LucideIcons.bell, size: 19),
                          ),
                          if (unreadNotifs > 0)
                            Positioned(
                              right: 6,
                              top: 6,
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: const BoxDecoration(
                                  color: AppColors.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => context.push('/settings'),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: Text(
                              (farm?.ownerName.isNotEmpty ?? false)
                                  ? farm!.ownerName[0].toUpperCase()
                                  : 'P',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // B. Active Farm Overview Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.16),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              strings.activeFarmOverview,
                              style: const TextStyle(
                                color: Color(0xCCFFFFFF),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: healthHealthy
                                    ? AppColors.success.withValues(alpha: 0.22)
                                    : AppColors.warning.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                healthHealthy ? 'Healthy' : 'Needs Attention',
                                style: TextStyle(
                                  color: healthHealthy
                                      ? const Color(0xFF9BE7C4)
                                      : const Color(0xFFFFD88D),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          NumberFormat('#,##0').format(totalLiveBirds),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1,
                          ),
                        ),
                        const Text(
                          'Total Live Birds',
                          style: TextStyle(
                            color: Color(0xB3FFFFFF),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(color: Color(0x26FFFFFF), height: 1),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _OverviewStat(
                              label: 'Active Batches',
                              value: '${activeFlocks.length}',
                            ),
                            _OverviewStat(
                              label: 'Active Sheds',
                              value: '${activeSheds.length}',
                            ),
                            _OverviewStat(
                              label: 'Avg Flock Age',
                              value: '$avgAgeDays d',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // C. Key Performance Cards
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.42,
                    children: [
                      MetricCard(
                        label: strings.liveBirds,
                        value: NumberFormat('#,##0').format(totalLiveBirds),
                        subtitle: '${activeFlocks.length} batches',
                        icon: LucideIcons.bird,
                        iconColor: AppColors.primary,
                      ),
                      MetricCard(
                        label: strings.todaysMortality,
                        value: '$todayMortality',
                        subtitle: 'Today',
                        icon: LucideIcons.heartCrack,
                        iconColor: AppColors.danger,
                      ),
                      MetricCard(
                        label: strings.feedConsumed,
                        value: '${todayFeedKg.toStringAsFixed(1)} kg',
                        subtitle: 'Today',
                        icon: LucideIcons.wheat,
                        iconColor: AppColors.accent,
                      ),
                      MetricCard(
                        label: strings.waterConsumption,
                        value: '${todayWaterL.toStringAsFixed(0)} L',
                        subtitle: 'Today',
                        icon: LucideIcons.droplets,
                        iconColor: const Color(0xFF3A7CA5),
                      ),
                      MetricCard(
                        label: strings.averageWeight,
                        value: latestWeightKg > 0
                            ? '${latestWeightKg.toStringAsFixed(3)} kg'
                            : 'N/A',
                        subtitle: 'Latest sample',
                        icon: LucideIcons.scale,
                        iconColor: AppColors.success,
                      ),
                      MetricCard(
                        label: strings.feedStock,
                        value:
                            '${totalFeedStock.toStringAsFixed(1)} $feedStockUnit',
                        subtitle: '${feedStockItems.length} items',
                        icon: LucideIcons.boxes,
                        iconColor: AppColors.warning,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // E. Quick Actions
                  Text(
                    strings.quickActions,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.15,
                    children: [
                      _QuickActionButton(
                        icon: LucideIcons.heartCrack,
                        label: strings.addMortality,
                        color: AppColors.danger,
                        onTap: () => showAddMortalitySheet(context, ref),
                      ),
                      _QuickActionButton(
                        icon: LucideIcons.wheat,
                        label: strings.addFeed,
                        color: AppColors.accent,
                        onTap: () => showAddFeedSheet(context, ref),
                      ),
                      _QuickActionButton(
                        icon: LucideIcons.scale,
                        label: strings.recordWeight,
                        color: AppColors.success,
                        onTap: () => showRecordWeightSheet(context, ref),
                      ),
                      _QuickActionButton(
                        icon: LucideIcons.droplets,
                        label: strings.addWater,
                        color: const Color(0xFF3A7CA5),
                        onTap: () => showAddWaterSheet(context, ref),
                      ),
                      _QuickActionButton(
                        icon: LucideIcons.receipt,
                        label: strings.addExpense,
                        color: AppColors.primary,
                        onTap: () => showAddExpenseSheet(context, ref),
                      ),
                      _QuickActionButton(
                        icon: LucideIcons.check,
                        label: strings.addTask,
                        color: AppColors.warning,
                        onTap: () => showAddTaskSheet(context, ref),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // D. Daily Performance Charts
                  Text(
                    strings.dailyPerformance,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  SolidCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _ChartChip(
                                label: 'Feed (kg)',
                                selected: _selectedChartIndex == 0,
                                onTap: () =>
                                    setState(() => _selectedChartIndex = 0),
                              ),
                              const SizedBox(width: 8),
                              _ChartChip(
                                label: 'Mortality',
                                selected: _selectedChartIndex == 1,
                                onTap: () =>
                                    setState(() => _selectedChartIndex = 1),
                              ),
                              const SizedBox(width: 8),
                              _ChartChip(
                                label: 'Weight (kg)',
                                selected: _selectedChartIndex == 2,
                                onTap: () =>
                                    setState(() => _selectedChartIndex = 2),
                              ),
                              const SizedBox(width: 8),
                              _ChartChip(
                                label: 'Water (L)',
                                selected: _selectedChartIndex == 3,
                                onTap: () =>
                                    setState(() => _selectedChartIndex = 3),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildSelectedChart(
                          feeds: feeds,
                          mortalities: mortalities,
                          weights: weights,
                          waters: waters,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // F. Today's Tasks
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        strings.todaysTasks,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      TextButton(
                        onPressed: () => showAddTaskSheet(context, ref),
                        child: const Text('+ Add Task'),
                      ),
                    ],
                  ),
                  if (todayTasks.isEmpty)
                    SolidCard(
                      child: Row(
                        children: [
                          const Icon(LucideIcons.circleCheckBig,
                              color: AppColors.success, size: 20),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'No pending tasks for today.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...todayTasks.take(5).map((task) {
                      final done = task.status == 'completed';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SolidCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          onTap: () => ref
                              .read(farmRepoProvider)
                              .toggleTaskStatus(task),
                          child: Row(
                            children: [
                              Icon(
                                done
                                    ? LucideIcons.circleCheck
                                    : LucideIcons.circle,
                                color: done
                                    ? AppColors.success
                                    : AppColors.textSecondary,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      task.title,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        decoration: done
                                            ? TextDecoration.lineThrough
                                            : null,
                                        color: done
                                            ? AppColors.textSecondary
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${DateFormat('hh:mm a').format(task.dueDateTime)}${task.assignedPerson.isNotEmpty ? ' • ${task.assignedPerson}' : ''}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              StatusPill(
                                label: done
                                    ? 'Done'
                                    : task.priority.toUpperCase(),
                                color: done
                                    ? AppColors.success
                                    : (task.priority == 'high'
                                        ? AppColors.danger
                                        : AppColors.warning),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 18),

                  // G. Alerts Section
                  Text(
                    strings.alerts,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  if (alerts.isEmpty)
                    const SolidCard(
                      child: Row(
                        children: [
                          Icon(LucideIcons.shieldCheck,
                              color: AppColors.success, size: 20),
                          SizedBox(width: 10),
                          Text(
                            'All farm systems normal. No active alerts.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...alerts.map((a) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: SolidCard(
                            color: a.isDanger
                                ? AppColors.dangerTint
                                : AppColors.secondary,
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(
                                  a.icon,
                                  color: a.isDanger
                                      ? AppColors.danger
                                      : AppColors.warning,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        a.title,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        a.subtitle,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedChart({
    required List<FeedRecord> feeds,
    required List<MortalityRecord> mortalities,
    required List<WeightRecord> weights,
    required List<WaterRecord> waters,
  }) {
    final now = DateTime.now();
    List<ChartPoint> groupLast7Days(
        double Function(DateTime dayStart, DateTime dayEnd) sumFn) {
      final list = <ChartPoint>[];
      for (int i = 6; i >= 0; i--) {
        final d = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: i));
        final end = d.add(const Duration(days: 1));
        list.add(ChartPoint(DateFormat('dd/MM').format(d), sumFn(d, end)));
      }
      return list;
    }

    switch (_selectedChartIndex) {
      case 0:
        final pts = groupLast7Days((s, e) => feeds
            .where((x) => !x.date.isBefore(s) && x.date.isBefore(e))
            .fold<double>(0, (acc, x) => acc + x.quantityKg));
        return SimpleBarChart(
          points: pts,
          color: AppColors.accent,
          unitSuffix: ' kg',
        );
      case 1:
        final pts = groupLast7Days((s, e) => mortalities
            .where((x) => !x.date.isBefore(s) && x.date.isBefore(e))
            .fold<double>(0, (acc, x) => acc + x.quantity));
        return TrendLineChart(
          points: pts,
          color: AppColors.danger,
          unitSuffix: ' birds',
        );
      case 2:
        final sorted = [...weights]
          ..sort((a, b) => a.date.compareTo(b.date));
        final pts = sorted
            .take(10)
            .map((w) => ChartPoint(
                DateFormat('dd/MM').format(w.date), w.avgWeightKg))
            .toList();
        return TrendLineChart(
          points: pts,
          color: AppColors.success,
          unitSuffix: ' kg',
        );
      default:
        final pts = groupLast7Days((s, e) => waters
            .where((x) => !x.date.isBefore(s) && x.date.isBefore(e))
            .fold<double>(0, (acc, x) => acc + x.quantityLiters));
        return TrendLineChart(
          points: pts,
          color: const Color(0xFF3A7CA5),
          unitSuffix: ' L',
        );
    }
  }
}

class _OverviewStat extends StatelessWidget {
  final String label;
  final String value;
  const _OverviewStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xB3FFFFFF),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SolidCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChartChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _DashboardAlert {
  final String title;
  final String subtitle;
  final bool isDanger;
  final IconData icon;

  _DashboardAlert({
    required this.title,
    required this.subtitle,
    required this.isDanger,
    required this.icon,
  });
}
