import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/utils/responsive.dart';

/// Индикатор ожидания ответа BrAIn: три точки волной + переливающийся градиент.
class BrainTypingDotsIndicator extends StatefulWidget {
  const BrainTypingDotsIndicator({super.key});

  @override
  State<BrainTypingDotsIndicator> createState() =>
      _BrainTypingDotsIndicatorState();
}

class _BrainTypingDotsIndicatorState extends State<BrainTypingDotsIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dotSize = 7.0.w(context);
    final gap = 5.0.w(context);
    final bounce = 5.0.h(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final shimmerShift = (t * 2.0 - 1.0) * 1.4;

        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(shimmerShift - 1.0, 0),
              end: Alignment(shimmerShift + 1.0, 0),
              colors: [
                c.primary,
                c.textSecondary,
                c.primary.withValues(alpha: 0.55),
                c.textSecondary,
                c.primary,
              ],
              stops: const [0.0, 0.28, 0.5, 0.72, 1.0],
            ).createShader(bounds);
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List<Widget>.generate(3, (i) {
              final phase = i * (2 * math.pi / 3);
              final wave = math.sin(t * math.pi * 2 + phase);
              final y = -bounce * wave;

              return Padding(
                padding: EdgeInsets.only(right: i < 2 ? gap : 0),
                child: Transform.translate(
                  offset: Offset(0, y),
                  child: Container(
                    width: dotSize,
                    height: dotSize,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
