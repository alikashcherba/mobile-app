import 'package:flutter/material.dart';

/// Единственная точка смены акцента: светлая и тёмная темы пересчитываются от этого цвета.
/// Дефолт первого запуска — чёрный.
const Color kAppPrimarySeed = Color(0xFF000000);

/// Быстрые пресеты в палитре профиля: ровно 10 цветов в одной строке.
const List<Color> kAccentPresetPalette = <Color>[
  Color(0xFF000000), // black
  Color(0xFFFFFFFF), // white
  Color(0xFF028EE4),
  Color(0xFF5E00AB),
  Color(0xFFFF383C),
  Color(0xFF37E571),
  Color(0xFFF59E0B), // amber
  Color(0xFF06B6D4), // cyan
  Color(0xFFEC4899), // pink
// indigo
];

class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color surfaceEmpty;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textHint;

  final Color iconPrimary;
  final Color iconSecondary;
  final Color iconInactive;

  final Color borderSubtle;
  final Color borderMedium;
  final Color borderStrong;

  final Color fillSubtle;
  final Color fillMedium;
  final Color fillStrong;
  final Color fillHighlight;

  final Color primary;
  final Color onPrimary;
  final Color avatarBg;

  final Color ghostTint;
  final Color innerShadow;

  final Brightness brightness;

  /// Soft shadow for cards in both light and dark themes.
  List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: innerShadow.withValues(alpha: isDark ? 0.25 : 0.06),
          blurRadius: isDark ? 12 : 8,
          offset: isDark ? const Offset(0, 6) : const Offset(0, 2),
        ),
      ];

  /// Outer + inner depth for active elements (cards, buttons). Use with [cardStyleBorder].
  List<BoxShadow> get cardShadowWithDepth => [
        ...cardShadow,
        BoxShadow(
          color: innerShadow.withValues(alpha: isDark ? 0.12 : 0.04),
          blurRadius: 4,
          spreadRadius: -2,
          offset: const Offset(0, 1),
        ),
      ];

  /// Border for card-style active elements (inner edge).
  Border get cardStyleBorder => Border.all(color: borderSubtle, width: 1);

  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.surfaceEmpty,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textHint,
    required this.iconPrimary,
    required this.iconSecondary,
    required this.iconInactive,
    required this.borderSubtle,
    required this.borderMedium,
    required this.borderStrong,
    required this.fillSubtle,
    required this.fillMedium,
    required this.fillStrong,
    required this.fillHighlight,
    required this.primary,
    required this.onPrimary,
    required this.avatarBg,
    required this.ghostTint,
    required this.innerShadow,
    required this.brightness,
  });

  bool get isDark => brightness == Brightness.dark;

  /// Фон круглых кнопок (закрыть, лайк) на градиентной шапке развёрнутого челленджа.
  Color get gradientHeaderControlFill => isDark
      ? Colors.black.withValues(alpha: 0.12)
      : Colors.white.withValues(alpha: 0.22);

  /// Иконки на [gradientHeaderControlFill] — контраст с обеими темами.
  Color get gradientHeaderControlIcon => Colors.white;

  /// Строки списков / пузыри поверх градиента (чуть плотнее, чем было 90%).
  Color get surfaceNav90 => surface.withValues(alpha: 1);

  /// Нижний навбар (овалы): почти непрозрачная заливка поверх [background].
  Color get surfaceNavBar =>
      Color.alphaBlend(surface.withValues(alpha: 1), background);

  /// Центральная кнопка навбара в «пустом» состоянии — та же плотность, что [surfaceNavBar].
  Color get surfaceNavBarEmpty =>
      Color.alphaBlend(surfaceEmpty.withValues(alpha: 1), background);

  /// Светлая палитра: оттенки [seed] (обычно [kAppPrimarySeed]).
  static AppColors lightFromPrimary(Color seed) {
    final h = HSLColor.fromColor(seed);
    final hue = h.hue;
    final sat = h.saturation;

    Color tint(double sFactor, double lightness) {
      return HSLColor.fromAHSL(
        1,
        hue,
        (sat * sFactor).clamp(0.0, 1.0),
        lightness.clamp(0.0, 1.0),
      ).toColor();
    }

    final background = tint(0.32, 0.935);
    final surface = tint(0.10, 0.985);
    final surfaceVariant = tint(0.18, 0.965);
    final surfaceEmpty = tint(0.12, 0.992);

    final textPrimary = tint(0.55, 0.16);
    final textSecondary = tint(0.42, 0.28);
    final textTertiary = tint(0.32, 0.42);
    final textHint = tint(0.22, 0.55);

    final borderSubtle = tint(0.22, 0.88);
    final borderMedium = tint(0.35, 0.80);
    final borderStrong = tint(0.48, 0.70);

    final fillSubtle = tint(0.16, 0.96);
    final fillMedium = tint(0.24, 0.92);
    final fillStrong = tint(0.32, 0.86);
    // Светлый акцент в духе #85D0FF — смесь primary к белому.
    final fillHighlight = Color.lerp(seed, Colors.white, 0.42)!;

    final primary = _resolvePrimaryForLight(seed);
    final onPrimary = _contrastingOnPrimary(primary);

    final avatarBg =
        HSLColor.fromAHSL(1, (hue + 198) % 360.0, 0.72, 0.58).toColor();

    return AppColors(
      background: background,
      surface: surface,
      surfaceVariant: surfaceVariant,
      surfaceEmpty: surfaceEmpty,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      textTertiary: textTertiary,
      textHint: textHint,
      iconPrimary: textPrimary,
      iconSecondary: textSecondary,
      iconInactive: textTertiary,
      borderSubtle: borderSubtle,
      borderMedium: borderMedium,
      borderStrong: borderStrong,
      fillSubtle: fillSubtle,
      fillMedium: fillMedium,
      fillStrong: fillStrong,
      fillHighlight: fillHighlight,
      primary: primary,
      onPrimary: onPrimary,
      avatarBg: avatarBg,
      ghostTint: textPrimary.withValues(alpha: 0.90),
      innerShadow: textPrimary.withValues(alpha: 0.10),
      brightness: Brightness.light,
    );
  }

  /// Тёмная палитра: смесь холодной почти-чёрной базы (B ≥ R) с [seed] в RGB.
  /// Так фон/карточки/навбар не уходят в HSL-пурпур на низкой светлости — только «глубокий голубой».
  static AppColors darkFromPrimary(Color seed) {
    Color mix(Color a, Color b, double t) =>
        Color.lerp(a, b, t.clamp(0.0, 1.0))!;

    const deep = Color(0xFF05080C);
    const base = Color(0xFF080C12);
    const elevated = Color(0xFF0E131C);

    final background = mix(deep, seed, 0.11);
    final surface = mix(elevated, seed, 0.19);
    final surfaceVariant = mix(elevated, seed, 0.23);
    final surfaceEmpty = mix(base, seed, 0.09);

    final textPrimary = mix(Colors.white, seed, 0.04);
    final textSecondary = mix(const Color(0xFFD2DCE8), seed, 0.07);
    final textTertiary = mix(const Color(0xFF8E9AAF), seed, 0.10);
    final textHint = mix(const Color(0xFF6B7588), seed, 0.12);

    final borderSubtle = mix(surface, seed, 0.10);
    final borderMedium = mix(surface, seed, 0.15);
    final borderStrong = mix(surface, seed, 0.21);

    final fillSubtle = mix(surface, seed, 0.065);
    final fillMedium = mix(surface, seed, 0.11);
    final fillStrong = mix(surface, seed, 0.155);
    final fillHighlight = mix(surfaceVariant, seed, 0.20);

    final primaryDark = _resolvePrimaryForDark(seed);
    final onPrimary = _contrastingOnPrimary(primaryDark);

    final hSeed = HSLColor.fromColor(seed);
    final avatarBg = HSLColor.fromAHSL(
      1,
      (hSeed.hue + 198) % 360.0,
      0.62,
      0.48,
    ).toColor();

    final inner = mix(Colors.black, seed, 0.18);

    return AppColors(
      background: background,
      surface: surface,
      surfaceVariant: surfaceVariant,
      surfaceEmpty: surfaceEmpty,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      textTertiary: textTertiary,
      textHint: textHint,
      iconPrimary: textSecondary,
      iconSecondary: textTertiary,
      iconInactive: textHint,
      borderSubtle: borderSubtle,
      borderMedium: borderMedium,
      borderStrong: borderStrong,
      fillSubtle: fillSubtle,
      fillMedium: fillMedium,
      fillStrong: fillStrong,
      fillHighlight: fillHighlight,
      primary: primaryDark,
      onPrimary: onPrimary,
      avatarBg: avatarBg,
      ghostTint: textPrimary.withValues(alpha: 0.90),
      innerShadow: inner,
      brightness: Brightness.dark,
    );
  }

  /// Чуть приглушённый primary для тёмного фона (тот же оттенок, иначе «неон»).
  ///
  /// Для ахроматического seed (белый/серый) насыщенность в HSL ≈ 0, а hue часто 0° —
  /// если искусственно поднять sat (как для «живых» акцентов), получится красный.
  /// Поэтому белый/серый оставляем без накрутки насыщенности, только светлость в разумных пределах.
  static Color _tonePrimaryForDark(Color seed) {
    final hsl = HSLColor.fromColor(seed);
    if (hsl.saturation < 0.02) {
      final l = hsl.lightness.clamp(0.40, 0.96);
      return HSLColor.fromAHSL(1, hsl.hue, 0.0, l).toColor();
    }
    return hsl
        .withLightness(0.58)
        .withSaturation((hsl.saturation * 0.88).clamp(0.5, 1.0))
        .toColor();
  }

  /// В светлой теме чисто белый primary даёт белые элементы на светлых подложках.
  /// Для контраста разворачиваем его в чёрный.
  static Color _resolvePrimaryForLight(Color seed) {
    if (seed.value == 0xFFFFFFFF) return Colors.black;
    return seed;
  }

  /// В тёмной теме чисто чёрный primary визуально выглядит как «грязно-серый»
  /// после тонировки и теряется на тёмных поверхностях, поэтому делаем его белым.
  static Color _resolvePrimaryForDark(Color seed) {
    if (seed.value == 0xFF000000) return Colors.white;
    return _tonePrimaryForDark(seed);
  }

  static Color _contrastingOnPrimary(Color background) {
    final l = background.computeLuminance();
    return l > 0.55 ? const Color(0xFF0A1628) : Colors.white;
  }

  static AppColors forBrightness(Brightness brightness, Color primarySeed) {
    return brightness == Brightness.dark
        ? darkFromPrimary(primarySeed)
        : lightFromPrimary(primarySeed);
  }

  static final AppColors light = lightFromPrimary(kAppPrimarySeed);

  static final AppColors dark = darkFromPrimary(kAppPrimarySeed);

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceVariant,
    Color? surfaceEmpty,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textHint,
    Color? iconPrimary,
    Color? iconSecondary,
    Color? iconInactive,
    Color? borderSubtle,
    Color? borderMedium,
    Color? borderStrong,
    Color? fillSubtle,
    Color? fillMedium,
    Color? fillStrong,
    Color? fillHighlight,
    Color? primary,
    Color? onPrimary,
    Color? avatarBg,
    Color? ghostTint,
    Color? innerShadow,
    Brightness? brightness,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      surfaceEmpty: surfaceEmpty ?? this.surfaceEmpty,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textHint: textHint ?? this.textHint,
      iconPrimary: iconPrimary ?? this.iconPrimary,
      iconSecondary: iconSecondary ?? this.iconSecondary,
      iconInactive: iconInactive ?? this.iconInactive,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderMedium: borderMedium ?? this.borderMedium,
      borderStrong: borderStrong ?? this.borderStrong,
      fillSubtle: fillSubtle ?? this.fillSubtle,
      fillMedium: fillMedium ?? this.fillMedium,
      fillStrong: fillStrong ?? this.fillStrong,
      fillHighlight: fillHighlight ?? this.fillHighlight,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      avatarBg: avatarBg ?? this.avatarBg,
      ghostTint: ghostTint ?? this.ghostTint,
      innerShadow: innerShadow ?? this.innerShadow,
      brightness: brightness ?? this.brightness,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      surfaceEmpty: Color.lerp(surfaceEmpty, other.surfaceEmpty, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      textHint: Color.lerp(textHint, other.textHint, t)!,
      iconPrimary: Color.lerp(iconPrimary, other.iconPrimary, t)!,
      iconSecondary: Color.lerp(iconSecondary, other.iconSecondary, t)!,
      iconInactive: Color.lerp(iconInactive, other.iconInactive, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderMedium: Color.lerp(borderMedium, other.borderMedium, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      fillSubtle: Color.lerp(fillSubtle, other.fillSubtle, t)!,
      fillMedium: Color.lerp(fillMedium, other.fillMedium, t)!,
      fillStrong: Color.lerp(fillStrong, other.fillStrong, t)!,
      fillHighlight: Color.lerp(fillHighlight, other.fillHighlight, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      avatarBg: Color.lerp(avatarBg, other.avatarBg, t)!,
      ghostTint: Color.lerp(ghostTint, other.ghostTint, t)!,
      innerShadow: Color.lerp(innerShadow, other.innerShadow, t)!,
      brightness: t < 0.5 ? brightness : other.brightness,
    );
  }
}

extension AppColorsExtension on BuildContext {
  AppColors get colors {
    final theme = Theme.of(this);
    return theme.extension<AppColors>() ??
        AppColors.forBrightness(theme.brightness, kAppPrimarySeed);
  }
}
