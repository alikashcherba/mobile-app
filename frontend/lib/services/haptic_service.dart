import 'package:flutter/services.dart';

/// Сервис виброотклика. Вызов [feedback] даёт тактильный отклик, если вибрация включена в настройках.
class HapticService {
  HapticService._();
  static final HapticService instance = HapticService._();

  bool _enabled = true;

  bool get enabled => _enabled;

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
  }

  void toggle() {
    _enabled = !_enabled;
  }

  /// Минимальный отклик (выбор, скролл, кнопки).
  void selectionClick() {
    if (!_enabled) return;
    HapticFeedback.selectionClick();
  }

  /// Минимальный отклик (то же, что selectionClick).
  void lightImpact() {
    if (!_enabled) return;
    HapticFeedback.selectionClick();
  }

  /// Минимальный отклик (то же, что selectionClick).
  void mediumImpact() {
    if (!_enabled) return;
    HapticFeedback.selectionClick();
  }
}
