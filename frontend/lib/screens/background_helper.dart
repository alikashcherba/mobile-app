import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';

class AppBackground {
  static const Color backgroundColor = Color(0xFF111111);

  static Color bg(BuildContext context) => context.colors.background;

  static BoxDecoration mainGradient() {
    return const BoxDecoration(
      color: Color(0xFF111111),
    );
  }

  static BoxDecoration mainGradientThemed(BuildContext context) {
    return BoxDecoration(
      color: context.colors.background,
    );
  }

  static BoxDecoration diagonalGradient() {
    return const BoxDecoration(
      color: Color(0xFF111111),
    );
  }

  static Widget diagonalGradientWithBlur({required Widget child}) {
    return Container(
      decoration: diagonalGradient(),
      child: child,
    );
  }

  static Widget diagonalGradientThemedWithBlur(
      BuildContext context, {required Widget child}) {
    return Container(
      decoration: mainGradientThemed(context),
      child: child,
    );
  }

  static List<BoxShadow> genericShadow() {
    return [];
  }
}
