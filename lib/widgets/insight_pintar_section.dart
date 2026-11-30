import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/insight_calc.dart';
import 'package:planora/core/insights/insight_templates.dart';
import 'package:planora/core/theme/planora_tokens.dart';
import 'package:planora/widgets/planora_widgets.dart';

/// Area tampilan Insight Pintar L1 (maks. 3 kartu: 1 Alert, 1 Progress, 1 Opportunity).
/// Jika [messages] kosong, area ini tidak tampil sama sekali (Bab 7.3).
class InsightPintarSection extends StatelessWidget {
  const InsightPintarSection({
    super.key,
    required this.messages,
    required this.onDismiss,
    this.onTapPortfolio,
  });

  final List<InsightMessage> messages;
  final void Function(String insightId) onDismiss;
  final void Function(String portfolioId)? onTapPortfolio;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) return const SizedBox.shrink();

    final tokens = context.planoraColors;
    final visible = messages.take(3).toList();

    return Column(
      key: const Key('insight_pintar_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.insights_rounded,
              size: 16,
              color: tokens.primary,
            ),
            const SizedBox(width: 6),
            Text(
              'INSIGHT PINTAR',
              style: PlanoraTypography.microLabel(color: tokens.inkMuted),
            ),
          ],
        ),
        const SizedBox(height: PlanoraSpacing.xs),
        for (var i = 0; i < visible.length; i++) ...[
          if (i > 0) const SizedBox(height: PlanoraSpacing.xs),
          _InsightCard(
            message: visible[i],
            onDismiss: () => onDismiss(visible[i].id),
            onTap: visible[i].portfolioId != null && onTapPortfolio != null
                ? () => onTapPortfolio!(visible[i].portfolioId!)
                : null,
          ),
        ],
        const SizedBox(height: 6),
        Text(
          kInsightDisclaimerText,
          key: const Key('insight_pintar_disclaimer'),
          style: PlanoraTypography.caption(color: tokens.inkMuted),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.message,
    required this.onDismiss,
    this.onTap,
  });

  final InsightMessage message;
  final VoidCallback onDismiss;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final badge = switch (message.category) {
      InsightCategory.alert =>
        PlanoraPill.danger(InsightTemplates.categoryLabel(message.category)),
      InsightCategory.progress =>
        PlanoraPill.green(InsightTemplates.categoryLabel(message.category)),
      InsightCategory.opportunity =>
        PlanoraPill.yellow(InsightTemplates.categoryLabel(message.category)),
    };

    final borderColor = switch (message.category) {
      InsightCategory.alert => tokens.danger.withValues(alpha: 0.35),
      InsightCategory.progress => tokens.noteSuccessBorder,
      InsightCategory.opportunity => tokens.noteWarningBorder,
    };

    return PlanoraCard(
      key: Key('insight_card_${message.id}'),
      onTap: onTap,
      borderColor: borderColor,
      padding: PlanoraSpacing.compactCardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              badge,
              const Spacer(),
              InkWell(
                key: Key('insight_dismiss_${message.id}'),
                onTap: onDismiss,
                borderRadius: PlanoraRadius.xsRadius,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: tokens.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message.title,
            style: PlanoraTypography.cardTitle(color: tokens.inkPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            message.body,
            style: PlanoraTypography.body(color: tokens.inkSecondary),
          ),
        ],
      ),
    );
  }
}
