import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/utils/responsive.dart';

/// Игровая валюта — Aura (награды, ставки, покупки и бусты).
abstract final class AuraCurrency {
  AuraCurrency._();

  /// Максимум цифр в поле ставки (например `9999`).
  static const int maxStakeDigits = 4;
  static const int maxStakeAmount = 9999;

  static int stakeToAura(dynamic raw, {int fallback = 20}) {
    if (raw == null) return fallback;
    if (raw is int) return raw.abs().clamp(0, maxStakeAmount);
    if (raw is num) return raw.abs().toInt().clamp(0, maxStakeAmount);
    final n = int.tryParse(raw.toString().trim());
    return (n ?? fallback).clamp(0, maxStakeAmount);
  }

  /// Ставка в поле создания челленджа: 1…[maxStakeAmount] и не больше [balance].
  static bool isValidStakeInput(String raw, {required int balance}) {
    final text = raw.trim();
    if (text.isEmpty) return false;
    final stake = int.tryParse(text);
    if (stake == null || stake <= 0 || stake > maxStakeAmount) return false;
    return stake <= balance.clamp(0, maxStakeAmount);
  }

  /// Число для компактных мест (шапка, чипы ставки).
  static String formatAmount(int totalAura) {
    return '${totalAura.clamp(0, 1 << 30)}';
  }

  static TextStyle heroDigitStyle({
    required BuildContext context,
    required Color color,
    required double fontSize,
  }) {
    return TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: 1.0,
      letterSpacing: -1.2,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

/// Ввод ставки: только цифры, до [AuraCurrency.maxStakeDigits] и не больше [maxBalance].
class AuraStakeInputFormatter extends TextInputFormatter {
  AuraStakeInputFormatter({required this.maxBalance});

  final int maxBalance;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    if (!RegExp(r'^\d+$').hasMatch(text)) return oldValue;
    if (text.length > AuraCurrency.maxStakeDigits) return oldValue;

    final value = int.tryParse(text);
    if (value == null) return oldValue;
    if (value > AuraCurrency.maxStakeAmount) return oldValue;
    if (value > maxBalance) return oldValue;

    return newValue;
  }
}

/// Число ауры с иконкой огня (компактная подпись в UI).
class AuraAmountLabel extends StatelessWidget {
  const AuraAmountLabel({
    super.key,
    required this.amount,
    this.textStyle,
    this.iconSize,
    this.gap,
  });

  final int amount;
  final TextStyle? textStyle;
  final double? iconSize;
  final double? gap;

  factory AuraAmountLabel.stake(
    dynamic raw, {
    Key? key,
    TextStyle? textStyle,
    double? iconSize,
    double? gap,
  }) {
    return AuraAmountLabel(
      key: key,
      amount: AuraCurrency.stakeToAura(raw),
      textStyle: textStyle,
      iconSize: iconSize,
      gap: gap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolvedIconSize = iconSize ?? 15.sp(context);
    final resolvedGap = gap ?? 4.w(context);
    final resolvedTextStyle = textStyle ??
        TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: 16.sp(context),
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: -0.3,
        );
    final resolvedIconColor =
        resolvedTextStyle.color ?? Theme.of(context).textTheme.bodyMedium?.color;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSvgIcon(
          path: AppIcons.flame,
          size: resolvedIconSize,
          color: resolvedIconColor,
        ),
        SizedBox(width: resolvedGap),
        Text(
          AuraCurrency.formatAmount(amount),
          style: resolvedTextStyle,
        ),
      ],
    );
  }
}
