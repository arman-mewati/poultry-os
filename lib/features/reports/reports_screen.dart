import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/export_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/farm_charts.dart';
import '../../core/widgets/glass_components.dart';
import '../care/widgets/quick_entry_sheets.dart';

enum ReportDateFilter { today, last7, last30, all, custom }

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportDateFilter _dateFilter = ReportDateFilter.last30;
  DateTimeRange? _customRange;
  String? _selectedFlockId;
  String? _selectedShedId;
  int _subTab = 0; // 0 = Performance, 1 = Finance

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final farm = ref.watch(farmStreamProvider).value;
    final currency = farm?.currencySymbol ?? '₹';
    final flocks = ref.watch(flocksStreamProvider).value ?? [];
    final sheds = ref.watch(shedsStreamProvider).value ?? [];
    final mortalities = ref.watch(mortalityStreamProvider).value ?? [];
    final feeds = ref.watch(feedStreamProvider).value ?? [];
    final waters = ref.watch(waterStreamProvider).value ?? [];
    final weights = ref.watch(weightStreamProvider).value ?? [];
    final expenses = ref.watch(expensesStreamProvider).value ?? [];
    final sales = ref.watch(salesStreamProvider).value ?? [];

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    DateTime? rangeStart;
    DateTime rangeEnd = now.add(const Duration(days: 1));
    String rangeLabel = 'All Time';

    switch (_dateFilter) {
      case ReportDateFilter.today:
        rangeStart = todayStart;
        rangeLabel = 'Today';
        break;
      case ReportDateFilter.last7:
        rangeStart = todayStart.subtract(const Duration(days: 6));
        rangeLabel = 'Last 7 Days';
        break;
      case ReportDateFilter.last30:
        rangeStart = todayStart.subtract(const Duration(days: 29));
        rangeLabel = 'Last 30 Days';
        break;
      case ReportDateFilter.custom:
        if (_customRange != null) {
          rangeStart = _customRange!.start;
          rangeEnd = _customRange!.end.add(const Duration(days: 1));
          rangeLabel =
              '${DateFormat('dd MMM').format(_customRange!.start)} - ${DateFormat('dd MMM').format(_customRange!.end)}';
        }
        break;
      case ReportDateFilter.all:
        rangeLabel = 'All Time';
        break;
    }

    bool inDate(DateTime d) {
      if (rangeStart != null && d.isBefore(rangeStart)) return false;
      if (!d.isBefore(rangeEnd)) return false;
      return true;
    }

    final filteredFlocks = flocks.where((f) {
      if (_selectedFlockId != null && f.id != _selectedFlockId) return false;
      if (_selectedShedId != null && f.shedId != _selectedShedId) return false;
      return true;
    }).toList();
    final flockIds = filteredFlocks.map((f) => f.id).toSet();

    final fMort = mortalities
        .where((m) => inDate(m.date) && flockIds.contains(m.flockId))
        .toList();
    final fFeed = feeds
        .where((f) => inDate(f.date) && flockIds.contains(f.flockId))
        .toList();
    final fWater = waters
        .where((w) => inDate(w.date) && flockIds.contains(w.flockId))
        .toList();
    final fWeight = weights
        .where((w) => inDate(w.date) && flockIds.contains(w.flockId))
        .toList();
    final fExp = expenses.where((e) {
      if (!inDate(e.date)) return false;
      if (_selectedFlockId != null && e.flockId != _selectedFlockId) {
        return false;
      }
      return true;
    }).toList();
    final fSales = sales.where((s) {
      if (!inDate(s.date)) return false;
      if (_selectedFlockId != null && s.flockId != _selectedFlockId) {
        return false;
      }
      return true;
    }).toList();

    final totalPlaced =
        filteredFlocks.fold<int>(0, (s, f) => s + f.initialQuantity);
    final currentLive =
        filteredFlocks.fold<int>(0, (s, f) => s + f.currentLiveBirds);
    final cumMortality =
        filteredFlocks.fold<int>(0, (s, f) => s + (f.initialQuantity - f.currentLiveBirds));
    final mortalityRatePct =
        totalPlaced > 0 ? (cumMortality / totalPlaced) * 100.0 : 0.0;

    final totalFeedKg = fFeed.fold<double>(0, (s, f) => s + f.quantityKg);

    // Average bird weight: Total sampled bird weight / Number of sampled birds
    final totalSampleWeight =
        fWeight.fold<double>(0, (s, w) => s + w.totalSampleWeightKg);
    final totalSampleBirds = fWeight.fold<int>(0, (s, w) => s + w.sampleSize);
    final avgBirdWeightKg =
        totalSampleBirds > 0 ? totalSampleWeight / totalSampleBirds : 0.0;

    final latestWeightKg =
        fWeight.isNotEmpty ? fWeight.first.avgWeightKg : avgBirdWeightKg;
    final estimatedBiomassKg = currentLive * latestWeightKg;

    // FCR: Cumulative feed consumed (kg) / Net live-weight gain (kg)
    double? fcr;
    if (filteredFlocks.isNotEmpty && latestWeightKg > 0 && currentLive > 0) {
      final totalInitialBiomass = filteredFlocks.fold<double>(
          0, (s, f) => s + (f.initialQuantity * f.initialWeightKg));
      final netGainKg = estimatedBiomassKg - totalInitialBiomass;
      if (netGainKg > 0 && totalFeedKg > 0) {
        fcr = totalFeedKg / netGainKg;
      }
    }

    final totalExpenses = fExp.fold<double>(0, (s, e) => s + e.amount);
    final totalIncome = fSales.fold<double>(0, (s, x) => s + x.totalAmount);
    final netPL = totalIncome - totalExpenses;

    final expBreakdown = <String, double>{
      'Chick Purchase': fExp
          .where((e) => e.category == 'chickPurchase')
          .fold(0, (s, e) => s + e.amount),
      'Feed':
          fExp.where((e) => e.category == 'feed').fold(0, (s, e) => s + e.amount),
      'Medicine': fExp
          .where((e) => e.category == 'medicine')
          .fold(0, (s, e) => s + e.amount),
      'Labour': fExp
          .where((e) => e.category == 'labour')
          .fold(0, (s, e) => s + e.amount),
      'Electricity': fExp
          .where((e) => e.category == 'electricity')
          .fold(0, (s, e) => s + e.amount),
      'Other': fExp
          .where((e) => e.category == 'other')
          .fold(0, (s, e) => s + e.amount),
    };

    final reportSummary = FarmReportSummary(
      farmName: farm?.name ?? 'PoultryOS Farm',
      dateRangeLabel: rangeLabel,
      currencySymbol: currency,
      totalPlaced: totalPlaced,
      currentLive: currentLive,
      totalMortality: cumMortality,
      mortalityRatePct: mortalityRatePct,
      totalFeedKg: totalFeedKg,
      avgWeightKg: avgBirdWeightKg,
      estimatedBiomassKg: estimatedBiomassKg,
      fcr: fcr,
      totalExpenses: totalExpenses,
      totalIncome: totalIncome,
      netProfitLoss: netPL,
      expenseBreakdown: expBreakdown,
      flockRows: filteredFlocks
          .map((f) => [
                f.batchName,
                f.breed,
                f.status,
                '${f.initialQuantity}',
                '${f.currentLiveBirds}',
                '${f.initialQuantity - f.currentLiveBirds}',
              ])
          .toList(),
    );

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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          strings.reportsTitle,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(LucideIcons.share2),
                        onSelected: (v) =>
                            _handleExport(context, v, reportSummary),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                              value: 'print',
                              child: Text('Print / Preview PDF')),
                          PopupMenuItem(
                              value: 'pdf', child: Text('Share PDF Report')),
                          PopupMenuItem(
                              value: 'csv', child: Text('Export & Share CSV')),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Date & Batch Filters
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChip(
                          label: 'Today',
                          selected: _dateFilter == ReportDateFilter.today,
                          onTap: () => setState(
                              () => _dateFilter = ReportDateFilter.today),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: '7 Days',
                          selected: _dateFilter == ReportDateFilter.last7,
                          onTap: () => setState(
                              () => _dateFilter = ReportDateFilter.last7),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: '30 Days',
                          selected: _dateFilter == ReportDateFilter.last30,
                          onTap: () => setState(
                              () => _dateFilter = ReportDateFilter.last30),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'All',
                          selected: _dateFilter == ReportDateFilter.all,
                          onTap: () => setState(
                              () => _dateFilter = ReportDateFilter.all),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: _dateFilter == ReportDateFilter.custom &&
                                  _customRange != null
                              ? rangeLabel
                              : 'Custom',
                          selected: _dateFilter == ReportDateFilter.custom,
                          onTap: () async {
                            final picked = await showDateRangePicker(
                              context: context,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setState(() {
                                _customRange = picked;
                                _dateFilter = ReportDateFilter.custom;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: _selectedFlockId,
                          isDense: true,
                          decoration: const InputDecoration(
                            labelText: 'Batch',
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                                value: null, child: Text('All Batches')),
                            ...flocks.map((f) => DropdownMenuItem<String?>(
                                value: f.id, child: Text(f.batchName))),
                          ],
                          onChanged: (v) =>
                              setState(() => _selectedFlockId = v),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: _selectedShedId,
                          isDense: true,
                          decoration: const InputDecoration(
                            labelText: 'Shed',
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                                value: null, child: Text('All Sheds')),
                            ...sheds.map((s) => DropdownMenuItem<String?>(
                                value: s.id, child: Text(s.name))),
                          ],
                          onChanged: (v) =>
                              setState(() => _selectedShedId = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Sub-tab switcher
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SubTabBtn(
                            label: strings.performance,
                            selected: _subTab == 0,
                            onTap: () => setState(() => _subTab = 0),
                          ),
                        ),
                        Expanded(
                          child: _SubTabBtn(
                            label: strings.finance,
                            selected: _subTab == 1,
                            onTap: () => setState(() => _subTab = 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_subTab == 0) ...[
                    // Poultry Performance Metrics
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.48,
                      children: [
                        MetricCard(
                          label: 'Mortality Rate',
                          value: '${mortalityRatePct.toStringAsFixed(2)}%',
                          subtitle: '$cumMortality / $totalPlaced',
                          icon: LucideIcons.heartCrack,
                          iconColor: AppColors.danger,
                        ),
                        MetricCard(
                          label: 'FCR',
                          value: fcr != null ? fcr.toStringAsFixed(2) : 'N/A',
                          subtitle: 'Feed / Gain',
                          icon: LucideIcons.gauge,
                          iconColor: AppColors.primary,
                        ),
                        MetricCard(
                          label: 'Avg Bird Weight',
                          value: avgBirdWeightKg > 0
                              ? '${avgBirdWeightKg.toStringAsFixed(3)} kg'
                              : 'N/A',
                          icon: LucideIcons.scale,
                          iconColor: AppColors.success,
                        ),
                        MetricCard(
                          label: 'Est. Live Biomass',
                          value: '${estimatedBiomassKg.toStringAsFixed(1)} kg',
                          subtitle: '$currentLive birds',
                          icon: LucideIcons.activity,
                          iconColor: AppColors.accent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SolidCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Feed Consumption',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 12),
                          SimpleBarChart(
                            points: _dailyPoints(fFeed, (x) => x.date,
                                (x) => x.quantityKg),
                            color: AppColors.accent,
                            unitSuffix: ' kg',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SolidCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Mortality Trend',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 12),
                          TrendLineChart(
                            points: _dailyPoints(fMort, (x) => x.date,
                                (x) => x.quantity.toDouble()),
                            color: AppColors.danger,
                            unitSuffix: ' birds',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SolidCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Water Consumption',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 12),
                          TrendLineChart(
                            points: _dailyPoints(fWater, (x) => x.date,
                                (x) => x.quantityLiters),
                            color: const Color(0xFF3A7CA5),
                            unitSuffix: ' L',
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Finance Reports
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.5,
                      children: [
                        MetricCard(
                          label: 'Total Expenses',
                          value: '$currency${totalExpenses.toStringAsFixed(0)}',
                          icon: LucideIcons.trendingDown,
                          iconColor: AppColors.danger,
                        ),
                        MetricCard(
                          label: 'Sales Revenue',
                          value: '$currency${totalIncome.toStringAsFixed(0)}',
                          icon: LucideIcons.trendingUp,
                          iconColor: AppColors.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SolidCard(
                      color: netPL >= 0
                          ? AppColors.successTint
                          : AppColors.dangerTint,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Estimated Net Profit / Loss',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${netPL >= 0 ? '+' : ''}$currency${netPL.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: netPL >= 0
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => showAddExpenseSheet(context, ref),
                            icon: const Icon(LucideIcons.minus, size: 16),
                            label: const Text('Add Expense'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                            ),
                            onPressed: () =>
                                _showAddSaleSheet(context, ref, currency),
                            icon: const Icon(LucideIcons.plus, size: 16),
                            label: const Text('Add Sale'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SolidCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Expenses Breakdown',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 14),
                          ExpensePieChart(
                            data: expBreakdown,
                            currencySymbol: currency,
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _handleExport(context, 'print', reportSummary),
                          icon: const Icon(LucideIcons.fileText, size: 17),
                          label: Text(strings.exportPdf),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _handleExport(context, 'csv', reportSummary),
                          icon: const Icon(LucideIcons.table, size: 17),
                          label: Text(strings.exportCsv),
                        ),
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<ChartPoint> _dailyPoints<T>(
    List<T> items,
    DateTime Function(T) getDate,
    double Function(T) getVal,
  ) {
    final map = <String, double>{};
    final sorted = [...items]
      ..sort((a, b) => getDate(a).compareTo(getDate(b)));
    for (final item in sorted) {
      final k = DateFormat('dd/MM').format(getDate(item));
      map[k] = (map[k] ?? 0) + getVal(item);
    }
    return map.entries.map((e) => ChartPoint(e.key, e.value)).toList();
  }

  Future<void> _handleExport(
    BuildContext context,
    String action,
    FarmReportSummary summary,
  ) async {
    try {
      if (action == 'print') {
        await ExportService.printOrPreviewPdf(summary);
      } else if (action == 'pdf') {
        final file = await ExportService.savePdfFile(summary);
        await ExportService.shareFile(file, subject: 'PoultryOS PDF Report');
      } else if (action == 'csv') {
        final file = await ExportService.saveCsvFile(summary);
        await ExportService.shareFile(file, subject: 'PoultryOS CSV Report');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export error: $e')),
        );
      }
    }
  }

  Future<void> _showAddSaleSheet(
    BuildContext context,
    WidgetRef ref,
    String currency,
  ) async {
    final farm = ref.read(farmStreamProvider).value;
    if (farm == null) return;
    final flocks = ref.read(flocksStreamProvider).value ?? [];

    String saleType = 'liveBirds';
    String? flockId;
    final qtyCtrl = TextEditingController();
    final wtCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final buyerCtrl = TextEditingController();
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
                Text('Record Farm Sale',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: saleType,
                  decoration: const InputDecoration(labelText: 'Sale Type'),
                  items: const [
                    DropdownMenuItem(
                        value: 'liveBirds', child: Text('Live Birds')),
                    DropdownMenuItem(value: 'eggs', child: Text('Eggs')),
                    DropdownMenuItem(value: 'manure', child: Text('Manure')),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => saleType = v);
                  },
                ),
                const SizedBox(height: 12),
                if (flocks.isNotEmpty) ...[
                  DropdownButtonFormField<String?>(
                    initialValue: flockId,
                    decoration:
                        const InputDecoration(labelText: 'Batch (optional)'),
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('General Sale')),
                      ...flocks.map((f) => DropdownMenuItem<String?>(
                          value: f.id, child: Text(f.batchName))),
                    ],
                    onChanged: (v) => setState(() => flockId = v),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Quantity'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: wtCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Weight (kg)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: amtCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                            labelText: 'Total Amount ($currency)'),
                        validator: (v) =>
                            (double.tryParse(v ?? '') ?? 0) <= 0
                                ? 'Enter > 0'
                                : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: buyerCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Buyer Name'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success),
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      await ref.read(farmRepoProvider).addSale(
                            farmId: farm.id,
                            flockId: flockId,
                            saleType: saleType,
                            quantity: int.tryParse(qtyCtrl.text.trim()) ?? 0,
                            totalWeightKg:
                                double.tryParse(wtCtrl.text.trim()),
                            totalAmount: double.parse(amtCtrl.text.trim()),
                            buyerName: buyerCtrl.text.trim(),
                            date: DateTime.now(),
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save Sale'),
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

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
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
          color: selected ? AppColors.primary : AppColors.surface,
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

class _SubTabBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubTabBtn({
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
    );
  }
}
