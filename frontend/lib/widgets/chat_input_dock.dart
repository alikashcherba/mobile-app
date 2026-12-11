import 'package:flutter/material.dart';
import 'package:brian_app/utils/responsive.dart';

/// Единая обертка для нижней строки ввода в чатах.
/// Держит общий layout-эталон: горизонтальные отступы + нижний отступ
/// и опциональный pointer-listener для блокировки внешнего скролла.
class ChatInputDock extends StatelessWidget {
  const ChatInputDock({
    super.key,
    required this.bottomPad,
    required this.child,
    this.leftPadding = 20,
    this.rightPadding = 10,
    this.onPointerActiveChanged,
  });

  final double bottomPad;
  final Widget child;
  final double leftPadding;
  final double rightPadding;
  final ValueChanged<bool>? onPointerActiveChanged;

  @override
  Widget build(BuildContext context) {
    final content = onPointerActiveChanged == null
        ? child
        : Listener(
            onPointerDown: (_) => onPointerActiveChanged!(true),
            onPointerUp: (_) => onPointerActiveChanged!(false),
            onPointerCancel: (_) => onPointerActiveChanged!(false),
            child: child,
          );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        leftPadding.w(context),
        0,
        rightPadding.w(context),
        bottomPad,
      ),
      child: content,
    );
  }
}
