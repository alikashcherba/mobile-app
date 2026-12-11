import 'package:flutter/material.dart';
import 'package:brian_app/data/challenge_categories.dart';

/// Градиент карточки / шапки деталей — как у выбранной категории на главной.
List<Color> challengeGradientColorsForChallenge(
  Map<String, dynamic> challenge,
) {
  final id = categoryIdForChallenge(challenge);
  final def = categoryDefById(id);
  if (def != null) return def.gradientColors;
  return kChallengeCategories.first.gradientColors;
}

LinearGradient challengeLinearGradientForChallenge(
  Map<String, dynamic> challenge,
) {
  final colors = challengeGradientColorsForChallenge(challenge);
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: colors,
  );
}

/// Запасной градиент по строке (без карты челленджа).
List<Color> challengeGradientColorsForTitle(String title) {
  return challengeGradientColorsForChallenge({
    'title': title,
  });
}

LinearGradient challengeLinearGradientForTitle(String title) {
  return challengeLinearGradientForChallenge({
    'title': title,
  });
}
