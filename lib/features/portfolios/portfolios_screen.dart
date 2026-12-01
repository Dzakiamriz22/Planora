import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/planora_v22_calc.dart';
import 'package:planora/core/constants/portfolio_palette.dart';
import 'package:planora/core/format/formatters.dart';
import 'package:planora/core/theme/planora_tokens.dart';
import 'package:planora/data/repositories/portfolio_repository.dart';
import 'package:planora/features/home/global_composition_card.dart';
import 'package:planora/features/home/home_screen.dart'
    show kPlanoraProjectionAssumptionText;
import 'package:planora/features/shared/planora_providers.dart';
import 'package:planora/widgets/planora_design_system.dart';
import 'package:planora/widgets/planora_widgets.dart';

class PortfoliosScreen extends ConsumerStatefulWidget {
  const PortfoliosScreen({super.key});

  @override
  ConsumerState<PortfoliosScreen> createState() => _PortfoliosScreenState();
}

class _PortfoliosScreenState extends ConsumerState<PortfoliosScreen> {
  bool _reordering = false;

  Future<void> _onReorder(
    List<PortfolioSnapshot> snapshots,
    int oldIndex,
    int newIndex,
  ) async {
    final ids = snapshots.map((s) => s.portfolio.id).toList();
    final moved = ids.removeAt(oldIndex);
    ids.insert(newIndex, moved);
    await ref.read(portfolioRepositoryProvider).reorderPortfolios(ids);
  }

  @override
  Widget build(BuildContext context) {
    final portfoliosAsync = ref.watch(portfoliosStreamProvider);
    final hideAmounts = ref.watch(hideAmountsProvider);
    final snapshots = ref.watch(portfolioSnapshotsProvider);
    final globalComposition = ref.watch(globalCompositionProvider);
    final tokens = context.planoraColors;
    final hasAnyTargeted = snapshots.any(
      (s) => s.hasTarget && s.portfolio.category != 'no_target',
    );

    return Scaffold(
      body: SafeArea(
        child: portfoliosAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Padding(
            padding: PlanoraSpacing.pagePadding,
            child: Center(
              child: PlanoraErrorState(
                title: 'Daftar porto gagal dimuat',
                whatHappened: 'Terjadi kendala saat membaca data portofolio ($err).',
                howToFix:
                    'Tutup lalu buka ulang halaman ini, atau pulihkan cadangan JSON dari menu Pengaturan bila kendala berlanjut.',
              ),
            ),
          ),
          data: (_) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Kantong Tabungan',
                          style: PlanoraTypography.appBarTitle(
                            color: tokens.inkPrimary,
                          ),
                        ),
                      ),
                      PlanoraPill.gray('${snapshots.length} kantong'),
                      const SizedBox(width: PlanoraSpacing.xxs),
                      PlanoraAppBarIconButton(
                        key: const Key('portfolios_manage_plan_button'),
                        icon: Icons.tune_rounded,
                        tooltip: 'Atur Jatah Nabung',
                        onPressed: () => context.push('/plans'),
                      ),
                      if (snapshots.length > 1)
                        PlanoraAppBarIconButton(
                          icon: _reordering ? Icons.check : Icons.swap_vert,
                          tooltip: _reordering
                              ? 'Selesai urutkan'
                              : 'Atur urutan porto',
                          onPressed: () =>
                              setState(() => _reordering = !_reordering),
                        ),
                      PlanoraAppBarIconButton(
                        icon: Icons.add,
                        tooltip: 'Tambah porto baru',
                        filled: true,
                        onPressed: () => context.push('/portfolios/new'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: snapshots.isEmpty
                      ? Padding(
                          padding: PlanoraSpacing.pagePadding,
                          child: Center(
                            child: PlanoraEmptyState(
                              icon: Icons.account_balance_wallet_outlined,
                              title: 'Belum ada portofolio',
                              nextStep:
                                  'Tambahkan portofolio tujuan keuangan pertamamu untuk mulai mencatat setoran dan komposisi komponen.',
                              actionLabel: 'Tambah Porto',
                              onAction: () => context.push('/portfolios/new'),
                            ),
                          ),
                        )
                      : _reordering
                          ? Column(
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                  child: Text(
                                    'Tahan dan seret kartu untuk mengubah urutan tampil di Porto, Beranda, Plan, dan Setoran Bulan Ini.',
                                    style: PlanoraTypography.caption(
                                      color: tokens.inkMuted,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ReorderableListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      4,
                                      16,
                                      28,
                                    ),
                                    itemCount: snapshots.length,
                                    onReorderItem: (oldIndex, newIndex) =>
                                        _onReorder(
                                      snapshots,
                                      oldIndex,
                                      newIndex,
                                    ),
                                    itemBuilder: (context, index) {
                                      final snap = snapshots[index];
                                      final p = snap.portfolio;
                                      return Padding(
                                        key: ValueKey(p.id),
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: PlanoraCard(
                                          child: Row(
                                            children: [
                                              PortfolioDot(
                                                color: Color(p.color),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  p.name,
                                                  style: PlanoraTypography
                                                      .cardTitle(
                                                    color: tokens.inkPrimary,
                                                  ),
                                                ),
                                              ),
                                              Icon(
                                                Icons.drag_handle,
                                                color: tokens.inkMuted,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            )
                          : ListView(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 4, 16, 28),
                              children: [
                                for (var i = 0; i < snapshots.length; i++) ...[
                                  if (i > 0)
                                    const SizedBox(
                                      height: PlanoraSpacing.itemGap,
                                    ),
                                  _PortfolioCard(snapshot: snapshots[i]),
                                ],
                                if (hasAnyTargeted) ...[
                                  const SizedBox(height: PlanoraSpacing.xs),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      kPlanoraProjectionAssumptionText,
                                      key: const Key(
                                        'portfolios_projection_assumption',
                                      ),
                                      style: PlanoraTypography.caption(
                                        color: tokens.inkMuted,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: PlanoraSpacing.md),
                                GlobalCompositionCard(
                                  composition: globalComposition,
                                  hideAmounts: hideAmounts,
                                  onTapPortfolio: (pid) =>
                                      context.push('/portfolios/$pid'),
                                ),
                              ],
                            ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PortfolioCard extends StatelessWidget {
  const _PortfolioCard({required this.snapshot});

  final PortfolioSnapshot snapshot;

  String _primaryEstimateLabel(bool isNoTarget) {
    if (isNoTarget) {
      return snapshot.components.isEmpty
          ? 'Berjalan terus'
          : '${snapshot.components.length} komponen';
    }
    final proj = snapshot.projectionV22;
    if (proj.status == PortfolioTrackStatusV22.achieved) {
      return 'Target tercapai';
    }
    if (proj.averageRate3m > 0 && snapshot.remaining > 0) {
      final months = (snapshot.remaining / proj.averageRate3m).ceil();
      return 'Diperkirakan tercapai dalam $months bulan';
    }
    return 'Belum cukup data setoran 3 bln';
  }

  @override
  Widget build(BuildContext context) {
    final p = snapshot.portfolio;
    final tokens = context.planoraColors;
    final identityColor = Color(p.color);
    final isNoTarget = p.category == 'no_target' || !snapshot.hasTarget;
    final isDpMode = p.category == 'down_payment';
    final platformLabel =
        PortfolioPalette.displayPlatform(p.platformPreset, p.platformName);

    final statusPill = switch (snapshot.projectionV22.status) {
      PortfolioTrackStatusV22.achieved => PlanoraPill.green('Tercapai'),
      PortfolioTrackStatusV22.notStarted => PlanoraPill.gray('Belum Mulai'),
      PortfolioTrackStatusV22.onTrack => PlanoraPill.green('On Track'),
      PortfolioTrackStatusV22.offTrack => PlanoraPill.danger('Off Track'),
    };

    final progressStatus =
        snapshot.projectionV22.status == PortfolioTrackStatusV22.offTrack
            ? PlanoraProgressStatus.danger
            : PlanoraProgressStatus.normal;

    return PlanoraCard(
      onTap: () => context.push('/portfolios/${p.id}'),
      padding: PlanoraSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: PortfolioDot(color: identityColor, size: 11),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: PlanoraTypography.cardTitle(
                        color: tokens.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: [
                        if (p.platformPreset != null ||
                            (p.platformName != null &&
                                p.platformName!.isNotEmpty))
                          PlanoraPill.platform(platformLabel),
                        if (isDpMode)
                          PlanoraPill.gray('DP + Biaya')
                        else if (isNoTarget)
                          PlanoraPill.gray('Tanpa target'),
                        statusPill,
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: PlanoraSpacing.xs),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: tokens.inkMuted,
              ),
            ],
          ),
          const SizedBox(height: PlanoraSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                AppFormatters.rupiah(snapshot.balance),
                style: PlanoraTypography.nominalMedium(
                  color: tokens.inkPrimary,
                ),
              ),
              const SizedBox(width: PlanoraSpacing.xs),
              Flexible(
                child: Text(
                  isNoTarget
                      ? 'Rutin berjalan'
                      : 'dari ${AppFormatters.rupiah(p.savedTarget!)} · ${AppFormatters.percent(snapshot.progressPct)}',
                  overflow: TextOverflow.ellipsis,
                  style: PlanoraTypography.caption(color: tokens.inkMuted),
                ),
              ),
            ],
          ),
          if (!isNoTarget) ...[
            const SizedBox(height: PlanoraSpacing.xs),
            PlanoraProgressBar(
              value: snapshot.progressPct / 100.0,
              status: progressStatus,
            ),
          ],
          const SizedBox(height: PlanoraSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${AppFormatters.rupiah(p.monthlyPlan)}/bln',
                style: PlanoraTypography.caption(color: tokens.inkMuted),
              ),
              const SizedBox(width: PlanoraSpacing.xs),
              Flexible(
                child: Text(
                  _primaryEstimateLabel(isNoTarget),
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: PlanoraTypography.caption(
                    color: tokens.inkSecondary,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
