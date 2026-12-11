import 'dart:ui' as ui;

import 'package:brian_app/data/apple_emoji_mart_preload.dart';
import 'package:emoji_mart_data/emoji_mart_data.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';

/// Apple-стиль из локального спрайтшита; иначе системные шрифты эмодзи.
class EmojiGlyph extends StatelessWidget {
  const EmojiGlyph(
    this.characters, {
    super.key,
    required this.fontSize,
    this.height = 1.0,
    this.textAlign = TextAlign.center,
  });

  final String characters;
  final double fontSize;
  final double height;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final id = AppleEmojiMart.martIdFor(characters);
    if (id != null && AppleEmojiMart.isReady) {
      final emoji = AppleEmojiMart.data.emojis[id]!;
      final skin = AppleEmojiMart.skinForGlyph(characters, emoji);
      final x = skin.x;
      final y = skin.y;
      if (x != null && y != null) {
        return CustomPaint(
          painter: _AppleSpritesheetPainter(
            spritesheet: AppleEmojiMart.spritesheet,
            sheet: AppleEmojiMart.data.sheet,
            x: x,
            y: y,
          ),
          child: SizedBox(width: fontSize, height: fontSize),
        );
      }
    }
    return Text(
      characters,
      textAlign: textAlign,
      style: DefaultEmojiTextStyle.merge(
        TextStyle(fontSize: fontSize, height: height),
      ),
    );
  }
}

class _AppleSpritesheetPainter extends CustomPainter {
  _AppleSpritesheetPainter({
    required this.spritesheet,
    required this.sheet,
    required this.x,
    required this.y,
  });

  final ui.Image spritesheet;
  final Sheet sheet;
  final int x;
  final int y;

  @override
  void paint(Canvas canvas, Size size) {
    final baseHeight = spritesheet.height ~/ sheet.rows;
    final baseWidth = spritesheet.width ~/ sheet.cols;
    final src = Rect.fromLTWH(
      x * baseWidth.toDouble(),
      y * baseHeight.toDouble(),
      baseWidth.toDouble(),
      baseHeight.toDouble(),
    );
    final dst = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawImageRect(
      spritesheet,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _AppleSpritesheetPainter oldDelegate) {
    return oldDelegate.x != x ||
        oldDelegate.y != y ||
        oldDelegate.spritesheet != spritesheet;
  }
}
