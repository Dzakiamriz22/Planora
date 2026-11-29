import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/format/formatters.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/db/database_provider.dart';
import 'package:planora/data/repositories/portfolio_repository.dart';
import 'package:planora/features/home/home_screen.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  tearDown(() {
    AppFormatters.hideAmounts = false;
  });

  testWidgets(
    'v3.5 PR 2 — Beranda mengikuti hierarki Bab 6.1, 1 primary action, dan satu bahasa proyeksi Bab 8',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();
      final repo = PortfolioRepository(db);

      final portfolioId = await repo.createPortfolio(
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

      final now = DateTime.now();
      final iso = '${now.year}-${now.month.toString().padLeft(2, '0')}-05';
      await repo.addContribution(
        portfolioId: portfolioId,
        amount: 3000000,
        dateIso: iso,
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

      // 1. Maksimal satu primary action (FilledButton) di Beranda
      expect(find.byType(FilledButton), findsOneWidget);
      expect(
        find.byKey(const Key('home_primary_deposit_button')),
        findsOneWidget,
      );

      // 2. Urutan hierarki Bab 6.1:
      // Saldo + Privasi -> Status Bulan Ini -> Quick Actions -> Arus Kas -> Komposisi Global
      final balanceY =
          tester.getTopLeft(find.byKey(const Key('privacy_toggle_button'))).dy;
      final statusY = tester
          .getTopLeft(find.byKey(const Key('home_monthly_status_card')))
          .dy;
      final quickActionsY =
          tester.getTopLeft(find.byKey(const Key('home_quick_actions'))).dy;

      expect(balanceY, lessThan(statusY));
      expect(statusY, lessThan(quickActionsY));

      await tester.scrollUntilVisible(
        find.byKey(const Key('home_cashflow_card')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('home_cashflow_card')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('global_composition_card')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('global_composition_card')), findsOneWidget);

      // 3. Satu bahasa proyeksi Bab 8: estimasi utama + kalimat asumsi persis,
      // tidak ada kartu proyeksi kedua 'Proyeksi Capaian' atau catatan dekoratif.
      expect(find.text('Proyeksi Capaian'), findsNothing);
      expect(find.text('Catatan Hari Ini'), findsNothing);

      await tester.scrollUntilVisible(
        find.byKey(const Key('home_projection_assumption')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.byKey(const Key('home_projection_assumption')),
        findsOneWidget,
      );
      expect(find.text(kPlanoraProjectionAssumptionText), findsOneWidget);
      expect(
        find.textContaining('Target diperkirakan tercapai dalam'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    },
  );
}
