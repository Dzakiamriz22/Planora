import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/global_composition_calc.dart';
import 'package:planora/core/calc/planora_calc.dart';
import 'package:planora/core/calc/planora_v22_calc.dart';
import 'package:planora/core/format/formatters.dart';
import 'package:planora/core/notifications/reminder_service.dart';
import 'package:planora/core/theme/planora_colors.dart';
import 'package:planora/core/theme/planora_tokens.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/repositories/plan_repository.dart';
import 'package:planora/data/repositories/portfolio_repository.dart';
import 'package:planora/data/repositories/settings_repository.dart';
import 'package:planora/features/cashflow/cash_flow_entry_sheet.dart';
import 'package:planora/features/home/global_composition_card.dart';
import 'package:planora/features/portfolios/contribution_sheet.dart';
import 'package:planora/features/shared/planora_providers.dart';
import 'package:planora/widgets/insight_pintar_section.dart';
import 'package:planora/widgets/planora_charts.dart';
import 'package:planora/widgets/planora_design_system.dart';
import 'package:planora/widgets/planora_widgets.dart';
import 'package:planora/widgets/rebalance_dialog.dart';

/// Kalimat asumsi proyeksi tunggal (Master Plan Bab 8 — dikunci).
const String kPlanoraProjectionAssumptionText =
    'Estimasi berdasarkan rata-rata setoran 3 bulan terakhir. '
    'Tidak memperhitungkan perubahan harga atau return investasi.';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  int _chartMonths = 6; // 6 atau 12 bulan

  void _shiftMonth(int delta) {
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month + delta);
    });
  }

  Future<void> _toggleHideAmounts(bool nextValue) async {
    await ref.read(settingsRepositoryProvider).setHideAmounts(nextValue);
    final updated = await ref.read(settingsRepositoryProvider).getSettings();
    final activePlan = ref
        .read(plansWithAllocationsProvider)
        .where((p) => p.plan.isActive)
        .firstOrNull;
    await ref.read(reminderServiceProvider).syncSchedules(
          setting: updated,
          activePlanName: activePlan?.plan.name,
          activePlanTotal: activePlan?.totalMonthly ?? 0,
        );
  }

  Future<void> _openQuickDeposit(List<PortfolioSnapshot> snapshots) async {
    if (snapshots.isEmpty) return;
    if (snapshots.length == 1) {
      final p = snapshots.first.portfolio;
      await showContributionSheet(
        context,
        ref: ref,
        portfolioId: p.id,
        portfolioName: p.name,
        suggestedAmount: p.monthlyPlan,
      );
      return;
    }

    final selected = await showPlanoraBottomSheet<PortfolioSnapshot>(
      context: context,
      title: 'Pilih Portofolio',
      subtitle: 'Pilih tujuan yang ingin kamu catat setorannya',
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < snapshots.length; i++) ...[
            if (i > 0) const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: PortfolioDot(
                color: Color(snapshots[i].portfolio.color),
                size: 11,
              ),
              title: Text(
                snapshots[i].portfolio.name,
                style: PlanoraTypography.cardTitle(
                  color: ctx.planoraColors.inkPrimary,
                ),
              ),
              subtitle: Text(
                'Saldo ${AppFormatters.rupiah(snapshots[i].balance)}',
                style: PlanoraTypography.caption(
                  color: ctx.planoraColors.inkMuted,
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, size: 20),
              onTap: () => Navigator.of(ctx).pop(snapshots[i]),
            ),
          ],
        ],
      ),
    );

    if (selected == null || !mounted) return;
    await showContributionSheet(
      context,
      ref: ref,
      portfolioId: selected.portfolio.id,
      portfolioName: selected.portfolio.name,
      suggestedAmount: selected.portfolio.monthlyPlan,
    );
  }

  Future<void> _showScaleDownDialog(
    List<PortfolioSnapshot> snapshots,
    FinancialSummary summary,
  ) async {
    final ceiling = summary.ceiling;
    if (ceiling == null) return;

    final result = PlanoraCalc.scaleAllToCeiling(
      items: snapshots
          .map(
            (s) => RebalanceItem(
              id: s.portfolio.id,
              name: s.portfolio.name,
              currentAmount: s.portfolio.monthlyPlan,
            ),
          )
          .toList(),
      ceilingAmount: ceiling,
    );

    final approved = await showRebalancePreviewDialog(
      context,
      result: result,
      ceilingAmount: ceiling,
      title: 'Sesuaikan Rencana ke Batas Nabung',
      subtitle:
          'Total rencana saat ini melebihi batas nabung sebesar ${AppFormatters.rupiah(summary.overCeilingBy)}. Seluruh porto akan diturunkan secara proporsional agar sesuai batas ${AppFormatters.rupiah(ceiling)}.',
    );
    if (!approved) return;

    final updatedPlans = {
      for (final ch in result.changes) ch.id: ch.newAmount,
    };
    await ref.read(portfolioRepositoryProvider).applyMonthlyPlans(updatedPlans);
    await ref.read(planRepositoryProvider).scaleActivePlanToCeiling(ceiling);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rencana setoran berhasil disesuaikan ke batas aman.'),
        ),
      );
    }
  }

  /// Satu estimasi utama berbasis rata-rata setoran 3 bulan terakhir (Bab 8).
  String _buildPrimaryEstimateText(
    FinancialSummary summary,
    DashboardDataV22 dashboard,
  ) {
    if (summary.totalTarget <= 0) {
      return 'Belum ada portofolio bertarget nominal untuk diperkirakan.';
    }
    final remaining = summary.totalTarget - summary.totalBalance;
    if (remaining <= 0) {
      return 'Semua target portofolio sudah tercapai.';
    }
    final avg3m = dashboard.avg3MonthsDeposit;
    if (avg3m <= 0) {
      return 'Catat setoran rutin agar Planora dapat memperkirakan waktu pencapaian target.';
    }
    final months = (remaining / avg3m).ceil();
    return 'Target diperkirakan tercapai dalam $months bulan.';
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(financialSummaryProvider);
    final snapshots = ref.watch(portfolioSnapshotsProvider);
    final dashboard = ref.watch(dashboardDataProvider);
    final globalComp = ref.watch(globalCompositionProvider);
    final cashFlowNow = ref.watch(currentMonthCashFlowProvider);
    final smartInsights = ref.watch(smartInsightsProvider);
    final hideAmounts = ref.watch(hideAmountsProvider);
    final profile = ref.watch(userProfileStreamProvider).value;
    final setting = ref.watch(settingsStreamProvider).value;
    final notifAllowed =
        ref.watch(notificationPermissionStatusProvider).value ?? false;
    final checklist = ref.watch(monthlyChecklistProvider(_selectedMonth));
    final tokens = context.planoraColors;
    final now = DateTime.now();

    final nickName = profile?.displayName?.trim();
    final greeting =
        (nickName != null && nickName.isNotEmpty) ? 'Halo, $nickName' : 'Halo';

    if (snapshots.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: ListView(
            padding: PlanoraSpacing.pagePadding,
            children: [
              _HeaderRow(
                greeting: greeting,
                todayLabel: AppFormatters.shortDate(now),
                profile: profile,
                onTapProfile: () => context.push('/profile'),
                onTapHistory: () => context.push('/history'),
              ),
              const SizedBox(height: PlanoraSpacing.xl),
              PlanoraEmptyState(
                icon: Icons.savings_outlined,
                title: 'Belum ada portofolio',
                nextStep:
                    'Buat portofolio pertama untuk mulai mencatat target dan memantau setoran bulananmu.',
                actionLabel: 'Buat porto pertama',
                onAction: () => context.push('/portfolios/new'),
              ),
              if (!summary.hasCeiling) ...[
                const SizedBox(height: PlanoraSpacing.sm),
                PlanoraSecondaryButton(
                  label: 'Atur Gaji & Biaya Hidup',
                  onPressed: () => context.go('/settings'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final completedCount = checklist.where((r) => r.isCompleted).length;
    final ceiling = summary.ceiling;
    final ceilingRatio = (ceiling != null && ceiling > 0)
        ? (summary.totalMonthlyPlan / ceiling).clamp(0.0, 1.0)
        : 0.0;

    final sortedInstruments = summary.instrumentSubtotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final ceilingChip = ceiling == null
        ? PlanoraPill.gray('Belum diatur')
        : (summary.isOverCeiling
            ? PlanoraPill.danger('Melebihi batas')
            : (summary.remainingCeiling == 0
                ? PlanoraPill.green('Pas batas')
                : PlanoraPill.green('Dalam batas')));

    final areaPoints = _chartMonths == 12
        ? dashboard.balanceSeries12m
        : dashboard.balanceSeries6m;

    final momText = dashboard.momDeltaAmount == 0
        ? 'Sama dengan bulan lalu'
        : (dashboard.momDeltaAmount > 0
            ? '+${AppFormatters.rupiah(dashboard.momDeltaAmount)}'
            : AppFormatters.rupiah(dashboard.momDeltaAmount));
    final momPctText = dashboard.momDeltaPercent != null
        ? ' (${dashboard.momDeltaPercent! >= 0 ? '+' : ''}${PlanoraV22Calc.formatPercent(dashboard.momDeltaPercent!)})'
        : '';
    final momSummary = dashboard.momDeltaAmount == 0
        ? 'Sama seperti bulan lalu'
        : '$momText$momPctText vs bulan lalu';

    final primaryEstimateText = _buildPrimaryEstimateText(summary, dashboard);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: PlanoraSpacing.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            _HeaderRow(
              greeting: greeting,
              todayLabel: AppFormatters.shortDate(now),
              profile: profile,
              onTapProfile: () => context.push('/profile'),
              onTapHistory: () => context.push('/history'),
            ),

            const SizedBox(height: PlanoraSpacing.md),

            // 1. Ringkasan keuangan utama + Mode Privasi (Bab 6.1)
            _TotalBalanceCard(
              totalBalance: summary.totalBalance,
              totalTarget: summary.totalTarget,
              combinedPct: summary.combinedProgressPct,
              momLabel: momSummary,
              instrumentSubtotals: sortedInstruments,
              globalSlices: globalComp.slices,
              hideAmounts: hideAmounts,
              onToggleHideAmounts: () => _toggleHideAmounts(!hideAmounts),
            ),

            // Insight Pintar L1 (maks. 3 kartu, kosong = tidak tampil — Bab 7.3)
            if (smartInsights.isNotEmpty) ...[
              const SizedBox(height: PlanoraSpacing.sm),
              InsightPintarSection(
                messages: smartInsights,
                onTapPortfolio: (pid) => context.push('/portfolios/$pid'),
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

            // Kartu pengingat in-app saat izin notifikasi sistem belum aktif
            if (setting != null &&
                setting.reminderMonthlyEnabled &&
                !notifAllowed) ...[
              const SizedBox(height: PlanoraSpacing.sm),
              PlanoraNoteBox(
                isWarning: true,
                child: Row(
                  key: const Key('in_app_reminder_card'),
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      size: 18,
                      color: tokens.goldAccent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pengingat Setoran Bulanan',
                            style: PlanoraTypography.cardTitle(
                              color: tokens.inkPrimary,
                            ),
                          ),
                          Text(
                            'Jadwal tanggal ${setting.reminderMonthlyDay} pukul ${setting.reminderMonthlyHour.toString().padLeft(2, '0')}.${setting.reminderMonthlyMinute.toString().padLeft(2, '0')} · Notifikasi belum aktif, tampil di sini.',
                            style: PlanoraTypography.caption(
                              color: tokens.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/settings'),
                      child: const Text('Atur'),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: PlanoraSpacing.sm),

            // 2. Status Bulan Ini + Satu Estimasi Utama (Bab 6.1 & Bab 8)
            PlanoraCard(
              key: const Key('home_monthly_status_card'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Status Bulan Ini',
                          style: PlanoraTypography.cardTitle(
                            color: tokens.inkPrimary,
                          ),
                        ),
                      ),
                      PlanoraPill.gray(
                        'Sisa ${dashboard.daysRemainingInMonth} hari',
                      ),
                    ],
                  ),
                  const SizedBox(height: PlanoraSpacing.xs),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          dashboard.activePlanName ?? 'Belum ada Plan aktif',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PlanoraTypography.caption(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: PlanoraSpacing.xs),
                      Text(
                        '${AppFormatters.rupiah(dashboard.thisMonthDeposit)} / ${AppFormatters.rupiah(dashboard.activePlanTotal)}',
                        style: PlanoraTypography.nominalSmall(
                          color: tokens.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: PlanoraSpacing.xs),
                  PlanoraProgressBar(
                    value: dashboard.activePlanTotal > 0
                        ? (dashboard.thisMonthDeposit /
                                dashboard.activePlanTotal)
                            .clamp(0.0, 1.0)
                        : (dashboard.thisMonthDeposit > 0 ? 1.0 : 0.0),
                    status: PlanoraProgressStatus.normal,
                  ),
                  const SizedBox(height: PlanoraSpacing.sm),
                  const Divider(),
                  const SizedBox(height: PlanoraSpacing.sm),
                  // Satu estimasi utama (Bab 8)
                  Container(
                    key: const Key('home_primary_estimate_box'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(PlanoraSpacing.sm),
                    decoration: BoxDecoration(
                      color: tokens.noteSuccessBg,
                      borderRadius: PlanoraRadius.smRadius,
                      border: Border.all(color: tokens.noteSuccessBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.timeline_rounded,
                              size: 16,
                              color: tokens.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'ESTIMASI PENCAPAIAN',
                              style: PlanoraTypography.microLabel(
                                color: tokens.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          primaryEstimateText,
                          style: PlanoraTypography.cardTitle(
                            color: tokens.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          kPlanoraProjectionAssumptionText,
                          key: const Key('home_projection_assumption'),
                          style: PlanoraTypography.caption(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: PlanoraSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Batas Tabungan Bulanan',
                          style: PlanoraTypography.caption(
                            color: tokens.inkMuted,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      ceilingChip,
                    ],
                  ),
                  if (ceiling != null) ...[
                    const SizedBox(height: 6),
                    PlanoraProgressBar(
                      value: ceilingRatio,
                      status: summary.isOverCeiling
                          ? PlanoraProgressStatus.danger
                          : PlanoraProgressStatus.normal,
                      height: 6,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Rencana ${AppFormatters.rupiah(summary.totalMonthlyPlan)}',
                          style: PlanoraTypography.caption(
                            color: tokens.inkMuted,
                          ),
                        ),
                        Text(
                          'Batas ${AppFormatters.rupiah(ceiling)}/bln',
                          style: PlanoraTypography.caption(
                            color: tokens.inkPrimary,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    if (summary.isOverCeiling) ...[
                      const SizedBox(height: PlanoraSpacing.xs),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: tokens.danger,
                            side: BorderSide(color: tokens.danger),
                          ),
                          onPressed: () =>
                              _showScaleDownDialog(snapshots, summary),
                          child: const Text(
                            'Sesuaikan Rencana ke Batas Nabung',
                          ),
                        ),
                      ),
                    ],
                  ] else ...[
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () => context.go('/settings'),
                      child: Text(
                        'Atur gaji & biaya hidup untuk batas nabung otomatis →',
                        style: PlanoraTypography.caption(
                          color: tokens.primary,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: PlanoraSpacing.sm),

            // 3. Quick Actions — maksimal 1 primary action (Bab 6.1)
            Column(
              key: const Key('home_quick_actions'),
              children: [
                PlanoraPrimaryButton(
                  key: const Key('home_primary_deposit_button'),
                  label: 'Catat Setoran',
                  icon: Icons.add_rounded,
                  onPressed: () => _openQuickDeposit(snapshots),
                ),
                const SizedBox(height: PlanoraSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: PlanoraSecondaryButton(
                        label: 'Catat Arus Kas',
                        icon: Icons.swap_vert_rounded,
                        onPressed: () => showCashFlowEntrySheet(context),
                      ),
                    ),
                    const SizedBox(width: PlanoraSpacing.xs),
                    Expanded(
                      child: PlanoraSecondaryButton(
                        label: 'Lihat Plan',
                        icon: Icons.checklist_rounded,
                        onPressed: () => context.go('/plans'),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: PlanoraSpacing.sm),

            // 4. Kartu Arus Kas ringkas (Bab 6.1)
            PlanoraCard(
              key: const Key('home_cashflow_card'),
              onTap: () => context.go('/cashflow'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Arus Kas Bulan Ini',
                          style: PlanoraTypography.cardTitle(
                            color: tokens.inkPrimary,
                          ),
                        ),
                      ),
                      Text(
                        'Lihat detail →',
                        style: PlanoraTypography.caption(
                          color: tokens.primary,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: PlanoraSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: _CashFlowStatColumn(
                          label: 'Masuk',
                          value: AppFormatters.rupiah(cashFlowNow.incomeActual),
                          valueColor: tokens.primary,
                        ),
                      ),
                      Expanded(
                        child: _CashFlowStatColumn(
                          label: 'Keluar',
                          value:
                              AppFormatters.rupiah(cashFlowNow.expenseActual),
                          valueColor: tokens.danger,
                        ),
                      ),
                      Expanded(
                        child: _CashFlowStatColumn(
                          label: 'Sisa Kas',
                          value:
                              AppFormatters.rupiah(cashFlowNow.remainingCash),
                          valueColor: cashFlowNow.remainingCash < 0
                              ? tokens.danger
                              : tokens.inkPrimary,
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // 5. Komposisi global ringkas (Bab 6.1)
            if (!globalComp.isEmpty) ...[
              const SizedBox(height: PlanoraSpacing.sm),
              GlobalCompositionCard(
                composition: globalComp,
                hideAmounts: hideAmounts,
                onTapPortfolio: (pid) => context.push('/portfolios/$pid'),
              ),
            ],

            const SizedBox(height: PlanoraSpacing.sm),

            // Grafik tren saldo minimal (menjawab pertanyaan nyata: tren 6/12 bln)
            PlanoraMinimalChartCard(
              title: 'Tren Total Saldo',
              subtitle: 'Perkembangan saldo gabungan $_chartMonths bulan terakhir',
              trailing: _SmallRangeToggle(
                options: const [('6 Bln', 6), ('12 Bln', 12)],
                selected: _chartMonths,
                onSelect: (v) => setState(() => _chartMonths = v),
              ),
              chart: PlanoraBalanceAreaChart(
                points: areaPoints,
                height: 164,
              ),
            ),

            if (checklist.isNotEmpty) ...[
              const SizedBox(height: PlanoraSpacing.sm),
              PlanoraCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Setoran Bulan Ini',
                            style: PlanoraTypography.cardTitle(
                              color: tokens.inkPrimary,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => _shiftMonth(-1),
                          borderRadius: PlanoraRadius.xsRadius,
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.chevron_left, size: 18),
                          ),
                        ),
                        PlanoraPill.gray(
                          '$completedCount dari ${checklist.length}',
                        ),
                        if (_selectedMonth.year != now.year ||
                            _selectedMonth.month != now.month)
                          InkWell(
                            onTap: () => _shiftMonth(1),
                            borderRadius: PlanoraRadius.xsRadius,
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.chevron_right, size: 18),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (var i = 0; i < checklist.length; i++) ...[
                      if (i > 0) const Divider(),
                      _ChecklistRowTile(
                        row: checklist[i],
                        onTap: () => showContributionSheet(
                          context,
                          ref: ref,
                          portfolioId: checklist[i].portfolio.id,
                          portfolioName: checklist[i].portfolio.name,
                          suggestedAmount: checklist[i].isCompleted
                              ? checklist[i].monthlyPlan
                              : (checklist[i].monthlyPlan -
                                      checklist[i].deposited)
                                  .clamp(0, checklist[i].monthlyPlan),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CashFlowStatColumn extends StatelessWidget {
  const _CashFlowStatColumn({
    required this.label,
    required this.value,
    required this.valueColor,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: PlanoraTypography.caption(color: tokens.inkMuted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PlanoraTypography.nominalSmall(color: valueColor),
        ),
      ],
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.greeting,
    required this.todayLabel,
    required this.profile,
    required this.onTapProfile,
    required this.onTapHistory,
  });

  final String greeting;
  final String todayLabel;
  final UserProfile? profile;
  final VoidCallback onTapProfile;
  final VoidCallback onTapHistory;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final nick = profile?.displayName?.trim() ?? '';
    final hasPhoto = profile?.avatarPath != null &&
        profile!.avatarPath!.isNotEmpty &&
        File(profile!.avatarPath!).existsSync();

    return Row(
      children: [
        InkWell(
          onTap: onTapProfile,
          borderRadius: PlanoraRadius.pillRadius,
          child: CircleAvatar(
            radius: 20,
            backgroundColor: PlanoraColors.primary,
            backgroundImage:
                hasPhoto ? FileImage(File(profile!.avatarPath!)) : null,
            child: hasPhoto
                ? null
                : (nick.isNotEmpty
                    ? Text(
                        nick.substring(0, 1).toUpperCase(),
                        style: PlanoraTypography.appBarTitle(
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.person_outline,
                        size: 20,
                        color: Colors.white,
                      )),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            onTap: onTapProfile,
            borderRadius: PlanoraRadius.xsRadius,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlanoraTypography.appBarTitle(
                    color: tokens.inkPrimary,
                  ),
                ),
                Text(
                  todayLabel,
                  style: PlanoraTypography.caption(color: tokens.inkMuted),
                ),
              ],
            ),
          ),
        ),
        PlanoraAppBarIconButton(
          icon: Icons.history_rounded,
          tooltip: 'Riwayat setoran global',
          onPressed: onTapHistory,
        ),
      ],
    );
  }
}

class _TotalBalanceCard extends StatelessWidget {
  const _TotalBalanceCard({
    required this.totalBalance,
    required this.totalTarget,
    required this.combinedPct,
    required this.momLabel,
    required this.instrumentSubtotals,
    required this.globalSlices,
    required this.hideAmounts,
    required this.onToggleHideAmounts,
  });

  final int totalBalance;
  final int totalTarget;
  final double combinedPct;
  final String momLabel;
  final List<MapEntry<String, int>> instrumentSubtotals;
  final List<GlobalInstrumentSlice> globalSlices;
  final bool hideAmounts;
  final VoidCallback onToggleHideAmounts;

  @override
  Widget build(BuildContext context) {
    final pctByNorm = {
      for (final s in globalSlices)
        s.instrumentType.trim().toLowerCase(): s.actualPercent,
    };

    return Container(
      decoration: BoxDecoration(
        color: PlanoraColors.primary,
        borderRadius: PlanoraRadius.cardRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'TOTAL SALDO PORTOFOLIO',
                    overflow: TextOverflow.ellipsis,
                    style: PlanoraTypography.microLabel(
                      color: PlanoraColors.balanceLabel,
                    ),
                  ),
                ),
                if (totalTarget > 0) ...[
                  const SizedBox(width: PlanoraSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: PlanoraRadius.pillRadius,
                    ),
                    child: Text(
                      '${PlanoraV22Calc.formatPercent(combinedPct)} dari target',
                      style: PlanoraTypography.chipLabel(color: Colors.white),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: PlanoraSpacing.xxs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppFormatters.rupiah(totalBalance),
                    style: PlanoraTypography.nominalHero(
                      color: PlanoraColors.balanceText,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('privacy_toggle_button'),
                  tooltip: hideAmounts
                      ? 'Tampilkan nominal'
                      : 'Sembunyikan nominal',
                  onPressed: onToggleHideAmounts,
                  icon: Icon(
                    hideAmounts
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: 21,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              totalTarget > 0
                  ? 'Target gabungan ${AppFormatters.rupiah(totalTarget)} · $momLabel'
                  : momLabel,
              style: PlanoraTypography.caption(
                color: PlanoraColors.balanceLabel,
              ),
            ),
            if (instrumentSubtotals.isNotEmpty) ...[
              const SizedBox(height: PlanoraSpacing.sm),
              Wrap(
                spacing: PlanoraSpacing.xs,
                runSpacing: PlanoraSpacing.xs,
                children: instrumentSubtotals.map((entry) {
                  final pct = pctByNorm[entry.key.trim().toLowerCase()] ?? 0.0;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: PlanoraRadius.smRadius,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          pct > 0
                              ? '${entry.key.toUpperCase()} · ${PlanoraV22Calc.formatPercent(pct)}'
                              : entry.key.toUpperCase(),
                          style: PlanoraTypography.microLabel(
                            color: PlanoraColors.balanceLabel,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppFormatters.rupiah(entry.value),
                          style: PlanoraTypography.nominalSmall(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SmallRangeToggle extends StatelessWidget {
  const _SmallRangeToggle({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<(String, int)> options;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: tokens.chipNeutralBg,
        borderRadius: PlanoraRadius.xsRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final isSel = opt.$2 == selected;
          return InkWell(
            onTap: () => onSelect(opt.$2),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isSel ? tokens.cardBg : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                opt.$1,
                style: PlanoraTypography.chipLabel(
                  color: isSel ? tokens.primary : tokens.inkMuted,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ChecklistRowTile extends StatelessWidget {
  const _ChecklistRowTile({required this.row, required this.onTap});

  final ChecklistRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final done = row.isCompleted;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? tokens.primary : Colors.transparent,
                border: Border.all(
                  color: done ? tokens.primary : tokens.inputBorder,
                  width: 1.8,
                ),
              ),
              child: done
                  ? Icon(Icons.check, size: 14, color: tokens.onPrimary)
                  : null,
            ),
            const SizedBox(width: 10),
            PortfolioDot(color: Color(row.portfolio.color)),
            const SizedBox(width: PlanoraSpacing.xs),
            Expanded(
              child: Text(
                row.portfolio.name,
                style: PlanoraTypography.body(
                  color: tokens.inkPrimary,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              AppFormatters.rupiah(row.monthlyPlan),
              style: PlanoraTypography.nominalSmall(
                color: done ? tokens.inkPrimary : tokens.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
