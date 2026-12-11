import 'package:flutter/material.dart';

/// Горизонтальный скролл с градиентными «тенями» по краям (как ряд пресетов цвета в палитре).
class EdgeFadedHorizontalStrip extends StatelessWidget {
  const EdgeFadedHorizontalStrip({
    super.key,
    required this.controller,
    required this.fadeColor,
    required this.height,
    this.edgeFadeWidth = 22,
    required this.child,
  });

  final ScrollController controller;
  final Color fadeColor;
  final double height;
  final double edgeFadeWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final max = controller.hasClients
                ? controller.position.maxScrollExtent
                : 0.0;
            final off = controller.hasClients ? controller.offset : 0.0;
            final showLeft = max > 0 && off > 2;
            final showRight = max > 0 && off < max - 2;

            return SizedBox(
              width: constraints.maxWidth,
              height: height,
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  child,
                  if (showLeft)
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: edgeFadeWidth,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                fadeColor,
                                fadeColor.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (showRight)
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 0,
                      width: edgeFadeWidth,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerRight,
                              end: Alignment.centerLeft,
                              colors: [
                                fadeColor,
                                fadeColor.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
