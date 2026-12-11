/// Челлендж ушёл в архив (развёрнутый вид — экран итога).
bool challengeHasArchivedResult(Map<String, dynamic> c) {
  return c['archivedAt'] != null;
}

/// Исход: [archiveSucceeded] — bool или строка `success` / `failed`.
/// Без поля — стабильная заглушка по заголовку (как раньше на home).
bool archiveChallengeSucceeded(Map<String, dynamic> c) {
  final v = c['archiveSucceeded'];
  if (v is bool) return v;
  if (v is String) {
    final s = v.toLowerCase();
    if (s == 'failed' || s == 'fail') return false;
    if (s == 'success' || s == 'succeeded') return true;
  }
  final title = '${c['title'] ?? ''}';
  return title.hashCode.abs() % 2 == 0;
}

/// Строка «создано → дедлайн» для UI (даты через дефис, как в деталях).
String challengeArchivedDateRangeLine(Map<String, dynamic> challenge) {
  String createdStr;
  final rawDate = challenge['date'];
  if (rawDate is DateTime) {
    createdStr =
        '${rawDate.day.toString().padLeft(2, '0')}.${rawDate.month.toString().padLeft(2, '0')}.${rawDate.year}';
  } else if (rawDate is String && rawDate.isNotEmpty) {
    createdStr = rawDate;
  } else {
    createdStr = '—';
  }
  final deadline = challenge['deadline'] as DateTime?;
  if (deadline == null) return createdStr;
  final d = deadline.day.toString().padLeft(2, '0');
  final m = deadline.month.toString().padLeft(2, '0');
  final y = deadline.year.toString();
  return '$createdStr -> $d.$m.$y';
}
