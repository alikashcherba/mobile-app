import 'package:flutter/material.dart';
import 'package:brian_app/services/haptic_service.dart';

/// Вибрация при прокрутке списка при переходе через каждый «шаг» (без авто-снимка).
class SnapScrollWithHaptic extends StatefulWidget {
  /// Размер шага в пикселях (при пересечении границы шага — вибрация).
  final double stepSize;

  /// Строит скроллируемый виджет с переданным [ScrollController].
  final Widget Function(BuildContext context, ScrollController controller) builder;

  /// Вызывается, когда список переходит в/из верхнего положения (offset == 0).
  /// [true] — в самом верху; [false] — есть прокрутка вниз.
  final ValueChanged<bool>? onAtTopChanged;

  const SnapScrollWithHaptic({
    super.key,
    this.stepSize = 92,
    required this.builder,
    this.onAtTopChanged,
  });

  @override
  State<SnapScrollWithHaptic> createState() => _SnapScrollWithHapticState();
}

class _SnapScrollWithHapticState extends State<SnapScrollWithHaptic> {
  late final ScrollController _controller;
  int _lastStepIndex = -1;
  bool _isAtTop = true;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    final offset = _controller.offset;
    final stepIndex = (offset / widget.stepSize).floor().clamp(0, 999999);
    if (stepIndex != _lastStepIndex) {
      _lastStepIndex = stepIndex;
      HapticService.instance.selectionClick();
    }

    final atTopNow = offset <= 0.5;
    if (atTopNow != _isAtTop) {
      _isAtTop = atTopNow;
      widget.onAtTopChanged?.call(_isAtTop);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _controller);
  }
}
