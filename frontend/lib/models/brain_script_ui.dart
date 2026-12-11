import 'package:flutter/material.dart';

/// Одна быстрая подсказка над полем ввода в чате BrAIn.
class BrainChipOption {
  const BrainChipOption({
    required this.label,
    required this.sendValue,
    this.backgroundColor,
    this.labelColor,
    this.fullWidth = false,
  });

  final String label;
  final String sendValue;
  final Color? backgroundColor;
  final Color? labelColor;

  /// В одной строке быстрых ответов — равная доля ширины (1/3 для тройки превью).
  final bool fullWidth;
}
