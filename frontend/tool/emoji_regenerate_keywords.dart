// Пересобирает assets/emoji/emoji_keywords.txt из manifest + emoji-test (порядок строк).
// dart run tool/emoji_regenerate_keywords.dart

import 'dart:io';

void main() {
  final root = Directory.current;
  final sep = Platform.pathSeparator;
  final emojiRoot = Directory('${root.path}${sep}assets${sep}emoji');
  final manifestFile = File('${emojiRoot.path}${sep}manifest.txt');
  final testFile = File('${root.path}${sep}tool${sep}data${sep}emoji-test.txt');

  final lines = manifestFile
      .readAsStringSync()
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty && !l.startsWith('#'))
      .toList();

  final cldr = _parseCldrNames(testFile.readAsStringSync());
  if (cldr.length < lines.length) {
    stderr.writeln('emoji-test короче manifest');
    exit(1);
  }

  final kw = StringBuffer()..writeln('# path<TAB>слова для поиска');
  for (var i = 0; i < lines.length; i++) {
    final rel = lines[i];
    final name = cldr[i].officialName;
    final words = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
    final slugWords = _slug(name).replaceAll('_', ' ');
    kw.writeln('$rel\t$name $words $slugWords');
  }
  File('${emojiRoot.path}${sep}emoji_keywords.txt').writeAsStringSync(kw.toString());
  stdout.writeln('OK ${lines.length}');
}

class _CldrEntry {
  _CldrEntry({required this.hexKey, required this.officialName});
  final String hexKey;
  final String officialName;
}

List<_CldrEntry> _parseCldrNames(String text) {
  final out = <_CldrEntry>[];
  for (final raw in text.split('\n')) {
    final line = raw.trimRight();
    if (!line.contains('; fully-qualified')) continue;
    final hashIdx = line.indexOf('#');
    if (hashIdx < 0) continue;
    final after = line.substring(hashIdx + 1).trim();
    final eMatch = RegExp(r'\bE\d+\.\d+\b').firstMatch(after);
    if (eMatch == null) continue;
    final name = after.substring(eMatch.end).trim();
    if (name.isEmpty) continue;
    final left = line.split(';').first.trim();
    final hexKey =
        left.replaceAll(RegExp(r'\s+'), ' ').trim().replaceAll(' ', '_').toLowerCase();
    out.add(_CldrEntry(hexKey: hexKey, officialName: name));
  }
  return out;
}

String _slug(String s) {
  var t = s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
  t = t.replaceAll(RegExp(r'_+'), '_');
  t = t.replaceAll(RegExp(r'^_|_$'), '');
  if (t.length > 100) t = t.substring(0, 100).replaceAll(RegExp(r'_$'), '');
  return t;
}
