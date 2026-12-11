/// Судьи в челлендже: до [kMaxJudgeSlots] слотов; `null` — пустой слот (дырки слева допустимы).
const int kMaxJudgeSlots = 5;

/// Приводит `challenge['judges']` к списку из [kMaxJudgeSlots] элементов.
/// Компактные списки без `null` заполняют слоты слева направо.
List<Map<String, dynamic>?> normalizeJudgesToSlots(dynamic raw) {
  final out = List<Map<String, dynamic>?>.filled(kMaxJudgeSlots, null);
  if (raw is! List) return out;
  if (raw.length == kMaxJudgeSlots && raw.any((e) => e == null)) {
    for (int i = 0; i < kMaxJudgeSlots; i++) {
      final e = raw[i];
      if (e is Map<String, dynamic> && e['name'] != null) {
        out[i] = e;
      }
    }
    return out;
  }
  var j = 0;
  for (final e in raw) {
    if (j >= kMaxJudgeSlots) break;
    if (e is Map<String, dynamic> && e['name'] != null) {
      out[j++] = e;
    }
  }
  return out;
}

int countValidJudgeSlots(List<Map<String, dynamic>?> slots) {
  var n = 0;
  for (final e in slots) {
    if (e != null) n++;
  }
  return n;
}
