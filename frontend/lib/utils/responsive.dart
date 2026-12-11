import 'package:flutter/widgets.dart';

/// Adaptive responsive layout: base design is 390×844 (iPhone 14-size).
///
/// .w() → scales by screen WIDTH  (horizontal padding, sizes)
/// .h() → scales by available HEIGHT (vertical padding, sizes)
/// .sp() → scales by WIDTH with tighter clamp (text stays readable on all phones)
///
/// Both w/h are clamped to [0.82, 1.12] so the UI never becomes extreme on
/// very small (360px) or very large (480px) phones.
class Responsive {
  static const double baseWidth = 390.0;
  static const double baseHeight = 844.0;

  static Size _size(BuildContext context) => MediaQuery.sizeOf(context);
  static EdgeInsets _padding(BuildContext context) =>
      MediaQuery.paddingOf(context);

  /// Width-based scale factor, clamped.
  static double wScale(BuildContext context) {
    return (_size(context).width / baseWidth).clamp(0.82, 1.12);
  }

  /// Height-based scale factor (uses available height after safe-area), clamped.
  static double hScale(BuildContext context) {
    final size = _size(context);
    final pad = _padding(context);
    final availH = size.height - pad.top - pad.bottom;
    return (availH / baseHeight).clamp(0.82, 1.12);
  }

  /// Unified scale (min of w/h) — kept for legacy use in onboarding layout.
  static double scale(BuildContext context) {
    final ws = wScale(context);
    final hs = hScale(context);
    return ws < hs ? ws : hs;
  }

  /// Horizontal value: scales strictly by screen width.
  static double w(BuildContext context, double value) =>
      value * wScale(context);

  /// Vertical value: scales strictly by available screen height.
  static double h(BuildContext context, double value) =>
      value * hScale(context);

  /// Font size: width-based scale with a tighter clamp so text is never extreme.
  static double sp(BuildContext context, double value) {
    final ratio = (_size(context).width / baseWidth).clamp(0.85, 1.08);
    return value * ratio;
  }

  /// Крупное привидение (welcome / онбординг / пустые табы / архив) — одна метрика с первым экраном.
  static double ghostHeroHeight(BuildContext context) => h(context, 200);
}

extension ResponsiveNum on num {
  double w(BuildContext context) => Responsive.w(context, toDouble());
  double h(BuildContext context) => Responsive.h(context, toDouble());
  double sp(BuildContext context) => Responsive.sp(context, toDouble());
}
