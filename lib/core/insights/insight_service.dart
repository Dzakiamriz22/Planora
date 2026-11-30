import 'package:planora/core/calc/insight_calc.dart';
import 'package:planora/core/insights/insight_templates.dart';

/// Interface pemoles teks insight (Master Plan Bab 4.2 & 7).
/// Di v3.5 L1 hanya ada [TemplatePolisher] — tanpa model AI apa pun.
abstract class InsightPolisher {
  const InsightPolisher();

  InsightMessage polish(InsightFact fact, InsightMessage draft);
}

/// Implementasi default L1: mengembalikan template lokal apa adanya.
class TemplatePolisher extends InsightPolisher {
  const TemplatePolisher();

  @override
  InsightMessage polish(InsightFact fact, InsightMessage draft) => draft;
}

/// Layanan lokal penyusun daftar Insight Pintar siap tampil (maks. 3 kartu).
class InsightService {
  const InsightService({
    this.polisher = const TemplatePolisher(),
  });

  final InsightPolisher polisher;

  List<InsightMessage> buildDisplayMessages({
    required List<InsightFact> facts,
    required Set<String> dismissedIds,
    required bool hideAmounts,
  }) {
    final selected = InsightCalc.selectForDisplay(
      facts,
      dismissedIds: dismissedIds,
    );
    return selected.map((fact) {
      final draft = InsightTemplates.render(fact, hideAmounts: hideAmounts);
      return polisher.polish(fact, draft);
    }).toList();
  }
}
