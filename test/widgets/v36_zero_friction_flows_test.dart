import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/cash_flow_calc.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/db/database_provider.dart';
import 'package:planora/data/repositories/cash_flow_repository.dart';
import 'package:planora/data/repositories/portfolio_repository.dart';
import 'package:planora/data/repositories/settings_repository.dart';
import 'package:planora/data/repositories/stock_repository.dart';
import 'package:planora/features/cashflow/cash_flow_screen.dart';
import 'package:planora/features/plans/plan_form_screen.dart';
import 'package:planora/features/portfolios/portfolio_detail_screen.dart';
import 'package:planora/features/portfolios/stock_transaction_sheets.dart';
import 'package:planora/features/shared/quick_record_sheet.dart';

Future<void> _disposeDb(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 50));
  await db.close();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('PR 3 — Zero-Friction Flows (Catat <=5 dtk, Filter, Bagi Gaji, Penjaga Saham)', () {
    test('detectLocalCategoryId mendeteksi kategori otomatis dari catatan lokal', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureInitialized();

      final cats = await db.select(db.cashFlowCategories).get();
      final expCats = cats.where((c) => c.type == CashFlowCalc.typeExpense).toList();

      final bensinId = detectLocalCategoryId('isi bensin pertalite', expCats);
      final kopiId = detectLocalCategoryId('beli kopi susu', expCats);
      expect(bensinId, isNotNull);
      expect(kopiId, isNotNull);
      expect(
        expCats.firstWhere((c) => c.id == bensinId).name.toLowerCase(),
        contains('transport'),
      );
      expect(
        expCats.firstWhere((c) => c.id == kopiId).name.toLowerCase(),
        contains('makan'),
      );
    });

    testWidgets('QuickRecordSheet: chip 1-ketuk Bensin 50 rb simpan & tombol Batalkan (Undo) menghapus transaksi', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => Center(
                  child: FilledButton(
                    onPressed: () => showQuickRecordSheet(context, ref: ref),
                    child: const Text('Buka Catat Cepat'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Catat Cepat'));
      await tester.pumpAndSettle();

      // 4 chip 1-ketuk tampil di tab Belanja
      expect(find.byKey(const Key('quick_chip_bensin')), findsOneWidget);
      expect(find.byKey(const Key('quick_chip_makan')), findsOneWidget);
      expect(find.byKey(const Key('quick_chip_kopi')), findsOneWidget);
      expect(find.byKey(const Key('quick_chip_parkir')), findsOneWidget);

      // Ketuk "Bensin 50 rb" -> langsung simpan & muncul SnackBar Batalkan
      await tester.tap(find.byKey(const Key('quick_chip_bensin')));
      await tester.pumpAndSettle();

      var txs = await db.select(db.cashFlowTransactions).get();
      expect(txs.length, 1);
      expect(txs.single.amount, 50000);
      expect(find.text('Tersimpan · Bensin 50 rb'), findsOneWidget);
      expect(find.text('Batalkan'), findsOneWidget);

      // Ketuk Batalkan -> transaksi terhapus (soft-delete deletedAt terisi)
      await tester.tap(find.text('Batalkan'));
      await tester.pumpAndSettle();

      final activeTxs = await (db.select(db.cashFlowTransactions)
            ..where((t) => t.deletedAt.isNull()))
          .get();
      expect(activeTxs, isEmpty);

      await _disposeDb(tester, db);
    });

    testWidgets('QuickRecordSheet: mode Setor Semua Kantong & mode Setor 1 Kantong', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();
      final portoRepo = PortfolioRepository(db);

      final p1 = await portoRepo.createPortfolio(
        name: 'Dana Darurat',
        category: 'cash',
        savedTarget: 15000000,
        monthlyPlan: 500000,
        annualReturnPct: 5,
        icon: 'shield',
        color: 0xFF0E5F43,
      );
      final p2 = await portoRepo.createPortfolio(
        name: 'DP Rumah',
        category: 'cash',
        savedTarget: 100000000,
        monthlyPlan: 1000000,
        annualReturnPct: 6,
        icon: 'home',
        color: 0xFF2F6DB3,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton(
                      onPressed: () => showQuickRecordSheet(
                        context,
                        ref: ref,
                        initialTab: 2,
                      ),
                      child: const Text('Setor Semua'),
                    ),
                    FilledButton(
                      onPressed: () => showQuickRecordSheet(
                        context,
                        ref: ref,
                        initialTab: 2,
                        fixedPortfolioId: p1,
                      ),
                      child: const Text('Setor 1 Kantong'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Mode Setor Semua Kantong: input Total + preset Rp 1 jt + kedua input kantong tampil
      await tester.tap(find.text('Setor Semua'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('multi_deposit_total_field')), findsOneWidget);
      expect(find.byKey(const Key('multi_deposit_preset_1m')), findsOneWidget);
      expect(find.byKey(Key('multi_deposit_field_$p1')), findsOneWidget);
      expect(find.byKey(Key('multi_deposit_field_$p2')), findsOneWidget);
      expect(find.text('Rp 1.500.000'), findsOneWidget);

      // Ketuk preset Rp 1 jt -> total otomatis berubah jadi Rp 1.000.000
      await tester.tap(find.byKey(const Key('multi_deposit_preset_1m')));
      await tester.pumpAndSettle();
      expect(find.text('Rp 1.000.000'), findsOneWidget);

      await tester.tap(find.byKey(const Key('quick_record_close_button')));
      await tester.pumpAndSettle();

      // 2. Mode Setor 1 Kantong: chip nominal cepat tampil
      await tester.tap(find.text('Setor 1 Kantong'));
      await tester.pumpAndSettle();

      expect(find.text('Setor ke Kantong Ini'), findsOneWidget);
      expect(find.byKey(const Key('single_deposit_chip_100000')), findsOneWidget);
      expect(find.byKey(const Key('single_deposit_chip_250000')), findsOneWidget);
      expect(find.byKey(const Key('single_deposit_chip_500000')), findsOneWidget);
      expect(find.byKey(const Key('single_deposit_chip_plan')), findsOneWidget);

      await _disposeDb(tester, db);
    });

    testWidgets('CashFlowScreen: filter 1-ketuk Semua | Belanja | Uang Masuk menyaring daftar', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();
      final cfRepo = CashFlowRepository(db);
      final cats = await db.select(db.cashFlowCategories).get();
      final incCat = cats.firstWhere((c) => c.type == CashFlowCalc.typeIncome);
      final expCat = cats.firstWhere((c) => c.type == CashFlowCalc.typeExpense);
      final now = DateTime.now();

      await cfRepo.addTransaction(
        type: CashFlowCalc.typeIncome,
        amount: 5000000,
        categoryId: incCat.id,
        transactionDate: now,
        note: 'Gaji Uji',
        now: now,
      );
      await cfRepo.addTransaction(
        type: CashFlowCalc.typeExpense,
        amount: 75000,
        categoryId: expCat.id,
        transactionDate: now,
        note: 'Makan Uji',
        now: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const CashFlowScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('cashflow_filter_expense')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Gaji Uji'), findsOneWidget);
      expect(find.text('Makan Uji'), findsOneWidget);

      // Filter Belanja -> hanya Makan Uji tampil
      await tester.tap(find.byKey(const Key('cashflow_filter_expense')));
      await tester.pumpAndSettle();
      expect(find.text('Makan Uji'), findsOneWidget);
      expect(find.text('Gaji Uji'), findsNothing);

      // Filter Uang Masuk -> hanya Gaji Uji tampil
      await tester.tap(find.byKey(const Key('cashflow_filter_income')));
      await tester.pumpAndSettle();
      expect(find.text('Gaji Uji'), findsOneWidget);
      expect(find.text('Makan Uji'), findsNothing);

      await _disposeDb(tester, db);
    });

    testWidgets('PlanFormScreen tampilkan Gaji - Nabung = Sisa kebutuhan harian', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();
      await SettingsRepository(db).updateFinancialProfile(
        monthlySalary: 6000000,
        minimumLivingCost: 2000000,
      );
      await PortfolioRepository(db).createPortfolio(
        name: 'Dana Darurat',
        category: 'cash',
        savedTarget: 15000000,
        monthlyPlan: 1000000,
        annualReturnPct: 5,
        icon: 'shield',
        color: 0xFF0E5F43,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const PlanFormScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('plan_salary_remaining_box')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('plan_salary_remaining_box')), findsOneWidget);
      expect(
        find.text('Gaji − Nabung = Sisa buat kebutuhan harian'),
        findsOneWidget,
      );

      await _disposeDb(tester, db);
    });

    testWidgets('BuyStockSheet: Penjaga Salah Ketik muncul jika harga menyimpang >=50% dari rata-rata', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();
      final portoRepo = PortfolioRepository(db);
      final stockRepo = StockRepository(db);

      final pid = await portoRepo.createPortfolio(
        name: 'Saham',
        category: 'investment',
        savedTarget: 50000000,
        monthlyPlan: 1000000,
        annualReturnPct: 10,
        icon: 'trending_up',
        color: 0xFF0E5F43,
        initialComponents: const [
          ComponentDraft(
            instrumentType: 'Saham langsung',
            targetPercent: 100,
          ),
        ],
      );
      final comps = await (db.select(db.portfolioComponents)
            ..where((t) => t.portfolioId.equals(pid)))
          .get();
      final compId = comps.single.id;

      // Beli awal BBCA di harga 10.000/lembar
      await stockRepo.buyStock(
        componentId: compId,
        ticker: 'BBCA',
        lots: 1,
        pricePerShare: 10000,
        transactionDate: DateTime.now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(body: BuyStockSheet(componentId: compId)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ketik BBCA dengan harga 1.000 (salah ketik kurang 0 -> menyimpang 90%)
      await tester.enterText(find.byKey(const Key('stock_ticker_field')), 'BBCA');
      await tester.enterText(find.byKey(const Key('stock_price_field')), '1000');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('stock_typo_guard_warning')), findsOneWidget);
      expect(find.textContaining('Penjaga salah ketik'), findsOneWidget);
      // Tombol Simpan ditahan sebelum konfirmasi "Ya, Sudah Benar"
      final saveBtnBefore = tester.widget<FilledButton>(
        find.byKey(const Key('stock_save_button')),
      );
      expect(saveBtnBefore.onPressed, isNull);

      // Ketuk "Ya, Sudah Benar" -> tombol Simpan aktif kembali
      await tester.ensureVisible(
        find.byKey(const Key('stock_typo_confirm_button')),
      );
      await tester.tap(find.byKey(const Key('stock_typo_confirm_button')));
      await tester.pumpAndSettle();
      final saveBtnAfter = tester.widget<FilledButton>(
        find.byKey(const Key('stock_save_button')),
      );
      expect(saveBtnAfter.onPressed, isNotNull);

      // Ketuk "Perbaiki" -> harga kembali ke 10.000 & peringatan hilang
      await tester.tap(find.byKey(const Key('stock_typo_fix_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('stock_typo_guard_warning')), findsNothing);

      await _disposeDb(tester, db);
    });

    testWidgets(
      'QuickRecordSheet Nabung: kantong khusus saham tidak punya input nominal dan membuka BuyStockSheet',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        await db.ensureInitialized();
        final portoRepo = PortfolioRepository(db);

        final pNominal = await portoRepo.createPortfolio(
          name: 'Dana Darurat',
          category: 'cash',
          savedTarget: 10000000,
          monthlyPlan: 500000,
          annualReturnPct: 5,
          icon: 'savings',
          color: 0xFF0E5F43,
          initialComponents: const [
            ComponentDraft(instrumentType: 'RDPU', targetPercent: 100),
          ],
        );
        final pStock = await portoRepo.createPortfolio(
          name: 'Saham Bluechip',
          category: 'investment',
          savedTarget: 50000000,
          monthlyPlan: 1000000,
          annualReturnPct: 10,
          icon: 'trending_up',
          color: 0xFF2563EB,
          initialComponents: const [
            ComponentDraft(
              instrumentType: 'Saham langsung',
              targetPercent: 100,
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                body: Consumer(
                  builder: (ctx, ref, _) => ElevatedButton(
                    onPressed: () => showQuickRecordSheet(
                      ctx,
                      ref: ref,
                      initialTab: 2,
                    ),
                    child: const Text('Buka Nabung'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Buka Nabung'));
        await tester.pumpAndSettle();

        // Kantong nominal punya TextField Rp, kantong khusus saham TIDAK punya
        expect(find.byKey(Key('multi_deposit_field_$pNominal')), findsOneWidget);
        expect(find.byKey(Key('multi_deposit_field_$pStock')), findsNothing);
        expect(
          find.byKey(Key('multi_deposit_buy_stock_$pStock')),
          findsOneWidget,
        );

        // Ketuk "Beli Saham" pada baris kantong saham -> langsung buka BuyStockSheet
        await tester.ensureVisible(
          find.byKey(Key('multi_deposit_buy_stock_$pStock')),
        );
        await tester.tap(find.byKey(Key('multi_deposit_buy_stock_$pStock')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('stock_ticker_field')), findsOneWidget);
        expect(find.byKey(const Key('stock_lot_field')), findsOneWidget);
        expect(find.byKey(const Key('stock_price_field')), findsOneWidget);

        await _disposeDb(tester, db);
      },
    );

    testWidgets(
      'PortfolioDetailScreen: kantong khusus saham menampilkan tombol utama Beli Saham (bukan Setor nominal)',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        await db.ensureInitialized();
        final portoRepo = PortfolioRepository(db);

        final pStock = await portoRepo.createPortfolio(
          name: 'Porto Saham',
          category: 'investment',
          savedTarget: 50000000,
          monthlyPlan: 1000000,
          annualReturnPct: 10,
          icon: 'trending_up',
          color: 0xFF0E5F43,
          initialComponents: const [
            ComponentDraft(
              instrumentType: 'Saham langsung',
              targetPercent: 100,
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: PortfolioDetailScreen(portfolioId: pStock),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('portfolio_detail_primary_buy_stock_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('portfolio_detail_primary_deposit_button')),
          findsNothing,
        );

        // Ketuk tombol utama Beli Saham -> membuka form lot (bukan form nominal Rp)
        await tester.tap(
          find.byKey(const Key('portfolio_detail_primary_buy_stock_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('stock_ticker_field')), findsOneWidget);
        expect(find.byKey(const Key('stock_lot_field')), findsOneWidget);

        await _disposeDb(tester, db);
      },
    );
  });
}
