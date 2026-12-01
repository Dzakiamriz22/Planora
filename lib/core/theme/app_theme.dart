import 'package:material_ui/material_ui.dart';
import 'package:planora/core/theme/planora_colors.dart';
import 'package:planora/core/theme/planora_tokens.dart';

class AppTheme {
  AppTheme._();

  static const Color bankGreen = PlanoraColors.primary;
  static const Color bankGreenLight = PlanoraColors.greenBright;
  static const Color surfaceBg = PlanoraColors.screenBg;
  static const Color cardBg = PlanoraColors.cardSurface;
  static const Color textPrimary = PlanoraColors.inkPrimary;
  static const Color textSecondary = PlanoraColors.inkMuted;
  static const Color borderSubtle = PlanoraColors.cardBorder;
  static const Color danger = PlanoraColors.danger;
  static const Color warning = PlanoraColors.gold;
  static const Color success = PlanoraColors.greenBright;

  static const List<FontFeature> tabularFigures =
      PlanoraTypography.tabularFigures;

  static TextStyle sora({
    double size = 21,
    FontWeight weight = FontWeight.w700,
    Color? color,
    bool tabular = false,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: tabular ? tabularFigures : null,
    );
  }

  static TextStyle manrope({
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color? color,
    bool tabular = false,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: tabular ? tabularFigures : null,
    );
  }

  static TextStyle mono({
    double size = 11.5,
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: 'JetBrainsMono',
      fontSize: size,
      fontWeight: weight,
      color: color,
    );
  }

  static TextStyle uppercaseLabel({Color? color}) {
    return PlanoraTypography.microLabel(
      color: color ?? PlanoraColors.inkMuted,
    );
  }

  static ThemeData light() {
    const tokens = PlanoraSemanticColors.light;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: PlanoraColors.primary,
      primary: tokens.primary,
      onPrimary: tokens.onPrimary,
      primaryContainer: tokens.activePillBg,
      onPrimaryContainer: tokens.activePillFg,
      secondary: tokens.greenAccent,
      onSecondary: Colors.white,
      error: tokens.danger,
      surface: tokens.cardBg,
      onSurface: tokens.inkPrimary,
      onSurfaceVariant: tokens.inkMuted,
      outlineVariant: tokens.cardBorder,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'PlusJakartaSans',
      colorScheme: colorScheme,
      extensions: const [PlanoraSemanticColors.light],
      scaffoldBackgroundColor: tokens.surfaceBg,
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.surfaceBg,
        foregroundColor: tokens.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: PlanoraTypography.appBarTitle(color: tokens.inkPrimary),
      ),
      cardTheme: CardThemeData(
        color: tokens.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: PlanoraRadius.cardRadius,
          side: BorderSide(color: tokens.cardBorder, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: PlanoraRadius.sheetTopRadius,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.hairlineDivider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.cardBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: PlanoraRadius.inputRadius,
          borderSide: BorderSide(color: tokens.inputBorder, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: PlanoraRadius.inputRadius,
          borderSide: BorderSide(color: tokens.inputBorder, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: PlanoraRadius.inputRadius,
          borderSide: BorderSide(color: tokens.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: PlanoraRadius.inputRadius,
          borderSide: BorderSide(color: tokens.danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: PlanoraRadius.inputRadius,
          borderSide: BorderSide(color: tokens.danger, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.primary,
          foregroundColor: tokens.onPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          textStyle: manrope(size: 13.5, weight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: PlanoraRadius.buttonRadius,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.primary,
          side: BorderSide(color: tokens.primary, width: 1.2),
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          textStyle: manrope(size: 13.5, weight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: PlanoraRadius.buttonRadius,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.primary,
          minimumSize: const Size(48, 48),
          textStyle: manrope(size: 13, weight: FontWeight.w800),
        ),
      ),
    );
  }

  static ThemeData dark() {
    const tokens = PlanoraSemanticColors.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: PlanoraColors.greenBright,
      brightness: Brightness.dark,
      primary: tokens.primary,
      onPrimary: tokens.onPrimary,
      primaryContainer: tokens.activePillBg,
      onPrimaryContainer: tokens.activePillFg,
      secondary: tokens.greenAccent,
      onSecondary: tokens.onPrimary,
      error: tokens.danger,
      surface: tokens.cardBg,
      onSurface: tokens.inkPrimary,
      onSurfaceVariant: tokens.inkSecondary,
      outlineVariant: tokens.cardBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'PlusJakartaSans',
      colorScheme: colorScheme,
      extensions: const [PlanoraSemanticColors.dark],
      scaffoldBackgroundColor: tokens.surfaceBg,
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.surfaceBg,
        foregroundColor: tokens.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: PlanoraTypography.appBarTitle(color: tokens.inkPrimary),
      ),
      cardTheme: CardThemeData(
        color: tokens.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: PlanoraRadius.cardRadius,
          side: BorderSide(color: tokens.cardBorder, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: PlanoraRadius.sheetTopRadius,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.hairlineDivider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.cardBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: PlanoraRadius.inputRadius,
          borderSide: BorderSide(color: tokens.inputBorder, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: PlanoraRadius.inputRadius,
          borderSide: BorderSide(color: tokens.inputBorder, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: PlanoraRadius.inputRadius,
          borderSide: BorderSide(color: tokens.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: PlanoraRadius.inputRadius,
          borderSide: BorderSide(color: tokens.danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: PlanoraRadius.inputRadius,
          borderSide: BorderSide(color: tokens.danger, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.primary,
          foregroundColor: tokens.onPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          textStyle: manrope(size: 13.5, weight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: PlanoraRadius.buttonRadius,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.primary,
          side: BorderSide(color: tokens.primary, width: 1.2),
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          textStyle: manrope(size: 13.5, weight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: PlanoraRadius.buttonRadius,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.primary,
          minimumSize: const Size(48, 48),
          textStyle: manrope(size: 13, weight: FontWeight.w800),
        ),
      ),
    );
  }
}
