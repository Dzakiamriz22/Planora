import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/db/database_provider.dart';
import 'package:planora/data/repositories/portfolio_repository.dart';
import 'package:planora/features/plans/plan_form_screen.dart';
import 'package:planora/features/plans/plans_screen.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets(
    'v3.5 PR 4 — PlanFormScreen menampilkan feedback Draf dengan cara selesai & pratinjau sebelum simpan',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();
      final repo = PortfolioRepository(db);

      await repo.createPortfolio(
        name: 'Dana Darurat',
        category: 'cash',
        savedTarget: 15000000,
        monthlyPlan: 1000000,
        annualReturnPct: 5,
        icon: 'shield',
        color: 0xFF0E7C66,
      );
      await repo.createPortfolio(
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
            home: const PlanFormScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Awal: total 0% -> status Draf dengan penjelasan cara menyelesaikannya & tombol Pas-kan ke 100%
      await tester.scrollUntilVisible(
        find.byKey(const Key('plan_draft_feedback_box')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('plan_draft_feedback_box')), findsOneWidget);
      expect(
        find.textContaining('Plan masih berstatus Draf'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('plan_autobalance_button')), findsOneWidget);

      // Kartu Pratinjau Pembagian Sebelum Simpan tampil
      await tester.scrollUntilVisible(
        find.byKey(const Key('plan_preview_card')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('plan_preview_card')), findsOneWidget);
      expect(
        find.text('Pratinjau Pembagian Sebelum Simpan'),
        findsOneWidget,
      );

      // Preset Seimbang membuat total tepat 100% dan menghilangkan peringatan Draf
      await tester.scrollUntilVisible(
        find.text('Seimbang'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Seimbang'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('plan_draft_feedback_box')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Total 100% — pas dan siap dipakai'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    },
  );

  testWidgets(
    'v3.5 PR 4 — PlansScreen kosong menampilkan PlanoraEmptyState berpanduan',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const PlansScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada Plan'), findsOneWidget);
      expect(find.text('Buat Porto Pertama'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    },
  );
}
