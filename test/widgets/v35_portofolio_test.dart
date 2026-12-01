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
import 'package:planora/features/home/home_screen.dart'
    show kPlanoraProjectionAssumptionText;
import 'package:planora/features/portfolios/portfolio_detail_screen.dart';
import 'package:planora/features/portfolios/portfolios_screen.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  tearDown(() {
    AppFormatters.hideAmounts = false;
  });

  testWidgets(
    'v3.5 PR 3 — Daftar Portofolio menampilkan estimasi utama & asumsi Bab 8',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();
      final repo = PortfolioRepository(db);

      final pid = await repo.createPortfolio(
        name: 'Dana Rumah',
        category: 'cash',
        savedTarget: 24000000,
        monthlyPlan: 2000000,
        annualReturnPct: 8,
        icon: 'home',
        color: 0xFF2F6DB3,
        initialComponents: const [
          ComponentDraft(instrumentType: 'RDPU', targetPercent: 50),
          ComponentDraft(instrumentType: 'RD Obligasi', targetPercent: 50),
        ],
      );

      final now = DateTime.now();
      final iso = '${now.year}-${now.month.toString().padLeft(2, '0')}-04';
      await repo.addContribution(
        portfolioId: pid,
        amount: 6000000,
        dateIso: iso,
        componentId: PortfolioRepository.autoSplitComponentId,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const PortfoliosScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Urutan halaman Tabungan sesuai prototipe:
      // 1. Donut "Uangmu tersimpan di mana" di paling atas
      expect(find.byKey(const Key('global_composition_card')), findsOneWidget);
      expect(find.text('Uangmu tersimpan di mana'), findsOneWidget);

      // 2. Kartu "Atur Jatah Nabung (Bagi Gaji)"
      await tester.scrollUntilVisible(
        find.byKey(const Key('tabungan_bagigaji_card')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Atur Jatah Nabung (Bagi Gaji)'), findsOneWidget);

      // 3. Daftar Kantong Tabungan + asumsi Bab 8 + tombol Buat Kantong Tabungan Baru
      await tester.scrollUntilVisible(
        find.text('Dana Rumah'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Dana Rumah'), findsOneWidget);
      expect(
        find.textContaining('Diperkirakan tercapai dalam'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('portfolios_projection_assumption')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.byKey(const Key('portfolios_projection_assumption')),
        findsOneWidget,
      );
      expect(find.text(kPlanoraProjectionAssumptionText), findsOneWidget);
      expect(find.textContaining('return 8%'), findsNothing);

      await tester.scrollUntilVisible(
        find.byKey(const Key('tabungan_create_new_button')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Buat Kantong Tabungan Baru'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    },
  );

  testWidgets(
    'v3.5 PR 3 — Detail Portofolio memakai 1 primary action & satu bahasa proyeksi tanpa tanggal ganda',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();
      final repo = PortfolioRepository(db);

      final pid = await repo.createPortfolio(
        name: 'Dana Nikah',
        category: 'cash',
        savedTarget: 18000000,
        monthlyPlan: 1500000,
        annualReturnPct: 7,
        icon: 'favorite',
        color: 0xFFC4557A,
        initialComponents: const [
          ComponentDraft(instrumentType: 'RDPU', targetPercent: 100),
        ],
      );

      final now = DateTime.now();
      final iso = '${now.year}-${now.month.toString().padLeft(2, '0')}-05';
      await repo.addContribution(
        portfolioId: pid,
        amount: 3000000,
        dateIso: iso,
        componentId: PortfolioRepository.autoSplitComponentId,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: PortfolioDetailScreen(portfolioId: pid),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hanya satu primary action (Catat Setoran) di Detail Porto
      expect(find.byType(FilledButton), findsOneWidget);
      expect(
        find.byKey(const Key('portfolio_detail_primary_deposit_button')),
        findsOneWidget,
      );

      // Tidak ada baris proyeksi berbasis return yang bertentangan
      expect(find.textContaining('Estimasi tercapai (return'), findsNothing);

      // Kartu proyeksi tunggal + kalimat asumsi Bab 8 tampil
      await tester.scrollUntilVisible(
        find.byKey(const Key('portfolio_detail_projection_card')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.byKey(const Key('portfolio_detail_projection_assumption')),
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
