import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/insight_calc.dart';
import 'package:planora/core/insights/insight_templates.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/db/database_provider.dart';
import 'package:planora/data/repositories/portfolio_repository.dart';
import 'package:planora/data/repositories/settings_repository.dart';
import 'package:planora/features/home/home_screen.dart';
import 'package:planora/features/settings/settings_screen.dart';
import 'package:planora/widgets/insight_pintar_section.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('v3.5 PR 7 — Widget Test Insight Pintar L1', () {
    testWidgets(
      'InsightPintarSection: kosong = tidak tampil; maks 3 kartu + disclaimer tetap',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: InsightPintarSection(
                messages: const [],
                onDismiss: (_) {},
              ),
            ),
          ),
        );
        expect(find.byKey(const Key('insight_pintar_section')), findsNothing);

        String? dismissedId;
        const messages = [
          InsightMessage(
            id: 'budget_depletion',
            kind: InsightKind.budgetDepletion,
            category: InsightCategory.alert,
            title: 'Budget Berpotensi Terlampaui',
            body: 'Laju pengeluaran melebihi budget.',
          ),
          InsightMessage(
            id: 'good_habit_streak',
            kind: InsightKind.goodHabit,
            category: InsightCategory.progress,
            title: 'Kebiasaan Setoran Terjaga',
            body: 'Kamu rutin mencatat setoran 3 bulan berturut-turut.',
          ),
          InsightMessage(
            id: 'unusual_income',
            kind: InsightKind.unusualIncome,
            category: InsightCategory.opportunity,
            title: 'Pemasukan Lebih Tinggi',
            body: 'Pemasukan lebih tinggi 25% dari rencana.',
          ),
          InsightMessage(
            id: 'extra_4th',
            kind: InsightKind.compositionDeviation,
            category: InsightCategory.opportunity,
            title: 'Keempat Tidak Boleh Tampil',
            body: 'Tidak boleh tampil.',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: InsightPintarSection(
                  messages: messages,
                  onDismiss: (id) => dismissedId = id,
                ),
              ),
            ),
          ),
        );

        expect(find.byKey(const Key('insight_pintar_section')), findsOneWidget);
        expect(find.text(kInsightDisclaimerText), findsOneWidget);
        expect(find.text('Budget Berpotensi Terlampaui'), findsOneWidget);
        expect(find.text('Kebiasaan Setoran Terjaga'), findsOneWidget);
        expect(find.text('Pemasukan Lebih Tinggi'), findsOneWidget);
        expect(find.text('Keempat Tidak Boleh Tampil'), findsNothing);

        await tester.tap(find.byKey(const Key('insight_dismiss_budget_depletion')));
        expect(dismissedId, 'budget_depletion');
      },
    );

    testWidgets(
      'Saklar Insight Pintar di Pengaturan mematikan seluruh kartu di Beranda',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        await db.ensureInitialized();
        final portoRepo = PortfolioRepository(db);
        final settingsRepo = SettingsRepository(db);

        final pid = await portoRepo.createPortfolio(
          name: 'Dana Darurat',
          category: 'cash',
          savedTarget: 15000000,
          monthlyPlan: 1000000,
          annualReturnPct: 5,
          icon: 'shield',
          color: 0xFF0E7C66,
          initialComponents: const [
            ComponentDraft(instrumentType: 'RDPU', targetPercent: 100),
          ],
        );

        // Buat streak 2 bulan agar muncul kartu Progress di Beranda
        final now = DateTime.now();
        final prevMonth = DateTime(now.year, now.month - 1, 5);
        await portoRepo.addContribution(
          portfolioId: pid,
          amount: 1000000,
          dateIso:
              '${prevMonth.year}-${prevMonth.month.toString().padLeft(2, '0')}-05',
          componentId: PortfolioRepository.autoSplitComponentId,
        );
        await portoRepo.addContribution(
          portfolioId: pid,
          amount: 1000000,
          dateIso: '${now.year}-${now.month.toString().padLeft(2, '0')}-05',
          componentId: PortfolioRepository.autoSplitComponentId,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Default aktif -> kartu Insight Pintar muncul di Beranda
        expect(find.byKey(const Key('insight_pintar_section')), findsOneWidget);
        expect(find.text(kInsightDisclaimerText), findsOneWidget);

        // Matikan saklar Insight Pintar lewat Pengaturan
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const SettingsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_insights_switch')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const Key('settings_insights_switch')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_insights_switch')));
        await tester.pumpAndSettle();

        expect((await settingsRepo.getSettings()).insightsEnabled, isFalse);

        // Kembali ke Beranda -> area Insight Pintar hilang total
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('insight_pintar_section')), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        await db.close();
      },
    );
  });
}
