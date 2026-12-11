import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/utils/challenge_narrative.dart';
import 'package:brian_app/utils/responsive.dart';

/// Нарратив в одной паре кавычек, по центру доступной области, градиент по всему блоку.
class ChallengeNarrativeLines extends StatefulWidget {
  const ChallengeNarrativeLines({
    super.key,
    required this.challenge,
    required this.c,
  });

  final Map<String, dynamic> challenge;
  final AppColors c;

  @override
  State<ChallengeNarrativeLines> createState() => _ChallengeNarrativeLinesState();
}

class _ChallengeNarrativeLinesState extends State<ChallengeNarrativeLines>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final templateStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: 16.sp(context),
      fontWeight: FontWeight.w500,
      height: 1.58,
      letterSpacing: 0.1,
      color: Colors.white,
    );
    final valueStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: 16.sp(context),
      fontWeight: FontWeight.w800,
      height: 1.58,
      letterSpacing: 0.06,
      color: Colors.white,
    );

    final body = buildChallengeNarrativeBodySpans(
      widget.challenge,
      templateStyle: templateStyle,
      valueStyle: valueStyle,
    );

    if (body.isEmpty) return const SizedBox.shrink();

    final primary = widget.c.textPrimary;
    final secondary = widget.c.textSecondary;

    final quotedChildren = <InlineSpan>[
      TextSpan(text: '\u201C', style: templateStyle),
      ...body,
      TextSpan(text: '\u201D', style: templateStyle),
    ];

    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, _) {
        final t = _shimmer.value;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            final wave = t % 1.0;
            final dx = math.cos(wave * math.pi * 2) * 0.55;
            final dy = math.sin(wave * math.pi * 2) * 0.35;
            return LinearGradient(
              begin: Alignment(dx, dy),
              end: Alignment(-dx * 0.85, -dy * 0.85),
              colors: [
                primary,
                secondary,
                primary,
              ],
              stops: const [0.0, 0.5, 1.0],
            ).createShader(bounds);
          },
          child: Text.rich(
            TextSpan(children: quotedChildren),
            textAlign: TextAlign.center,
          ),
        );
      },
    );
  }
}
