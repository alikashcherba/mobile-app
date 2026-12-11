import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:brian_app/theme/app_colors.dart';

class ThemeProvider extends ChangeNotifier {
  static const _prefsPrimaryKey = 'app_primary_seed_argb';

  /// Текущий режим темы приложения (по умолчанию — как в системе).
  ThemeMode _themeMode = ThemeMode.system;

  /// Текущая системная яркость, чтобы корректно считать isDark в режиме system.
  Brightness _systemBrightness = Brightness.light;

  /// Пока true — сплеш ещё виден; тёмная тема не применяется (сплеш всегда светлый).
  bool _splashVisible = true;

  Color _primarySeed = kAppPrimarySeed;

  ThemeMode get themeMode => _themeMode;

  Color get primarySeed => _primarySeed;

  /// Возвращает, тёмная ли сейчас тема с учётом системной.
  /// До скрытия сплеша всегда false, чтобы сплеш и первый кадр были светлыми.
  bool get isDark {
    if (_splashVisible) return false;
    if (_themeMode == ThemeMode.system) {
      return _systemBrightness == Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }

  /// Загрузка сохранённого primary до [runApp] — чтобы первая отрисовка сразу с выбранным акцентом.
  Future<void> ensureLoaded() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getInt(_prefsPrimaryKey);
    if (raw != null) {
      final loaded = Color(raw);
      if ((loaded.toARGB32() >> 24) & 0xff != 0) {
        _primarySeed = loaded;
      }
    }
  }

  /// Вызвать после скрытия нативного сплеша — с этого момента применяется выбранная тема.
  void setSplashRemoved() {
    if (!_splashVisible) return;
    _splashVisible = false;
    notifyListeners();
  }

  /// Обновляем информацию о системной теме (из `MediaQuery.platformBrightnessOf`).
  void updateSystemBrightness(Brightness brightness) {
    if (_systemBrightness == brightness) return;
    _systemBrightness = brightness;
    notifyListeners();
  }

  /// Переключатель только между Light/Dark (system остаётся для первого запуска).
  void toggleTheme() {
    if (_themeMode == ThemeMode.dark) {
      _themeMode = ThemeMode.light;
    } else {
      _themeMode = ThemeMode.dark;
    }
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
  }

  Future<void> setPrimarySeed(Color color) async {
    if (color == _primarySeed) return;
    _primarySeed = color;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefsPrimaryKey, color.toARGB32());
  }
}
