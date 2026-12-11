import 'dart:convert';
import 'dart:ui' as ui;

import 'package:emoji_mart_data/emoji_mart_data.dart';
import 'package:flutter/services.dart';

/// Метаданные emoji-mart (Apple) + спрайтшит из assets — без сети.
class AppleEmojiMart {
  AppleEmojiMart._();

  static const _jsonAsset = 'assets/emoji/apple.json';
  static const _sheetAsset = 'assets/emoji/apple_spritesheet_64.png';

  static EmojiMartData? _data;
  static Map<String, String>? _nativeToMartId;
  static ui.Image? _spritesheet;

  static bool get isReady => _data != null && _spritesheet != null;

  static EmojiMartData get data => _data!;

  static ui.Image get spritesheet => _spritesheet!;

  /// id в [EmojiMartData.emojis], или null если символ не из набора.
  static String? martIdFor(String glyph) {
    final m = _nativeToMartId;
    if (m == null) return null;
    final direct = m[glyph];
    if (direct != null) return direct;
    if (glyph.endsWith('\uFE0F') && glyph.length > 1) {
      return m[glyph.substring(0, glyph.length - 1)];
    }
    return null;
  }

  static Skin skinForGlyph(String glyph, Emoji emoji) {
    for (final s in emoji.skins) {
      if (s.native == glyph) return s;
    }
    return emoji.skins[0];
  }

  static Future<void> preload() async {
    if (_data != null && _spritesheet != null) return;
    EmojiMartData? parsed;
    Map<String, String>? map;
    ui.Image? sheet;
    try {
      final jsonStr = await rootBundle.loadString(_jsonAsset);
      parsed = EmojiMartData.fromJson(
        jsonDecode(jsonStr) as Map<String, dynamic>,
      );
      map = <String, String>{};
      for (final e in parsed.emojis.values) {
        for (final sk in e.skins) {
          map.putIfAbsent(sk.native, () => e.id);
        }
      }
      final bytes = await rootBundle.load(_sheetAsset);
      final codec = await ui.instantiateImageCodec(
        bytes.buffer.asUint8List(),
      );
      sheet = (await codec.getNextFrame()).image;
      _data = parsed;
      _nativeToMartId = map;
      _spritesheet = sheet;
    } catch (_) {
      sheet?.dispose();
      _data = null;
      _nativeToMartId = null;
      _spritesheet = null;
    }
  }
}
