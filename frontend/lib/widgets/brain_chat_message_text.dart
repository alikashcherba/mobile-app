import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Текст BrAIn: `**фраза**` — жирная; подчёркнута и кликабельна только если есть в [phraseActions].
class BrainChatMessageText extends StatelessWidget {
  const BrainChatMessageText({
    super.key,
    required this.text,
    required this.style,
    this.phraseActions = const <String, String>{},
    this.onPhraseTap,
    this.textAlign = TextAlign.start,
  });

  final String text;
  final TextStyle style;
  final Map<String, String> phraseActions;
  final void Function(String sendValue)? onPhraseTap;
  final TextAlign textAlign;

  static List<InlineSpan> spansFor(
    String raw, {
    required TextStyle base,
    Map<String, String> phraseActions = const <String, String>{},
    void Function(String sendValue)? onPhraseTap,
  }) {
    if (!raw.contains('**')) {
      return <InlineSpan>[TextSpan(text: raw, style: base)];
    }

    final boldStyle = base.copyWith(fontWeight: FontWeight.w800);
    final answerStyle = base.copyWith(
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
      decorationColor: base.color,
    );

    final parts = raw.split('**');
    final out = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      final chunk = parts[i];
      if (chunk.isEmpty) continue;
      if (i.isOdd) {
        final sendValue = _resolvePhraseAction(chunk, phraseActions);
        if (onPhraseTap != null && sendValue != null) {
          out.add(
            TextSpan(
              text: chunk,
              style: answerStyle,
              recognizer: TapGestureRecognizer()
                ..onTap = () => onPhraseTap(sendValue),
            ),
          );
        } else {
          out.add(TextSpan(text: chunk, style: boldStyle));
        }
      } else {
        out.add(TextSpan(text: chunk, style: base));
      }
    }
    if (out.isEmpty) {
      return <InlineSpan>[TextSpan(text: raw, style: base)];
    }
    return out;
  }

  static String? _resolvePhraseAction(
    String phrase,
    Map<String, String> phraseActions,
  ) {
    if (phraseActions.isEmpty) return null;
    for (final e in phraseActions.entries) {
      if (e.key.toLowerCase() == phrase.toLowerCase()) return e.value;
    }
    return phraseActions[phrase];
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: spansFor(
          text,
          base: style,
          phraseActions: phraseActions,
          onPhraseTap: onPhraseTap,
        ),
      ),
      textAlign: textAlign,
    );
  }
}
