import 'package:flutter/material.dart';

/// All widely used living languages with flags. Alphabetically sorted by language code.
const List<Locale> kAppSupportedLocales = [
  Locale('ar'),
  Locale('bn'),
  Locale('de'),
  Locale('en'),
  Locale('es'),
  Locale('fr'),
  Locale('hi'),
  Locale('it'),
  Locale('ja'),
  Locale('ka'),
  Locale('ko'),
  Locale('nl'),
  Locale('pl'),
  Locale('pt'),
  Locale('ru'),
  Locale('th'),
  Locale('tr'),
  Locale('vi'),
  Locale('zh'),
];

class AppLanguageOption {
  const AppLanguageOption({
    required this.locale,
    required this.flagEmoji,
    required this.nativeName,
  });

  final Locale locale;
  final String flagEmoji;
  final String nativeName;

  static const List<AppLanguageOption> all = [
    AppLanguageOption(
        locale: Locale('ar'), flagEmoji: '🇸🇦', nativeName: 'العربية'),
    AppLanguageOption(
        locale: Locale('bn'), flagEmoji: '🇧🇩', nativeName: 'বাংলা'),
    AppLanguageOption(
        locale: Locale('de'), flagEmoji: '🇩🇪', nativeName: 'Deutsch'),
    AppLanguageOption(
        locale: Locale('en'), flagEmoji: '🇬🇧', nativeName: 'English'),
    AppLanguageOption(
        locale: Locale('es'), flagEmoji: '🇪🇸', nativeName: 'Español'),
    AppLanguageOption(
        locale: Locale('fr'), flagEmoji: '🇫🇷', nativeName: 'Français'),
    AppLanguageOption(
        locale: Locale('hi'), flagEmoji: '🇮🇳', nativeName: 'हिन्दी'),
    AppLanguageOption(
        locale: Locale('it'), flagEmoji: '🇮🇹', nativeName: 'Italiano'),
    AppLanguageOption(
        locale: Locale('ja'), flagEmoji: '🇯🇵', nativeName: '日本語'),
    AppLanguageOption(
        locale: Locale('ka'), flagEmoji: '🇬🇪', nativeName: 'ქართული'),
    AppLanguageOption(
        locale: Locale('ko'), flagEmoji: '🇰🇷', nativeName: '한국어'),
    AppLanguageOption(
        locale: Locale('nl'), flagEmoji: '🇳🇱', nativeName: 'Nederlands'),
    AppLanguageOption(
        locale: Locale('pl'), flagEmoji: '🇵🇱', nativeName: 'Polski'),
    AppLanguageOption(
        locale: Locale('pt'), flagEmoji: '🇧🇷', nativeName: 'Português'),
    AppLanguageOption(
        locale: Locale('ru'), flagEmoji: '🇷🇺', nativeName: 'Русский'),
    AppLanguageOption(
        locale: Locale('th'), flagEmoji: '🇹🇭', nativeName: 'ไทย'),
    AppLanguageOption(
        locale: Locale('tr'), flagEmoji: '🇹🇷', nativeName: 'Türkçe'),
    AppLanguageOption(
        locale: Locale('vi'), flagEmoji: '🇻🇳', nativeName: 'Tiếng Việt'),
    AppLanguageOption(
        locale: Locale('zh'), flagEmoji: '🇨🇳', nativeName: '中文'),
  ];

  static AppLanguageOption? forLocale(Locale locale) {
    for (final o in all) {
      if (o.locale.languageCode == locale.languageCode) return o;
    }
    return null;
  }
}
