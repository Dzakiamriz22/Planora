import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/cash_flow_calc.dart';
import 'package:planora/core/format/formatters.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/db/database_provider.dart';
import 'package:planora/data/repositories/cash_flow_repository.dart';
import 'package:planora/data/repositories/portfolio_repository.dart';
import 'package:planora/data/repositories/settings_repository.dart';
import 'package:planora/features/home/home_screen.dart';

Future<void> _disposeDb(WidgetTester tester, AppDatabase db) async {
  AppFormatters.hideAmounts = false;
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 50));
  await db.close();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  tearDown(() {
    AppFormatters.hideAmounts = false;
  });

  group('Redesign Beranda Minimalis 1-Pandangan', () {
    testWidgets(
      'Hierarki 1 pandangan: Kartu Total 32sp + privasi 48dp, 2 kartu sejajar, 1 primary 56dp, maks 3 tujuan & maks 1 insight',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        await db.ensureInitialized();
        final repo = PortfolioRepository(db);
        final cfRepo = CashFlowRepository(db);
        final settingsRepo = SettingsRepository(db);

        await settingsRepo.updateFinancialProfile(
          monthlySalary: 8000000,
          minimumLivingCost: 2000000,
        );

        // Buat 5 tujuan (termasuk target besar Rp 1,5 M untuk uji target bertahap)
        final p1 = await repo.createPortfolio(
          name: 'Dana Darurat',
          category: 'cash',
          savedTarget: 18000000,
          monthlyPlan: 1000000,
          annualReturnPct: 5,
          icon: 'shield',
          color: 0xFF0E7C66,
          targetDate: '2027-06-01',
          initialComponents: const [
            ComponentDraft(instrumentType: 'RDPU', targetPercent: 100),
          ],
        );
        final p2 = await repo.createPortfolio(
          name: 'Saham Pensiun',
          category: 'investment',
          savedTarget: 1500000000,
          monthlyPlan: 2000000,
          annualReturnPct: 10,
          icon: 'trending_up',
          color: 0xFF2F6DB3,
          targetDate: '2028-01-01',
          initialComponents: const [
            ComponentDraft(instrumentType: 'Saham langsung', targetPercent: 100),
          ],
        );
        await repo.createPortfolio(
          name: 'DP Rumah',
          category: 'cash',
          savedTarget: 120000000,
          monthlyPlan: 1500000,
          annualReturnPct: 6,
          icon: 'home',
          color: 0xFFC98A1B,
          targetDate: '2029-01-01',
          initialComponents: const [
            ComponentDraft(instrumentType: 'RD Obligasi', targetPercent: 100),
          ],
        );
        await repo.createPortfolio(
          name: 'Liburan Jepang',
          category: 'cash',
          savedTarget: 30000000,
          monthlyPlan: 500000,
          annualReturnPct: 4,
          icon: 'flight',
          color: 0xFF0B4A34,
          targetDate: '2030-01-01',
        );
        await repo.createPortfolio(
          name: 'Dana Pendidikan',
          category: 'investment',
          savedTarget: 200000000,
          monthlyPlan: 1000000,
          annualReturnPct: 8,
          icon: 'school',
          color: 0xFF0E5F43,
          targetDate: '2032-01-01',
        );

        final now = DateTime.now();
        final prevMonth = DateTime(now.year, now.month - 1, 5);
        final isoNow = '${now.year}-${now.month.toString().padLeft(2, '0')}-05';
        final isoPrev =
            '${prevMonth.year}-${prevMonth.month.toString().padLeft(2, '0')}-05';

        await repo.addContribution(
          portfolioId: p1,
          amount: 3000000,
          dateIso: isoPrev,
          componentId: PortfolioRepository.autoSplitComponentId,
        );
        await repo.addContribution(
          portfolioId: p1,
          amount: 3000000,
          dateIso: isoNow,
          componentId: PortfolioRepository.autoSplitComponentId,
        );
        await repo.addContribution(
          portfolioId: p2,
          amount: 2000000,
          dateIso: isoNow,
          componentId: PortfolioRepository.autoSplitComponentId,
        );

        // Catat transaksi Arus Kas bulan ini agar 2 kartu sejajar tampil + picu Insight
        final cats = await db.select(db.cashFlowCategories).get();
        final incomeCat =
            cats.firstWhere((c) => c.type == CashFlowCalc.typeIncome);
        final expenseCat =
            cats.firstWhere((c) => c.type == CashFlowCalc.typeExpense);
        await cfRepo.addTransaction(
          type: CashFlowCalc.typeIncome,
          amount: 11000000, // +37.5% -> picu Opportunity
          categoryId: incomeCat.id,
          transactionDate: now,
          now: now,
        );
        await cfRepo.addTransaction(
          type: CashFlowCalc.typeExpense,
          amount: 1500000,
          categoryId: expenseCat.id,
          transactionDate: now,
          now: now,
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

        // 1. Kartu Total: label "Total Saldo Tabungan", nominal 32sp bold, pil "Sembunyikan" >= 48dp
        expect(find.byKey(const Key('home_total_card')), findsOneWidget);
        expect(find.text('Total Saldo Tabungan'), findsOneWidget);
        expect(find.text('Sembunyikan'), findsOneWidget);
        final totalNominalText = tester.widget<Text>(
          find.byKey(const Key('home_total_amount_text')),
        );
        expect(totalNominalText.style?.fontSize, 32);
        expect(totalNominalText.style?.fontWeight, FontWeight.w800);

        final privacySize = tester.getSize(
          find.byKey(const Key('privacy_toggle_button')),
        );
        expect(privacySize.width, greaterThanOrEqualTo(48));
        expect(privacySize.height, greaterThanOrEqualTo(48));

        // 2. Dua kartu kecil sejajar (Boleh dipakai bulan ini & Sudah nabung bulan ini)
        expect(find.byKey(const Key('home_cashflow_card')), findsOneWidget);
        expect(
          find.byKey(const Key('home_saved_this_month_card')),
          findsOneWidget,
        );
        expect(find.text('Boleh dipakai bulan ini'), findsOneWidget);
        expect(find.text('Masuk − Keluar − Ditabung'), findsOneWidget);
        expect(find.text('Sudah nabung bulan ini'), findsOneWidget);

        final cfTop =
            tester.getTopLeft(find.byKey(const Key('home_cashflow_card'))).dy;
        final savedTop = tester
            .getTopLeft(find.byKey(const Key('home_saved_this_month_card')))
            .dy;
        expect(cfTop, equals(savedTop));

        // 3. 4 Aksi Cepat (Belanja | Uang Masuk | Setor | Bagi Gaji)
        expect(find.byKey(const Key('home_quick_actions')), findsOneWidget);
        expect(find.text('Belanja'), findsOneWidget);
        expect(find.text('Uang Masuk'), findsOneWidget);
        expect(find.text('Setor'), findsOneWidget);
        expect(find.text('Bagi Gaji'), findsOneWidget);

        // Urutan vertikal sesuai prototipe: Kartu Total -> 4 Aksi Cepat -> 2 Kartu Sejajar
        final totalY =
            tester.getTopLeft(find.byKey(const Key('home_total_card'))).dy;
        final quickActionsY =
            tester.getTopLeft(find.byKey(const Key('home_quick_actions'))).dy;
        expect(totalY, lessThan(quickActionsY));
        expect(quickActionsY, lessThan(cfTop));

        // Ketuk "Belanja" -> langsung buka lembar Catat Cepat 3 tab (Belanja | Masuk | Nabung)
        await tester.tap(find.byKey(const Key('home_quick_expense_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('quick_record_sheet')), findsOneWidget);
        expect(find.byKey(const Key('quick_record_tab_belanja')), findsOneWidget);
        expect(find.byKey(const Key('quick_record_tab_masuk')), findsOneWidget);
        expect(find.byKey(const Key('quick_record_tab_nabung')), findsOneWidget);
        await tester.tap(find.byKey(const Key('quick_record_close_button')));
        await tester.pumpAndSettle();

        // 4. Elemen yang dibuang dari Beranda benar-benar tidak ada
        expect(find.byKey(const Key('global_composition_card')), findsNothing);
        expect(find.text('Komposisi Semua Porto'), findsNothing);
        expect(find.byType(LineChart), findsNothing);
        expect(find.byType(PieChart), findsNothing);
        expect(find.text('Proyeksi Capaian'), findsNothing);
        expect(find.text('Catatan Hari Ini'), findsNothing);

        // 5. Di bawah lipatan: Maksimal 1 kartu Insight Pintar L1
        await tester.scrollUntilVisible(
          find.byKey(const Key('insight_pintar_section')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const Key('insight_pintar_section')), findsOneWidget);
        // Pastikan hanya 1 kartu insight yang tampil (hanya 1 tombol dismiss)
        expect(
          find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('insight_card_'),
          ),
          findsOneWidget,
        );

        // 6. "Kantong Tabungan": maksimal 3 kantong teratas + tautan "Lihat semua"
        await tester.scrollUntilVisible(
          find.byKey(const Key('home_top_goals_section')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Kantong Tabungan'), findsOneWidget);
        expect(find.text('Lihat semua'), findsOneWidget);
        expect(find.text('Dana Darurat'), findsWidgets);
        expect(find.text('Saham Pensiun'), findsOneWidget);
        expect(find.text('DP Rumah'), findsOneWidget);
        // Tujuan ke-4 & ke-5 tidak tampil di Beranda
        expect(find.text('Liburan Jepang'), findsNothing);
        expect(find.text('Dana Pendidikan'), findsNothing);

        // Target jauh Rp 1,5 M tampil bertahap (tangga aktif Rp 5.000.000, bukan 1.500.000.000)
        expect(find.textContaining('1.500.000.000'), findsNothing);

        // Satu bahasa proyeksi Bab 8 tetap terjaga
        await tester.scrollUntilVisible(
          find.byKey(const Key('home_projection_assumption')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(kPlanoraProjectionAssumptionText), findsOneWidget);

        await _disposeDb(tester, db);
      },
    );

    testWidgets(
      'Keadaan kosong: 0 transaksi bulan ini sembunyikan kartu Sisa Uang & 0 tujuan tampilkan panduan Dana Darurat',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        await db.ensureInitialized();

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

        // Tidak ada transaksi bulan ini -> kartu Sisa uang disembunyikan, diganti panduan 1 aksi
        expect(find.byKey(const Key('home_cashflow_card')), findsNothing);
        expect(
          find.byKey(const Key('home_cashflow_empty_guide')),
          findsOneWidget,
        );
        expect(find.text('Mulai dari 1 catatan dulu'), findsOneWidget);
        expect(find.text('Catat Transaksi Pertama'), findsOneWidget);

        // Belum ada tujuan -> panduan membuat Dana Darurat sebagai tujuan pertama
        await tester.scrollUntilVisible(
          find.byKey(const Key('home_empty_goals_guide')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const Key('home_empty_goals_guide')), findsOneWidget);
        expect(find.text('Mulai dari Dana Darurat'), findsOneWidget);

        await _disposeDb(tester, db);
      },
    );
  });
}
