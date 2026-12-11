/// Эмодзи для карточки челленджа: поле `emoji` или вывод по названию.
String challengeEmojiFor(Map<String, dynamic> challenge) {
  final e = challenge['emoji'];
  if (e is String && e.isNotEmpty) return e;
  return emojiForChallengeTitle(challenge['title'] as String? ?? '');
}

/// Эмодзи по смыслу названия челленджа (первое совпадение по ключевым словам).
String emojiForChallengeTitle(String title) {
  final t = title.trim().toLowerCase();
  if (t.isEmpty) return '🎯';

  if (t.contains('gpa') || t.contains('5.5')) return '📊';
  if (t.contains('book')) return '📚';
  if (t.contains('junk food') || t.contains('junk')) return '🍎';
  if (t.contains('run') || t.contains('5km') || t.contains('jog')) return '🏃';
  if (t.contains('wake') || t.contains('6am') || t.contains('6 am')) return '🌅';
  if (t.contains('meditat')) return '🧘';
  if (t.contains('study') && (t.contains('hour') || t.contains('10'))) return '🧠';
  if (t.contains('social media')) return '📵';
  if (t.contains('cook') || t.contains('meal at home')) return '🍳';
  if (t.contains('vocabulary') ||
      (t.contains('learn') && t.contains('word'))) {
    return '🔤';
  }
  if (t.contains('cold shower')) return '🚿';
  if (t.contains('water') || t.contains('2l') || t.contains('2 l')) return '💧';
  if (t.contains('youtube')) return '🎬';
  if (t.contains('gym')) return '💪';
  if (t.contains('sleep') || t.contains('midnight')) return '😴';
  if (t.contains('write') && t.contains('word')) return '✍️';
  if (t.contains('coffee')) return '☕';
  if (t.contains('guitar')) return '🎸';
  if (t.contains('walk') || t.contains('step')) return '🚶';
  if (t.contains('course') || t.contains('online')) return '💻';
  if (t.contains('shower')) return '🚿';
  if (t.contains('study')) return '📖';
  if (t.contains('read')) return '📚';

  return '🎯';
}
