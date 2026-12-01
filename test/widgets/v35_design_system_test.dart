import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/planora_calc.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/core/theme/planora_colors.dart';
import 'package:planora/core/theme/planora_tokens.dart';
import 'package:planora/widgets/planora_design_system.dart';
import 'package:planora/widgets/planora_logo.dart';
import 'package:planora/widgets/planora_widgets.dart';
import 'package:planora/widgets/status_chip.dart';

void main() {
  group('v3.5 PR 1 — Token Warna & Tipografi Planora (Bab 5)', () {
    test('Palet hijau Planora terkunci dan bebas warna marun yang ditolak', () {
      expect(PlanoraColors.primary, const Color(0xFF0B4A34));
      expect(PlanoraColors.greenBright, const Color(0xFF0E5F43));
      expect(PlanoraColors.gold, const Color(0xFFC98A1B));
      expect(PlanoraColors.greenSoft, const Color(0xFFDCEBE2));
      expect(PlanoraColors.navInactive, const Color(0xFF8A978C));
      expect(PlanoraColors.danger, const Color(0xFFB3372A));
      expect(PlanoraColors.sixPortfolioColors.length, 6);

      const rejectedMaroon = Color(0xFF6B0F3A);
      const rejectedMauve = Color(0xFFD0B1BC);
      const strayEmerald = Color(0xFF34D399);

      final lightTheme = AppTheme.light();
      final darkTheme = AppTheme.dark();

      expect(lightTheme.colorScheme.primary, PlanoraColors.primary);
      expect(lightTheme.colorScheme.primary, isNot(rejectedMaroon));
      expect(lightTheme.colorScheme.secondary, isNot(rejectedMauve));

      final lightExt = lightTheme.extension<PlanoraSemanticColors>();
      final darkExt = darkTheme.extension<PlanoraSemanticColors>();
      expect(lightExt, isNotNull);
      expect(darkExt, isNotNull);

      expect(darkExt!.primary, PlanoraColors.darkPrimary);
      expect(darkExt.primary, isNot(strayEmerald));
      expect(darkExt.primary, isNot(rejectedMaroon));
      expect(
        darkTheme.inputDecorationTheme.focusedBorder,
        isA<OutlineInputBorder>().having(
          (b) => b.borderSide.color,
          'focusedBorder color',
          PlanoraColors.darkPrimary,
        ),
      );
    });

    test('Hierarki tipografi membedakan judul AppBar vs nominal & label kecil',
        () {
      final appBar = PlanoraTypography.appBarTitle();
      final hero = PlanoraTypography.nominalHero();
      final micro = PlanoraTypography.microLabel();
      final chip = PlanoraTypography.chipLabel();
      final tab = PlanoraTypography.tabLabel();

      expect(appBar.fontSize, 17);
      expect(appBar.fontWeight, FontWeight.w800);
      expect(hero.fontSize, greaterThan(appBar.fontSize!));
      expect(hero.fontFeatures, isNotEmpty);
      expect(micro.fontSize, 10.5);
      expect(micro.fontWeight, FontWeight.w700);
      expect(chip.fontSize, 10.5);
      expect(tab.fontSize, 10.5);
    });
  });

  group('v3.5 PR 1 — Komponen Reusable Design System (Terang & Gelap)', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('Komponen inti ter-render konsisten di $mode',
          (tester) async {
        var primaryTapped = 0;
        var secondaryTapped = 0;
        var emptyTapped = 0;
        var errorTapped = 0;
        var selectedTab = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: mode,
            home: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  appBar: AppBar(title: const Text('Pratinjau Token')),
                  body: ListView(
                    padding: PlanoraSpacing.pagePadding,
                    children: [
                      const PlanoraLogo(size: 32),
                      const SizedBox(height: PlanoraSpacing.sm),
                      const PlanoraCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Kartu Standar'),
                            SizedBox(height: PlanoraSpacing.xs),
                            PlanoraProgressBar(value: 0.65),
                            SizedBox(height: PlanoraSpacing.xs),
                            PlanoraProgressBar(
                              value: 0.85,
                              status: PlanoraProgressStatus.warning,
                            ),
                            SizedBox(height: PlanoraSpacing.xs),
                            PlanoraProgressBar(
                              value: 1.0,
                              status: PlanoraProgressStatus.danger,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: PlanoraSpacing.sm),
                      Wrap(
                        spacing: PlanoraSpacing.xs,
                        children: [
                          PlanoraPill.green('Aktif'),
                          PlanoraPill.gray('Draf'),
                          PlanoraPill.yellow('Perhatian'),
                          PlanoraPill.danger('Melebihi'),
                          const StatusChip(status: GoalTrackStatus.onTrack),
                        ],
                      ),
                      const SizedBox(height: PlanoraSpacing.sm),
                      PlanoraPrimaryButton(
                        label: 'Aksi Utama',
                        icon: Icons.add_rounded,
                        onPressed: () => primaryTapped++,
                      ),
                      const SizedBox(height: PlanoraSpacing.xs),
                      PlanoraSecondaryButton(
                        label: 'Aksi Sekunder',
                        onPressed: () => secondaryTapped++,
                      ),
                      const SizedBox(height: PlanoraSpacing.sm),
                      PlanoraMinimalChartCard(
                        title: 'Ringkasan Minimal',
                        subtitle: 'Hanya insight relevan',
                        chart: const SizedBox(height: 40),
                      ),
                      const SizedBox(height: PlanoraSpacing.sm),
                      PlanoraEmptyState(
                        icon: Icons.savings_outlined,
                        title: 'Belum ada tujuan keuangan',
                        nextStep:
                            'Buat tujuan pertama agar Planora bisa menghitung progres bulananmu.',
                        actionLabel: 'Buat Tujuan',
                        onAction: () => emptyTapped++,
                      ),
                      const SizedBox(height: PlanoraSpacing.sm),
                      PlanoraErrorState(
                        title: 'Berkas cadangan tidak terbaca',
                        whatHappened:
                            'Format berkas yang dipilih bukan ekspor JSON Planora.',
                        howToFix:
                            'Pilih kembali berkas cadangan .json yang diekspor dari menu Pengaturan.',
                        actionLabel: 'Pilih Ulang',
                        onAction: () => errorTapped++,
                      ),
                    ],
                  ),
                  bottomNavigationBar: PlanoraBottomNavBar(
                    currentIndex: selectedTab,
                    onTap: (idx) => setState(() => selectedTab = idx),
                  ),
                );
              },
            ),
          ),
        );

        expect(find.text('Pratinjau Token'), findsOneWidget);
        expect(find.text('Kartu Standar'), findsOneWidget);
        expect(find.text('Aktif'), findsOneWidget);
        expect(find.text('Di jalur'), findsOneWidget);

        await tester.tap(find.text('Aksi Utama'));
        await tester.tap(find.text('Aksi Sekunder'));
        expect(primaryTapped, 1);
        expect(secondaryTapped, 1);

        await tester.scrollUntilVisible(
          find.text('Buat Tujuan'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Buat Tujuan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Buat Tujuan'));
        expect(emptyTapped, 1);

        await tester.scrollUntilVisible(
          find.text('Pilih Ulang'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Pilih Ulang'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pilih Ulang'));
        expect(errorTapped, 1);

        // Pastikan 4 tab navigasi + tombol (+) tengah konsisten
        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Tabungan'), findsOneWidget);
        expect(find.text('Transaksi'), findsOneWidget);
        expect(find.text('Profil'), findsOneWidget);
        expect(find.byKey(const Key('nav_center_add_button')), findsOneWidget);

        await tester.tap(find.text('Transaksi'));
        await tester.pump();
        expect(selectedTab, 2);
      });
    }

    testWidgets('showPlanoraBottomSheet membuka wadah standar dengan benar',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: PlanoraPrimaryButton(
                  label: 'Buka Sheet',
                  expand: false,
                  onPressed: () {
                    showPlanoraBottomSheet<void>(
                      context: context,
                      title: 'Catat Cepat',
                      subtitle: 'Langkah singkat dari Beranda',
                      builder: (_) => const Text('Isi Formulir'),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Catat Cepat'), findsOneWidget);
      expect(find.text('Langkah singkat dari Beranda'), findsOneWidget);
      expect(find.text('Isi Formulir'), findsOneWidget);
    });
  });
}
