import 'package:planora/core/calc/insight_calc.dart';
import 'package:planora/core/calc/planora_v22_calc.dart';
import 'package:planora/core/format/formatters.dart';

/// Label tetap di setiap area Insight Pintar (Master Plan Bab 7.3 — dikunci).
const String kInsightDisclaimerText =
    'Otomatis dari data yang kamu catat — bukan nasihat keuangan.';

/// Pesan insight siap tampil (lapisan Presentation).
class InsightMessage {
  const InsightMessage({
    required this.id,
    required this.kind,
    required this.category,
    required this.title,
    required this.body,
    this.portfolioId,
    this.isCashFlowRelevant = false,
  });

  final String id;
  final InsightKind kind;
  final InsightCategory category;
  final String title;
  final String body;
  final String? portfolioId;
  final bool isCashFlowRelevant;
}

/// Konversi InsightFact -> kalimat Bahasa Indonesia awam berbasis template.
/// Menghormati Mode Privasi: saat hideAmounts aktif, teks tidak memuat nominal,
/// sementara persentase dan status tetap terbaca.
class InsightTemplates {
  InsightTemplates._();

  static String categoryLabel(InsightCategory category) => switch (category) {
        InsightCategory.alert => 'Perlu Perhatian',
        InsightCategory.progress => 'Progres Baik',
        InsightCategory.opportunity => 'Peluang',
      };

  static InsightMessage render(
    InsightFact fact, {
    required bool hideAmounts,
  }) {
    String fmtPct(num v) => PlanoraV22Calc.formatPercent(v.toDouble());

    final (String title, String body) = switch (fact.kind) {
      InsightKind.categorySpike => () {
          final name = fact.subjectName ?? 'Kategori ini';
          final incPct = fmtPct(fact.metrics['increasePct'] ?? 0);
          final cur = (fact.metrics['currentAmount'] ?? 0).toInt();
          final avg = (fact.metrics['avg3mAmount'] ?? 0).toInt();
          final text = hideAmounts
              ? 'Pengeluaran $name bulan ini naik $incPct dibanding rata-rata 3 bulan terakhir.'
              : 'Pengeluaran $name bulan ini (${AppFormatters.rupiah(cur, allowMask: false)}) naik $incPct dari rata-rata 3 bulan (${AppFormatters.rupiah(avg, allowMask: false)}).';
          return ('Lonjakan di $name', text);
        }(),
      InsightKind.budgetDepletion => () {
          final pct = fmtPct(fact.metrics['projectedPct'] ?? 0);
          final day = (fact.metrics['exhaustedDay'] ?? 1).toInt();
          final overBy = (fact.metrics['projectedOverBy'] ?? 0).toInt();
          final text = hideAmounts
              ? 'Dengan laju pengeluaran saat ini, budget bulanan berpotensi terlampaui sekitar hari ke-$day ($pct dari budget).'
              : 'Dengan laju saat ini, budget berpotensi terlampaui sekitar hari ke-$day (proyeksi lebih ${AppFormatters.rupiah(overBy, allowMask: false)} atau $pct dari budget).';
          return ('Budget Berpotensi Terlampaui', text);
        }(),
      InsightKind.cashRemainingAtRisk => () {
          final deficit = (fact.metrics['deficitAmount'] ?? 0).toInt();
          final text = hideAmounts
              ? 'Jika laju pengeluaran bulan ini berlanjut, proyeksi Sisa Kas Bulan Ini berpotensi negatif.'
              : 'Jika laju pengeluaran berlanjut, proyeksi Sisa Kas Bulan Ini berpotensi minus ${AppFormatters.rupiah(deficit, allowMask: false)}.';
          return ('Sisa Kas Bulan Ini Terancam', text);
        }(),
      InsightKind.portfolioSlowing => () {
          final name = fact.subjectName ?? 'Portofolio';
          final estMonths = (fact.metrics['estimatedMonths'] ?? 0).toInt();
          final delay = (fact.metrics['delayMonths'] ?? 0).toInt();
          final text =
              'Berdasarkan rata-rata setoran 3 bulan terakhir, $name diperkirakan tercapai dalam $estMonths bulan (lebih lambat $delay bulan dari target waktunya).';
          return ('Laju $name Melambat', text);
        }(),
      InsightKind.compositionDeviation => () {
          final inst = fact.subjectName ?? 'Instrumen';
          final actual = fmtPct(fact.metrics['actualPct'] ?? 0);
          final target = fmtPct(fact.metrics['targetPct'] ?? 0);
          final diff = (fact.metrics['diffPoints'] ?? 0).toDouble();
          final dir = diff >= 0 ? 'lebih tinggi' : 'lebih rendah';
          final absDiff = fmtPct(diff.abs());
          return (
            'Komposisi $inst Bergeser',
            'Porsi aktual $inst saat ini $actual, $dir $absDiff poin persen dari target global $target.',
          );
        }(),
      InsightKind.goodHabit => () {
          final mode = (fact.metrics['mode'] ?? 1).toInt();
          if (mode == 1) {
            final streak = (fact.metrics['streakMonths'] ?? 0).toInt();
            return (
              'Kebiasaan Setoran Terjaga',
              'Kamu sudah rutin mencatat setoran $streak bulan berturut-turut. Pertahankan ritme ini.',
            );
          }
          final name = fact.subjectName ?? 'pengeluaran';
          final dropPct = fmtPct(fact.metrics['dropPct'] ?? 0);
          return (
            'Pengeluaran $name Lebih Hemat',
            'Pengeluaran $name bulan ini turun $dropPct dibanding rata-rata 3 bulan terakhir.',
          );
        }(),
      InsightKind.unusualIncome => () {
          final diff = (fact.metrics['diffAmount'] ?? 0).toInt();
          final devPct = fmtPct(fact.metrics['deviationPct'] ?? 0);
          final isHigher = diff >= 0;
          final text = hideAmounts
              ? 'Pemasukan aktual bulan ini ${isHigher ? 'lebih tinggi' : 'lebih rendah'} $devPct dari gaji rencana di Profil Keuangan.'
              : 'Pemasukan aktual bulan ini ${isHigher ? 'lebih tinggi' : 'lebih rendah'} ${AppFormatters.rupiah(diff.abs(), allowMask: false)} ($devPct) dari gaji rencana. Pertimbangkan meninjau Plan bila perubahan ini berlanjut.';
          return (
            isHigher ? 'Pemasukan Lebih Tinggi' : 'Pemasukan Lebih Rendah',
            text,
          );
        }(),
    };

    return InsightMessage(
      id: fact.id,
      kind: fact.kind,
      category: fact.category,
      title: title,
      body: body,
      portfolioId: fact.portfolioId,
      isCashFlowRelevant: fact.isCashFlowRelevant,
    );
  }
}
