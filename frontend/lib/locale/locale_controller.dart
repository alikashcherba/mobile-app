import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:brian_app/locale/supported_app_locales.dart';

/// Persists an optional locale override. `null` = follow the phone locale
/// (resolved against [kAppSupportedLocales]; Chinese maps away to fallback).
class LocaleController extends ChangeNotifier {
  static const _prefsKey = 'app_locale_language_tag';

  Locale? _override;

  Locale? get localeOverride => _override;

  /// Effective override only; if `null`, MaterialApp should resolve from the system.
  Locale? get materialLocale => _override;

  Future<void> ensureLoaded() async {
    final prefs = await SharedPreferences.getInstance();
    final tag = prefs.getString(_prefsKey);
    if (tag == null || tag.isEmpty) {
      _override = null;
      return;
    }
    final parsed = _localeFromTag(tag);
    _override = parsed;
  }

  Future<void> setLocaleOverride(Locale? locale) async {
    Locale? next = locale;
    if (next != null && !_isSupported(next)) {
      next = matchLocaleToSupported(next);
    }
    if (_localeEquals(_override, next)) return;
    _override = next;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (next == null) {
      await prefs.remove(_prefsKey);
    } else {
      await prefs.setString(_prefsKey, next.toLanguageTag());
    }
  }

  static bool _localeEquals(Locale? a, Locale? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null) return false;
    return a.languageCode == b.languageCode &&
        (a.countryCode ?? '') == (b.countryCode ?? '');
  }

  static Locale? _localeFromTag(String tag) {
    final parts = tag.split(RegExp('[-_]'));
    if (parts.isEmpty) return null;
    final lang = parts[0].toLowerCase();
    if (lang.isEmpty) return null;
    if (parts.length >= 2) {
      return Locale(lang, parts[1].toUpperCase());
    }
    return Locale(lang);
  }

  static bool _isSupported(Locale locale) {
    return kAppSupportedLocales
        .any((s) => s.languageCode == locale.languageCode);
  }

  /// Picks the closest supported locale for a device locale (skips Chinese → fallback).
  static Locale matchLocaleToSupported(Locale? device) {
    const fallback = Locale('en');
    if (device == null) return fallback;
    final code = device.languageCode.toLowerCase();
    if (code == 'zh') return fallback;
    for (final s in kAppSupportedLocales) {
      if (s.languageCode == code) {
        return Locale(s.languageCode);
      }
    }
    return fallback;
  }

  /// Locale used for display (picker row) when override is null: phone → supported.
  static Locale resolvedForDisplay(Locale platformLocale) {
    return matchLocaleToSupported(platformLocale);
  }

  /// For [MaterialApp.localeListResolutionCallback]: match device prefs, skip Chinese.
  static Locale resolveLocaleList(
    List<Locale>? userLocales,
    Iterable<Locale> supported,
  ) {
    for (final loc in userLocales ?? const <Locale>[]) {
      final low = loc.languageCode.toLowerCase();
      if (low == 'zh') continue;
      for (final s in supported) {
        if (s.languageCode == low) return Locale(s.languageCode);
      }
    }
    return const Locale('en');
  }
}
