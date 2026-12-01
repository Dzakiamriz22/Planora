import 'package:material_ui/material_ui.dart';
import 'package:planora/core/theme/app_theme.dart';
import 'package:planora/core/theme/planora_colors.dart';
import 'package:planora/core/theme/planora_tokens.dart';
import 'package:planora/widgets/planora_design_system.dart';

class PlanoraCard extends StatelessWidget {
  const PlanoraCard({
    super.key,
    required this.child,
    this.padding = PlanoraSpacing.cardPadding,
    this.borderColor,
    this.borderWidth = 1,
    this.showGoldRing = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final double borderWidth;
  final bool showGoldRing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final card = Container(
      decoration: BoxDecoration(
        color: tokens.cardBg,
        borderRadius: PlanoraRadius.cardRadius,
        border: Border.all(
          color: borderColor ?? tokens.cardBorder,
          width: borderWidth,
        ),
        boxShadow: showGoldRing
            ? [
                BoxShadow(
                  color: tokens.goldAccent.withValues(alpha: 0.25),
                  spreadRadius: 1,
                  blurRadius: 0,
                ),
              ]
            : [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.28)
                      : PlanoraColors.primary.withValues(alpha: 0.045),
                  blurRadius: isDark ? 12 : 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: onTap == null
          ? Material(
              type: MaterialType.transparency,
              child: Padding(padding: padding, child: child),
            )
          : Material(
              color: Colors.transparent,
              borderRadius: PlanoraRadius.cardRadius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
            ),
    );

    return card;
  }
}

enum _PlanoraPillTone { custom, green, gray, yellow, danger }

class PlanoraPill extends StatelessWidget {
  const PlanoraPill({
    super.key,
    required this.label,
    this.backgroundColor,
    this.textColor,
    this.icon,
  }) : _tone = _PlanoraPillTone.custom;

  const PlanoraPill._toned(
    this._tone, {
    required this.label,
    this.icon,
  })  : backgroundColor = null,
        textColor = null;

  final String label;
  final Color? backgroundColor;
  final Color? textColor;
  final IconData? icon;
  final _PlanoraPillTone _tone;

  factory PlanoraPill.green(String label, {IconData? icon}) =>
      PlanoraPill._toned(
        _PlanoraPillTone.green,
        label: label,
        icon: icon,
      );

  factory PlanoraPill.gray(String label, {IconData? icon}) =>
      PlanoraPill._toned(
        _PlanoraPillTone.gray,
        label: label,
        icon: icon,
      );

  factory PlanoraPill.yellow(String label, {IconData? icon}) =>
      PlanoraPill._toned(
        _PlanoraPillTone.yellow,
        label: label,
        icon: icon,
      );

  factory PlanoraPill.sekuritas(String label, {IconData? icon}) =>
      PlanoraPill._toned(
        _PlanoraPillTone.danger,
        label: label,
        icon: icon,
      );

  factory PlanoraPill.danger(String label, {IconData? icon}) =>
      PlanoraPill._toned(
        _PlanoraPillTone.danger,
        label: label,
        icon: icon,
      );

  factory PlanoraPill.platform(String platformLabel) {
    return PlanoraPill.green(platformLabel);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final (Color bg, Color fg) = switch (_tone) {
      _PlanoraPillTone.green => (tokens.activePillBg, tokens.activePillFg),
      _PlanoraPillTone.gray => (tokens.chipNeutralBg, tokens.chipNeutralFg),
      _PlanoraPillTone.yellow => (tokens.chipWarningBg, tokens.chipWarningFg),
      _PlanoraPillTone.danger => (tokens.chipDangerBg, tokens.chipDangerFg),
      _PlanoraPillTone.custom => (
          backgroundColor ?? tokens.chipNeutralBg,
          textColor ?? tokens.chipNeutralFg,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: PlanoraRadius.pillRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: PlanoraSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PlanoraTypography.chipLabel(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

class PortfolioDot extends StatelessWidget {
  const PortfolioDot({super.key, required this.color, this.size = 9});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

class PlanoraProgressBar extends StatelessWidget {
  const PlanoraProgressBar({
    super.key,
    required this.value,
    this.color,
    this.status = PlanoraProgressStatus.normal,
    this.height = 7,
  });

  final double value;
  final Color? color;
  final PlanoraProgressStatus status;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final clamped = value.clamp(0.0, 1.0);
    final effectiveColor = color ??
        switch (status) {
          PlanoraProgressStatus.normal => tokens.primary,
          PlanoraProgressStatus.warning => tokens.goldAccent,
          PlanoraProgressStatus.danger => tokens.danger,
        };

    return ClipRRect(
      borderRadius: PlanoraRadius.pillRadius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          children: [
            Container(color: tokens.trackBg),
            if (clamped > 0)
              FractionallySizedBox(
                widthFactor: clamped < 0.03 ? 0.03 : clamped,
                child: Container(
                  decoration: BoxDecoration(
                    color: effectiveColor,
                    borderRadius: PlanoraRadius.pillRadius,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AllocationBarSegment {
  const AllocationBarSegment({required this.amount, required this.color});

  final int amount;
  final Color color;
}

class StackedAllocationBar extends StatelessWidget {
  const StackedAllocationBar({
    super.key,
    required this.segments,
    this.height = 12,
  });

  final List<AllocationBarSegment> segments;
  final double height;

  @override
  Widget build(BuildContext context) {
    final nonZero = segments.where((s) => s.amount > 0).toList();
    if (nonZero.isEmpty) {
      return PlanoraProgressBar(
        value: 0,
        height: height,
      );
    }

    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: PlanoraRadius.pillRadius,
        child: Row(
          children: [
            for (var i = 0; i < nonZero.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                flex: nonZero[i].amount,
                child: Container(
                  decoration: BoxDecoration(
                    color: nonZero[i].color,
                    borderRadius: BorderRadius.horizontal(
                      left: i == 0
                          ? const Radius.circular(PlanoraRadius.pill)
                          : Radius.zero,
                      right: i == nonZero.length - 1
                          ? const Radius.circular(PlanoraRadius.pill)
                          : Radius.zero,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PlanoraNoteBox extends StatelessWidget {
  const PlanoraNoteBox({
    super.key,
    required this.child,
    this.isWarning = false,
  });

  final Widget child;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final bg = isWarning ? tokens.noteWarningBg : tokens.noteSuccessBg;
    final border =
        isWarning ? tokens.noteWarningBorder : tokens.noteSuccessBorder;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: PlanoraRadius.buttonRadius,
        border: Border.all(color: border, width: 1),
      ),
      child: child,
    );
  }
}

class PlanoraAppBarIconButton extends StatelessWidget {
  const PlanoraAppBarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final bg = filled ? tokens.primary : tokens.cardBg;
    final fg = filled ? tokens.onPrimary : tokens.inkPrimary;
    final border = tokens.iconButtonBorder;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: PlanoraRadius.buttonRadius,
        onTap: onPressed,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: PlanoraRadius.smRadius,
                border: filled ? null : Border.all(color: border, width: 1),
              ),
              child: Icon(icon, size: 19, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

class PlanoraKeyValueRow extends StatelessWidget {
  const PlanoraKeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.valueStyle,
    this.onTap,
    this.verticalPadding = 10,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final TextStyle? valueStyle;
  final VoidCallback? onTap;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final row = Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              label,
              style: PlanoraTypography.body(color: tokens.inkMuted),
            ),
          ),
          const SizedBox(width: PlanoraSpacing.sm),
          Text(
            value,
            textAlign: TextAlign.right,
            style: valueStyle ??
                AppTheme.manrope(
                  size: 13,
                  weight: FontWeight.w800,
                  color: valueColor ?? tokens.inkPrimary,
                  tabular: true,
                ),
          ),
        ],
      ),
    );

    if (onTap == null) return row;
    return InkWell(
      borderRadius: PlanoraRadius.xsRadius,
      onTap: onTap,
      child: row,
    );
  }
}

class DashedDivider extends StatelessWidget {
  const DashedDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final color = context.planoraColors.hairlineDivider;

    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 4.0;
        const dashGap = 4.0;
        final count = (constraints.maxWidth / (dashWidth + dashGap)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(width: dashWidth, height: 1, color: color),
          ),
        );
      },
    );
  }
}

class PlanoraBottomNavBar extends StatelessWidget {
  const PlanoraBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onCenterTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onCenterTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    Widget buildTab({
      required int index,
      required IconData icon,
      required String label,
    }) {
      final isSelected = index == currentIndex;
      return Expanded(
        child: InkWell(
          onTap: () => onTap(index),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? tokens.activePillBg
                        : Colors.transparent,
                    borderRadius: PlanoraRadius.pillRadius,
                  ),
                  child: Icon(
                    icon,
                    size: 21,
                    color: isSelected
                        ? tokens.activePillFg
                        : PlanoraColors.navInactive,
                  ),
                ),
                const SizedBox(height: 3),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: PlanoraTypography.tabLabel(
                        color: isSelected
                            ? tokens.activePillFg
                            : tokens.navInactive,
                      ).copyWith(
                        fontSize: 11,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBg,
        border: Border(top: BorderSide(color: tokens.cardBorder, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
          child: Row(
            children: [
              buildTab(
                index: 0,
                icon: Icons.home_outlined,
                label: 'Beranda',
              ),
              buildTab(
                index: 1,
                icon: Icons.account_balance_wallet_outlined,
                label: 'Tabungan',
              ),
              SizedBox(
                width: 64,
                height: 50,
                child: Center(
                  child: Semantics(
                    button: true,
                    label: 'Catat Cepat',
                    child: Material(
                      color: PlanoraColors.greenBright,
                      borderRadius: BorderRadius.circular(18),
                      elevation: 0,
                      child: InkWell(
                        key: const Key('nav_center_add_button'),
                        onTap: onCenterTap,
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: PlanoraColors.primary
                                    .withValues(alpha: 0.28),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              buildTab(
                index: 2,
                icon: Icons.swap_vert_rounded,
                label: 'Transaksi',
              ),
              buildTab(
                index: 3,
                icon: Icons.person_outline_rounded,
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
