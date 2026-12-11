import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/animations.dart';

class CircleButton extends StatefulWidget {
  final IconData? icon;
  final String? svgPath;

  /// Иконка в состоянии нажатия (Bold). Если задана, при нажатии показывается она вместо [svgPath].
  final String? svgPathPressed;
  final void Function(BuildContext) onTap;

  /// Размер кнопки (ширина и высота).
  /// Если не задан (по умолчанию -1), размер автоматически масштабируется
  /// как 35 × wScale(context) — адаптивно под любой экран.
  final double size;

  /// Если true (по умолчанию), [onTap] вызывается после короткой анимации нажатия.
  /// Это делает баунс заметным и при этом не замедляет открытие/закрытие.
  final bool callOnTapAfterAnimation;

  /// Необязательный цвет фона иконки. Если не задан, берётся из темы (surface).
  final Color? backgroundColor;

  /// Необязательный цвет иконки. Если не задан, берётся из темы (iconPrimary).
  final Color? iconColor;

  const CircleButton({
    super.key,
    this.icon,
    this.svgPath,
    this.svgPathPressed,
    required this.onTap,
    this.size = -1, // -1 = auto-scale (35 × wScale)
    this.callOnTapAfterAnimation = true,
    this.backgroundColor,
    this.iconColor,
  }) : assert(icon != null || svgPath != null,
            'Either icon or svgPath must be provided');

  @override
  State<CircleButton> createState() => _CircleButtonState();
}

class _CircleButtonState extends State<CircleButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  bool _tapConfirmed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppTokens.tapFeedback,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _controller.reset();
        if (widget.callOnTapAfterAnimation && _tapConfirmed && mounted) {
          _tapConfirmed = false;
          widget.onTap(context);
        }
      }
    });
    _scale = BouncyTapStyle.scaleAnimation(
      _controller,
      minScale: BouncyTapStyle.compactMinScale,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startBounce() {
    if (_controller.isAnimating) {
      _controller.stop();
    }
    _controller.forward(from: 0);
  }

  void _onTapDown(TapDownDetails _) {
    _startBounce();
  }

  void _onTapCancel() {
    _tapConfirmed = false;
    if (_controller.isAnimating) {
      _controller.stop();
    }
    _controller.reset();
  }

  void _onTap() {
    if (widget.callOnTapAfterAnimation) {
      _tapConfirmed = true;
      if (!_controller.isAnimating) {
        _tapConfirmed = false;
        widget.onTap(context);
      }
    } else {
      _startBounce();
      if (mounted) widget.onTap(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Авто-масштаб: если size не задан явно (-1), берём 35 пикселей макета
    final effectiveSize = widget.size < 0 ? 35.0.w(context) : widget.size;
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapCancel: _onTapCancel,
      onTap: _onTap,
      child: ScaleTransition(
        scale: _scale,
        alignment: Alignment.center,
        child: AnimatedBuilder(
          animation: _scale,
          builder: (context, _) {
            final isPressed = _scale.value < 1.0;
            final path = widget.svgPath != null &&
                    isPressed &&
                    widget.svgPathPressed != null
                ? widget.svgPathPressed!
                : widget.svgPath;
            return SizedBox(
              width: effectiveSize,
              height: effectiveSize,
              child: Container(
                width: effectiveSize,
                height: effectiveSize,
                decoration: BoxDecoration(
                  color: widget.backgroundColor ?? c.surface,
                  shape: BoxShape.circle,
                ),
                child: path != null
                    ? Center(
                        child: SvgPicture.asset(
                          path,
                          width: effectiveSize * 0.5,
                          height: effectiveSize * 0.5,
                          colorFilter: ColorFilter.mode(
                            widget.iconColor ?? c.iconPrimary,
                            BlendMode.srcIn,
                          ),
                        ),
                      )
                    : Icon(widget.icon,
                        color: widget.iconColor ?? c.iconPrimary,
                        size: effectiveSize * 0.5),
              ),
            );
          },
        ),
      ),
    );
  }
}
