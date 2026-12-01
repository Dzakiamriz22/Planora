import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/core/theme/planora_colors.dart';
import 'package:planora/core/theme/planora_tokens.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/db/database_provider.dart';
import 'package:planora/data/repositories/settings_repository.dart';
import 'package:planora/features/splash/splash_screen.dart';
import 'package:planora/widgets/planora_logo.dart';

void main() {
  group('PR 1 — Logo Monogram, Splash Screen & Plus Jakarta Sans', () {
    test('PlanoraTypography menggunakan PlusJakartaSans & tabularFigures pada nominal', () {
      expect(PlanoraTypography.appBarTitle().fontFamily, 'PlusJakartaSans');
      expect(PlanoraTypography.nominalHero().fontFamily, 'PlusJakartaSans');
      expect(PlanoraTypography.nominalHero().fontFeatures, isNotEmpty);
      expect(PlanoraTypography.body().fontFamily, 'PlusJakartaSans');
      expect(AppTheme.light().textTheme.bodyMedium?.fontFamily, 'PlusJakartaSans');
      expect(AppTheme.dark().textTheme.bodyMedium?.fontFamily, 'PlusJakartaSans');
    });

    testWidgets('PlanoraLogo monogram 3 tangga render mulus di semua varian & progres animasi', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Row(
              children: [
                PlanoraLogo(size: 64, variant: PlanoraLogoVariant.onDark),
                PlanoraLogo(size: 64, variant: PlanoraLogoVariant.onLight),
                PlanoraLogo(size: 48, variant: PlanoraLogoVariant.tile),
                PlanoraLogo(
                  size: 32,
                  variant: PlanoraLogoVariant.mono,
                  step1Progress: 1.0,
                  step2Progress: 0.5,
                  step3Progress: 0.0,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(PlanoraLogo), findsNWidgets(4));
    });

    testWidgets('SplashScreen tampilkan monogram, teks baru, dan tombol Lewati berfungsi', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();
      await SettingsRepository(db).markOnboardingDone();

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('HOME_LANDED')),
          ),
          GoRoute(
            path: '/onboarding',
            builder: (_, _) => const Scaffold(body: Text('ONBOARDING_LANDED')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 900));

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, PlanoraColors.primary);
      expect(find.byType(PlanoraLogo), findsOneWidget);
      expect(find.text('Planora'), findsOneWidget);
      expect(
        find.text('Atur uang & tabungan jadi lebih tenang'),
        findsOneWidget,
      );
      expect(
        find.text('Tersimpan aman di HP-mu · Tanpa internet'),
        findsOneWidget,
      );

      final skipFinder = find.byKey(const Key('splash_skip_button'));
      expect(skipFinder, findsOneWidget);
      expect(tester.getSize(skipFinder).height, greaterThanOrEqualTo(48));

      await tester.tap(skipFinder);
      await tester.pumpAndSettle();
      expect(find.text('HOME_LANDED'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    });

    testWidgets('SplashScreen menghormati Reduced Motion (disableAnimations)', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.ensureInitialized();

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('HOME_LANDED')),
          ),
          GoRoute(
            path: '/onboarding',
            builder: (_, _) => const Scaffold(body: Text('ONBOARDING_LANDED')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp.router(
              theme: AppTheme.light(),
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ONBOARDING_LANDED'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    });
  });
}
