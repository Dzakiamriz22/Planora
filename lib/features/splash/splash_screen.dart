import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planora/core/theme/planora_colors.dart';
import 'package:planora/data/repositories/settings_repository.dart';
import 'package:planora/widgets/planora_logo.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _totalMs = 1900;
  static const Curve _glideCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  late final AnimationController _controller;
  bool _navigated = false;
  bool? _firstRun;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    );
    _boot();
  }

  Future<void> _boot() async {
    final settingsFuture = ref.read(settingsRepositoryProvider).getSettings();
    final animFuture = _controller.forward().orCancel.catchError((_) {});

    final settings = await settingsFuture;
    _firstRun = !settings.onboardingDone;
    await animFuture;

    _goNext();
  }

  Future<void> _skip() async {
    if (_navigated) return;
    if (_firstRun == null) {
      final settings = await ref.read(settingsRepositoryProvider).getSettings();
      _firstRun = !settings.onboardingDone;
    }
    _goNext();
  }

  void _goNext() {
    if (!mounted || _navigated) return;
    _navigated = true;
    context.go((_firstRun ?? false) ? '/onboarding' : '/home');
  }

  double _segment(double t, int startMs, int durationMs) {
    final start = startMs / _totalMs;
    final end = (startMs + durationMs) / _totalMs;
    if (t <= start) return 0.0;
    if (t >= end) return 1.0;
    return _glideCurve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _controller.duration!.inMilliseconds > 200) {
      _controller.duration = const Duration(milliseconds: 120);
    }

    return Scaffold(
      backgroundColor: PlanoraColors.primary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 14, 28, 32),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = reduceMotion ? 1.0 : _controller.value;

              // Staggered glide-in persis sesuai spesifikasi prototipe:
              // 120ms, 260ms, 400ms (tangga 1-3); 560ms (wordmark); 700ms (sub); 860ms (foot)
              final s1 = _segment(t, 120, 460);
              final s2 = _segment(t, 260, 460);
              final s3 = _segment(t, 400, 500);
              final wordP = _segment(t, 560, 460);
              final subP = _segment(t, 700, 420);
              final footP = _segment(t, 860, 380);

              return Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      key: const Key('splash_skip_button'),
                      onPressed: _skip,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white.withValues(alpha: 0.72),
                        minimumSize: const Size(48, 48),
                        textStyle: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Lewati'),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PlanoraLogo(
                        size: 64,
                        variant: PlanoraLogoVariant.onDark,
                        step1Progress: s1,
                        step2Progress: s2,
                        step3Progress: s3,
                      ),
                      const SizedBox(height: 18),
                      Opacity(
                        opacity: wordP,
                        child: Transform.translate(
                          offset: Offset(0, (1.0 - wordP) * 10),
                          child: const Text(
                            'Planora',
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 29,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -1.0,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Opacity(
                        opacity: subP,
                        child: Transform.translate(
                          offset: Offset(0, (1.0 - subP) * 8),
                          child: Text(
                            'Atur uang & tabungan jadi lebih tenang',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Opacity(
                    opacity: footP,
                    child: Text(
                      'Tersimpan aman di HP-mu · Tanpa internet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.54),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
