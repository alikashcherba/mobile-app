import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Белая волна от кнопки лайка (карточка в списке или шапка развёрнутого челленджа).
class ChallengeHeartRipplePainter extends CustomPainter {
  ChallengeHeartRipplePainter({
    required this.progress,
    required this.origin,
  });

  final double progress;
  final Offset origin;

  static const Color _rippleColor = Color(0xFFFFFFFF);

  static double _maxRadius(Size size, Offset center) {
    final corners = <Offset>[
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    return corners.map((c) => (c - center).distance).reduce(math.max);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final center = Offset(origin.dx * size.width, origin.dy * size.height);
    final maxR = _maxRadius(size, center);
    final currentRadius = maxR * progress;

    final opacityFactor =
        (progress < 0.3 ? (progress / 0.3) : (1.0 - (progress - 0.3) / 0.7))
            .clamp(0.0, 1.0);
    final baseOpacity = 0.18 * opacityFactor;

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          _rippleColor.withValues(alpha: baseOpacity),
          _rippleColor.withValues(alpha: baseOpacity * 0.4),
          _rippleColor.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.7, 1.0],
      ).createShader(Rect.fromCircle(
        center: center,
        radius: currentRadius.clamp(0.1, double.infinity),
      ))
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, currentRadius, paint);

    final ringPaint = Paint()
      ..color = _rippleColor.withValues(alpha: baseOpacity * 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0);

    canvas.drawCircle(center, currentRadius, ringPaint);
  }

  @override
  bool shouldRepaint(ChallengeHeartRipplePainter old) =>
      old.progress != progress || old.origin != origin;
}

/// Рисует волну в координатах [areaKey] поверх [stackOverlaySlot].
class ChallengeHeartRippleOverlayAlign extends StatelessWidget {
  const ChallengeHeartRippleOverlayAlign({
    super.key,
    required this.areaKey,
    required this.progress,
    required this.origin,
  });

  final GlobalKey areaKey;
  final double progress;
  final Offset origin;

  @override
  Widget build(BuildContext context) {
    final areaContext = areaKey.currentContext;
    if (areaContext == null || progress <= 0) {
      return const SizedBox.shrink();
    }

    final areaBox = areaContext.findRenderObject() as RenderBox?;
    final overlayBox = context.findRenderObject() as RenderBox?;
    if (areaBox == null ||
        !areaBox.hasSize ||
        overlayBox == null ||
        !overlayBox.hasSize) {
      return const SizedBox.shrink();
    }

    final topLeft = areaBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final size = areaBox.size;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: topLeft.dx,
          top: topLeft.dy,
          width: size.width,
          height: size.height,
          child: ClipRect(
            child: CustomPaint(
              size: size,
              painter: ChallengeHeartRipplePainter(
                progress: progress,
                origin: origin,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Нормализованный центр [buttonContext] внутри области [areaKey].
Offset challengeHeartRippleOrigin({
  required BuildContext buttonContext,
  required GlobalKey areaKey,
  Offset fallback = const Offset(0.88, 0.15),
}) {
  try {
    final btnBox = buttonContext.findRenderObject() as RenderBox?;
    final areaBox = areaKey.currentContext?.findRenderObject() as RenderBox?;
    if (btnBox == null || areaBox == null || !areaBox.hasSize) {
      return fallback;
    }
    final btnCenter = btnBox.size.center(Offset.zero);
    final globalCenter = btnBox.localToGlobal(btnCenter);
    final areaTopLeft = areaBox.localToGlobal(Offset.zero);
    final local = globalCenter - areaTopLeft;
    return Offset(
      (local.dx / areaBox.size.width).clamp(0.0, 1.0),
      (local.dy / areaBox.size.height).clamp(0.0, 1.0),
    );
  } catch (_) {
    return fallback;
  }
}
