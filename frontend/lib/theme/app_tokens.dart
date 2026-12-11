import 'package:flutter/material.dart';

/// Design tokens for consistent spacing, radius, and animation durations.
/// Apple-style minimalism: unified values across the app.
class AppTokens {
  AppTokens._();

  // --- Spacing (padding / margin) ---
  static const double spacing4 = 4.0;
  static const double spacing8 = 8.0;
  static const double spacing12 = 12.0;
  static const double spacing16 = 16.0;
  static const double spacing20 = 20.0;
  static const double spacing24 = 24.0;
  static const double spacing32 = 32.0;

  static const EdgeInsets padding4 = EdgeInsets.all(spacing4);
  static const EdgeInsets padding8 = EdgeInsets.all(spacing8);
  static const EdgeInsets padding12 = EdgeInsets.all(spacing12);
  static const EdgeInsets padding16 = EdgeInsets.all(spacing16);
  static const EdgeInsets padding20 = EdgeInsets.all(spacing20);
  static const EdgeInsets padding24 = EdgeInsets.all(spacing24);
  static const EdgeInsets padding32 = EdgeInsets.all(spacing32);

  // --- Border radius ---
  static const double radius8 = 8.0;
  static const double radius12 = 12.0;
  static const double radius16 = 16.0;
  static const double radius20 = 20.0;
  static const double radius24 = 24.0;
  static const double screenCornerRadius = radius24;
  static const double popupCornerRadius = screenCornerRadius;

  /// Капсула для широких кнопок с текстом (~54–56 pt высоты).
  static const double radius28 = 28.0;

  /// Скругление полей ввода везде, кроме поиска в шапке Home ([homeHeaderSearchFieldBorderRadius]).
  /// Не [radius24]: при высоте ~48 pt полный радиус даёт «капсулу»; нужен скруглённый прямоугольник.
  static const double inputFieldRadius = radius12;

  static BorderRadius get inputFieldBorderRadius =>
      BorderRadius.circular(inputFieldRadius);

  /// Только поиск в шапке главного экрана (низкая высота ~36 pt — капсула/овал).
  static const double homeHeaderSearchFieldRadius = radius24;

  static BorderRadius get homeHeaderSearchFieldBorderRadius =>
      BorderRadius.circular(homeHeaderSearchFieldRadius);

  /// Цветные кнопки с текстом во всю ширину: овал / капсула ([radius28] при высоте ~56 pt).
  static const double buttonRadius = radius28;

  static BorderRadius get buttonBorderRadius =>
      BorderRadius.circular(buttonRadius);

  static BorderRadius get borderRadius8 => BorderRadius.circular(radius8);
  static BorderRadius get borderRadius12 => BorderRadius.circular(radius12);
  static BorderRadius get borderRadius16 => BorderRadius.circular(radius16);
  static BorderRadius get borderRadius20 => BorderRadius.circular(radius20);
  static BorderRadius get borderRadius24 => BorderRadius.circular(radius24);
  static BorderRadius get popupBorderRadius =>
      BorderRadius.circular(popupCornerRadius);

  static BorderRadius get borderRadiusVertical20 =>
      const BorderRadius.vertical(top: Radius.circular(radius20));

  // --- Animation durations ---
  static const Duration duration220 = Duration(milliseconds: 220);
  static const Duration duration280 = Duration(milliseconds: 280);
  static const Duration duration320 = Duration(milliseconds: 320);
  static const Duration duration400 = Duration(milliseconds: 400);
  static const Duration duration520 = Duration(milliseconds: 520);
  static const Duration duration700 = Duration(milliseconds: 700);

  // Popup / sheet
  static const Duration popupForward = duration280;
  static const Duration popupReverse = duration400;
  static const Duration slideForward = duration320;
  static const Duration slideReverse = duration280;
  static const Duration dockForward = Duration(milliseconds: 720);
  static const Duration dockReverse = Duration(milliseconds: 480);
  static const Duration menuBlur = duration320;
  static const Duration listStaggerStep = Duration(milliseconds: 45);
  static const Duration listStaggerDuration = duration400;
  /// Тактильный scale (BouncyInkWell, CircleButton и т.д.): ~300 ms+ — плавный цикл без рывков.
  static const Duration tapFeedback = Duration(milliseconds: 320);
  static const Duration pageFade = duration700;

  /// Овальные CTA (создание челленджа, кошелёк, аккаунт, онбординг): пока не всё заполнено — 50 % непрозрачности [primary].
  static const double ovalPrimaryMutedAlpha = 0.5;

  static Color ovalPrimaryButtonFill(Color primary, bool ready) =>
      ready ? primary : primary.withValues(alpha: ovalPrimaryMutedAlpha);
}
