import 'package:flutter_test/flutter_test.dart';
import 'package:planora/core/calc/cash_flow_calc.dart';
import 'package:planora/core/calc/global_composition_calc.dart';
import 'package:planora/core/calc/insight_calc.dart';
import 'package:planora/core/insights/insight_service.dart';
import 'package:planora/core/insights/insight_templates.dart';

CashFlowMonthlySummary _emptyCashFlow({
  int income = 0,
  int expense = 0,
  int deposits = 0,
  int? budget,
}) {
  final remaining = income - expense - deposits;
  return CashFlowMonthlySummary(
    month: DateTime(2026, 11),
    incomeActual: income,
    expenseActual: expense,
    portfolioDeposits: deposits,
    remainingCash: remaining,
    budgetAmount: budget,
    budgetSourceLabel: budget != null ? 'Biaya hidup minimum' : '',
    budgetUsagePct: budget != null && budget > 0 ? (expense / budget) * 100 : 0,
    remainingBudget: budget != null ? budget - expense : null,
    budgetStatus: budget == null
        ? ExpenseBudgetStatus.noBudget
        : ExpenseBudgetStatus.onTrack,
    expenseByCategory: const [],
    weeklyExpenses: const [0, 0, 0, 0, 0],
    dayGroups: const [],
    incomeAdviceMessage: null,
  );
}

GlobalCompositionSummary _emptyGlobalComp() {
  return const GlobalCompositionSummary(
    totalActualBalance: 0,
    totalTargetedBalance: 0,
    hasTargetedPortfolios: false,
    hasNoTargetPortfolios: false,
    slices: [],
    stockTickers: [],
  );
}

void main() {
  group('v3.5 PR 7 — InsightCalc (7 jenis + ambang data + prioritas 3 kategori)',
      () {
    test('Data kosong menghasilkan daftar kosong (tanpa kalimat pengisi)', () {
      final facts = InsightCalc.evaluate(
        periodKey: '2026-11',
        dayOfMonth: 15,
        daysInMonth: 30,
        cashFlowSummary: _emptyCashFlow(),
        categoryHistories: const [],
        portfolioPaces: const [],
        globalComposition: _emptyGlobalComp(),
        depositStreakMonths: 0,
        plannedMonthlySalary: null,
      );
      expect(facts, isEmpty);
    });

    test('Jenis 1 (Lonjakan kategori): pemicu >130% & min 5 tx; di bawah ambang = kosong',
        () {
      // Tepat di bawah ambang jumlah transaksi (4 tx) -> kosong
      final belowTx = InsightCalc.evaluate(
        periodKey: '2026-11',
        dayOfMonth: 15,
        daysInMonth: 30,
        cashFlowSummary: _emptyCashFlow(),
        categoryHistories: const [
          CategoryHistoryInput(
            categoryId: 'makan',
            categoryName: 'Makan & Minum',
            currentMonthAmount: 1500000,
            prior3MonthsTotal: 3000000,
            prior3MonthsTxCount: 4,
            priorActiveMonthsCount: 3,
          ),
        ],
        portfolioPaces: const [],
        globalComposition: _emptyGlobalComp(),
        depositStreakMonths: 0,
        plannedMonthlySalary: null,
      );
      expect(belowTx, isEmpty);

      // Tepat di ambang 130% (1.300.000 vs rata-rata 1.000.000) -> tidak memicu (>130%)
      final at130 = InsightCalc.evaluate(
        periodKey: '2026-11',
        dayOfMonth: 15,
        daysInMonth: 30,
        cashFlowSummary: _emptyCashFlow(),
        categoryHistories: const [
          CategoryHistoryInput(
            categoryId: 'makan',
            categoryName: 'Makan & Minum',
            currentMonthAmount: 1300000,
            prior3MonthsTotal: 3000000,
            prior3MonthsTxCount: 5,
            priorActiveMonthsCount: 3,
          ),
        ],
        portfolioPaces: const [],
        globalComposition: _emptyGlobalComp(),
        depositStreakMonths: 0,
        plannedMonthlySalary: null,
      );
      expect(at130, isEmpty);

      // Di atas 130% dengan >= 5 tx -> memicu Alert
      final triggered = InsightCalc.evaluate(
        periodKey: '2026-11',
        dayOfMonth: 15,
        daysInMonth: 30,
        cashFlowSummary: _emptyCashFlow(),
        categoryHistories: const [
          CategoryHistoryInput(
            categoryId: 'makan',
            categoryName: 'Makan & Minum',
            currentMonthAmount: 1400000,
            prior3MonthsTotal: 3000000,
            prior3MonthsTxCount: 6,
            priorActiveMonthsCount: 3,
          ),
        ],
        portfolioPaces: const [],
        globalComposition: _emptyGlobalComp(),
        depositStreakMonths: 0,
        plannedMonthlySalary: null,
      );
      expect(triggered.length, 1);
      expect(triggered.first.kind, InsightKind.categorySpike);
      expect(triggered.first.category, InsightCategory.alert);
      expect(triggered.first.metrics['increasePct'], 40.0);
    });

    test('Jenis 2 & 3 (Proyeksi habis budget & Sisa kas terancam): ambang hari ke-5',
        () {
      // Hari ke-4 (< 5) -> kosong agar tidak false alarm awal bulan
      final tooEarly = InsightCalc.evaluate(
        periodKey: '2026-11',
        dayOfMonth: 4,
        daysInMonth: 30,
        cashFlowSummary: _emptyCashFlow(
          income: 5000000,
          expense: 1000000,
          budget: 2000000,
        ),
        categoryHistories: const [],
        portfolioPaces: const [],
        globalComposition: _emptyGlobalComp(),
        depositStreakMonths: 0,
        plannedMonthlySalary: null,
      );
      expect(tooEarly, isEmpty);

      // Hari ke-10: pengeluaran 2.000.000 -> proyeksi 6.000.000 > budget 3.000.000 & > income 5.000.000
      final both = InsightCalc.evaluate(
        periodKey: '2026-11',
        dayOfMonth: 10,
        daysInMonth: 30,
        cashFlowSummary: _emptyCashFlow(
          income: 5000000,
          expense: 2000000,
          budget: 3000000,
        ),
        categoryHistories: const [],
        portfolioPaces: const [],
        globalComposition: _emptyGlobalComp(),
        depositStreakMonths: 0,
        plannedMonthlySalary: null,
      );
      expect(both.any((f) => f.kind == InsightKind.budgetDepletion), isTrue);
      expect(both.any((f) => f.kind == InsightKind.cashRemainingAtRisk), isTrue);
    });

    test('Jenis 4 (Porto melambat): memakai estimasi utama Bab 8; >=6 bln Alert, 1-5 bln Opportunity',
        () {
      final opp = InsightCalc.evaluate(
        periodKey: '2026-11',
        dayOfMonth: 15,
        daysInMonth: 30,
        cashFlowSummary: _emptyCashFlow(),
        categoryHistories: const [],
        portfolioPaces: const [
          PortfolioPaceInput(
            portfolioId: 'p1',
            portfolioName: 'Dana Nikah',
            remainingTarget: 15000000,
            avg3MonthsDeposit: 1000000, // estimasi 15 bln vs target 12 bln -> telat 3 bln
            monthsUntilTargetDate: 12,
          ),
        ],
        globalComposition: _emptyGlobalComp(),
        depositStreakMonths: 0,
        plannedMonthlySalary: null,
      );
      expect(opp.length, 1);
      expect(opp.first.category, InsightCategory.opportunity);
      expect(opp.first.metrics['estimatedMonths'], 15);
      expect(opp.first.metrics['delayMonths'], 3);

      final alert = InsightCalc.evaluate(
        periodKey: '2026-11',
        dayOfMonth: 15,
        daysInMonth: 30,
        cashFlowSummary: _emptyCashFlow(),
        categoryHistories: const [],
        portfolioPaces: const [
          PortfolioPaceInput(
            portfolioId: 'p2',
            portfolioName: 'DP Rumah',
            remainingTarget: 24000000,
            avg3MonthsDeposit: 1000000, // estimasi 24 bln vs target 12 bln -> telat 12 bln
            monthsUntilTargetDate: 12,
          ),
        ],
        globalComposition: _emptyGlobalComp(),
        depositStreakMonths: 0,
        plannedMonthlySalary: null,
      );
      expect(alert.length, 1);
      expect(alert.first.category, InsightCategory.alert);
    });

    test('Jenis 5, 6, 7 (Deviasi komposisi >10pt, Kebiasaan baik, Pemasukan tak biasa >20%)',
        () {
      const comp = GlobalCompositionSummary(
        totalActualBalance: 10000000,
        totalTargetedBalance: 10000000,
        hasTargetedPortfolios: true,
        hasNoTargetPortfolios: false,
        slices: [
          GlobalInstrumentSlice(
            instrumentType: 'RDPU',
            actualAmount: 7500000,
            actualPercent: 75.0,
            targetAmount: 6000000,
            weightedTargetPercent: 60.0,
            diffPoints: 15.0,
            isSignificantDeviation: true,
            isLotBased: false,
            portfolios: [],
          ),
        ],
        stockTickers: [],
      );

      final facts = InsightCalc.evaluate(
        periodKey: '2026-11',
        dayOfMonth: 15,
        daysInMonth: 30,
        cashFlowSummary: _emptyCashFlow(income: 6500000),
        categoryHistories: const [],
        portfolioPaces: const [],
        globalComposition: comp,
        depositStreakMonths: 3,
        plannedMonthlySalary: 5000000, // +30% -> unusualIncome
      );

      expect(
        facts.any((f) => f.kind == InsightKind.compositionDeviation),
        isTrue,
      );
      expect(facts.any((f) => f.kind == InsightKind.goodHabit), isTrue);
      expect(facts.any((f) => f.kind == InsightKind.unusualIncome), isTrue);
    });

    test('Prioritisasi Bab 7.3: maks 3 kartu (1 Alert, 1 Progress, 1 Opportunity) & dismissal',
        () {
      const comp = GlobalCompositionSummary(
        totalActualBalance: 10000000,
        totalTargetedBalance: 10000000,
        hasTargetedPortfolios: true,
        hasNoTargetPortfolios: false,
        slices: [
          GlobalInstrumentSlice(
            instrumentType: 'RDPU',
            actualAmount: 7500000,
            actualPercent: 75.0,
            targetAmount: 6000000,
            weightedTargetPercent: 60.0,
            diffPoints: 15.0,
            isSignificantDeviation: true,
            isLotBased: false,
            portfolios: [],
          ),
        ],
        stockTickers: [],
      );

      final allFacts = InsightCalc.evaluate(
        periodKey: '2026-11',
        dayOfMonth: 10,
        daysInMonth: 30,
        cashFlowSummary: _emptyCashFlow(
          income: 6500000,
          expense: 2500000,
          budget: 3000000,
        ),
        categoryHistories: const [
          CategoryHistoryInput(
            categoryId: 'makan',
            categoryName: 'Makan',
            currentMonthAmount: 1500000,
            prior3MonthsTotal: 3000000,
            prior3MonthsTxCount: 6,
            priorActiveMonthsCount: 3,
          ),
        ],
        portfolioPaces: const [
          PortfolioPaceInput(
            portfolioId: 'p1',
            portfolioName: 'DP Rumah',
            remainingTarget: 24000000,
            avg3MonthsDeposit: 1000000,
            monthsUntilTargetDate: 12,
          ),
        ],
        globalComposition: comp,
        depositStreakMonths: 4,
        plannedMonthlySalary: 5000000,
      );

      // Banyak kandidat terpicu, tapi tampilan dibatasi maks 3 (1 per kategori)
      expect(allFacts.length, greaterThanOrEqualTo(6));
      final selected = InsightCalc.selectForDisplay(allFacts);
      expect(selected.length, 3);
      expect(selected[0].category, InsightCategory.alert);
      expect(selected[0].kind, InsightKind.budgetDepletion); // prioritas tertinggi
      expect(selected[1].category, InsightCategory.progress);
      expect(selected[2].category, InsightCategory.opportunity);
      expect(selected[2].kind, InsightKind.compositionDeviation); // 50 < 60

      // Setelah budget_depletion ditutup, Alert berikutnya (cashRemainingAtRisk) naik
      final afterDismiss = InsightCalc.selectForDisplay(
        allFacts,
        dismissedIds: {'budget_depletion'},
      );
      expect(afterDismiss[0].kind, InsightKind.cashRemainingAtRisk);
    });

    test('Template menghormati Mode Privasi dan tidak pernah menyebut kata AI',
        () {
      const fact = InsightFact(
        id: 'budget_depletion',
        kind: InsightKind.budgetDepletion,
        category: InsightCategory.alert,
        priorityRank: InsightCalc.rankBudgetDepletion,
        periodKey: '2026-11',
        metrics: {
          'projectedOverBy': 1500000,
          'projectedPct': 150.0,
          'exhaustedDay': 20,
        },
      );

      const service = InsightService();
      final visibleNormal = service.buildDisplayMessages(
        facts: const [fact],
        dismissedIds: const {},
        hideAmounts: false,
      );
      expect(visibleNormal.first.body, contains('Rp 1.500.000'));
      expect(visibleNormal.first.body, contains('150%'));
      expect(visibleNormal.first.body.toLowerCase(), isNot(contains('ai')));

      final visiblePrivate = service.buildDisplayMessages(
        facts: const [fact],
        dismissedIds: const {},
        hideAmounts: true,
      );
      expect(visiblePrivate.first.body, isNot(contains('Rp ')));
      expect(visiblePrivate.first.body, contains('150%'));
      expect(visiblePrivate.first.body, contains('hari ke-20'));
      expect(kInsightDisclaimerText.toLowerCase(), isNot(contains('ai')));
    });
  });
}
