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
import 'package:planora/features/portfolios/stock_transaction_sheets.dart';
import 'package:planora/features/shared/planora_providers.dart';
import 'package:planora/widgets/planora_design_system.dart';
import 'package:planora/widgets/planora_widgets.dart';
import 'package:planora/widgets/rupiah_text_field.dart';

class _OneTapExpensePreset {
  const _OneTapExpensePreset({
    required this.keyName,
    required this.label,
    required this.amount,
    required this.note,
    required this.categoryKeyword,
  });

  final String keyName;
  final String label;
  final int amount;
  final String note;
  final String categoryKeyword;
}

const List<_OneTapExpensePreset> _kOneTapPresets = [
  _OneTapExpensePreset(
    keyName: 'quick_chip_bensin',
    label: 'Bensin 50 rb',
    amount: 50000,
    note: 'Bensin',
    categoryKeyword: 'transport',
  ),
  _OneTapExpensePreset(
    keyName: 'quick_chip_makan',
    label: 'Makan 25 rb',
    amount: 25000,
    note: 'Makan',
    categoryKeyword: 'makan',
  ),
  _OneTapExpensePreset(
    keyName: 'quick_chip_kopi',
    label: 'Kopi 18 rb',
    amount: 18000,
    note: 'Kopi',
    categoryKeyword: 'makan',
  ),
  _OneTapExpensePreset(
    keyName: 'quick_chip_parkir',
    label: 'Parkir 5 rb',
    amount: 5000,
    note: 'Parkir',
    categoryKeyword: 'transport',
  ),
];

/// Deteksi kategori otomatis secara lokal berdasarkan kata kunci catatan.
String? detectLocalCategoryId(
  String noteText,
  List<CashFlowCategory> categories,
) {
  final q = noteText.trim().toLowerCase();
  if (q.isEmpty || categories.isEmpty) return null;

  const rules = <String, List<String>>{
    'transport': [
      'bensin',
      'pertalite',
      'pertamax',
      'parkir',
      'tol',
      'ojol',
      'gojek',
      'grab',
      'kereta',
      'krl',
      'bus',
      'transjakarta',
    ],
    'makan': [
      'makan',
      'kopi',
      'minum',
      'bakso',
      'nasi',
      'warkop',
      'sarapan',
      'cafe',
      'jajan',
      'soto',
      'mie',
    ],
    'tagihan': [
      'listrik',
      'pln',
      'wifi',
      'internet',
      'pulsa',
      'paket',
      'kuota',
      'air',
      'pdam',
      'tagihan',
      'kos',
    ],
    'kesehatan': ['obat', 'dokter', 'apotek', 'klinik', 'vitamin', 'rs'],
    'belanja': [
      'indomaret',
      'alfamart',
      'supermarket',
      'sabun',
      'sampo',
      'belanja',
    ],
    'gaji': ['gaji', 'salary', 'payroll', 'bulanan'],
    'bonus': ['bonus', 'thr', 'insentif'],
  };

  for (final entry in rules.entries) {
    if (entry.value.any(q.contains)) {
      final matched = categories
          .where((c) => c.name.toLowerCase().contains(entry.key))
          .firstOrNull;
      if (matched != null) return matched.id;
    }
  }
  return null;
}

/// Membuka lembar Catat Cepat 3-tab langsung (Belanja | Masuk | Nabung)
/// tanpa menu perantara. Jika [fixedPortfolioId] diisi, tab Nabung fokus pada
/// 1 kantong tertentu (dengan chip nominal cepat).
Future<bool?> showQuickRecordSheet(
  BuildContext context, {
  required WidgetRef ref,
  int initialTab = 0, // 0 = Belanja, 1 = Masuk, 2 = Nabung
  String? fixedPortfolioId,
}) async {
  // Jika kantong tujuan adalah 100% Saham langsung (lot), langsung buka form
  // Beli Saham (lot & harga/lembar), bukan form setoran nominal rupiah.
  if (fixedPortfolioId != null) {
    final fixedSnap = ref
        .read(portfolioSnapshotsProvider)
        .where((s) => s.portfolio.id == fixedPortfolioId)
        .firstOrNull;
    if (fixedSnap != null &&
        fixedSnap.isStockOnly &&
        fixedSnap.primaryStockComponent != null) {
      await showBuyStockSheet(
        context,
        ref: ref,
        componentId: fixedSnap.primaryStockComponent!.id,
      );
      return true;
    }
  }

  String? requestedBuyStockComponentId;
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _QuickRecordSheet(
      initialTab: fixedPortfolioId != null ? 2 : initialTab.clamp(0, 2),
      fixedPortfolioId: fixedPortfolioId,
      onRequestBuyStock: (componentId) {
        requestedBuyStockComponentId = componentId;
        Navigator.of(ctx).pop(false);
      },
    ),
  );

  if (requestedBuyStockComponentId != null && context.mounted) {
    await showBuyStockSheet(
      context,
      ref: ref,
      componentId: requestedBuyStockComponentId!,
    );
    return true;
  }
  return result;
}

class _QuickRecordSheet extends ConsumerStatefulWidget {
  const _QuickRecordSheet({
    required this.initialTab,
    this.fixedPortfolioId,
    this.onRequestBuyStock,
  });

  final int initialTab;
  final String? fixedPortfolioId;
  final ValueChanged<String>? onRequestBuyStock;

  @override
  ConsumerState<_QuickRecordSheet> createState() => _QuickRecordSheetState();
}

class _QuickRecordSheetState extends ConsumerState<_QuickRecordSheet> {
  late int _tabIndex;
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _totalDepositCtrl = TextEditingController();
  final Map<String, TextEditingController> _multiDepositCtrls = {};
  bool _multiInitialized = false;

  String? _selectedCategoryId;
  bool _categoryPickedManually = false;
  DateTime _selectedDate = DateTime.now();
  bool _saving = false;
  String? _errorText;

  bool get _isSinglePocketDeposit => widget.fixedPortfolioId != null;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _totalDepositCtrl.dispose();
    for (final c in _multiDepositCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _distributeTotalToPockets(
    int totalAmt,
    List<PortfolioSnapshot> snapshots,
  ) {
    if (snapshots.isEmpty) return;
    final sumWeights =
        snapshots.fold<int>(0, (acc, s) => acc + s.portfolio.monthlyPlan);
    var allocated = 0;
    for (var i = 0; i < snapshots.length; i++) {
      final s = snapshots[i];
      int share;
      if (i == snapshots.length - 1) {
        share = (totalAmt - allocated).clamp(0, totalAmt);
      } else if (sumWeights > 0) {
        share = ((totalAmt * s.portfolio.monthlyPlan) / sumWeights).round();
        allocated += share;
      } else {
        share = (totalAmt / snapshots.length).round();
        allocated += share;
      }
      _multiDepositCtrls[s.portfolio.id]?.text =
          share > 0 ? AppFormatters.number(share) : '0';
    }
  }

  void _syncTotalFromPockets(List<PortfolioSnapshot> snapshots) {
    var sum = 0;
    for (final s in snapshots) {
      final raw = _multiDepositCtrls[s.portfolio.id]?.text ?? '';
      sum += int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    }
    _totalDepositCtrl.text = sum > 0 ? AppFormatters.number(sum) : '0';
  }

  void _ensureMultiControllers(
    List<PortfolioSnapshot> nominalSnapshots,
    List<PortfolioSnapshot> allSnapshots,
  ) {
    if (_multiInitialized) return;
    _multiInitialized = true;
    var initSum = 0;
    for (final s in nominalSnapshots) {
      final initial = s.portfolio.monthlyPlan;
      initSum += initial;
      _multiDepositCtrls[s.portfolio.id] = TextEditingController(
        text: initial > 0 ? AppFormatters.number(initial) : '0',
      );
    }
    _totalDepositCtrl.text = initSum > 0 ? AppFormatters.number(initSum) : '0';
    if (_isSinglePocketDeposit) {
      final target = allSnapshots
          .where((s) => s.portfolio.id == widget.fixedPortfolioId)
          .firstOrNull;
      if (target != null &&
          !target.isStockOnly &&
          _amountCtrl.text.trim().isEmpty &&
          target.portfolio.monthlyPlan > 0) {
        _amountCtrl.text = AppFormatters.number(target.portfolio.monthlyPlan);
      }
    }
  }

  String get _sheetTitle {
    if (_isSinglePocketDeposit) return 'Setor ke Kantong Ini';
    return switch (_tabIndex) {
      0 => 'Catat Belanja',
      1 => 'Catat Uang Masuk',
      _ => 'Setor Tabungan',
    };
  }

  void _switchTab(int next) {
    if (_tabIndex == next) return;
    setState(() {
      _tabIndex = next;
      _errorText = null;
      _selectedCategoryId = null;
      _categoryPickedManually = false;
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

  Future<void> _saveOneTapPreset(
    _OneTapExpensePreset preset,
    List<CashFlowCategory> expenseCategories,
  ) async {
    if (_saving || expenseCategories.isEmpty) return;
    final matched = expenseCategories
            .where(
              (c) => c.name.toLowerCase().contains(preset.categoryKeyword),
            )
            .firstOrNull ??
        expenseCategories.first;

    setState(() {
      _saving = true;
      _errorText = null;
    });
    final repo = ref.read(cashFlowRepositoryProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final txId = await repo.addTransaction(
        type: CashFlowCalc.typeExpense,
        amount: preset.amount,
        categoryId: matched.id,
        transactionDate: DateTime.now(),
        note: preset.note,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(
          content: Text('Tersimpan · ${preset.label}'),
          action: SnackBarAction(
            label: 'Batalkan',
            onPressed: () {
              repo.deleteTransaction(txId);
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'Gagal menyimpan cepat: $e';
      });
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
    final repo = ref.read(cashFlowRepositoryProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final txId = await repo.addTransaction(
        type: type,
        amount: amount,
        categoryId: catId,
        transactionDate: _selectedDate,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(
          content: Text('Tersimpan · ${AppFormatters.rupiah(amount)}'),
          action: SnackBarAction(
            label: 'Batalkan',
            onPressed: () {
              repo.deleteTransaction(txId);
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'Gagal menyimpan transaksi: $e';
      });
    }
  }

  Future<void> _saveSinglePocketDeposit(PortfolioSnapshot target) async {
    final amount =
        int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (amount <= 0) {
      setState(() => _errorText = 'Masukkan nominal setoran lebih dari Rp 0.');
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await ref.read(portfolioRepositoryProvider).addContribution(
            portfolioId: target.portfolio.id,
            amount: amount,
            dateIso: AppFormatters.toIsoDate(_selectedDate),
            note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
            componentId: PortfolioRepository.autoSplitComponentId,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            'Setoran ${AppFormatters.rupiah(amount)} ke ${target.portfolio.name} tersimpan.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'Gagal menyimpan setoran: $e';
      });
    }
  }

  Future<void> _saveMultiPocketDeposit(List<PortfolioSnapshot> snapshots) async {
    final entries = <({PortfolioSnapshot snap, int amount})>[];
    for (final s in snapshots) {
      final raw = _multiDepositCtrls[s.portfolio.id]?.text ?? '';
      final amt = int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      if (amt > 0) {
        entries.add((snap: s, amount: amt));
      }
    }
    if (entries.isEmpty) {
      setState(
        () => _errorText =
            'Isi minimal 1 kantong tabungan dengan nominal lebih dari Rp 0.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final repo = ref.read(portfolioRepositoryProvider);
      final iso = AppFormatters.toIsoDate(_selectedDate);
      final note = _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim();
      var total = 0;
      for (final e in entries) {
        await repo.addContribution(
          portfolioId: e.snap.portfolio.id,
          amount: e.amount,
          dateIso: iso,
          note: note,
          componentId: PortfolioRepository.autoSplitComponentId,
        );
        total += e.amount;
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            'Setoran ${AppFormatters.rupiah(total)} ke ${entries.length} kantong tersimpan.',
          ),
        ),
      );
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
    final nominalSnapshots = snapshots.where((s) => !s.isStockOnly).toList();
    final stockOnlySnapshots = snapshots.where((s) => s.isStockOnly).toList();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    if (snapshots.isNotEmpty) {
      _ensureMultiControllers(nominalSnapshots, snapshots);
    }

    final cfType =
        _tabIndex == 1 ? CashFlowCalc.typeIncome : CashFlowCalc.typeExpense;
    final filteredCats = categories.where((c) => c.type == cfType).toList();
    final effectiveCatId = _selectedCategoryId ??
        (filteredCats.isNotEmpty ? filteredCats.first.id : null);

    final fixedSnapshot = _isSinglePocketDeposit
        ? snapshots
            .where((s) => s.portfolio.id == widget.fixedPortfolioId)
            .firstOrNull
        : null;

    var multiTotal = 0;
    if (_tabIndex == 2 && !_isSinglePocketDeposit) {
      for (final s in nominalSnapshots) {
        final raw = _multiDepositCtrls[s.portfolio.id]?.text ?? '';
        multiTotal += int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      }
    }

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
                        _isSinglePocketDeposit
                            ? (fixedSnapshot?.portfolio.name ?? 'Kantong')
                            : 'Catat Cepat',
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

            if (!_isSinglePocketDeposit) ...[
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
                      onTap: () => _switchTab(0),
                    ),
                    _TabSegment(
                      key: const Key('quick_record_tab_masuk'),
                      label: 'Masuk',
                      selected: _tabIndex == 1,
                      onTap: () => _switchTab(1),
                    ),
                    _TabSegment(
                      key: const Key('quick_record_tab_nabung'),
                      label: 'Nabung',
                      selected: _tabIndex == 2,
                      onTap: () => _switchTab(2),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: PlanoraSpacing.md),

            // --- TAB 0: BELANJA (4 Chip 1-Ketuk + Form) ---
            if (_tabIndex == 0) ...[
              Text(
                'Catat 1 ketuk',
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
                  for (final preset in _kOneTapPresets)
                    ActionChip(
                      key: Key(preset.keyName),
                      label: Text(preset.label),
                      backgroundColor: tokens.cardBg,
                      side: BorderSide(color: tokens.cardBorder),
                      labelStyle: PlanoraTypography.caption(
                        color: tokens.inkPrimary,
                        weight: FontWeight.w700,
                      ),
                      onPressed: _saving
                          ? null
                          : () => _saveOneTapPreset(preset, filteredCats),
                    ),
                ],
              ),
              const SizedBox(height: PlanoraSpacing.md),
            ],

            // --- TAB 2: NABUNG ---
            if (_tabIndex == 2) ...[
              if (snapshots.isEmpty)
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
                )
              else if (_isSinglePocketDeposit && fixedSnapshot != null) ...[
                if (fixedSnapshot.isStockOnly &&
                    fixedSnapshot.primaryStockComponent != null) ...[
                  PlanoraEmptyState(
                    icon: Icons.show_chart_rounded,
                    title: 'Kantong khusus Saham Langsung',
                    nextStep:
                        'Pembelian di kantong ini dicatat berdasarkan kode saham, jumlah lot (1 lot = 100 lembar), dan harga per lembar.',
                    actionLabel: 'Beli Saham',
                    onAction: () => widget.onRequestBuyStock?.call(
                      fixedSnapshot.primaryStockComponent!.id,
                    ),
                  ),
                ] else ...[
                  // Setor khusus 1 kantong dengan chip nominal cepat
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final amt in const [100000, 250000, 500000])
                      ActionChip(
                        key: Key('single_deposit_chip_$amt'),
                        label: Text(
                          amt == 100000
                              ? 'Rp 100 rb'
                              : amt == 250000
                                  ? 'Rp 250 rb'
                                  : 'Rp 500 rb',
                        ),
                        onPressed: () {
                          setState(() {
                            _amountCtrl.text = AppFormatters.number(amt);
                          });
                        },
                      ),
                    if (fixedSnapshot.portfolio.monthlyPlan > 0)
                      ActionChip(
                        key: const Key('single_deposit_chip_plan'),
                        label: const Text('Sesuai jatah'),
                        onPressed: () {
                          setState(() {
                            _amountCtrl.text = AppFormatters.number(
                              fixedSnapshot.portfolio.monthlyPlan,
                            );
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: PlanoraSpacing.sm),
                RupiahTextField(
                  key: const Key('quick_record_amount_field'),
                  controller: _amountCtrl,
                  label: 'Nominal setoran',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: PlanoraSpacing.sm),
                Builder(
                  builder: (_) {
                    final addAmt = int.tryParse(
                          _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0;
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: PlanoraColors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Saldo baru ${fixedSnapshot.portfolio.name}',
                            style: PlanoraTypography.caption(
                              color: PlanoraColors.balanceLabel,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            AppFormatters.rupiah(
                              fixedSnapshot.balance + addAmt,
                            ),
                            style: PlanoraTypography.nominalMedium(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: PlanoraSpacing.sm),
                _NoteAndDateRow(
                  noteCtrl: _noteCtrl,
                  selectedDate: _selectedDate,
                  onPickDate: _pickDate,
                  hintText: 'Catatan setoran (opsional)',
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
                        : () => _saveSinglePocketDeposit(fixedSnapshot),
                    style: FilledButton.styleFrom(
                      backgroundColor: PlanoraColors.greenBright,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: Text(_saving ? 'Menyimpan...' : 'Simpan Setoran'),
                  ),
                ),
                ],
              ] else ...[
                // Setor sekaligus ke kantong nominal (Total + Preset + nominal per baris bebas diedit)
                if (nominalSnapshots.isNotEmpty) ...[
                  Builder(
                    builder: (_) {
                      final dash = ref.watch(dashboardDataProvider);
                      final planFull = nominalSnapshots.fold<int>(
                        0,
                        (acc, s) => acc + s.portfolio.monthlyPlan,
                      );
                      final saveLeft = stockOnlySnapshots.isEmpty
                          ? (dash.activePlanTotal - dash.thisMonthDeposit)
                              .clamp(0, dash.activePlanTotal)
                          : (planFull - dash.thisMonthDeposit)
                              .clamp(0, planFull);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RupiahTextField(
                            key: const Key('multi_deposit_total_field'),
                            controller: _totalDepositCtrl,
                            label: 'Total yang mau disetor (bisa diubah bebas)',
                            onChanged: (_) {
                              final nextTotal = int.tryParse(
                                    _totalDepositCtrl.text.replaceAll(
                                      RegExp(r'[^0-9]'),
                                      '',
                                    ),
                                  ) ??
                                  0;
                              setState(() {
                                _distributeTotalToPockets(
                                  nextTotal,
                                  nominalSnapshots,
                                );
                              });
                            },
                          ),
                          const SizedBox(height: PlanoraSpacing.xs),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (saveLeft > 0)
                                ActionChip(
                                  key: const Key('multi_deposit_preset_left'),
                                  label: Text(
                                    'Sisa target ${AppFormatters.rupiah(saveLeft)}',
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _totalDepositCtrl.text =
                                          AppFormatters.number(saveLeft);
                                      _distributeTotalToPockets(
                                        saveLeft,
                                        nominalSnapshots,
                                      );
                                    });
                                  },
                                ),
                              if (planFull > 0)
                                ActionChip(
                                  key: const Key('multi_deposit_preset_full'),
                                  label: const Text('Penuh 1 bln'),
                                  onPressed: () {
                                    setState(() {
                                      _totalDepositCtrl.text =
                                          AppFormatters.number(planFull);
                                      _distributeTotalToPockets(
                                        planFull,
                                        nominalSnapshots,
                                      );
                                    });
                                  },
                                ),
                              ActionChip(
                                key: const Key('multi_deposit_preset_1m'),
                                label: const Text('Rp 1 jt'),
                                onPressed: () {
                                  setState(() {
                                    _totalDepositCtrl.text =
                                        AppFormatters.number(1000000);
                                    _distributeTotalToPockets(
                                      1000000,
                                      nominalSnapshots,
                                    );
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: PlanoraSpacing.sm),
                  Text(
                    'Pembagian per kantong (ketuk angka untuk ubah)',
                    style: PlanoraTypography.caption(
                      color: tokens.inkMuted,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: PlanoraSpacing.xs),
                  PlanoraCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < nominalSnapshots.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                PortfolioDot(
                                  color: Color(
                                    nominalSnapshots[i].portfolio.color,
                                  ),
                                  size: 10,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        nominalSnapshots[i].portfolio.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: PlanoraTypography.cardTitle(
                                          color: tokens.inkPrimary,
                                        ),
                                      ),
                                      Text(
                                        nominalSnapshots[i].hasStockComponent
                                            ? 'Instrumen non-saham · saham dicatat per lot'
                                            : 'Saldo ${AppFormatters.rupiah(nominalSnapshots[i].balance)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: PlanoraTypography.caption(
                                          color: tokens.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 124,
                                  child: TextField(
                                    key: Key(
                                      'multi_deposit_field_${nominalSnapshots[i].portfolio.id}',
                                    ),
                                    controller: _multiDepositCtrls[
                                        nominalSnapshots[i].portfolio.id],
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.right,
                                    onChanged: (_) => setState(
                                      () => _syncTotalFromPockets(
                                        nominalSnapshots,
                                      ),
                                    ),
                                    style: PlanoraTypography.nominalSmall(
                                      color: tokens.inkPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      prefixText: 'Rp ',
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 10,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: PlanoraSpacing.sm),
                  Container(
                    key: const Key('multi_deposit_total_preview'),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: PlanoraColors.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Setoran',
                          style: PlanoraTypography.body(
                            color: PlanoraColors.balanceLabel,
                            weight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          AppFormatters.rupiah(multiTotal),
                          style: PlanoraTypography.nominalMedium(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: PlanoraSpacing.sm),
                  _NoteAndDateRow(
                    noteCtrl: _noteCtrl,
                    selectedDate: _selectedDate,
                    onPickDate: _pickDate,
                    hintText: 'Catatan setoran (opsional)',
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
                          : () => _saveMultiPocketDeposit(nominalSnapshots),
                      style: FilledButton.styleFrom(
                        backgroundColor: PlanoraColors.greenBright,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: Text(
                        _saving ? 'Menyimpan...' : 'Simpan Setoran',
                      ),
                    ),
                  ),
                ],
                if (stockOnlySnapshots.isNotEmpty) ...[
                  if (nominalSnapshots.isNotEmpty)
                    const SizedBox(height: PlanoraSpacing.md),
                  Text(
                    'Kantong Saham (Catat per Lot)',
                    style: PlanoraTypography.caption(
                      color: tokens.inkMuted,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: PlanoraSpacing.xs),
                  PlanoraCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < stockOnlySnapshots.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                PortfolioDot(
                                  color: Color(
                                    stockOnlySnapshots[i].portfolio.color,
                                  ),
                                  size: 10,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        stockOnlySnapshots[i].portfolio.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: PlanoraTypography.cardTitle(
                                          color: tokens.inkPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Saham langsung · 1 lot = 100 lembar',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: PlanoraTypography.caption(
                                          color: tokens.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.tonal(
                                  key: Key(
                                    'multi_deposit_buy_stock_${stockOnlySnapshots[i].portfolio.id}',
                                  ),
                                  onPressed: stockOnlySnapshots[i]
                                              .primaryStockComponent ==
                                          null
                                      ? null
                                      : () => widget.onRequestBuyStock?.call(
                                            stockOnlySnapshots[i]
                                                .primaryStockComponent!
                                                .id,
                                          ),
                                  style: FilledButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  child: const Text('Beli Saham'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ] else ...[
              // --- TAB 0 (BELANJA) & TAB 1 (MASUK) FORM ---
              RupiahTextField(
                key: const Key('quick_record_amount_field'),
                controller: _amountCtrl,
                label: 'Nominal',
              ),
              const SizedBox(height: PlanoraSpacing.sm),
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
                      onSelected: (_) => setState(() {
                        _selectedCategoryId = cat.id;
                        _categoryPickedManually = true;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: PlanoraSpacing.sm),
              _NoteAndDateRow(
                noteCtrl: _noteCtrl,
                selectedDate: _selectedDate,
                onPickDate: _pickDate,
                hintText: _tabIndex == 1
                    ? 'Contoh: Gaji bulanan / Bonus'
                    : 'Contoh: Bensin / Makan siang',
                onNoteChanged: (text) {
                  if (_categoryPickedManually) return;
                  final detected = detectLocalCategoryId(text, filteredCats);
                  if (detected != null && detected != _selectedCategoryId) {
                    setState(() => _selectedCategoryId = detected);
                  }
                },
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
                      : () => _saveCashFlow(
                            type: cfType,
                            filteredCategories: filteredCats,
                          ),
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
                        : (_tabIndex == 0
                            ? 'Simpan Belanja'
                            : 'Simpan Uang Masuk'),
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

class _NoteAndDateRow extends StatelessWidget {
  const _NoteAndDateRow({
    required this.noteCtrl,
    required this.selectedDate,
    required this.onPickDate,
    required this.hintText,
    this.onNoteChanged,
  });

  final TextEditingController noteCtrl;
  final DateTime selectedDate;
  final VoidCallback onPickDate;
  final String hintText;
  final ValueChanged<String>? onNoteChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const Key('quick_record_note_field'),
            controller: noteCtrl,
            onChanged: onNoteChanged,
            decoration: InputDecoration(
              labelText: 'Catatan (opsional)',
              hintText: hintText,
            ),
          ),
        ),
        const SizedBox(width: PlanoraSpacing.xs),
        OutlinedButton.icon(
          onPressed: onPickDate,
          icon: const Icon(Icons.calendar_today_outlined, size: 16),
          label: Text(AppFormatters.shortDate(selectedDate)),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 52),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
        ),
      ],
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
