import 'package:drift/native.dart';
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
import 'package:planora/data/repositories/settings_repository.dart';
import 'package:planora/features/cashflow/cash_flow_screen.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  tearDown(() {
    AppFormatters.hideAmounts = false;
  });

  testWidgets(
    'v3.5 PR 5 — Arus Kas menampilkan Sisa Kas menonjol, status budget Hati-hati, dan mode gelap bersih',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();
      final cfRepo = CashFlowRepository(db);
      final settingsRepo = SettingsRepository(db);

      await settingsRepo.updateFinancialProfile(
        monthlySalary: 5000000,
        minimumLivingCost: 1000000,
      );

      final cats = await db.select(db.cashFlowCategories).get();
      final incomeCat =
          cats.firstWhere((c) => c.type == CashFlowCalc.typeIncome);
      final expenseCat =
          cats.firstWhere((c) => c.type == CashFlowCalc.typeExpense);

      final now = DateTime.now();

      await cfRepo.addTransaction(
        type: CashFlowCalc.typeIncome,
        amount: 5000000,
        categoryId: incomeCat.id,
        transactionDate: now,
        now: now,
      );
      await cfRepo.addTransaction(
        type: CashFlowCalc.typeExpense,
        amount: 850000, // 85% dari budget 1.000.000 -> Hati-hati
        categoryId: expenseCat.id,
        transactionDate: now,
        now: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: const CashFlowScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cashflow_remaining_hero')), findsOneWidget);
      expect(find.text('BOLEH DIPAKAI BULAN INI'), findsOneWidget);
      expect(find.text('Rp 4.150.000'), findsOneWidget);
      expect(find.text('Mulai hati-hati'), findsOneWidget);
      expect(find.text('Pengeluaran per Kategori'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    },
  );
}
