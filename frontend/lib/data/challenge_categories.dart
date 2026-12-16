import 'package:flutter/material.dart';
import 'package:brian_app/l10n/app_localizations.dart';

/// До 6 категорий челленджей: у каждой свой градиент и иллюстрация.
class ChallengeCategoryDef {
  const ChallengeCategoryDef({
    required this.id,
    required this.title,
    required this.gradientColors,
    required this.illustrationAsset,
  });

  final String id;
  final String title;
  final List<Color> gradientColors;
  final String illustrationAsset;
}

/// Ровно 6 категорий (плюс «Архив» отдельной кнопкой в шапке).
const List<ChallengeCategoryDef> kChallengeCategories = [
  ChallengeCategoryDef(
    id: 'fitness',
    title: 'Sport & body',
    gradientColors: [Color(0xFF0D9488), Color(0xFF2DD4BF)],
    illustrationAsset: 'assets/images/categories/cat_fitness.png',
  ),
  ChallengeCategoryDef(
    id: 'study',
    title: 'Study & mind',
    gradientColors: [Color(0xFF5B21B6), Color(0xFF7C3AED)],
    illustrationAsset: 'assets/images/categories/cat_study.png',
  ),
  ChallengeCategoryDef(
    id: 'habits',
    title: 'Habits & routine',
    gradientColors: [Color(0xFFEA580C), Color(0xFFF97316)],
    illustrationAsset: 'assets/images/categories/cat_habits.png',
  ),
  ChallengeCategoryDef(
    id: 'food',
    title: 'Food & wellness',
    gradientColors: [Color(0xFFDC2626), Color(0xFFEF4444)],
    illustrationAsset: 'assets/images/categories/cat_food.png',
  ),
  ChallengeCategoryDef(
    id: 'social',
    title: 'Social & money',
    gradientColors: [Color(0xFF1D4ED8), Color(0xFF3B82F6)],
    illustrationAsset: 'assets/images/categories/cat_social.png',
  ),
  ChallengeCategoryDef(
    id: 'creative',
    title: 'Creative & fun',
    gradientColors: [Color(0xFFDB2777), Color(0xFFF472B6)],
    illustrationAsset: 'assets/images/categories/cat_creative.png',
  ),
];

/// Иллюстрация плитки «Архив» в сетке категорий.
const String kArchiveCategoryIllustrationAsset =
    'assets/images/categories/cat_archive.png';

ChallengeCategoryDef? categoryDefById(String id) {
  for (final c in kChallengeCategories) {
    if (c.id == id) return c;
  }
  return null;
}

String categoryDisplayTitle(
  AppLocalizations l10n,
  String categoryId, {
  bool short = false,
}) {
  switch (categoryId) {
    case 'fitness':
      return short ? l10n.categoryShortFitness : l10n.categoryTitleFitness;
    case 'study':
      return short ? l10n.categoryShortStudy : l10n.categoryTitleStudy;
    case 'habits':
      return short ? l10n.categoryShortHabits : l10n.categoryTitleHabits;
    case 'food':
      return short ? l10n.categoryShortFood : l10n.categoryTitleFood;
    case 'social':
      return short ? l10n.categoryShortSocial : l10n.categoryTitleSocial;
    case 'creative':
      return short ? l10n.categoryShortCreative : l10n.categoryTitleCreative;
    default:
      return categoryDefById(categoryId)?.title ?? categoryId;
  }
}

/// Вторая строка заголовка Home: сетка / архив / категория / все.
String homeChallengesLineTitle(
  AppLocalizations l10n, {
  required bool showCategoryGrid,
  String? categoryFilterId,
  bool showArchiveList = false,
}) {
  if (showCategoryGrid) return l10n.homeNavCategories;
  if (showArchiveList) return l10n.archiveTitle;
  if (categoryFilterId != null) {
    final def = categoryDefById(categoryFilterId);
    if (def != null) {
      return categoryDisplayTitle(l10n, categoryFilterId, short: true);
    }
  }
  return l10n.homeNavAllChallenges;
}

/// Категория по заголовку (если нет валидного `challenge['category']`).
String categoryIdFromTitle(String rawTitle) {
  final title = rawTitle.toLowerCase();

  if (title.contains('social media') ||
      title.contains('youtube') ||
      title.contains('instagram') ||
      title.contains('tiktok') ||
      title.contains('facebook') ||
      title.contains('\$')) {
    return 'social';
  }
  if (title.contains('junk food') ||
      title.contains('coffee') ||
      title.contains('meal') ||
      title.contains('cook') ||
      title.contains('diet') ||
      (title.contains('drink') && title.contains('water')) ||
      title.contains('fasting') ||
      title.contains('no alcohol')) {
    return 'food';
  }
  if (title.contains('guitar') ||
      title.contains('piano') ||
      title.contains('write ') ||
      title.contains('words a day') ||
      title.contains('draw') ||
      title.contains('paint') ||
      title.contains('creative')) {
    return 'creative';
  }
  if (title.contains('gpa') ||
      title.contains('study') ||
      title.contains('book') ||
      title.contains('course') ||
      title.contains('exam') ||
      title.contains('learn') ||
      (title.contains('read') && title.contains('book')) ||
      title.contains('vocabulary') ||
      (title.contains('words') &&
          (title.contains('new') || title.contains('learn')))) {
    return 'study';
  }
  if (title.contains('run') ||
      title.contains('gym') ||
      title.contains('cold shower') ||
      title.contains('workout') ||
      title.contains('yoga') ||
      title.contains('walk') ||
      title.contains('km') ||
      title.contains('step')) {
    return 'fitness';
  }
  if (title.contains('wake') ||
      title.contains('sleep') ||
      title.contains('meditat') ||
      title.contains('journal') ||
      title.contains('routine')) {
    return 'habits';
  }
  return 'habits';
}

/// Категория для челленджа: явное поле `category` или эвристика по заголовку.
String categoryIdForChallenge(Map<String, dynamic> challenge) {
  final explicit = challenge['category'] as String?;
  if (explicit != null && kChallengeCategories.any((e) => e.id == explicit)) {
    return explicit;
  }
  return categoryIdFromTitle(
    (challenge['title'] as String?) ?? '',
  );
}

int countChallengesInCategory(
  List<Map<String, dynamic>> challenges,
  String categoryId,
) {
  var n = 0;
  for (final c in challenges) {
    if (categoryIdForChallenge(c) == categoryId) n++;
  }
  return n;
}
