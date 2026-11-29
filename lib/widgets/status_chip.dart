import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/planora_calc.dart';
import 'package:planora/core/theme/planora_tokens.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final GoalTrackStatus status;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final (label, color) = switch (status) {
      GoalTrackStatus.achieved => ('Tercapai', tokens.greenAccent),
      GoalTrackStatus.onTrack => ('Di jalur', tokens.greenAccent),
      GoalTrackStatus.behind => ('Kurang', tokens.goldAccent),
      GoalTrackStatus.overdue => ('Terlambat', tokens.danger),
      GoalTrackStatus.flexible => ('Fleksibel', tokens.inkMuted),
      GoalTrackStatus.noTarget => ('Rutin', tokens.primary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: PlanoraRadius.pillRadius,
      ),
      child: Text(
        label,
        style: PlanoraTypography.chipLabel(color: color),
      ),
    );
  }
}
