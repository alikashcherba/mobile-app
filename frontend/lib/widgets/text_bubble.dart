import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/responsive.dart';

class TextBubble extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  const TextBubble({
    super.key,
    required this.child,
    this.padding,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: margin,
      padding: padding ??
          EdgeInsets.symmetric(
              horizontal: 20.w(context), vertical: 12.h(context)),
      decoration: BoxDecoration(
        color: c.fillSubtle,
        borderRadius: AppTokens.inputFieldBorderRadius,
        border: c.cardStyleBorder,
        boxShadow: c.cardShadowWithDepth,
      ),
      child: child,
    );
  }
}
