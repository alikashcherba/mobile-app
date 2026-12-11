import 'package:flutter/material.dart';
import 'package:brian_app/widgets/brain_chat_message_text.dart';

/// Постепенное «печатание» ответа BrAIn / GPT (посимвольно, Moscow Sans).
class BrainChatTypingReveal extends StatefulWidget {
  const BrainChatTypingReveal({
    super.key,
    required this.text,
    required this.style,
    this.phraseActions = const <String, String>{},
    this.onPhraseTap,
    this.onTick,
    this.onComplete,
    this.minDuration = const Duration(milliseconds: 480),
    this.maxDuration = const Duration(milliseconds: 8000),
    this.msPerCharacter = 22,
  });

  final String text;
  final TextStyle style;
  final Map<String, String> phraseActions;
  final void Function(String sendValue)? onPhraseTap;
  final VoidCallback? onTick;
  final VoidCallback? onComplete;
  final Duration minDuration;
  final Duration maxDuration;
  final int msPerCharacter;

  static Duration durationFor(
    String text, {
    Duration minDuration = const Duration(milliseconds: 480),
    Duration maxDuration = const Duration(milliseconds: 8000),
    int msPerCharacter = 22,
  }) {
    final ms = (text.length * msPerCharacter).clamp(
      minDuration.inMilliseconds,
      maxDuration.inMilliseconds,
    );
    return Duration(milliseconds: ms);
  }

  @override
  State<BrainChatTypingReveal> createState() => _BrainChatTypingRevealState();
}

class _BrainChatTypingRevealState extends State<BrainChatTypingReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    final duration = BrainChatTypingReveal.durationFor(
      widget.text,
      minDuration: widget.minDuration,
      maxDuration: widget.maxDuration,
      msPerCharacter: widget.msPerCharacter,
    );
    _controller = AnimationController(vsync: this, duration: duration);
    _progress = CurvedAnimation(parent: _controller, curve: Curves.linear);
    _controller.addListener(_handleTick);
    _controller.addStatusListener(_handleStatus);
    _controller.forward();
  }

  void _handleTick() {
    widget.onTick?.call();
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.onComplete?.call();
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_handleTick)
      ..removeStatusListener(_handleStatus)
      ..dispose();
    super.dispose();
  }

  static int _clampToUtf16Boundary(String s, int end) {
    end = end.clamp(0, s.length);
    while (
        end > 0 && end < s.length && _isLeadSurrogate(s.codeUnitAt(end - 1))) {
      end--;
    }
    return end;
  }

  static bool _isLeadSurrogate(int codeUnit) =>
      codeUnit >= 0xD800 && codeUnit <= 0xDBFF;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final len = widget.text.length;
        final rawVisible = (len * _progress.value).round().clamp(0, len);
        final visible = _clampToUtf16Boundary(widget.text, rawVisible);
        final partial = widget.text.substring(0, visible);

        if (widget.text.contains('**')) {
          return BrainChatMessageText(
            text: partial,
            style: widget.style,
            phraseActions: widget.phraseActions,
            onPhraseTap: widget.onPhraseTap,
          );
        }

        return Align(
          alignment: Alignment.centerLeft,
          child: Text(partial, style: widget.style),
        );
      },
    );
  }
}
