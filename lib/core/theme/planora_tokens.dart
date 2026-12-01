import 'package:material_ui/material_ui.dart';
import 'package:planora/core/theme/planora_colors.dart';

/// Skala jarak (spacing) standar Planora.
class PlanoraSpacing {
  PlanoraSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  static const double sectionGap = 16;
  static const double itemGap = 10;

  static const EdgeInsets cardPadding = EdgeInsets.all(14);
  static const EdgeInsets compactCardPadding = EdgeInsets.all(12);
  static const EdgeInsets pagePadding = EdgeInsets.fromLTRB(16, 8, 16, 24);
  static const EdgeInsets sheetPadding = EdgeInsets.fromLTRB(20, 12, 20, 20);
}

/// Skala radius sudut (corner radius) standar Planora.
class PlanoraRadius {
  PlanoraRadius._();

  static const double xs = 8;
  static const double sm = 12;
  static const double input = 13;
  static const double button = 14;
  static const double card = 18;
  static const double sheet = 24;
  static const double pill = 999;

  static final BorderRadius xsRadius = BorderRadius.circular(xs);
  static final BorderRadius smRadius = BorderRadius.circular(sm);
  static final BorderRadius inputRadius = BorderRadius.circular(input);
  static final BorderRadius buttonRadius = BorderRadius.circular(button);
  static final BorderRadius cardRadius = BorderRadius.circular(card);
  static final BorderRadius sheetTopRadius = const BorderRadius.vertical(
    top: Radius.circular(sheet),
  );
  static final BorderRadius pillRadius = BorderRadius.circular(pill);
}

/// Skala tipografi standar Planora (hierarki judul vs nominal diperjelas).
class PlanoraTypography {
  PlanoraTypography._();

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  /// Judul AppBar: 17px extrabold (Bab 5.2).
  static TextStyle appBarTitle({Color? color}) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: -0.2,
      );

  /// Nominal utama (kartu hero saldo): jelas lebih besar dari judul layar.
  static TextStyle nominalHero({Color? color}) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 26,
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: -0.5,
        fontFeatures: tabularFigures,
      );

  /// Nominal besar di kartu ringkasan atau detail.
  static TextStyle nominalLarge({Color? color}) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.3,
        fontFeatures: tabularFigures,
      );

  /// Nominal menengah di baris utama / kartu daftar.
  static TextStyle nominalMedium({Color? color}) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: color,
        fontFeatures: tabularFigures,
      );

  /// Nominal kecil di baris key-value / sub-detail.
  static TextStyle nominalSmall({Color? color}) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: color,
        fontFeatures: tabularFigures,
      );

  /// Judul seksi di dalam layar.
  static TextStyle sectionTitle({Color? color}) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: color,
      );

  /// Judul kartu / item daftar.
  static TextStyle cardTitle({Color? color}) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: color,
      );

  /// Teks isi standar.
  static TextStyle body({Color? color, FontWeight weight = FontWeight.w500}) =>
      TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 13,
        fontWeight: weight,
        color: color,
        height: 1.4,
      );

  /// Keterangan pendukung / helper text.
  static TextStyle caption({Color? color, FontWeight weight = FontWeight.w500}) =>
      TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 11.5,
        fontWeight: weight,
        color: color,
        height: 1.35,
      );

  /// Label kecil huruf kapital: 10.5px bold (Bab 5.2).
  static TextStyle microLabel({Color? color}) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: 0.72,
      );

  /// Label chip / pill: 10.5px bold (Bab 5.2).
  static TextStyle chipLabel({Color? color}) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: color,
      );

  /// Label tab navigasi bawah: 10.5px bold (Bab 5.2).
  static TextStyle tabLabel({Color? color}) => TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: color,
      );
}

/// Pemetaan warna semantik terang -> gelap dari palet hijau Planora yang terkunci.
/// Tidak ada warna di luar token PlanoraColors.
@immutable
class PlanoraSemanticColors extends ThemeExtension<PlanoraSemanticColors> {
  const PlanoraSemanticColors({
    required this.primary,
    required this.onPrimary,
    required this.greenAccent,
    required this.goldAccent,
    required this.activePillBg,
    required this.activePillFg,
    required this.navInactive,
    required this.danger,
    required this.dangerSoft,
    required this.surfaceBg,
    required this.cardBg,
    required this.cardBorder,
    required this.inputBorder,
    required this.iconButtonBorder,
    required this.hairlineDivider,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.trackBg,
    required this.noteSuccessBg,
    required this.noteSuccessBorder,
    required this.noteWarningBg,
    required this.noteWarningBorder,
    required this.chipNeutralBg,
    required this.chipNeutralFg,
    required this.chipWarningBg,
    required this.chipWarningFg,
    required this.chipDangerBg,
    required this.chipDangerFg,
  });

  final Color primary;
  final Color onPrimary;
  final Color greenAccent;
  final Color goldAccent;
  final Color activePillBg;
  final Color activePillFg;
  final Color navInactive;
  final Color danger;
  final Color dangerSoft;
  final Color surfaceBg;
  final Color cardBg;
  final Color cardBorder;
  final Color inputBorder;
  final Color iconButtonBorder;
  final Color hairlineDivider;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;
  final Color trackBg;
  final Color noteSuccessBg;
  final Color noteSuccessBorder;
  final Color noteWarningBg;
  final Color noteWarningBorder;
  final Color chipNeutralBg;
  final Color chipNeutralFg;
  final Color chipWarningBg;
  final Color chipWarningFg;
  final Color chipDangerBg;
  final Color chipDangerFg;

  static const PlanoraSemanticColors light = PlanoraSemanticColors(
    primary: PlanoraColors.primary,
    onPrimary: Colors.white,
    greenAccent: PlanoraColors.greenBright,
    goldAccent: PlanoraColors.gold,
    activePillBg: PlanoraColors.greenSoft,
    activePillFg: PlanoraColors.primary,
    navInactive: PlanoraColors.navInactive,
    danger: PlanoraColors.danger,
    dangerSoft: PlanoraColors.dangerSoft,
    surfaceBg: PlanoraColors.screenBg,
    cardBg: PlanoraColors.cardSurface,
    cardBorder: PlanoraColors.cardBorder,
    inputBorder: PlanoraColors.inputBorder,
    iconButtonBorder: PlanoraColors.iconButtonBorder,
    hairlineDivider: PlanoraColors.hairlineDivider,
    inkPrimary: PlanoraColors.inkPrimary,
    inkSecondary: PlanoraColors.inkSecondary,
    inkMuted: PlanoraColors.inkMuted,
    trackBg: PlanoraColors.trackBg,
    noteSuccessBg: PlanoraColors.noteGreenBg,
    noteSuccessBorder: PlanoraColors.greenSoft,
    noteWarningBg: PlanoraColors.noteYellowBg,
    noteWarningBorder: PlanoraColors.noteYellowBorder,
    chipNeutralBg: PlanoraColors.segmentBg,
    chipNeutralFg: PlanoraColors.inkSecondary,
    chipWarningBg: PlanoraColors.chipYellowBg,
    chipWarningFg: PlanoraColors.chipYellowText,
    chipDangerBg: PlanoraColors.dangerSoft,
    chipDangerFg: PlanoraColors.danger,
  );

  static const PlanoraSemanticColors dark = PlanoraSemanticColors(
    primary: PlanoraColors.darkPrimary,
    onPrimary: PlanoraColors.darkOnPrimary,
    greenAccent: PlanoraColors.darkPrimary,
    goldAccent: PlanoraColors.darkGold,
    activePillBg: PlanoraColors.darkPrimaryContainer,
    activePillFg: PlanoraColors.darkPrimary,
    navInactive: PlanoraColors.navInactive,
    danger: PlanoraColors.darkDanger,
    dangerSoft: Color(0xFF3A1F1C),
    surfaceBg: PlanoraColors.darkBg,
    cardBg: PlanoraColors.darkCard,
    cardBorder: PlanoraColors.darkBorder,
    inputBorder: PlanoraColors.darkBorder,
    iconButtonBorder: PlanoraColors.darkBorder,
    hairlineDivider: PlanoraColors.darkBorder,
    inkPrimary: PlanoraColors.darkInkPrimary,
    inkSecondary: PlanoraColors.darkInkSecondary,
    inkMuted: PlanoraColors.navInactive,
    trackBg: PlanoraColors.darkBorder,
    noteSuccessBg: PlanoraColors.darkPrimaryContainer,
    noteSuccessBorder: PlanoraColors.greenBright,
    noteWarningBg: Color(0xFF2D2514),
    noteWarningBorder: PlanoraColors.gold,
    chipNeutralBg: PlanoraColors.darkBorder,
    chipNeutralFg: PlanoraColors.darkInkSecondary,
    chipWarningBg: Color(0xFF332814),
    chipWarningFg: PlanoraColors.darkGold,
    chipDangerBg: Color(0xFF3A1F1C),
    chipDangerFg: PlanoraColors.darkDanger,
  );

  @override
  PlanoraSemanticColors copyWith({
    Color? primary,
    Color? onPrimary,
    Color? greenAccent,
    Color? goldAccent,
    Color? activePillBg,
    Color? activePillFg,
    Color? navInactive,
    Color? danger,
    Color? dangerSoft,
    Color? surfaceBg,
    Color? cardBg,
    Color? cardBorder,
    Color? inputBorder,
    Color? iconButtonBorder,
    Color? hairlineDivider,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkMuted,
    Color? trackBg,
    Color? noteSuccessBg,
    Color? noteSuccessBorder,
    Color? noteWarningBg,
    Color? noteWarningBorder,
    Color? chipNeutralBg,
    Color? chipNeutralFg,
    Color? chipWarningBg,
    Color? chipWarningFg,
    Color? chipDangerBg,
    Color? chipDangerFg,
  }) {
    return PlanoraSemanticColors(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      greenAccent: greenAccent ?? this.greenAccent,
      goldAccent: goldAccent ?? this.goldAccent,
      activePillBg: activePillBg ?? this.activePillBg,
      activePillFg: activePillFg ?? this.activePillFg,
      navInactive: navInactive ?? this.navInactive,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      surfaceBg: surfaceBg ?? this.surfaceBg,
      cardBg: cardBg ?? this.cardBg,
      cardBorder: cardBorder ?? this.cardBorder,
      inputBorder: inputBorder ?? this.inputBorder,
      iconButtonBorder: iconButtonBorder ?? this.iconButtonBorder,
      hairlineDivider: hairlineDivider ?? this.hairlineDivider,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      trackBg: trackBg ?? this.trackBg,
      noteSuccessBg: noteSuccessBg ?? this.noteSuccessBg,
      noteSuccessBorder: noteSuccessBorder ?? this.noteSuccessBorder,
      noteWarningBg: noteWarningBg ?? this.noteWarningBg,
      noteWarningBorder: noteWarningBorder ?? this.noteWarningBorder,
      chipNeutralBg: chipNeutralBg ?? this.chipNeutralBg,
      chipNeutralFg: chipNeutralFg ?? this.chipNeutralFg,
      chipWarningBg: chipWarningBg ?? this.chipWarningBg,
      chipWarningFg: chipWarningFg ?? this.chipWarningFg,
      chipDangerBg: chipDangerBg ?? this.chipDangerBg,
      chipDangerFg: chipDangerFg ?? this.chipDangerFg,
    );
  }

  @override
  PlanoraSemanticColors lerp(
    ThemeExtension<PlanoraSemanticColors>? other,
    double t,
  ) {
    if (other is! PlanoraSemanticColors) return this;
    return PlanoraSemanticColors(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      greenAccent: Color.lerp(greenAccent, other.greenAccent, t)!,
      goldAccent: Color.lerp(goldAccent, other.goldAccent, t)!,
      activePillBg: Color.lerp(activePillBg, other.activePillBg, t)!,
      activePillFg: Color.lerp(activePillFg, other.activePillFg, t)!,
      navInactive: Color.lerp(navInactive, other.navInactive, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      surfaceBg: Color.lerp(surfaceBg, other.surfaceBg, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      iconButtonBorder:
          Color.lerp(iconButtonBorder, other.iconButtonBorder, t)!,
      hairlineDivider: Color.lerp(hairlineDivider, other.hairlineDivider, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      trackBg: Color.lerp(trackBg, other.trackBg, t)!,
      noteSuccessBg: Color.lerp(noteSuccessBg, other.noteSuccessBg, t)!,
      noteSuccessBorder:
          Color.lerp(noteSuccessBorder, other.noteSuccessBorder, t)!,
      noteWarningBg: Color.lerp(noteWarningBg, other.noteWarningBg, t)!,
      noteWarningBorder:
          Color.lerp(noteWarningBorder, other.noteWarningBorder, t)!,
      chipNeutralBg: Color.lerp(chipNeutralBg, other.chipNeutralBg, t)!,
      chipNeutralFg: Color.lerp(chipNeutralFg, other.chipNeutralFg, t)!,
      chipWarningBg: Color.lerp(chipWarningBg, other.chipWarningBg, t)!,
      chipWarningFg: Color.lerp(chipWarningFg, other.chipWarningFg, t)!,
      chipDangerBg: Color.lerp(chipDangerBg, other.chipDangerBg, t)!,
      chipDangerFg: Color.lerp(chipDangerFg, other.chipDangerFg, t)!,
    );
  }
}

extension PlanoraThemeContext on BuildContext {
  PlanoraSemanticColors get planoraColors {
    final theme = Theme.of(this);
    final ext = theme.extension<PlanoraSemanticColors>();
    if (ext != null) return ext;
    return theme.brightness == Brightness.dark
        ? PlanoraSemanticColors.dark
        : PlanoraSemanticColors.light;
  }
}
