import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/calc/cash_flow_calc.dart';
import 'package:planora/core/format/formatters.dart';
import 'package:planora/core/theme/planora_colors.dart';
import 'package:planora/core/theme/planora_tokens.dart';
import 'package:planora/data/db/app_database.dart';
import 'package:planora/data/repositories/cash_flow_repository.dart';
import 'package:planora/data/repositories/portfolio_repository.dart';
import 'package:planora/features/shared/planora_providers.dart';
import 'package:planora/widgets/planora_design_system.dart';
import 'package:planora/widgets/rupiah_text_field.dart';

/// Membuka lembar Catat Cepat 3-tab langsung (Belanja | Masuk | Nabung)
/// tanpa menu perantara.
Future<bool?> showQuickRecordSheet(
  BuildContext context, {
  required WidgetRef ref,
  int initialTab = 0, // 0 = Belanja, 1 = Masuk, 2 = Nabung
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _QuickRecordSheet(
      initialTab: initialTab.clamp(0, 2),
    ),
  );
}

class _QuickRecordSheet extends ConsumerStatefulWidget {
  const _QuickRecordSheet({required this.initialTab});

  final int initialTab;

  @override
  ConsumerState<_QuickRecordSheet> createState() => _QuickRecordSheetState();
}

class _QuickRecordSheetState extends ConsumerState<_QuickRecordSheet> {
  late int _tabIndex;
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String? _selectedCategoryId;
  String? _selectedPortfolioId;
  DateTime _selectedDate = DateTime.now();
  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  String get _sheetTitle => switch (_tabIndex) {
        0 => 'Catat Belanja',
        1 => 'Catat Uang Masuk',
        _ => 'Setor Tabungan',
      };

  void _switchTab(int next, List<PortfolioSnapshot> snapshots) {
    if (_tabIndex == next) return;
    setState(() {
      _tabIndex = next;
      _errorText = null;
      _selectedCategoryId = null;
      if (next == 2 && snapshots.isNotEmpty) {
        _selectedPortfolioId ??= snapshots.first.portfolio.id;
        final snap = snapshots.firstWhere(
          (s) => s.portfolio.id == _selectedPortfolioId,
          orElse: () => snapshots.first,
        );
        if (_amountCtrl.text.trim().isEmpty && snap.portfolio.monthlyPlan > 0) {
          _amountCtrl.text = AppFormatters.number(snap.portfolio.monthlyPlan);
        }
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveCashFlow({
    required String type,
    required List<CashFlowCategory> filteredCategories,
  }) async {
    final amount =
        int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (amount <= 0) {
      setState(() => _errorText = 'Masukkan nominal lebih dari Rp 0.');
      return;
    }
    final catId = _selectedCategoryId ??
        (filteredCategories.isNotEmpty ? filteredCategories.first.id : null);
    if (catId == null) {
      setState(() => _errorText = 'Pilih kategori terlebih dahulu.');
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      await ref.read(cashFlowRepositoryProvider).addTransaction(
            type: type,
            amount: amount,
            categoryId: catId,
            transactionDate: _selectedDate,
            note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'Gagal menyimpan transaksi: $e';
      });
    }
  }

  Future<void> _saveDeposit(List<PortfolioSnapshot> snapshots) async {
    if (snapshots.isEmpty) {
      Navigator.of(context).pop(false);
      context.push('/portfolios/new');
      return;
    }
    final amount =
        int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (amount <= 0) {
      setState(() => _errorText = 'Masukkan nominal setoran lebih dari Rp 0.');
      return;
    }
    final targetId = _selectedPortfolioId ?? snapshots.first.portfolio.id;

    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      await ref.read(portfolioRepositoryProvider).addContribution(
            portfolioId: targetId,
            amount: amount,
            dateIso: AppFormatters.toIsoDate(_selectedDate),
            note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
            componentId: PortfolioRepository.autoSplitComponentId,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'Gagal menyimpan setoran: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    final categories = ref.watch(cashFlowCategoriesStreamProvider).value ?? [];
    final snapshots = ref.watch(portfolioSnapshotsProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final cfType =
        _tabIndex == 1 ? CashFlowCalc.typeIncome : CashFlowCalc.typeExpense;
    final filteredCats = categories.where((c) => c.type == cfType).toList();
    final effectiveCatId = _selectedCategoryId ??
        (filteredCats.isNotEmpty ? filteredCats.first.id : null);
    final effectivePortfolioId = _selectedPortfolioId ??
        (snapshots.isNotEmpty ? snapshots.first.portfolio.id : null);

    return Container(
      key: const Key('quick_record_sheet'),
      decoration: BoxDecoration(
        color: tokens.surfaceBg,
        borderRadius: PlanoraRadius.sheetTopRadius,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: tokens.inkMuted.withValues(alpha: 0.35),
                  borderRadius: PlanoraRadius.pillRadius,
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catat Cepat',
                        style: PlanoraTypography.caption(
                          color: tokens.inkMuted,
                          weight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        _sheetTitle,
                        style: PlanoraTypography.appBarTitle(
                          color: tokens.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('quick_record_close_button'),
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: Icon(Icons.close_rounded, color: tokens.inkPrimary),
                ),
              ],
            ),
            const SizedBox(height: PlanoraSpacing.sm),

            // 3-Tab Segmented Switcher: Belanja | Masuk | Nabung
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: tokens.trackBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _TabSegment(
                    key: const Key('quick_record_tab_belanja'),
                    label: 'Belanja',
                    selected: _tabIndex == 0,
                    onTap: () => _switchTab(0, snapshots),
                  ),
                  _TabSegment(
                    key: const Key('quick_record_tab_masuk'),
                    label: 'Masuk',
                    selected: _tabIndex == 1,
                    onTap: () => _switchTab(1, snapshots),
                  ),
                  _TabSegment(
                    key: const Key('quick_record_tab_nabung'),
                    label: 'Nabung',
                    selected: _tabIndex == 2,
                    onTap: () => _switchTab(2, snapshots),
                  ),
                ],
              ),
            ),
            const SizedBox(height: PlanoraSpacing.md),

            if (_tabIndex == 2 && snapshots.isEmpty) ...[
              PlanoraEmptyState(
                icon: Icons.savings_outlined,
                title: 'Belum ada kantong tabungan',
                nextStep:
                    'Buat kantong tabungan pertamamu dulu (misalnya Dana Darurat) agar bisa mencatat setoran.',
                actionLabel: 'Buat Kantong Tabungan',
                onAction: () {
                  Navigator.of(context).pop(false);
                  context.push('/portfolios/new');
                },
              ),
            ] else ...[
              RupiahTextField(
                key: const Key('quick_record_amount_field'),
                controller: _amountCtrl,
                label: _tabIndex == 2 ? 'Nominal setoran' : 'Nominal',
              ),
              const SizedBox(height: PlanoraSpacing.sm),

              if (_tabIndex == 2) ...[
                Text(
                  'Pilih Kantong Tabungan',
                  style: PlanoraTypography.caption(
                    color: tokens.inkMuted,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: PlanoraSpacing.xs),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in snapshots)
                      ChoiceChip(
                        label: Text(s.portfolio.name),
                        selected: s.portfolio.id == effectivePortfolioId,
                        selectedColor: PlanoraColors.primary,
                        labelStyle: PlanoraTypography.caption(
                          color: s.portfolio.id == effectivePortfolioId
                              ? Colors.white
                              : tokens.inkPrimary,
                          weight: FontWeight.w700,
                        ),
                        onSelected: (_) {
                          setState(() {
                            _selectedPortfolioId = s.portfolio.id;
                            if (s.portfolio.monthlyPlan > 0) {
                              _amountCtrl.text = AppFormatters.number(
                                s.portfolio.monthlyPlan,
                              );
                            }
                          });
                        },
                      ),
                  ],
                ),
              ] else ...[
                Text(
                  'Kategori',
                  style: PlanoraTypography.caption(
                    color: tokens.inkMuted,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: PlanoraSpacing.xs),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final cat in filteredCats)
                      ChoiceChip(
                        label: Text(cat.name),
                        selected: cat.id == effectiveCatId,
                        selectedColor: PlanoraColors.primary,
                        labelStyle: PlanoraTypography.caption(
                          color: cat.id == effectiveCatId
                              ? Colors.white
                              : tokens.inkPrimary,
                          weight: FontWeight.w700,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedCategoryId = cat.id),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: PlanoraSpacing.sm),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                        hintText: 'Contoh: Makan siang / Gaji bulanan',
                      ),
                    ),
                  ),
                  const SizedBox(width: PlanoraSpacing.xs),
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(AppFormatters.shortDate(_selectedDate)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 52),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ],
              ),

              if (_errorText != null) ...[
                const SizedBox(height: PlanoraSpacing.xs),
                Text(
                  _errorText!,
                  style: PlanoraTypography.caption(
                    color: tokens.danger,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: PlanoraSpacing.md),

              SizedBox(
                height: 52,
                child: FilledButton(
                  key: const Key('quick_record_save_button'),
                  onPressed: _saving
                      ? null
                      : () {
                          if (_tabIndex == 2) {
                            _saveDeposit(snapshots);
                          } else {
                            _saveCashFlow(
                              type: cfType,
                              filteredCategories: filteredCats,
                            );
                          }
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: PlanoraColors.greenBright,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(
                    _saving
                        ? 'Menyimpan...'
                        : switch (_tabIndex) {
                            0 => 'Simpan Belanja',
                            1 => 'Simpan Uang Masuk',
                            _ => 'Simpan Setoran',
                          },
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

class _TabSegment extends StatelessWidget {
  const _TabSegment({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.planoraColors;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? tokens.cardBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: PlanoraTypography.body(
              color: selected ? tokens.inkPrimary : tokens.inkMuted,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
