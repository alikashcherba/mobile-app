import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';

/// Привидение в круглой кнопке (навбар, вложения в чате): мягкая тень [AppColors.textPrimary].
class GhostButtonIcon extends StatelessWidget {
  const GhostButtonIcon({
    super.key,
    this.flipX = false,
    this.fit = BoxFit.contain,
  });

  final bool flipX;
  final BoxFit fit;

  static const _asset = 'assets/images/ghost.png';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final image = Image.asset(_asset, fit: fit);
    final ghost = flipX
        ? Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
            child: image,
          )
        : image;

    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Transform.translate(
          offset: const Offset(0, 2),
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: 6,
              sigmaY: 6,
              tileMode: TileMode.decal,
            ),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                c.textPrimary.withValues(alpha: c.isDark ? 0.45 : 0.30),
                BlendMode.srcIn,
              ),
              child: ghost,
            ),
          ),
        ),
        ghost,
      ],
    );
  }
}
