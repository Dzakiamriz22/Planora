import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/cash_flow_calc.dart';
import 'package:planora/core/format/formatters.dart';
import 'package:planora/core/insights/insight_templates.dart';
import 'package:planora/core/notifications/reminder_service.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/db/database_provider.dart';
import 'package:planora/data/repositories/cash_flow_repository.dart';
import 'package:planora/data/repositories/plan_repository.dart';
import 'package:planora/data/repositories/portfolio_repository.dart';
import 'package:planora/data/repositories/settings_repository.dart';
import 'package:planora/features/cashflow/cash_flow_screen.dart';
import 'package:planora/features/home/home_screen.dart';
import 'package:planora/features/portfolios/portfolio_detail_screen.dart';
import 'package:planora/features/portfolios/portfolios_screen.dart';

class _NoopNotificationGateway implements NotificationGateway {
  @override
  Future<bool> areNotificationsEnabled() async => true;
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> openSystemNotificationSettings() async => true;
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {}
  @override
  Future<void> scheduleMonthly({
    required int id,
    required String title,
    required String body,
    required int dayOfMonth,
    required int hour,
    required int minute,
  }) async {}
  @override
  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
  }) async {}
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  tearDown(() {
    AppFormatters.hideAmounts = false;
  });

  group('v3.5 PR 8 — Regresi Lintas Fitur, Proyeksi Tunggal, Privasi, & Impor v3.3',
      () {
    testWidgets(
      'Alur lintas fitur: buat porto -> Plan 100% -> setoran -> arus kas -> insight & privasi konsisten',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        await db.ensureInitialized();

        final settingsRepo = SettingsRepository(db);
        final portoRepo = PortfolioRepository(db);
        final planRepo = PlanRepository(db);
        final cfRepo = CashFlowRepository(db);

        // 1. Profil keuangan
        await settingsRepo.updateFinancialProfile(
          monthlySalary: 8000000,
          minimumLivingCost: 2000000,
        );

        // 2. Buat 2 portofolio
        final p1 = await portoRepo.createPortfolio(
          name: 'Dana Darurat',
          category: 'cash',
          savedTarget: 18000000,
          monthlyPlan: 1000000,
          annualReturnPct: 5,
          icon: 'shield',
          color: 0xFF0E7C66,
          initialComponents: const [
            ComponentDraft(instrumentType: 'RDPU', targetPercent: 100),
          ],
        );
        final p2 = await portoRepo.createPortfolio(
          name: 'DP Rumah',
          category: 'cash',
          savedTarget: 120000000,
          monthlyPlan: 2000000,
          annualReturnPct: 8,
          icon: 'home',
          color: 0xFF2F6DB3,
          initialComponents: const [
            ComponentDraft(instrumentType: 'RD Obligasi', targetPercent: 100),
          ],
        );

        // 3. Buat & aktifkan Plan 100%
        final planId = await planRepo.savePlan(
          name: 'Plan Utama',
          totalAmount: 3000000,
          sharePercentX100ByPortfolioId: {p1: 4000, p2: 6000},
        );
        await planRepo.applyPlan(planId);

        // 4. Catat setoran 2 bulan beruntun (memicu streak & estimasi utama Bab 8)
        final now = DateTime.now();
        final prevMonth = DateTime(now.year, now.month - 1, 5);
        await portoRepo.addContribution(
          portfolioId: p1,
          amount: 1200000,
          dateIso:
              '${prevMonth.year}-${prevMonth.month.toString().padLeft(2, '0')}-05',
          componentId: PortfolioRepository.autoSplitComponentId,
        );
        await portoRepo.addContribution(
          portfolioId: p1,
          amount: 1200000,
          dateIso: '${now.year}-${now.month.toString().padLeft(2, '0')}-05',
          componentId: PortfolioRepository.autoSplitComponentId,
        );

        // 5. Catat Arus Kas (pemasukan + pengeluaran)
        final cats = await db.select(db.cashFlowCategories).get();
        final incomeCat =
            cats.firstWhere((c) => c.type == CashFlowCalc.typeIncome);
        final expenseCat =
            cats.firstWhere((c) => c.type == CashFlowCalc.typeExpense);
        await cfRepo.addTransaction(
          type: CashFlowCalc.typeIncome,
          amount: 10500000, // +31.25% dari gaji rencana -> memicu Opportunity
          categoryId: incomeCat.id,
          transactionDate: now,
          now: now,
        );
        await cfRepo.addTransaction(
          type: CashFlowCalc.typeExpense,
          amount: 500000,
          categoryId: expenseCat.id,
          transactionDate: now,
          now: now,
        );

        // 6. Verifikasi Beranda (terang): estimasi Bab 8 + Insight Pintar + disclaimer
        final gateway = _NoopNotificationGateway();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              notificationGatewayProvider.overrideWithValue(gateway),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(kPlanoraProjectionAssumptionText), findsOneWidget);
        expect(find.byKey(const Key('insight_pintar_section')), findsOneWidget);
        expect(find.text(kInsightDisclaimerText), findsOneWidget);
        expect(find.text('Proyeksi Capaian'), findsNothing);

        // 7. Aktifkan Mode Privasi -> nominal tersamar di Beranda & teks insight
        await tester.tap(find.byKey(const Key('privacy_toggle_button')));
        await tester.pumpAndSettle();
        expect(find.text(AppFormatters.maskedRupiah), findsWidgets);
        expect(find.text('Rp 2.400.000'), findsNothing);

        // 8. Verifikasi Portofolio & Detail Portofolio tetap 1 bahasa proyeksi (Mode Privasi aktif)
        final overrides = [
          appDatabaseProvider.overrideWithValue(db),
          notificationGatewayProvider.overrideWithValue(gateway),
        ];
        await tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: ThemeMode.dark,
              home: const PortfoliosScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(AppFormatters.maskedRupiah), findsWidgets);
        await tester.scrollUntilVisible(
          find.text(kPlanoraProjectionAssumptionText),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(kPlanoraProjectionAssumptionText), findsOneWidget);

        await tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: PortfolioDetailScreen(portfolioId: p1),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Estimasi tercapai (return'), findsNothing);

        // 9. Verifikasi Arus Kas (Mode Privasi aktif)
        await tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const CashFlowScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(AppFormatters.maskedRupiah), findsWidgets);
        expect(find.text('Rp 10.500.000'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        await db.close();
      },
    );

    test(
      'Kompatibilitas impor cadangan JSON v3.3.0 (tanpa field Insight) ke skema 7 menjaga seluruh saldo utuh',
      () async {
        final dbOld = AppDatabase(NativeDatabase.memory());
        await dbOld.ensureInitialized();
        final settingsOld = SettingsRepository(dbOld);
        final portoOld = PortfolioRepository(dbOld);

        final pid = await portoOld.createPortfolio(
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
        await portoOld.addContribution(
          portfolioId: pid,
          amount: 4500000,
          dateIso: '2026-11-10',
          componentId: PortfolioRepository.autoSplitComponentId,
        );

        // Simulasikan berkas ekspor v3.3.0 (menghapus kunci baru v3.5)
        final rawJson = await settingsOld.exportAllToJson();
        final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
        (decoded['settings'] as Map<String, dynamic>)
          ..remove('insights_enabled')
          ..remove('dismissed_insights_json');
        final legacyV33Json = jsonEncode(decoded);

        final dbNew = AppDatabase(NativeDatabase.memory());
        await dbNew.ensureInitialized();
        final settingsNew = SettingsRepository(dbNew);
        await settingsNew.importAllFromJson(legacyV33Json);

        final restoredSettings = await settingsNew.getSettings();
        expect(restoredSettings.insightsEnabled, isTrue);
        expect(restoredSettings.dismissedInsightsJson, isNull);

        final restoredContribs = await dbNew.select(dbNew.contributions).get();
        final totalBalance =
            restoredContribs.fold<int>(0, (sum, c) => sum + c.amount);
        expect(totalBalance, 4500000);

        await dbOld.close();
        await dbNew.close();
      },
    );
  });
}
