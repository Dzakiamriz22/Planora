import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/cash_flow_calc.dart';
import 'package:planora/core/calc/planora_v22_calc.dart';
import 'package:planora/core/format/formatters.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/core/theme/chart_tokens.dart';
import 'package:planora/core/theme/planora_colors.dart';
import 'package:planora/core/theme/planora_tokens.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/repositories/cash_flow_repository.dart';
import 'package:planora/data/repositories/settings_repository.dart';
import 'package:planora/features/cashflow/cash_flow_entry_sheet.dart';
import 'package:planora/features/shared/planora_providers.dart';
import 'package:planora/widgets/insight_pintar_section.dart';
import 'package:planora/widgets/planora_charts.dart';
import 'package:planora/widgets/planora_design_system.dart';
import 'package:planora/widgets/planora_widgets.dart';

class CashFlowScreen extends ConsumerStatefulWidget {
  const CashFlowScreen({super.key});

  @override
  ConsumerState<CashFlowScreen> createState() => _CashFlowScreenState();
}

class _CashFlowScreenState extends ConsumerState<CashFlowScreen> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _txFilter = 'all'; // 'all' | 'expense' | 'income'

  void _shiftMonth(int delta) {
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month + delta);
    });
  }

  Future<void> _showCategoriesManager() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _CategoriesManagerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(hideAmountsProvider);
    final summary = ref.watch(cashFlowMonthlySummaryProvider(_selectedMonth));
    final bars6m = ref.watch(cashFlowMonthlyBars6mProvider(_selectedMonth));
    final cashFlowInsights = ref.watch(cashFlowInsightsProvider);
    final now = DateTime.now();
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;
    final rawTxs =
        ref.watch(cashFlowTransactionsStreamProvider).value ?? const [];
    final rawTxById = {for (final t in rawTxs) t.id: t};
    final cs = Theme.of(context).colorScheme;
    final tokens = context.planoraColors;

    final budgetPill = switch (summary.budgetStatus) {
      ExpenseBudgetStatus.noBudget => PlanoraPill.gray('Budget belum diatur'),
      ExpenseBudgetStatus.onTrack => PlanoraPill.green('On Track'),
      ExpenseBudgetStatus.warning => PlanoraPill.yellow('Hati-hati'),
      ExpenseBudgetStatus.overBudget => PlanoraPill.danger('Over Budget'),
    };

    final expenseDonutSlices = summary.expenseByCategory
        .map(
          (c) => DonutSliceData(
            label: c.name,
            percent: c.percent,
            amount: c.amount,
            color: Color(c.color),
          ),
        )
        .toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('cashflow_fab_add'),
        onPressed: () => showCashFlowEntrySheet(context),
        backgroundColor: tokens.primary,
        foregroundColor: tokens.onPrimary,
        icon: const Icon(Icons.add),
        label: const Text('Catat'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 88),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Arus Kas',
                        style: PlanoraTypography.appBarTitle(
                          color: tokens.inkPrimary,
                        ),
                      ),
                      Text(
                        'Pemasukan dan pengeluaran harian',
                        style: PlanoraTypography.caption(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                PlanoraAppBarIconButton(
                  icon: Icons.category_outlined,
                  tooltip: 'Kelola kategori',
                  onPressed: _showCategoriesManager,
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Navigasi Bulan
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () => _shiftMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  AppFormatters.monthYear(_selectedMonth),
                  style: PlanoraTypography.cardTitle(color: tokens.inkPrimary),
                ),
                IconButton(
                  onPressed: () => _shiftMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: PlanoraSpacing.xs),

            // Kartu Ringkasan Bulanan (Sisa Kas menonjol — Bab 6.4)
            PlanoraCard(
              key: const Key('cashflow_summary_card'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SISA KAS BULAN INI',
                    style: PlanoraTypography.microLabel(
                      color: tokens.inkMuted,
                    ),
                  ),
                  const SizedBox(height: PlanoraSpacing.xxs),
                  Text(
                    AppFormatters.rupiah(summary.remainingCash),
                    key: const Key('cashflow_remaining_hero'),
                    style: PlanoraTypography.nominalLarge(
                      color: summary.remainingCash < 0
                          ? tokens.danger
                          : tokens.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pemasukan aktual − Pengeluaran − Setoran ke portofolio',
                    style: PlanoraTypography.caption(color: tokens.inkMuted),
                  ),
                  const SizedBox(height: PlanoraSpacing.sm),
                  const Divider(),
                  const SizedBox(height: PlanoraSpacing.xxs),
                  PlanoraKeyValueRow(
                    label: 'Pemasukan aktual',
                    value: AppFormatters.rupiah(summary.incomeActual),
                    valueColor: tokens.primary,
                    verticalPadding: 4,
                  ),
                  PlanoraKeyValueRow(
                    label: 'Pengeluaran',
                    value: AppFormatters.rupiah(summary.expenseActual),
                    valueColor: tokens.danger,
                    verticalPadding: 4,
                  ),
                  PlanoraKeyValueRow(
                    label: 'Setoran ke portofolio',
                    value: AppFormatters.rupiah(summary.portfolioDeposits),
                    verticalPadding: 4,
                  ),
                ],
              ),
            ),

            // Saran anti-dobel (hanya informatif, tidak pernah otomatis ubah Plan/gaji)
            if (summary.incomeAdviceMessage != null) ...[
              const SizedBox(height: 10),
              PlanoraNoteBox(
                child: Row(
                  key: const Key('cashflow_income_advice'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: tokens.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        summary.incomeAdviceMessage!,
                        style: PlanoraTypography.caption(
                          color: tokens.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: PlanoraSpacing.sm),

            // Kartu Budget Pengeluaran
            PlanoraCard(
              key: const Key('cashflow_budget_card'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Budget Pengeluaran',
                          style: PlanoraTypography.cardTitle(
                            color: tokens.inkPrimary,
                          ),
                        ),
                      ),
                      budgetPill,
                    ],
                  ),
                  const SizedBox(height: PlanoraSpacing.xs),
                  if (summary.budgetAmount == null) ...[
                    Text(
                      'Atur biaya hidup di Pengaturan untuk memantau batas pengeluaran bulanan.',
                      style: PlanoraTypography.caption(color: tokens.inkMuted),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      key: const Key('cashflow_setup_budget_button'),
                      onPressed: () => context.go('/settings'),
                      child: const Text('Atur di Pengaturan'),
                    ),
                  ] else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${summary.budgetSourceLabel}: ${AppFormatters.rupiah(summary.budgetAmount!)}',
                          style: PlanoraTypography.caption(
                            color: tokens.inkMuted,
                          ),
                        ),
                        Text(
                          PlanoraV22Calc.formatPercent(summary.budgetUsagePct),
                          style: PlanoraTypography.nominalSmall(
                            color: summary.budgetStatus ==
                                    ExpenseBudgetStatus.overBudget
                                ? tokens.danger
                                : tokens.inkPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: PlanoraSpacing.xs),
                    PlanoraProgressBar(
                      value: (summary.budgetUsagePct / 100.0).clamp(0.0, 1.0),
                      status: switch (summary.budgetStatus) {
                        ExpenseBudgetStatus.overBudget =>
                          PlanoraProgressStatus.danger,
                        ExpenseBudgetStatus.warning =>
                          PlanoraProgressStatus.warning,
                        _ => PlanoraProgressStatus.normal,
                      },
                      height: 8,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      summary.remainingBudget! >= 0
                          ? 'Sisa budget ${AppFormatters.rupiah(summary.remainingBudget!)}'
                          : 'Melebihi budget ${AppFormatters.rupiah(summary.remainingBudget!.abs())}',
                      style: PlanoraTypography.caption(
                        color: summary.remainingBudget! < 0
                            ? tokens.danger
                            : tokens.inkMuted,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            if (isCurrentMonth && cashFlowInsights.isNotEmpty) ...[
              const SizedBox(height: PlanoraSpacing.sm),
              InsightPintarSection(
                messages: cashFlowInsights,
                onDismiss: (id) {
                  ref
                      .read(settingsRepositoryProvider)
                      .dismissInsightForPeriod(
                        periodKey: AppFormatters.toYearMonth(now),
                        insightId: id,
                      );
                },
              ),
            ],

            if (summary.expenseActual > 0) ...[
              const SizedBox(height: PlanoraSpacing.sm),
              PlanoraMinimalChartCard(
                title: 'Pengeluaran per Kategori',
                subtitle: 'Sebaran pengeluaran aktual bulan ini',
                chart: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PlanoraAllocationDonutChart(
                      slices: expenseDonutSlices,
                      centerLabel: 'Keluar',
                      centerValue: PlanoraChartTokens.compactRupiah(
                        summary.expenseActual,
                      ),
                      mini: true,
                    ),
                    const SizedBox(height: PlanoraSpacing.sm),
                    Text(
                      'RINGKASAN MINGGUAN',
                      style: PlanoraTypography.microLabel(
                        color: tokens.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (var w = 0; w < 5; w++)
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'M${w + 1}',
                                  style: PlanoraTypography.chipLabel(
                                    color: tokens.inkMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  summary.weeklyExpenses[w] > 0
                                      ? PlanoraChartTokens.compactRupiah(
                                          summary.weeklyExpenses[w],
                                        )
                                      : '-',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: PlanoraTypography.chipLabel(
                                    color: tokens.inkPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            if (bars6m.any((b) => b.expenseTotal > 0)) ...[
              const SizedBox(height: PlanoraSpacing.sm),
              PlanoraMinimalChartCard(
                title: 'Pengeluaran 6 Bulan vs Budget',
                subtitle: 'Perbandingan total pengeluaran bulanan terhadap batas',
                chart: _CashFlowSixMonthBarChart(bars: bars6m),
              ),
            ],

            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'RIWAYAT TRANSAKSI',
                  style: PlanoraTypography.microLabel(color: tokens.inkMuted),
                ),
                Builder(
                  builder: (_) {
                    final filteredItems = summary.dayGroups
                        .expand((g) => g.items)
                        .where(
                          (item) =>
                              _txFilter == 'all' ||
                              (_txFilter == 'income' && item.isIncome) ||
                              (_txFilter == 'expense' && !item.isIncome),
                        )
                        .toList();
                    final filterTotal = filteredItems.fold<int>(
                      0,
                      (acc, it) => acc + it.amount,
                    );
                    return Text(
                      '${filteredItems.length} transaksi · ${AppFormatters.rupiah(filterTotal)}',
                      key: const Key('cashflow_filter_summary'),
                      style: PlanoraTypography.caption(
                        color: tokens.inkMuted,
                        weight: FontWeight.w700,
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: PlanoraSpacing.xs),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final opt in const [
                  (id: 'all', keyName: 'cashflow_filter_all', label: 'Semua'),
                  (
                    id: 'expense',
                    keyName: 'cashflow_filter_expense',
                    label: 'Belanja',
                  ),
                  (
                    id: 'income',
                    keyName: 'cashflow_filter_income',
                    label: 'Uang Masuk',
                  ),
                ])
                  ChoiceChip(
                    key: Key(opt.keyName),
                    label: Text(opt.label),
                    selected: _txFilter == opt.id,
                    selectedColor: PlanoraColors.primary,
                    labelStyle: PlanoraTypography.caption(
                      color: _txFilter == opt.id
                          ? Colors.white
                          : tokens.inkPrimary,
                      weight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _txFilter = opt.id),
                  ),
              ],
            ),
            const SizedBox(height: PlanoraSpacing.xs),

            Builder(
              builder: (_) {
                final filteredGroups = summary.dayGroups
                    .map((g) {
                      final items = g.items
                          .where(
                            (item) =>
                                _txFilter == 'all' ||
                                (_txFilter == 'income' && item.isIncome) ||
                                (_txFilter == 'expense' && !item.isIncome),
                          )
                          .toList();
                      return (group: g, items: items);
                    })
                    .where((entry) => entry.items.isNotEmpty)
                    .toList();

                if (filteredGroups.isEmpty) {
                  return PlanoraEmptyState(
                    icon: Icons.swap_vert_rounded,
                    title: summary.dayGroups.isEmpty
                        ? 'Belum ada transaksi di bulan ini'
                        : 'Tidak ada transaksi untuk filter ini',
                    nextStep: summary.dayGroups.isEmpty
                        ? 'Tekan tombol Catat untuk mencatat pemasukan atau pengeluaran dalam maksimal 3 ketukan.'
                        : 'Pilih filter "Semua" untuk melihat seluruh transaksi bulan ini.',
                  );
                }

                return Column(
                  children: [
                    for (final entry in filteredGroups) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppFormatters.shortDate(entry.group.date),
                              style: AppTheme.manrope(
                                size: 12,
                                weight: FontWeight.w800,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              '${entry.group.dayIncome > 0 && _txFilter != 'expense' ? '+${AppFormatters.rupiah(entry.group.dayIncome)} ' : ''}'
                              '${entry.group.dayExpense > 0 && _txFilter != 'income' ? '−${AppFormatters.rupiah(entry.group.dayExpense)}' : ''}',
                              style: AppTheme.manrope(
                                size: 11.5,
                                weight: FontWeight.w700,
                                color: cs.onSurfaceVariant,
                                tabular: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PlanoraCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < entry.items.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                leading: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: Color(entry.items[i].categoryColor)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    cashFlowIconData(
                                      entry.items[i].categoryIcon,
                                    ),
                                    size: 18,
                                    color: Color(entry.items[i].categoryColor),
                                  ),
                                ),
                                title: Text(
                                  entry.items[i].categoryName,
                                  style: AppTheme.manrope(
                                    size: 13.5,
                                    weight: FontWeight.w700,
                                    color: cs.onSurface,
                                  ),
                                ),
                                subtitle: entry.items[i].note != null
                                    ? Text(
                                        entry.items[i].note!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.manrope(
                                          size: 11.5,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      )
                                    : null,
                                trailing: Text(
                                  '${entry.items[i].isIncome ? '+' : '−'}${AppFormatters.rupiah(entry.items[i].amount)}',
                                  style: AppTheme.manrope(
                                    size: 13,
                                    weight: FontWeight.w800,
                                    color: entry.items[i].isIncome
                                        ? tokens.primary
                                        : tokens.danger,
                                    tabular: true,
                                  ),
                                ),
                                onTap: () {
                                  final raw = rawTxById[entry.items[i].id];
                                  if (raw != null) {
                                    showCashFlowEntrySheet(
                                      context,
                                      existing: raw,
                                    );
                                  }
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CashFlowSixMonthBarChart extends StatelessWidget {
  const _CashFlowSixMonthBarChart({required this.bars});

  final List<CashFlowMonthlyBar> bars;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.planoraColors;
    final budget = bars.last.budget;
    var maxVal = bars.map((b) => b.expenseTotal).reduce((a, b) => a > b ? a : b);
    if (budget != null && budget > maxVal) maxVal = budget;
    final maxY = maxVal <= 0 ? 100.0 : maxVal * 1.2;

    return SizedBox(
      height: 155,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 3,
            getDrawingHorizontalLine: (_) => FlLine(
              color: cs.outlineVariant.withValues(alpha: 0.5),
              strokeWidth: 1,
            ),
          ),
          extraLinesData: budget != null && budget > 0
              ? ExtraLinesData(
                  horizontalLines: [
                    HorizontalLine(
                      y: budget.toDouble(),
                      color: tokens.goldAccent,
                      strokeWidth: 1.5,
                      dashArray: [5, 4],
                    ),
                  ],
                )
              : null,
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: !AppFormatters.hideAmounts,
                reservedSize: AppFormatters.hideAmounts ? 8 : 54,
                interval: maxY / 3,
                getTitlesWidget: (v, meta) {
                  if (v == meta.max) return const SizedBox.shrink();
                  return Text(
                    PlanoraChartTokens.compactRupiah(v.round()),
                    style: AppTheme.manrope(
                      size: 10,
                      color: cs.onSurfaceVariant,
                      tabular: true,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                getTitlesWidget: (v, _) {
                  final idx = v.round();
                  if (idx < 0 || idx >= bars.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      AppFormatters.monthShort(bars[idx].month),
                      style: AppTheme.manrope(
                        size: 10,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < bars.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: bars[i].expenseTotal.toDouble(),
                    width: 18,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                    color: (budget != null && bars[i].expenseTotal >= budget)
                        ? tokens.danger
                        : tokens.primary,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoriesManagerSheet extends ConsumerStatefulWidget {
  const _CategoriesManagerSheet();

  @override
  ConsumerState<_CategoriesManagerSheet> createState() =>
      _CategoriesManagerSheetState();
}

class _CategoriesManagerSheetState
    extends ConsumerState<_CategoriesManagerSheet> {
  String _tabType = CashFlowCalc.typeExpense;

  Future<void> _showAddCategoryDialog() async {
    final nameCtrl = TextEditingController();
    String? errText;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            _tabType == CashFlowCalc.typeIncome
                ? 'Tambah Kategori Pemasukan'
                : 'Tambah Kategori Pengeluaran',
          ),
          content: TextField(
            controller: nameCtrl,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Nama kategori',
              errorText: errText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await ref.read(cashFlowRepositoryProvider).createCategory(
                        type: _tabType,
                        name: nameCtrl.text,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } catch (e) {
                  setDialogState(() => errText = e.toString());
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleDeleteOrHide(CashFlowCategory cat) async {
    final repo = ref.read(cashFlowRepositoryProvider);
    final usage = await repo.countCategoryUsage(cat.id);
    if (!mounted) return;

    if (usage > 0) {
      await repo.setCategoryHidden(cat.id, !cat.isHidden);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cat.isHidden
                  ? 'Kategori "${cat.name}" ditampilkan kembali.'
                  : 'Kategori "${cat.name}" masih dipakai $usage transaksi sehingga disembunyikan (bukan dihapus).',
            ),
          ),
        );
      }
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori?'),
        content: Text(
          'Kategori "${cat.name}" belum dipakai transaksi apa pun dan akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: PlanoraColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await repo.deleteOrHideCategory(cat.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allCats =
        ref.watch(cashFlowCategoriesStreamProvider).value ?? const [];
    final list = allCats.where((c) => c.type == _tabType).toList();
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kelola Kategori',
                  style: AppTheme.sora(size: 16.5, weight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: _showAddCategoryDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: CashFlowCalc.typeExpense,
                label: Text('Pengeluaran'),
              ),
              ButtonSegment(
                value: CashFlowCalc.typeIncome,
                label: Text('Pemasukan'),
              ),
            ],
            selected: {_tabType},
            onSelectionChanged: (s) {
              if (s.isNotEmpty) setState(() => _tabType = s.first);
            },
          ),
          const SizedBox(height: 10),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: list.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, idx) {
                final cat = list[idx];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    cashFlowIconData(cat.icon),
                    color: cat.isHidden
                        ? cs.onSurfaceVariant
                        : Color(cat.color),
                  ),
                  title: Text(
                    cat.name,
                    style: AppTheme.manrope(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: cat.isHidden ? cs.onSurfaceVariant : cs.onSurface,
                    ),
                  ),
                  subtitle: cat.isHidden
                      ? const Text('Disembunyikan')
                      : null,
                  trailing: IconButton(
                    tooltip: cat.isHidden
                        ? 'Tampilkan kembali'
                        : 'Sembunyikan / Hapus',
                    onPressed: () => _handleDeleteOrHide(cat),
                    icon: Icon(
                      cat.isHidden
                          ? Icons.visibility_outlined
                          : Icons.delete_outline_rounded,
                      size: 20,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
