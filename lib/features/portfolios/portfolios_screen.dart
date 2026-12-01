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
    final dashboard = ref.watch(dashboardDataProvider);
    final tokens = context.planoraColors;
    final hasAnyTargeted = snapshots.any(
      (s) => s.hasTarget && s.portfolio.category != 'no_target',
    );
    final monthlyPlanTotal = dashboard.activePlanTotal > 0
        ? dashboard.activePlanTotal
        : snapshots.fold<int>(0, (acc, s) => acc + s.portfolio.monthlyPlan);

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
                          'Tabungan',
                          style: PlanoraTypography.appBarTitle(
                            color: tokens.inkPrimary,
                          ),
                        ),
                      ),
                      PlanoraPill.gray('${snapshots.length} kantong'),
                      const SizedBox(width: PlanoraSpacing.xxs),
                      if (snapshots.length > 1)
                        PlanoraAppBarIconButton(
                          icon: _reordering ? Icons.check : Icons.swap_vert,
                          tooltip: _reordering
                              ? 'Selesai urutkan'
                              : 'Atur urutan kantong',
                          onPressed: () =>
                              setState(() => _reordering = !_reordering),
                        ),
                      PlanoraAppBarIconButton(
                        icon: Icons.add,
                        tooltip: 'Buat kantong baru',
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
                              title: 'Belum ada kantong tabungan',
                              nextStep:
                                  'Yuk buat Dana Darurat dulu supaya kamu punya pegangan saat butuh mendadak.',
                              actionLabel: 'Buat Dana Darurat',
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
                                // 1. Donut "Uangmu tersimpan di mana" di paling atas
                                if (!globalComposition.isEmpty) ...[
                                  GlobalCompositionCard(
                                    composition: globalComposition,
                                    hideAmounts: hideAmounts,
                                    onTapPortfolio: (pid) =>
                                        context.push('/portfolios/$pid'),
                                  ),
                                  const SizedBox(height: PlanoraSpacing.sm),
                                ],

                                // 2. Kartu pintar "Atur Jatah Nabung (Bagi Gaji)"
                                PlanoraCard(
                                  key: const Key('tabungan_bagigaji_card'),
                                  onTap: () => context.push('/plans'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? const Color(0xFF2A2110)
                                              : const Color(0xFFFEF5E4),
                                          borderRadius:
                                              BorderRadius.circular(13),
                                        ),
                                        child: Icon(
                                          Icons.tune_rounded,
                                          size: 20,
                                          color: tokens.goldAccent,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Atur Jatah Nabung (Bagi Gaji)',
                                              style: PlanoraTypography.cardTitle(
                                                color: tokens.inkPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Nabung ${AppFormatters.rupiah(monthlyPlanTotal)}/bln · dibagi ke ${snapshots.length} kantong',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: PlanoraTypography.caption(
                                                color: tokens.inkMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                        color: tokens.inkMuted,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: PlanoraSpacing.md),

                                // 3. Daftar Kantong Tabungan
                                Text(
                                  'Kantong Tabungan',
                                  style: PlanoraTypography.sectionTitle(
                                    color: tokens.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: PlanoraSpacing.xs),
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

                                // 4. Tombol Buat Kantong Tabungan Baru
                                PlanoraPrimaryButton(
                                  key: const Key('tabungan_create_new_button'),
                                  label: 'Buat Kantong Tabungan Baru',
                                  icon: Icons.add_rounded,
                                  onPressed: () =>
                                      context.push('/portfolios/new'),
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
      PortfolioTrackStatusV22.notStarted => PlanoraPill.gray('Belum mulai'),
      PortfolioTrackStatusV22.onTrack => PlanoraPill.green('Aman'),
      PortfolioTrackStatusV22.offTrack => PlanoraPill.yellow('Perlu ditambah'),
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
