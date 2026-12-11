// Запуск из корня brian_app:
//   dart run tool/emoji_rename_to_flat_cp.dart
//
// Переносит PNG из assets/emoji/01_…, 02_… в assets/emoji/flat/{hex}.png
// (имя = цепочка кодпоинтов, как в Noto/Twemoji), порядок строк manifest.txt не меняет.
// Пишет assets/emoji/emoji_keywords.txt — slug для поиска в приложении.

import 'dart:io';

void main() {
  final root = Directory.current;
  final sep = Platform.pathSeparator;
  final emojiRoot = Directory('${root.path}${sep}assets${sep}emoji');
  final manifestFile = File('${emojiRoot.path}${sep}manifest.txt');
  final flatDir = Directory('${emojiRoot.path}${sep}flat');

  if (!manifestFile.existsSync()) {
    stderr.writeln('Нет ${manifestFile.path}');
    exit(1);
  }

  flatDir.createSync(recursive: true);

  final lines = manifestFile
      .readAsStringSync()
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty && !l.startsWith('#'))
      .toList();

  final planned = <_Planned>[];
  final usedHex = <String, String>{};

  for (final line in lines) {
    final key = line.startsWith('assets/') ? line : 'assets/emoji/$line';
    if (!key.endsWith('.png')) {
      stderr.writeln('Пропуск (не png): $key');
      continue;
    }
    final abs = File('${root.path}${sep}${key.replaceAll('/', sep)}');
    if (!abs.existsSync()) {
      stderr.writeln('Нет файла: ${abs.path}');
      exit(1);
    }
    final name = key.split('/').last;
    final stem = name.substring(0, name.length - 4);
    final parsed = _parseStem(stem);
    if (parsed == null) {
      stderr.writeln('Не разобрать имя: $name');
      exit(1);
    }
    final hex = parsed.hexJoined;
    final prev = usedHex[hex];
    if (prev != null) {
      stderr.writeln('Коллизия hex $hex:\n  $prev\n  $key');
      exit(1);
    }
    usedHex[hex] = key;
    final newRel = 'assets/emoji/flat/$hex.png';
    planned.add(_Planned(oldAbs: abs.path, newRel: newRel, slug: parsed.slug));
  }

  // Временные имена, чтобы избежать коллизий при переименовании.
  final tmp = <String, String>{};
  var t = 0;
  for (final p in planned) {
    tmp[p.oldAbs] =
        '${flatDir.path}${sep}__tmp_rename_${(t++).toString().padLeft(5, '0')}.png';
  }

  stderr.writeln('Переименование ${planned.length} файлов → flat/{{hex}}.png …');
  for (final e in tmp.entries) {
    File(e.key).renameSync(e.value);
  }
  for (var i = 0; i < planned.length; i++) {
    final p = planned[i];
    final dest = File('${root.path}${sep}${p.newRel.replaceAll('/', sep)}');
    File(tmp[p.oldAbs]!).renameSync(dest.path);
  }

  final manifestOut = planned.map((p) => p.newRel).join('\n') + '\n';
  manifestFile.writeAsStringSync(manifestOut);

  final kw = StringBuffer()
    ..writeln('# path<TAB>слова для поиска (slug + слова из slug)');
  for (final p in planned) {
    final words = p.slug.replaceAll('_', ' ');
    kw.writeln('${p.newRel}\t$words $p.slug');
  }
  File('${emojiRoot.path}${sep}emoji_keywords.txt').writeAsStringSync(kw.toString());

  stdout.writeln('Готово. manifest.txt + emoji_keywords.txt, ${planned.length} файлов в flat/.');
  stdout.writeln('Удалите пустые каталоги 01_smileys_emotion и 02_people_body и обновите pubspec.yaml.');
}

class _Planned {
  _Planned({
    required this.oldAbs,
    required this.newRel,
    required this.slug,
  });

  final String oldAbs;
  final String newRel;
  final String slug;
}

class _Parsed {
  _Parsed({required this.hexJoined, required this.slug});

  final String hexJoined;
  final String slug;
}

/// `{idx4}_{slug}_{hex...}.png` → hex-цепочка и slug.
_Parsed? _parseStem(String stem) {
  final parts = stem.split('_');
  if (parts.length < 3) return null;
  if (!RegExp(r'^\d{4}$').hasMatch(parts.first)) return null;

  bool isHexSegment(String p) {
    final x = p.toLowerCase();
    if (x == '200d' || x == 'fe0f') return true;
    return RegExp(r'^[0-9a-f]{2,8}$').hasMatch(x);
  }

  var i = parts.length - 1;
  final hexParts = <String>[];
  while (i > 0 && isHexSegment(parts[i])) {
    hexParts.insert(0, parts[i]);
    i--;
  }
  if (hexParts.isEmpty) return null;
  final slug = parts.sublist(1, i + 1).join('_');
  if (slug.isEmpty) return null;
  return _Parsed(hexJoined: hexParts.join('_'), slug: slug);
}
