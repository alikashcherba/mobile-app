import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:brian_app/theme/app_icons.dart';

/// Та же кубическая кривая, что у стрелки GhostPro → Pro на онбординге (paywall).
Path paywallStyleArrowPath(Offset start, Offset end) {
  final dx = end.dx - start.dx;
  final dy = end.dy - start.dy;
  final path = Path()..moveTo(start.dx, start.dy);
  final cp1 = Offset(
    start.dx + dx * 0.36,
    start.dy + math.max(0, dy * 0.14),
  );
  final cp2 = Offset(
    start.dx + dx * 0.74,
    end.dy - 42,
  );
  path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, end.dx, end.dy);
  return path;
}

/// Угол наконечника [AppIcons.arrowDown] в радианах (как в онбординге paywall).
double paywallArrowHeadRadians(Offset start, Offset end) {
  final dx = end.dx - start.dx;
  final cp2 = Offset(start.dx + dx * 0.74, end.dy - 42);
  return (end - cp2).direction - (math.pi / 2);
}

/// Обводка без наконечника; [drawProgress] 0..1 — по длине пути.
class PaywallStyleArrowPainter extends CustomPainter {
  PaywallStyleArrowPainter({
    required this.start,
    required this.end,
    required this.color,
    this.drawProgress = 1.0,
  });

  final Offset start;
  final Offset end;
  final Color color;
  final double drawProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final path = paywallStyleArrowPath(start, end);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (drawProgress >= 1.0) {
      canvas.drawPath(path, paint);
      return;
    }
    final totalLen =
        path.computeMetrics().fold<double>(0, (s, m) => s + m.length);
    final toDraw = (drawProgress * totalLen).clamp(0.0, totalLen);
    double drawn = 0;
    for (final metric in path.computeMetrics()) {
      final len = metric.length;
      final take = (toDraw - drawn).clamp(0.0, len);
      if (take > 0) canvas.drawPath(metric.extractPath(0, take), paint);
      drawn += len;
      if (drawn >= toDraw) break;
    }
  }

  @override
  bool shouldRepaint(covariant PaywallStyleArrowPainter oldDelegate) {
    return oldDelegate.start != start ||
        oldDelegate.end != end ||
        oldDelegate.color != color ||
        oldDelegate.drawProgress != drawProgress;
  }
}

/// Стрелка в стиле paywall: линия + SVG-наконечник.
class PaywallStyleArrowWithHead extends StatelessWidget {
  const PaywallStyleArrowWithHead({
    super.key,
    required this.width,
    required this.height,
    required this.start,
    required this.end,
    required this.color,
    required this.drawProgress,
  });

  final double width;
  final double height;
  final Offset start;
  final Offset end;
  final Color color;
  final double drawProgress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: PaywallStyleArrowPainter(
                start: start,
                end: end,
                color: color,
                drawProgress: drawProgress,
              ),
            ),
          ),
          Positioned(
            left: end.dx - 10,
            top: end.dy - 10,
            child: IgnorePointer(
              child: Opacity(
                opacity: drawProgress >= 0.92 ? 1.0 : drawProgress.clamp(0.0, 1.0),
                child: Transform.rotate(
                  angle: paywallArrowHeadRadians(start, end),
                  child: SvgPicture.asset(
                    AppIcons.arrowDown,
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
