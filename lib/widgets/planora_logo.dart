import 'package:material_ui/material_ui.dart';

enum PlanoraLogoVariant { tile, onDark, onLight, mono }

/// Logo Monogram Planora — Tangga Tujuan (3 tangga lengkung halus, viewBox 64x64).
class PlanoraLogo extends StatelessWidget {
  const PlanoraLogo({
    super.key,
    this.size = 64,
    this.showTile = true,
    this.variant,
    this.monoColor,
    this.step1Progress = 1.0,
    this.step2Progress = 1.0,
    this.step3Progress = 1.0,
  });

  final double size;
  final bool showTile;
  final PlanoraLogoVariant? variant;
  final Color? monoColor;

  /// Progres animasi 0..1 untuk masing-masing anak tangga (digunakan di Splash).
  final double step1Progress;
  final double step2Progress;
  final double step3Progress;

  @override
  Widget build(BuildContext context) {
    final effectiveVariant = variant ??
        (showTile ? PlanoraLogoVariant.tile : PlanoraLogoVariant.onDark);
    return Semantics(
      label: 'Logo Planora',
      child: CustomPaint(
        size: Size.square(size),
        painter: _PlanoraLogoPainter(
          variant: effectiveVariant,
          monoColor: monoColor ?? const Color(0xFF132A20),
          step1Progress: step1Progress.clamp(0.0, 1.0),
          step2Progress: step2Progress.clamp(0.0, 1.0),
          step3Progress: step3Progress.clamp(0.0, 1.0),
        ),
      ),
    );
  }
}

class _PlanoraLogoPainter extends CustomPainter {
  const _PlanoraLogoPainter({
    required this.variant,
    required this.monoColor,
    required this.step1Progress,
    required this.step2Progress,
    required this.step3Progress,
  });

  final PlanoraLogoVariant variant;
  final Color monoColor;
  final double step1Progress;
  final double step2Progress;
  final double step3Progress;

  static const Color _step1Gold = Color(0xFFC98A1B);
  static const Color _step2GoldHi = Color(0xFFE6AE43);
  static const Color _step3OnDark = Color(0xFF34D399);
  static const Color _step3OnLight = Color(0xFF0E5F43);
  static const Color _tileBg = Color(0xFF0B4A34);

  /// Membuat bentuk anak tangga dengan sudut kiri-atas & kanan-bawah membulat 6 unit
  /// (ekivalen persis dengan path SVG viewBox 0 0 64 64).
  Path _curvedStepPath({
    required double left,
    required double top,
    required double right,
    required double bottom,
    double radius = 6.0,
  }) {
    return Path()
      ..addRRect(
        RRect.fromLTRBAndCorners(
          left,
          top,
          right,
          bottom,
          topLeft: Radius.circular(radius),
          bottomRight: Radius.circular(radius),
        ),
      );
  }

  void _drawStep(
    Canvas canvas, {
    required double left,
    required double top,
    required double right,
    required double bottom,
    required Color color,
    required double progress,
  }) {
    if (progress <= 0) return;
    final dy = (1.0 - progress) * 10.0;
    canvas.save();
    canvas.translate(0, dy);
    canvas.drawPath(
      _curvedStepPath(left: left, top: top, right: right, bottom: bottom),
      Paint()..color = color.withValues(alpha: color.a * progress),
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    canvas.save();
    canvas.scale(s, s);

    if (variant == PlanoraLogoVariant.tile) {
      final tileRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 64, 64),
        const Radius.circular(14.5),
      );
      canvas.drawRRect(tileRect, Paint()..color = _tileBg);
    }

    final isMono = variant == PlanoraLogoVariant.mono;
    final c1 = isMono ? monoColor : _step1Gold;
    final c2 = isMono ? monoColor : _step2GoldHi;
    final c3 = switch (variant) {
      PlanoraLogoVariant.tile || PlanoraLogoVariant.onDark => _step3OnDark,
      PlanoraLogoVariant.onLight => _step3OnLight,
      PlanoraLogoVariant.mono => monoColor,
    };

    // Tangga 1: x=12..24, y=39..52
    _drawStep(
      canvas,
      left: 12,
      top: 39,
      right: 24,
      bottom: 52,
      color: c1,
      progress: step1Progress,
    );
    // Tangga 2: x=26..38, y=26..52
    _drawStep(
      canvas,
      left: 26,
      top: 26,
      right: 38,
      bottom: 52,
      color: c2,
      progress: step2Progress,
    );
    // Tangga 3: x=40..52, y=12..52
    _drawStep(
      canvas,
      left: 40,
      top: 12,
      right: 52,
      bottom: 52,
      color: c3,
      progress: step3Progress,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PlanoraLogoPainter oldDelegate) =>
      oldDelegate.variant != variant ||
      oldDelegate.monoColor != monoColor ||
      oldDelegate.step1Progress != step1Progress ||
      oldDelegate.step2Progress != step2Progress ||
      oldDelegate.step3Progress != step3Progress;
}
