import 'package:planora/core/calc/cash_flow_calc.dart';
import 'package:planora/core/calc/global_composition_calc.dart';

/// Kategori tampil Insight Pintar L1 (Master Plan Bab 7.3 — dikunci).
enum InsightCategory {
  alert,
  progress,
  opportunity,
}

/// Katalog 7 jenis Insight Pintar L1 (Master Plan Bab 7.2).
enum InsightKind {
  categorySpike,
  budgetDepletion,
  cashRemainingAtRisk,
  portfolioSlowing,
  compositionDeviation,
  goodHabit,
  unusualIncome,
}

/// Fakta numerik terstruktur hasil kalkulasi murni (lapisan Fact, Bab 4.2).
/// Satu-satunya sumber angka untuk lapisan template/presentasi.
class InsightFact {
  const InsightFact({
    required this.id,
    required this.kind,
    required this.category,
    required this.priorityRank,
    required this.periodKey,
    required this.metrics,
    this.subjectName,
    this.portfolioId,
    this.isCashFlowRelevant = false,
  });

  final String id;
  final InsightKind kind;
  final InsightCategory category;
  final int priorityRank;
  final String periodKey;
  final Map<String, num> metrics;
  final String? subjectName;
  final String? portfolioId;
  final bool isCashFlowRelevant;
}

/// Ringkasan per kategori pengeluaran untuk evaluasi lonjakan (jenis 1) &
/// penurunan signifikan (jenis 6).
class CategoryHistoryInput {
  const CategoryHistoryInput({
    required this.categoryId,
    required this.categoryName,
    required this.currentMonthAmount,
    required this.prior3MonthsTotal,
    required this.prior3MonthsTxCount,
    required this.priorActiveMonthsCount,
  });

  final String categoryId;
  final String categoryName;
  final int currentMonthAmount;
  final int prior3MonthsTotal;
  final int prior3MonthsTxCount;
  final int priorActiveMonthsCount;
}

/// Ringkasan satu portofolio untuk evaluasi porto melambat (jenis 4),
/// memakai estimasi utama Bab 8 (rata-rata setoran 3 bulan terakhir).
class PortfolioPaceInput {
  const PortfolioPaceInput({
    required this.portfolioId,
    required this.portfolioName,
    required this.remainingTarget,
    required this.avg3MonthsDeposit,
    required this.monthsUntilTargetDate,
  });

  final String portfolioId;
  final String portfolioName;
  final int remainingTarget;
  final int avg3MonthsDeposit;
  final int? monthsUntilTargetDate;
}

/// Mesin aturan & statistik lokal murni untuk Insight Pintar L1.
/// Tanpa model AI, tanpa internet, tanpa angka karangan.
class InsightCalc {
  InsightCalc._();

  /// Ambang kecukupan data & pemicu yang dikunci dan diuji.
  static const int minCategoryHistoryTxCount = 5;
  static const double categorySpikeThresholdPct = 130.0;
  static const double categoryDropThresholdPct = 20.0;
  static const int minDaysElapsedForPace = 5;
  static const int portfolioSlowingAlertDelayMonths = 6;
  static const double compositionDeviationThresholdPoints = 10.0;
  static const int goodHabitMinStreakMonths = 2;
  static const double unusualIncomeDeviationPct = 20.0;

  /// Prioritas tetap sesuai Bab 7.3:
  /// risiko keuangan (2, 3) -> keterlambatan target (4) -> lonjakan (1) ->
  /// komposisi (5) -> pemasukan (7) -> kebiasaan baik (6).
  static const int rankBudgetDepletion = 10;
  static const int rankCashRemainingAtRisk = 15;
  static const int rankPortfolioSlowingAlert = 20;
  static const int rankCategorySpike = 30;
  static const int rankPortfolioSlowingOpportunity = 40;
  static const int rankCompositionDeviation = 50;
  static const int rankUnusualIncome = 60;
  static const int rankGoodHabit = 70;

  static List<InsightFact> evaluate({
    required String periodKey,
    required int dayOfMonth,
    required int daysInMonth,
    required CashFlowMonthlySummary cashFlowSummary,
    required List<CategoryHistoryInput> categoryHistories,
    required List<PortfolioPaceInput> portfolioPaces,
    required GlobalCompositionSummary globalComposition,
    required int depositStreakMonths,
    required int? plannedMonthlySalary,
  }) {
    final facts = <InsightFact>[];

    // 1. Lonjakan kategori (Alert): > 130% rata-rata 3 bln, min 5 transaksi pembanding
    InsightFact? topSpike;
    double topSpikePct = 0;
    for (final cat in categoryHistories) {
      if (cat.prior3MonthsTxCount < minCategoryHistoryTxCount) continue;
      if (cat.prior3MonthsTotal <= 0 || cat.currentMonthAmount <= 0) continue;
      final divisor = cat.priorActiveMonthsCount.clamp(1, 3);
      final avg3m = (cat.prior3MonthsTotal / divisor).round();
      if (avg3m <= 0) continue;
      final ratioPct = (cat.currentMonthAmount / avg3m) * 100.0;
      if (ratioPct > categorySpikeThresholdPct && ratioPct > topSpikePct) {
        topSpikePct = ratioPct;
        topSpike = InsightFact(
          id: 'category_spike_${cat.categoryId}',
          kind: InsightKind.categorySpike,
          category: InsightCategory.alert,
          priorityRank: rankCategorySpike,
          periodKey: periodKey,
          subjectName: cat.categoryName,
          isCashFlowRelevant: true,
          metrics: {
            'currentAmount': cat.currentMonthAmount,
            'avg3mAmount': avg3m,
            'ratioPct': double.parse(ratioPct.toStringAsFixed(1)),
            'increasePct': double.parse((ratioPct - 100.0).toStringAsFixed(1)),
          },
        );
      }
    }
    if (topSpike != null) facts.add(topSpike);

    // 2. Proyeksi habis budget (Alert): laju harian membuat budget terlampaui sebelum akhir bulan
    final budget = cashFlowSummary.budgetAmount;
    if (budget != null &&
        budget > 0 &&
        dayOfMonth >= minDaysElapsedForPace &&
        daysInMonth > 0 &&
        cashFlowSummary.expenseActual > 0) {
      final dailyRate = cashFlowSummary.expenseActual / dayOfMonth;
      final projectedMonthExpense = (dailyRate * daysInMonth).round();
      if (projectedMonthExpense > budget) {
        final overBy = projectedMonthExpense - budget;
        final daysUntilBudgetExhausted = (budget / dailyRate).floor();
        final projectedPct = (projectedMonthExpense / budget) * 100.0;
        facts.add(
          InsightFact(
            id: 'budget_depletion',
            kind: InsightKind.budgetDepletion,
            category: InsightCategory.alert,
            priorityRank: rankBudgetDepletion,
            periodKey: periodKey,
            isCashFlowRelevant: true,
            metrics: {
              'expenseActual': cashFlowSummary.expenseActual,
              'budgetAmount': budget,
              'projectedExpense': projectedMonthExpense,
              'projectedOverBy': overBy,
              'projectedPct': double.parse(projectedPct.toStringAsFixed(1)),
              'exhaustedDay': daysUntilBudgetExhausted.clamp(1, daysInMonth),
            },
          ),
        );
      }
    }

    // 3. Sisa kas terancam (Alert): proyeksi sisa kas < 0 bila laju pengeluaran berlanjut
    if (dayOfMonth >= minDaysElapsedForPace &&
        daysInMonth > 0 &&
        cashFlowSummary.incomeActual > 0 &&
        cashFlowSummary.expenseActual > 0) {
      final projectedExpense =
          ((cashFlowSummary.expenseActual / dayOfMonth) * daysInMonth).round();
      final projectedRemaining = cashFlowSummary.incomeActual -
          projectedExpense -
          cashFlowSummary.portfolioDeposits;
      if (projectedRemaining < 0) {
        facts.add(
          InsightFact(
            id: 'cash_remaining_at_risk',
            kind: InsightKind.cashRemainingAtRisk,
            category: InsightCategory.alert,
            priorityRank: rankCashRemainingAtRisk,
            periodKey: periodKey,
            isCashFlowRelevant: true,
            metrics: {
              'projectedRemaining': projectedRemaining,
              'deficitAmount': projectedRemaining.abs(),
              'projectedExpense': projectedExpense,
            },
          ),
        );
      }
    }

    // 4. Porto melambat (Alert jika telat >= 6 bln, Opportunity jika telat 1..5 bln)
    // Wajib memakai estimasi utama Bab 8: remaining / avg3MonthsDeposit.
    InsightFact? worstSlowing;
    int worstDelay = 0;
    for (final p in portfolioPaces) {
      if (p.remainingTarget <= 0) continue;
      if (p.avg3MonthsDeposit <= 0) continue;
      final targetMonths = p.monthsUntilTargetDate;
      if (targetMonths == null || targetMonths <= 0) continue;

      final estimatedMonths = (p.remainingTarget / p.avg3MonthsDeposit).ceil();
      final delayMonths = estimatedMonths - targetMonths;
      if (delayMonths > 0 && delayMonths > worstDelay) {
        worstDelay = delayMonths;
        final isSevere = delayMonths >= portfolioSlowingAlertDelayMonths;
        worstSlowing = InsightFact(
          id: 'portfolio_slowing_${p.portfolioId}',
          kind: InsightKind.portfolioSlowing,
          category:
              isSevere ? InsightCategory.alert : InsightCategory.opportunity,
          priorityRank: isSevere
              ? rankPortfolioSlowingAlert
              : rankPortfolioSlowingOpportunity,
          periodKey: periodKey,
          subjectName: p.portfolioName,
          portfolioId: p.portfolioId,
          metrics: {
            'estimatedMonths': estimatedMonths,
            'targetMonths': targetMonths,
            'delayMonths': delayMonths,
            'avg3mDeposit': p.avg3MonthsDeposit,
          },
        );
      }
    }
    if (worstSlowing != null) facts.add(worstSlowing);

    // 5. Deviasi komposisi global (Opportunity): deviasi > 10 poin persen
    if (!globalComposition.isEmpty &&
        globalComposition.hasTargetedPortfolios &&
        globalComposition.totalActualBalance > 0) {
      GlobalInstrumentSlice? worstSlice;
      double worstAbsDiff = 0;
      for (final slice in globalComposition.slices) {
        final absDiff = slice.diffPoints.abs();
        if (absDiff > compositionDeviationThresholdPoints &&
            absDiff > worstAbsDiff) {
          worstAbsDiff = absDiff;
          worstSlice = slice;
        }
      }
      if (worstSlice != null) {
        facts.add(
          InsightFact(
            id: 'composition_deviation_${worstSlice.instrumentType.toLowerCase()}',
            kind: InsightKind.compositionDeviation,
            category: InsightCategory.opportunity,
            priorityRank: rankCompositionDeviation,
            periodKey: periodKey,
            subjectName: worstSlice.instrumentType,
            metrics: {
              'actualPct':
                  double.parse(worstSlice.actualPercent.toStringAsFixed(1)),
              'targetPct': double.parse(
                worstSlice.weightedTargetPercent.toStringAsFixed(1),
              ),
              'diffPoints':
                  double.parse(worstSlice.diffPoints.toStringAsFixed(1)),
            },
          ),
        );
      }
    }

    // 6. Kebiasaan baik (Progress): streak setoran >= 2 bln ATAU kategori turun >= 20%
    if (depositStreakMonths >= goodHabitMinStreakMonths) {
      facts.add(
        InsightFact(
          id: 'good_habit_streak',
          kind: InsightKind.goodHabit,
          category: InsightCategory.progress,
          priorityRank: rankGoodHabit,
          periodKey: periodKey,
          metrics: {
            'streakMonths': depositStreakMonths,
            'mode': 1, // 1 = streak
          },
        ),
      );
    } else {
      InsightFact? bestDrop;
      double bestDropPct = 0;
      for (final cat in categoryHistories) {
        if (cat.prior3MonthsTxCount < minCategoryHistoryTxCount) continue;
        if (cat.prior3MonthsTotal <= 0 || cat.currentMonthAmount <= 0) continue;
        final divisor = cat.priorActiveMonthsCount.clamp(1, 3);
        final avg3m = (cat.prior3MonthsTotal / divisor).round();
        if (avg3m <= 0) continue;
        final dropPct = ((avg3m - cat.currentMonthAmount) / avg3m) * 100.0;
        if (dropPct >= categoryDropThresholdPct && dropPct > bestDropPct) {
          bestDropPct = dropPct;
          bestDrop = InsightFact(
            id: 'good_habit_drop_${cat.categoryId}',
            kind: InsightKind.goodHabit,
            category: InsightCategory.progress,
            priorityRank: rankGoodHabit,
            periodKey: periodKey,
            subjectName: cat.categoryName,
            isCashFlowRelevant: true,
            metrics: {
              'dropPct': double.parse(dropPct.toStringAsFixed(1)),
              'currentAmount': cat.currentMonthAmount,
              'avg3mAmount': avg3m,
              'mode': 2, // 2 = category drop
            },
          );
        }
      }
      if (bestDrop != null) facts.add(bestDrop);
    }

    // 7. Pemasukan tak biasa (Opportunity): aktual menyimpang > 20% dari gaji rencana
    if (plannedMonthlySalary != null &&
        plannedMonthlySalary > 0 &&
        cashFlowSummary.incomeActual > 0) {
      final diff = cashFlowSummary.incomeActual - plannedMonthlySalary;
      final devPct = (diff.abs() / plannedMonthlySalary) * 100.0;
      if (devPct > unusualIncomeDeviationPct) {
        facts.add(
          InsightFact(
            id: 'unusual_income',
            kind: InsightKind.unusualIncome,
            category: InsightCategory.opportunity,
            priorityRank: rankUnusualIncome,
            periodKey: periodKey,
            isCashFlowRelevant: true,
            metrics: {
              'incomeActual': cashFlowSummary.incomeActual,
              'plannedSalary': plannedMonthlySalary,
              'diffAmount': diff,
              'deviationPct': double.parse(devPct.toStringAsFixed(1)),
            },
          ),
        );
      }
    }

    return facts;
  }

  /// Aturan tampil Bab 7.3 (dikunci):
  /// Maksimal 1 insight per kategori (Alert, Progress, Opportunity) -> maks 3 total.
  static List<InsightFact> selectForDisplay(
    List<InsightFact> candidates, {
    Set<String> dismissedIds = const {},
  }) {
    final eligible = candidates
        .where((f) => !dismissedIds.contains(f.id))
        .toList()
      ..sort((a, b) => a.priorityRank.compareTo(b.priorityRank));

    final pickedByCategory = <InsightCategory, InsightFact>{};
    for (final fact in eligible) {
      pickedByCategory.putIfAbsent(fact.category, () => fact);
      if (pickedByCategory.length == 3) break;
    }

    final ordered = <InsightFact>[];
    for (final cat in const [
      InsightCategory.alert,
      InsightCategory.progress,
      InsightCategory.opportunity,
    ]) {
      final item = pickedByCategory[cat];
      if (item != null) ordered.add(item);
    }
    return ordered;
  }
}
