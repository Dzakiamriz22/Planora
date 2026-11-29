import 'package:material_ui/material_ui.dart';
import 'package:planora/core/theme/planora_tokens.dart';
import 'package:planora/widgets/planora_widgets.dart';

/// Status semantik untuk progress bar agar warna tetap konsisten lintas kartu.
enum PlanoraProgressStatus { normal, warning, danger }

/// Tombol aksi utama (satu primary action per layar sesuai Bab 5.3).
class PlanoraPrimaryButton extends StatelessWidget {
  const PlanoraPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final child = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(tokens.onPrimary),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: PlanoraSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    final button = FilledButton(
      onPressed: loading ? null : onPressed,
      child: child,
    );

    if (!expand) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}

/// Tombol aksi sekunder (outlined, berbasis token hijau Planora).
class PlanoraSecondaryButton extends StatelessWidget {
  const PlanoraSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18),
          const SizedBox(width: PlanoraSpacing.xs),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    final button = OutlinedButton(onPressed: onPressed, child: child);
    if (!expand) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}

/// Wadah Bottom Sheet standar Planora (handle, judul, subtitle, dan padding aman).
class PlanoraBottomSheetContainer extends StatelessWidget {
  const PlanoraBottomSheetContainer({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBg,
        borderRadius: PlanoraRadius.sheetTopRadius,
        border: Border(
          top: BorderSide(color: tokens.cardBorder, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            PlanoraSpacing.lg,
            PlanoraSpacing.sm,
            PlanoraSpacing.lg,
            PlanoraSpacing.lg + bottomInset,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.cardBorder,
                      borderRadius: PlanoraRadius.pillRadius,
                    ),
                  ),
                ),
                const SizedBox(height: PlanoraSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: PlanoraTypography.appBarTitle(
                              color: tokens.inkPrimary,
                            ),
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty) ...[
                            const SizedBox(height: PlanoraSpacing.xxs),
                            Text(
                              subtitle!,
                              style: PlanoraTypography.caption(
                                color: tokens.inkMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: PlanoraSpacing.xs),
                      trailing!,
                    ],
                  ],
                ),
                const SizedBox(height: PlanoraSpacing.md),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Helper standar untuk membuka Bottom Sheet Planora.
Future<T?> showPlanoraBottomSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  String? subtitle,
  Widget? trailing,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    builder: (ctx) => PlanoraBottomSheetContainer(
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      child: builder(ctx),
    ),
  );
}

/// Empty state standar: selalu menjelaskan langkah selanjutnya,
/// bukan sekadar "belum ada data" (Bab 5.3).
class PlanoraEmptyState extends StatelessWidget {
  const PlanoraEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.nextStep,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String nextStep;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;

    return PlanoraCard(
      padding: const EdgeInsets.all(PlanoraSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.activePillBg,
              borderRadius: PlanoraRadius.smRadius,
            ),
            child: Icon(icon, size: 22, color: tokens.activePillFg),
          ),
          const SizedBox(height: PlanoraSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: PlanoraTypography.cardTitle(color: tokens.inkPrimary),
          ),
          const SizedBox(height: PlanoraSpacing.xxs),
          Text(
            nextStep,
            textAlign: TextAlign.center,
            style: PlanoraTypography.body(color: tokens.inkMuted),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: PlanoraSpacing.md),
            PlanoraPrimaryButton(
              label: actionLabel!,
              onPressed: onAction,
              expand: false,
            ),
          ],
        ],
      ),
    );
  }
}

/// Error state standar: menjelaskan apa yang terjadi DAN cara memperbaikinya (Bab 5.3).
class PlanoraErrorState extends StatelessWidget {
  const PlanoraErrorState({
    super.key,
    required this.title,
    required this.whatHappened,
    required this.howToFix,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String whatHappened;
  final String howToFix;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;

    return PlanoraCard(
      padding: const EdgeInsets.all(PlanoraSpacing.lg),
      borderColor: tokens.danger.withValues(alpha: 0.45),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tokens.dangerSoft,
                  borderRadius: PlanoraRadius.smRadius,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 20,
                  color: tokens.danger,
                ),
              ),
              const SizedBox(width: PlanoraSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: PlanoraTypography.cardTitle(color: tokens.inkPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanoraSpacing.sm),
          Text(
            whatHappened,
            style: PlanoraTypography.body(color: tokens.inkSecondary),
          ),
          const SizedBox(height: PlanoraSpacing.xs),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(PlanoraSpacing.sm),
            decoration: BoxDecoration(
              color: tokens.surfaceBg,
              borderRadius: PlanoraRadius.smRadius,
              border: Border.all(color: tokens.cardBorder),
            ),
            child: Text(
              howToFix,
              style: PlanoraTypography.caption(
                color: tokens.inkPrimary,
                weight: FontWeight.w600,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: PlanoraSpacing.md),
            PlanoraSecondaryButton(
              label: actionLabel!,
              onPressed: onAction,
              expand: false,
            ),
          ],
        ],
      ),
    );
  }
}

/// Wadah grafik bergaya minimal (hanya untuk insight relevan, tanpa dekorasi berlebih).
class PlanoraMinimalChartCard extends StatelessWidget {
  const PlanoraMinimalChartCard({
    super.key,
    required this.title,
    required this.chart,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;

    return PlanoraCard(
      padding: PlanoraSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: PlanoraTypography.cardTitle(
                        color: tokens.inkPrimary,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: PlanoraTypography.caption(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: PlanoraSpacing.xs),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: PlanoraSpacing.sm),
          chart,
        ],
      ),
    );
  }
}
