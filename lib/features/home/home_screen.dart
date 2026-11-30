import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/cash_flow_calc.dart';
import 'package:planora/core/calc/insight_calc.dart';
import 'package:planora/core/calc/planora_v22_calc.dart';
import 'package:planora/core/format/formatters.dart';
import 'package:planora/core/insights/insight_templates.dart';
import 'package:planora/core/notifications/reminder_service.dart';
import 'package:planora/core/theme/planora_colors.dart';
import 'package:planora/core/theme/planora_tokens.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/repositories/settings_repository.dart';
import 'package:planora/features/cashflow/cash_flow_entry_sheet.dart';
import 'package:planora/features/portfolios/contribution_sheet.dart';
import 'package:planora/features/shared/planora_providers.dart';
import 'package:planora/widgets/insight_pintar_section.dart';
import 'package:planora/widgets/planora_design_system.dart';
import 'package:planora/widgets/planora_widgets.dart';

/// Kalimat asumsi proyeksi tunggal (Master Plan Bab 8 — dikunci).
const String kPlanoraProjectionAssumptionText =
    'Estimasi berdasarkan rata-rata setoran 3 bulan terakhir. '
    'Tidak memperhitungkan perubahan harga atau return investasi.';

class _SteppedMilestone {
  const _SteppedMilestone({
    required this.stepTarget,
    required this.progressPct,
    required this.isStepped,
    required this.isAchieved,
  });

  final int stepTarget;
  final double progressPct;
  final bool isStepped;
  final bool isAchieved;
}

/// Menghitung target bertahap (milestone berikutnya) agar target jauh terasa
/// realistis dan bertahap (mis. Rp 1,5 M tampil tangga aktif terdekat dulu).
_SteppedMilestone? _computeNextMilestone(int balance, int finalTarget) {
  if (finalTarget <= 0) return null;
  if (balance >= finalTarget) {
    return _SteppedMilestone(
      stepTarget: finalTarget,
      progressPct: 100.0,
      isStepped: false,
      isAchieved: true,
    );
  }

  // Untuk target besar (>= Rp 100 juta), gunakan tangga nominal bulat bertahap
  const largeLadder = <int>[
    5000000,
    10000000,
    25000000,
    50000000,
    100000000,
    250000000,
    500000000,
    1000000000,
  ];
  if (finalTarget >= 100000000) {
    for (final step in largeLadder) {
      if (step > balance && step < finalTarget) {
        return _SteppedMilestone(
          stepTarget: step,
          progressPct: ((balance / step) * 100.0).clamp(0.0, 100.0),
          isStepped: true,
          isAchieved: false,
        );
      }
    }
  }

  // Untuk target menengah, gunakan tangga kuartal (25% / 50% / 75% / 100%)
  for (final factor in const [0.25, 0.50, 0.75]) {
    final step = (finalTarget * factor).round();
    if (step > balance && step < finalTarget) {
      return _SteppedMilestone(
        stepTarget: step,
        progressPct: ((balance / step) * 100.0).clamp(0.0, 100.0),
        isStepped: true,
        isAchieved: false,
      );
    }
  }

  return _SteppedMilestone(
    stepTarget: finalTarget,
    progressPct: ((balance / finalTarget) * 100.0).clamp(0.0, 100.0),
    isStepped: false,
    isAchieved: false,
  );
}

/// Memilih maksimal 1 kartu Insight Pintar untuk Beranda.
/// Prioritas Beranda: Alert > Opportunity > Progress.
InsightMessage? _pickTopHomeInsight(List<InsightMessage> messages) {
  if (messages.isEmpty) return null;
  for (final cat in const [
    InsightCategory.alert,
    InsightCategory.opportunity,
    InsightCategory.progress,
  ]) {
    final found = messages.where((m) => m.category == cat).firstOrNull;
    if (found != null) return found;
  }
  return messages.first;
}

/// Mengurutkan tujuan untuk Beranda: target_date terdekat dulu, lalu progres terkecil.
List<PortfolioSnapshot> _pickTopGoals(List<PortfolioSnapshot> snapshots) {
  final sorted = [...snapshots]..sort((a, b) {
      final da = a.targetDate;
      final db = b.targetDate;
      if (da != null && db != null) {
        final cmp = da.compareTo(db);
        if (cmp != 0) return cmp;
      } else if (da != null) {
        return -1;
      } else if (db != null) {
        return 1;
      }
      return a.progressPct.compareTo(b.progressPct);
    });
  return sorted.take(3).toList();
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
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
    if (snapshots.isEmpty) {
      context.push('/portfolios/new');
      return;
    }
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
      title: 'Pilih Tujuan',
      subtitle: 'Pilih tujuan yang ingin kamu setor',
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

  String _savingEncouragement(int deposited, int planTotal) {
    if (planTotal <= 0) {
      return deposited > 0
          ? 'Bagus! Setoran bulan ini sudah tercatat.'
          : 'Atur rencana bulanan agar progres terlihat.';
    }
    final ratio = deposited / planTotal;
    if (ratio >= 1.0) return 'Target tabungan bulan ini tercapai!';
    if (ratio >= 0.7) return 'Sedikit lagi mencapai rencana bulan ini.';
    if (deposited > 0) return 'Awal yang baik, lanjutkan bertahap.';
    return 'Siap mulai setoran pertama bulan ini.';
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(financialSummaryProvider);
    final snapshots = ref.watch(portfolioSnapshotsProvider);
    final dashboard = ref.watch(dashboardDataProvider);
    final cashFlowNow = ref.watch(currentMonthCashFlowProvider);
    final smartInsights = ref.watch(smartInsightsProvider);
    final hideAmounts = ref.watch(hideAmountsProvider);
    final profile = ref.watch(userProfileStreamProvider).value;
    final setting = ref.watch(settingsStreamProvider).value;
    final notifAllowed =
        ref.watch(notificationPermissionStatusProvider).value ?? false;
    final tokens = context.planoraColors;
    final now = DateTime.now();

    final nickName = profile?.displayName?.trim();
    final greeting =
        (nickName != null && nickName.isNotEmpty) ? 'Halo, $nickName' : 'Halo';

    final hasCashFlowThisMonth =
        cashFlowNow.incomeActual > 0 || cashFlowNow.expenseActual > 0;
    final topGoals = _pickTopGoals(snapshots);
    final topInsight = _pickTopHomeInsight(smartInsights);

    // Target bertahap terdekat di kaki kartu total
    final nearestTargeted = topGoals
        .where((s) => s.hasTarget && s.portfolio.category != 'no_target')
        .firstOrNull;
    final heroMilestone = nearestTargeted != null
        ? _computeNextMilestone(
            nearestTargeted.balance,
            nearestTargeted.portfolio.savedTarget ?? 0,
          )
        : _computeNextMilestone(summary.totalBalance, summary.totalTarget);

    final savingRatio = dashboard.activePlanTotal > 0
        ? (dashboard.thisMonthDeposit / dashboard.activePlanTotal)
            .clamp(0.0, 1.0)
        : (dashboard.thisMonthDeposit > 0 ? 1.0 : 0.0);

    final hasAnyTargetedGoal = topGoals.any(
      (s) => s.hasTarget && s.portfolio.category != 'no_target',
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: PlanoraSpacing.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header ringkas
              _HeaderRow(
                greeting: greeting,
                todayLabel: AppFormatters.shortDate(now),
                profile: profile,
                onTapProfile: () => context.push('/profile'),
                onTapHistory: () => context.push('/history'),
              ),

              const SizedBox(height: PlanoraSpacing.sm),

              // 1. Kartu Total: "Total uang kamu" (32sp bold) + tombol mata 48x48dp + milestone terdekat
              _TotalMoneyCard(
                totalBalance: summary.totalBalance,
                goalsCount: snapshots.length,
                nearestGoalName: nearestTargeted?.portfolio.name,
                milestone: heroMilestone,
                hideAmounts: hideAmounts,
                onToggleHideAmounts: () => _toggleHideAmounts(!hideAmounts),
              ),

              const SizedBox(height: PlanoraSpacing.sm),

              // 2. Dua kartu kecil sejajar (atau panduan 1 aksi bila Arus Kas bulan ini = 0)
              if (!hasCashFlowThisMonth) ...[
                PlanoraCard(
                  key: const Key('home_cashflow_empty_guide'),
                  padding: PlanoraSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mulai dari 1 catatan dulu',
                        style: PlanoraTypography.cardTitle(
                          color: tokens.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: PlanoraSpacing.xxs),
                      Text(
                        'Catat pemasukan atau pengeluaran pertamamu bulan ini agar sisa uang terlihat otomatis.',
                        style: PlanoraTypography.caption(
                          color: tokens.inkMuted,
                        ),
                      ),
                      const SizedBox(height: PlanoraSpacing.sm),
                      PlanoraSecondaryButton(
                        key: const Key('home_first_transaction_button'),
                        label: 'Catat Transaksi Pertama',
                        icon: Icons.edit_note_rounded,
                        onPressed: () => showCashFlowEntrySheet(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: PlanoraSpacing.xs),
                _SavedThisMonthCard(
                  deposited: dashboard.thisMonthDeposit,
                  planTotal: dashboard.activePlanTotal,
                  ratio: savingRatio,
                  encouragement: _savingEncouragement(
                    dashboard.thisMonthDeposit,
                    dashboard.activePlanTotal,
                  ),
                  onTap: () => context.go('/plans'),
                ),
              ] else ...[
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: PlanoraCard(
                          key: const Key('home_cashflow_card'),
                          onTap: () => context.go('/cashflow'),
                          padding: PlanoraSpacing.compactCardPadding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Sisa uang bulan ini',
                                style: PlanoraTypography.caption(
                                  color: tokens.inkMuted,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppFormatters.rupiah(cashFlowNow.remainingCash),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PlanoraTypography.nominalMedium(
                                  color: cashFlowNow.remainingCash < 0
                                      ? tokens.danger
                                      : tokens.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Masuk − Keluar − Ditabung',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PlanoraTypography.caption(
                                  color: tokens.inkMuted,
                                ).copyWith(fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: PlanoraSpacing.sm),
                      Expanded(
                        child: _SavedThisMonthCard(
                          deposited: dashboard.thisMonthDeposit,
                          planTotal: dashboard.activePlanTotal,
                          ratio: savingRatio,
                          encouragement: _savingEncouragement(
                            dashboard.thisMonthDeposit,
                            dashboard.activePlanTotal,
                          ),
                          compact: true,
                          onTap: () => context.go('/plans'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: PlanoraSpacing.sm),

              // 3. SATU tombol utama (56dp, full-width, #0E5F43) + 2 aksi sekunder (48dp)
              Column(
                key: const Key('home_quick_actions'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 56,
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('home_primary_expense_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: PlanoraColors.greenBright,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(
                          borderRadius: PlanoraRadius.buttonRadius,
                        ),
                      ),
                      onPressed: () => showCashFlowEntrySheet(
                        context,
                        initialType: CashFlowCalc.typeExpense,
                      ),
                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                      label: const Text('Catat Pengeluaran'),
                    ),
                  ),
                  const SizedBox(height: PlanoraSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: PlanoraSecondaryButton(
                          key: const Key('home_secondary_income_button'),
                          label: 'Catat Pemasukan',
                          onPressed: () => showCashFlowEntrySheet(
                            context,
                            initialType: CashFlowCalc.typeIncome,
                          ),
                        ),
                      ),
                      const SizedBox(width: PlanoraSpacing.xs),
                      Expanded(
                        child: PlanoraSecondaryButton(
                          key: const Key('home_secondary_deposit_button'),
                          label: 'Setor ke Tujuan',
                          onPressed: () => _openQuickDeposit(snapshots),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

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

              // --- DI BAWAH LIPATAN ---

              // Insight Pintar L1: MAKSIMAL 1 kartu di Beranda (Alert > Opportunity > Progress)
              if (topInsight != null) ...[
                const SizedBox(height: PlanoraSpacing.md),
                InsightPintarSection(
                  messages: [topInsight],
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

              const SizedBox(height: PlanoraSpacing.md),

              // "Tujuan kamu" (maks. 3 tujuan teratas + "Lihat semua")
              if (snapshots.isEmpty) ...[
                PlanoraCard(
                  key: const Key('home_empty_goals_guide'),
                  padding: PlanoraSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: tokens.activePillBg,
                              borderRadius: PlanoraRadius.smRadius,
                            ),
                            child: Icon(
                              Icons.shield_outlined,
                              size: 20,
                              color: tokens.activePillFg,
                            ),
                          ),
                          const SizedBox(width: PlanoraSpacing.sm),
                          Expanded(
                            child: Text(
                              'Mulai dari Dana Darurat',
                              style: PlanoraTypography.cardTitle(
                                color: tokens.inkPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: PlanoraSpacing.xs),
                      Text(
                        'Belum ada tujuan keuangan. Buat Dana Darurat sebagai tujuan pertamamu agar tabungan bulanan lebih terarah.',
                        style: PlanoraTypography.body(color: tokens.inkMuted),
                      ),
                      const SizedBox(height: PlanoraSpacing.sm),
                      PlanoraSecondaryButton(
                        key: const Key('home_create_first_goal_button'),
                        label: 'Buat Tujuan Dana Darurat',
                        icon: Icons.add_rounded,
                        onPressed: () => context.push('/portfolios/new'),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Column(
                  key: const Key('home_top_goals_section'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tujuan kamu',
                          style: PlanoraTypography.sectionTitle(
                            color: tokens.inkPrimary,
                          ),
                        ),
                        TextButton(
                          key: const Key('home_see_all_goals_button'),
                          onPressed: () => context.go('/portfolios'),
                          child: const Text('Lihat semua'),
                        ),
                      ],
                    ),
                    for (var i = 0; i < topGoals.length; i++) ...[
                      if (i > 0) const SizedBox(height: PlanoraSpacing.xs),
                      _HomeGoalCard(
                        snapshot: topGoals[i],
                        onTap: () => context
                            .push('/portfolios/${topGoals[i].portfolio.id}'),
                      ),
                    ],
                    if (hasAnyTargetedGoal) ...[
                      const SizedBox(height: PlanoraSpacing.xs),
                      Text(
                        kPlanoraProjectionAssumptionText,
                        key: const Key('home_projection_assumption'),
                        style: PlanoraTypography.caption(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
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
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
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
          ),
        ),
        const SizedBox(width: PlanoraSpacing.xs),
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
          tooltip: 'Riwayat setoran',
          onPressed: onTapHistory,
        ),
      ],
    );
  }
}

class _TotalMoneyCard extends StatelessWidget {
  const _TotalMoneyCard({
    required this.totalBalance,
    required this.goalsCount,
    required this.nearestGoalName,
    required this.milestone,
    required this.hideAmounts,
    required this.onToggleHideAmounts,
  });

  final int totalBalance;
  final int goalsCount;
  final String? nearestGoalName;
  final _SteppedMilestone? milestone;
  final bool hideAmounts;
  final VoidCallback onToggleHideAmounts;

  @override
  Widget build(BuildContext context) {
    final sourceSubtitle = goalsCount == 0
        ? 'Belum ada tujuan yang dicatat'
        : 'Terkumpul dari $goalsCount tujuan yang kamu catat';

    return Container(
      key: const Key('home_total_card'),
      decoration: BoxDecoration(
        color: PlanoraColors.primary,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: PlanoraColors.greenBright,
          width: 1,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total uang kamu',
                  style: PlanoraTypography.body(
                    color: PlanoraColors.balanceLabel,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                key: const Key('privacy_toggle_button'),
                constraints: const BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                ),
                tooltip: hideAmounts
                    ? 'Tampilkan nominal'
                    : 'Sembunyikan nominal',
                onPressed: onToggleHideAmounts,
                icon: Icon(
                  hideAmounts
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: PlanoraColors.balanceText,
                  size: 22,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                AppFormatters.rupiah(totalBalance),
                key: const Key('home_total_amount_text'),
                style: const TextStyle(
                  fontFamily: 'Sora',
                  fontFamilyFallback: ['Manrope'],
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: PlanoraColors.balanceText,
                  letterSpacing: -0.8,
                  fontFeatures: PlanoraTypography.tabularFigures,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              sourceSubtitle,
              style: PlanoraTypography.caption(
                color: PlanoraColors.balanceLabel,
              ),
            ),
          ),
          if (milestone != null) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          milestone!.isAchieved
                              ? 'Target terdekat tercapai'
                              : (nearestGoalName != null
                                  ? 'Menuju tangga ${AppFormatters.rupiah(milestone!.stepTarget)} ($nearestGoalName)'
                                  : 'Menuju tangga ${AppFormatters.rupiah(milestone!.stepTarget)}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PlanoraTypography.caption(
                            color: PlanoraColors.balanceLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: PlanoraSpacing.xs),
                      Text(
                        PlanoraV22Calc.formatPercent(milestone!.progressPct),
                        style: PlanoraTypography.chipLabel(
                          color: PlanoraColors.balanceText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: PlanoraRadius.pillRadius,
                    child: SizedBox(
                      height: 6,
                      width: double.infinity,
                      child: Stack(
                        children: [
                          Container(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          if (milestone!.progressPct > 0)
                            FractionallySizedBox(
                              widthFactor: (milestone!.progressPct / 100.0)
                                  .clamp(0.03, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: PlanoraColors.gold,
                                  borderRadius: PlanoraRadius.pillRadius,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SavedThisMonthCard extends StatelessWidget {
  const _SavedThisMonthCard({
    required this.deposited,
    required this.planTotal,
    required this.ratio,
    required this.encouragement,
    required this.onTap,
    this.compact = false,
  });

  final int deposited;
  final int planTotal;
  final double ratio;
  final String encouragement;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    return PlanoraCard(
      key: const Key('home_saved_this_month_card'),
      onTap: onTap,
      padding: compact
          ? PlanoraSpacing.compactCardPadding
          : PlanoraSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Ditabung bulan ini',
            style: PlanoraTypography.caption(
              color: tokens.inkMuted,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppFormatters.rupiah(deposited),
              maxLines: 1,
              style: PlanoraTypography.nominalSmall(color: tokens.inkPrimary),
            ),
          ),
          if (planTotal > 0) ...[
            const SizedBox(height: 2),
            Text(
              'dari ${AppFormatters.rupiah(planTotal)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PlanoraTypography.caption(
                color: tokens.inkMuted,
              ).copyWith(fontSize: 10.5),
            ),
          ],
          const SizedBox(height: 6),
          PlanoraProgressBar(
            value: ratio,
            status: PlanoraProgressStatus.normal,
            height: 6,
          ),
          const SizedBox(height: 6),
          Text(
            encouragement,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: PlanoraTypography.caption(
              color: tokens.inkMuted,
            ).copyWith(fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

class _HomeGoalCard extends StatelessWidget {
  const _HomeGoalCard({
    required this.snapshot,
    required this.onTap,
  });

  final PortfolioSnapshot snapshot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = snapshot.portfolio;
    final tokens = context.planoraColors;
    final isNoTarget = p.category == 'no_target' || !snapshot.hasTarget;
    final milestone = isNoTarget
        ? null
        : _computeNextMilestone(snapshot.balance, p.savedTarget ?? 0);

    final statusPill = switch (snapshot.projectionV22.status) {
      PortfolioTrackStatusV22.achieved => PlanoraPill.green('Tercapai'),
      PortfolioTrackStatusV22.notStarted => PlanoraPill.gray('Belum Mulai'),
      PortfolioTrackStatusV22.onTrack => PlanoraPill.green('Di jalur'),
      PortfolioTrackStatusV22.offTrack => PlanoraPill.yellow('Perlu dorongan'),
    };

    String estimateLabel;
    if (isNoTarget) {
      estimateLabel = 'Tabungan rutin berjalan';
    } else if (snapshot.projectionV22.status ==
        PortfolioTrackStatusV22.achieved) {
      estimateLabel = 'Target tercapai';
    } else if (snapshot.projectionV22.averageRate3m > 0 &&
        snapshot.remaining > 0) {
      final months =
          (snapshot.remaining / snapshot.projectionV22.averageRate3m).ceil();
      estimateLabel = 'Diperkirakan tercapai dalam $months bulan';
    } else {
      estimateLabel = 'Belum cukup data setoran 3 bln';
    }

    return PlanoraCard(
      onTap: onTap,
      padding: PlanoraSpacing.compactCardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PortfolioDot(color: Color(p.color), size: 10),
              const SizedBox(width: PlanoraSpacing.xs),
              Expanded(
                child: Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlanoraTypography.cardTitle(color: tokens.inkPrimary),
                ),
              ),
              const SizedBox(width: PlanoraSpacing.xs),
              statusPill,
            ],
          ),
          const SizedBox(height: PlanoraSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppFormatters.rupiah(snapshot.balance),
                style: PlanoraTypography.nominalSmall(color: tokens.inkPrimary),
              ),
              if (milestone != null)
                Flexible(
                  child: Text(
                    milestone.isStepped
                        ? 'Tangga ${AppFormatters.rupiah(milestone.stepTarget)} · ${PlanoraV22Calc.formatPercent(milestone.progressPct)}'
                        : 'Target ${AppFormatters.rupiah(milestone.stepTarget)} · ${PlanoraV22Calc.formatPercent(milestone.progressPct)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlanoraTypography.caption(color: tokens.inkMuted),
                  ),
                ),
            ],
          ),
          if (milestone != null) ...[
            const SizedBox(height: 6),
            PlanoraProgressBar(
              value: milestone.progressPct / 100.0,
              status: PlanoraProgressStatus.normal,
              height: 6,
            ),
          ],
          const SizedBox(height: 6),
          Text(
            estimateLabel,
            style: PlanoraTypography.caption(color: tokens.inkMuted),
          ),
        ],
      ),
    );
  }
}
