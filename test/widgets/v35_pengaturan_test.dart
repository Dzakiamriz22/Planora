import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/db/database_provider.dart';
import 'package:planora/data/repositories/profile_repository.dart';
import 'package:planora/features/settings/settings_screen.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets(
    'v3.5 PR 6 — Pengaturan dikelompokkan 6 topik Bab 6.5, tema gelap tersimpan, tanpa fitur v3.6',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 6 grup topik Bab 6.5
      expect(find.text('PROFIL KEUANGAN'), findsOneWidget);
      expect(
        find.byKey(const Key('settings_group_financial_profile')),
        findsOneWidget,
      );

      for (final label in [
        'PRIVASI',
        'PENGINGAT',
        'CADANGAN',
        'TAMPILAN',
        'TENTANG',
      ]) {
        await tester.scrollUntilVisible(
          find.text(label),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(label), findsOneWidget);
      }

      // Tidak ada fitur keamanan v3.6; saklar Insight Pintar (PR 7) kini tampil di dekat PRIVASI
      expect(find.textContaining('PIN'), findsNothing);
      expect(find.textContaining('Biometrik'), findsNothing);
      expect(find.textContaining('Enkripsi'), findsNothing);

      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_insights_switch')),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.byKey(const Key('settings_insights_switch')),
        findsOneWidget,
      );

      // Ubah tema ke Gelap lewat SegmentedButton di grup TAMPILAN
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings_theme_segmented')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Gelap'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gelap'));
      await tester.pumpAndSettle();

      final savedProfile = await ProfileRepository(db).getProfile();
      expect(savedProfile.themePref, 'gelap');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    },
  );
}
