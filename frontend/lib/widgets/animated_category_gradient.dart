import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:brian_app/theme/app_tokens.dart';

/// Оттенок на линии между двумя опорными цветами категории [0..1].
Color categoryShadeBetweenAnchors(List<Color> anchors, double t) {
  return Color.lerp(anchors[0], anchors[1], t.clamp(0.0, 1.0))!;
}

/// Крупные и мелкие сильно размытые круги: оттенки только вдоль пары категории,
/// анимация зациклена (все фазы — целые кратные \(2\pi t\)).
class CategoryBlobGradientPainter extends CustomPainter {
  CategoryBlobGradientPainter({
    required this.animation,
    required this.anchorColors,
    required this.phaseIndex,
    this.borderRadius = AppTokens.radius20,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final List<Color> anchorColors;
  final int phaseIndex;
  final double borderRadius;

  static const double _blurLarge = 32;
  static const double _blurSmall = 26;

  /// Якорь, размер, дрейф (целые гармоники [tau]), оттенок по A→B.
  /// tau = 2π·t, t∈[0,1] ⇒ t=0 и t=1 дают одно и то же.
  static const List<
      ({
        double ax,
        double ay,
        bool large,
        double radMul,
        double dxa,
        double dya,
        int n1,
        int n2,
        int m1,
        int m2,
        double shadeCenter,
        double shadeOsc,
        int shadeN,
        int rN,
      })> _blobs = [
    (
      ax: 0.48,
      ay: 0.50,
      large: true,
      radMul: 0.92,
      dxa: 0.18,
      dya: 0.15,
      n1: 1,
      n2: 2,
      m1: 1,
      m2: 3,
      shadeCenter: 0.40,
      shadeOsc: 0.10,
      shadeN: 1,
      rN: 1,
    ),
    (
      ax: 0.18,
      ay: 0.72,
      large: true,
      radMul: 0.78,
      dxa: 0.22,
      dya: 0.17,
      n1: 2,
      n2: 1,
      m1: 2,
      m2: 1,
      shadeCenter: 0.62,
      shadeOsc: 0.09,
      shadeN: 2,
      rN: 2,
    ),
    (
      ax: 0.82,
      ay: 0.30,
      large: true,
      radMul: 0.82,
      dxa: 0.17,
      dya: 0.20,
      n1: 1,
      n2: 3,
      m1: 3,
      m2: 2,
      shadeCenter: 0.28,
      shadeOsc: 0.11,
      shadeN: 1,
      rN: 1,
    ),
    (
      ax: 0.72,
      ay: 0.78,
      large: false,
      radMul: 0.38,
      dxa: 0.13,
      dya: 0.11,
      n1: 3,
      n2: 2,
      m1: 1,
      m2: 4,
      shadeCenter: 0.72,
      shadeOsc: 0.08,
      shadeN: 3,
      rN: 2,
    ),
    (
      ax: 0.28,
      ay: 0.22,
      large: false,
      radMul: 0.34,
      dxa: 0.15,
      dya: 0.10,
      n1: 2,
      n2: 3,
      m1: 2,
      m2: 3,
      shadeCenter: 0.22,
      shadeOsc: 0.07,
      shadeN: 2,
      rN: 3,
    ),
    (
      ax: 0.52,
      ay: 0.12,
      large: false,
      radMul: 0.30,
      dxa: 0.10,
      dya: 0.14,
      n1: 1,
      n2: 2,
      m1: 4,
      m2: 1,
      shadeCenter: 0.52,
      shadeOsc: 0.09,
      shadeN: 1,
      rN: 1,
    ),
    (
      ax: 0.10,
      ay: 0.48,
      large: false,
      radMul: 0.36,
      dxa: 0.12,
      dya: 0.12,
      n1: 3,
      n2: 1,
      m1: 2,
      m2: 2,
      shadeCenter: 0.85,
      shadeOsc: 0.06,
      shadeN: 2,
      rN: 2,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final tau = t * math.pi * 2;
    final g = phaseIndex * 1.618033988749895;
    final w = size.width;
    final h = size.height;
    final short = math.min(w, h);
    final long = math.max(w, h);

    final rect = Offset.zero & size;
    final rrect =
        RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));
    canvas.clipRRect(rrect);

    final base = Color.lerp(anchorColors[0], anchorColors[1], 0.42)!;
    canvas.drawRect(rect, Paint()..color = base);

    canvas.saveLayer(rect, Paint());

    for (var i = 0; i < _blobs.length; i++) {
      final b = _blobs[i];
      final fi = i.toDouble();

      final p0 = g + fi * 0.91 + b.ax * 2.3 + b.ay * 1.9;
      final p1 = g * 0.73 + fi * 1.21 + b.n1 * 0.37;
      final q0 = g * 1.09 + fi * 0.67 + b.m1 * 0.29;
      final q1 = g * 0.51 + fi * 1.03 + b.m2 * 0.41;

      final ox = (b.ax +
              b.dxa * math.sin(tau * b.n1 + p0) +
              b.dya * 0.35 * math.sin(tau * b.n2 + p1))
          .clamp(0.02, 0.98);
      final oy = (b.ay +
              b.dya * math.cos(tau * b.m1 + q0) +
              b.dxa * 0.32 * math.cos(tau * b.m2 + q1))
          .clamp(0.02, 0.98);

      final cx = w * ox;
      final cy = h * oy;

      final breathe =
          0.5 + 0.5 * math.sin(tau * b.rN + p0 * 0.31 + fi * 0.44);
      final rBase = b.large ? long * 0.48 * b.radMul : short * 0.42 * b.radMul;
      final r = rBase * (0.92 + 0.08 * breathe);

      final shadeT = (b.shadeCenter +
              b.shadeOsc * math.sin(tau * b.shadeN + g * 0.42 + fi * 0.88))
          .clamp(0.06, 0.94);
      final centerC = categoryShadeBetweenAnchors(anchorColors, shadeT);

      final blur = b.large ? _blurLarge : _blurSmall;
      final aCore = b.large ? 0.55 : 0.42;

      final shader = RadialGradient(
        colors: [
          centerC.withValues(alpha: aCore),
          centerC.withValues(alpha: aCore * 0.55),
          centerC.withValues(alpha: aCore * 0.22),
          centerC.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.18, 0.42, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r));

      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..shader = shader
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur)
          ..blendMode = BlendMode.plus,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CategoryBlobGradientPainter oldDelegate) {
    if (oldDelegate.animation != animation ||
        oldDelegate.phaseIndex != phaseIndex ||
        oldDelegate.borderRadius != borderRadius) {
      return true;
    }
    if (oldDelegate.anchorColors.length != anchorColors.length) {
      return true;
    }
    for (var i = 0; i < anchorColors.length; i++) {
      if (oldDelegate.anchorColors[i] != anchorColors[i]) return true;
    }
    return false;
  }
}
