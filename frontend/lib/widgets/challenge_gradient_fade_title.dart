import 'package:flutter/material.dart';

/// Однострочный заголовок челленджа: справа плавно уходит в цвет фона.
class ChallengeGradientFadeTitle extends StatelessWidget {
  const ChallengeGradientFadeTitle({
    super.key,
    required this.title,
    required this.gradientColors,
    required this.style,
    this.fadeStop = 0.48,
  });

  final String title;
  final List<Color> gradientColors;
  final TextStyle style;
  final double fadeStop;

  @override
  Widget build(BuildContext context) {
    final end = gradientColors.length > 1 ? gradientColors[1] : gradientColors.first;
    final fadeEnd = Color.lerp(gradientColors.first, end, 0.7)!.withValues(alpha: 0);

    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (Rect bounds) {
        return LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.white,
            Colors.white,
            fadeEnd,
          ],
          stops: [0.0, fadeStop, 1.0],
        ).createShader(bounds);
      },
      child: Text(
        title,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.clip,
        style: style,
      ),
    );
  }
}
