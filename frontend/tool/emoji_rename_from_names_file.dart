// Сопоставляет PNG в assets/emoji/flat/ с названиями из comma-separated файла
// (как c:\Users\vsevo\Downloads\emoji_names_single_line.txt): поиск по совпадению
// с официальным именем из emoji-test.txt в том же порядке, что manifest.
//
// Запуск из корня brian_app:
//   dart run tool/emoji_rename_from_names_file.dart [путь_к_emoji_names_single_line.txt]

import 'dart:io';

void main(List<String> args) {
  final root = Directory.current;
  final sep = Platform.pathSeparator;
  final namesPath = args.isNotEmpty
      ? args.first
      : r'C:\Users\vsevo\Downloads\emoji_names_single_line.txt';

  final namesFile = File(namesPath);
  if (!namesFile.existsSync()) {
    stderr.writeln('Нет файла имён: $namesPath');
    exit(1);
  }

  final emojiRoot = Directory('${root.path}${sep}assets${sep}emoji');
  final manifestFile = File('${emojiRoot.path}${sep}manifest.txt');
  final flatDir = Directory('${emojiRoot.path}${sep}flat');
  final testFile = File('${root.path}${sep}tool${sep}data${sep}emoji-test.txt');

  if (!manifestFile.existsSync() || !flatDir.existsSync() || !testFile.existsSync()) {
    stderr.writeln('Нужны manifest.txt, flat/ и tool/data/emoji-test.txt');
    exit(1);
  }

  final userByLower = _parseUserNames(namesFile.readAsStringSync());
  stdout.writeln('Имён в пользовательском файле (уникальных): ${userByLower.length}');

  final cldr = _parseCldrNames(testFile.readAsStringSync());
  if (cldr.length < 2357) {
    stderr.writeln('В emoji-test слишком мало fully-qualified: ${cldr.length}');
    exit(1);
  }

  final manifestLines = manifestFile
      .readAsStringSync()
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty && !l.startsWith('#'))
      .toList();

  final n = manifestLines.length;
  final useCldr = cldr.sublist(0, n);

  final planned = <_Row>[];
  final usedSlugs = <String>{};

  for (var i = 0; i < n; i++) {
    final rel = manifestLines[i];
    final abs = File('${root.path}${sep}${rel.replaceAll('/', sep)}');
    if (!abs.existsSync()) {
      stderr.writeln('Нет файла: $abs');
      exit(1);
    }

    final entry = useCldr[i];
    final lower = entry.officialName.toLowerCase();
    final label = userByLower[lower] ?? entry.officialName;

    var slug = _slug(label);
    if (slug.isEmpty) slug = 'emoji';
    if (usedSlugs.contains(slug)) {
      slug = '${slug}_${entry.hexKey}';
    }
    usedSlugs.add(slug);

    final newRel = 'assets/emoji/flat/$slug.png';
    planned.add(_Row(
      oldAbs: abs.path,
      newRel: newRel,
      searchLine: label,
      hexKey: entry.hexKey,
    ));
  }

  // Двухфазное переименование
  final tmp = <String, String>{};
  var t = 0;
  for (final p in planned) {
    tmp[p.oldAbs] =
        '${flatDir.path}${sep}__nm_tmp_${(t++).toString().padLeft(5, '0')}.png';
  }
  stderr.writeln('Переименование $n файлов…');
  for (final e in tmp.entries) {
    File(e.key).renameSync(e.value);
  }
  for (final p in planned) {
    final dest = File('${root.path}${sep}${p.newRel.replaceAll('/', sep)}');
    File(tmp[p.oldAbs]!).renameSync(dest.path);
  }

  manifestFile.writeAsStringSync(planned.map((p) => p.newRel).join('\n') + '\n');

  final kw = StringBuffer()..writeln('# path<TAB>слова для поиска');
  for (final p in planned) {
    final words = p.searchLine.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
    final slugWords = _slug(p.searchLine).replaceAll('_', ' ');
    kw.writeln('${p.newRel}\t${p.searchLine} $words $slugWords');
  }
  File('${emojiRoot.path}${sep}emoji_keywords.txt').writeAsStringSync(kw.toString());

  var matched = 0;
  for (var i = 0; i < n; i++) {
    if (userByLower.containsKey(useCldr[i].officialName.toLowerCase())) matched++;
  }
  stdout.writeln('Готово. Совпадений с вашим списком по имени Unicode: $matched из $n');
}

class _Row {
  _Row({
    required this.oldAbs,
    required this.newRel,
    required this.searchLine,
    required this.hexKey,
  });

  final String oldAbs;
  final String newRel;
  final String searchLine;
  final String hexKey;
}

class _CldrEntry {
  _CldrEntry({required this.hexKey, required this.officialName});

  final String hexKey;
  final String officialName;
}

/// lower case name -> каноническая строка из файла пользователя
Map<String, String> _parseUserNames(String text) {
  final merged = text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  final parts = merged
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  final m = <String, String>{};
  for (final p in parts) {
    m.putIfAbsent(p.toLowerCase(), () => p);
  }
  return m;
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
  if (t.isEmpty) return '';
  if (t.length > 100) t = t.substring(0, 100).replaceAll(RegExp(r'_$'), '');
  return t;
}
