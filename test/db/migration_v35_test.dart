import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/repositories/settings_repository.dart';

void main() {
  group('v3.5 PR 7 — Migrasi Skema 6 -> 7 & Persistensi Insight Pintar', () {
    test('migrateToV35Insights idempotent dan default insightsEnabled = true',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();

      // Jalankan berulang -> harus idempotent
      await db.migrateToV35Insights();
      await db.migrateToV35Insights();

      final repo = SettingsRepository(db);
      final s = await repo.getSettings();
      expect(s.insightsEnabled, isTrue);
      expect(s.dismissedInsightsJson, isNull);

      // Saklar mati persisten
      await repo.setInsightsEnabled(false);
      expect((await repo.getSettings()).insightsEnabled, isFalse);

      // Dismissal persisten per periode (tidak mengganggu periode lain)
      await repo.dismissInsightForPeriod(
        periodKey: '2026-11',
        insightId: 'budget_depletion',
      );
      final updated = await repo.getSettings();
      expect(
        SettingsRepository.parseDismissedInsightIds(
          updated.dismissedInsightsJson,
          '2026-11',
        ),
        contains('budget_depletion'),
      );
      expect(
        SettingsRepository.parseDismissedInsightIds(
          updated.dismissedInsightsJson,
          '2026-12',
        ),
        isEmpty,
      );

      // Round-trip ekspor/impor JSON mempertahankan preferensi Insight Pintar
      final exported = await repo.exportAllToJson();
      final decoded = jsonDecode(exported) as Map<String, dynamic>;
      expect(decoded['settings']['insights_enabled'], isFalse);

      final db2 = AppDatabase(NativeDatabase.memory());
      await db2.ensureInitialized();
      final repo2 = SettingsRepository(db2);
      await repo2.importAllFromJson(exported);
      final restored = await repo2.getSettings();
      expect(restored.insightsEnabled, isFalse);
      expect(
        SettingsRepository.parseDismissedInsightIds(
          restored.dismissedInsightsJson,
          '2026-11',
        ),
        contains('budget_depletion'),
      );

      await db.close();
      await db2.close();
    });
  });
}
