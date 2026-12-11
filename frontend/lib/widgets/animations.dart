import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/responsive.dart';

class FadeInAnimation extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;

  const FadeInAnimation({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 500),
  });

  @override
  State<FadeInAnimation> createState() => _FadeInAnimationState();
}

class _FadeInAnimationState extends State<FadeInAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    Future.delayed(widget.delay, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: widget.child,
    );
  }
}

class SlideInAnimation extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset begin;

  const SlideInAnimation({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 600),
    this.begin = const Offset(0, 30),
  });

  @override
  State<SlideInAnimation> createState() => _SlideInAnimationState();
}

class _SlideInAnimationState extends State<SlideInAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _offset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);

    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _offset = Tween<Offset>(begin: widget.begin, end: Offset.zero).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ),
    );

    Future.delayed(widget.delay, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(
            offset: _offset.value,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class ScaleInAnimation extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;

  const ScaleInAnimation({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 500),
  });

  @override
  State<ScaleInAnimation> createState() => _ScaleInAnimationState();
}

class _ScaleInAnimationState extends State<ScaleInAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);

    _scale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    Future.delayed(widget.delay, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.scale(
            scale: _scale.value,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class HandwrittenRevealText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final Duration delay;
  final Duration duration;
  final AlignmentGeometry alignment;

  const HandwrittenRevealText({
    super.key,
    required this.text,
    required this.style,
    this.delay = const Duration(milliseconds: 500),
    this.duration = const Duration(milliseconds: 800),
    this.alignment = Alignment.centerLeft,
  });

  @override
  State<HandwrittenRevealText> createState() => _HandwrittenRevealTextState();
}

class _HandwrittenRevealTextState extends State<HandwrittenRevealText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _progress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );
    Future.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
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
        return Align(
          alignment: widget.alignment,
          child: Text(
            widget.text.substring(0, visible),
            style: widget.style,
          ),
        );
      },
    );
  }
}

/// Текст Schoolbell, появляющийся и исчезающий побуквенно по внешнему прогрессу (0 = пусто, 1 = весь текст).
class HandwrittenRevealTextByProgress extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Animation<double> progress;
  final AlignmentGeometry alignment;

  const HandwrittenRevealTextByProgress({
    super.key,
    required this.text,
    required this.style,
    required this.progress,
    this.alignment = Alignment.centerLeft,
  });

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
      animation: progress,
      builder: (context, _) {
        final len = text.length;
        final rawVisible = (len * progress.value).round().clamp(0, len);
        final visible = _clampToUtf16Boundary(text, rawVisible);
        return Align(
          alignment: alignment,
          child: Text(
            text.substring(0, visible),
            style: style,
          ),
        );
      },
    );
  }
}

class HandwrittenSectionWithArrows extends StatefulWidget {
  final String text;
  final TextStyle textStyle;
  final Duration delay;
  final Duration textDuration;
  final Duration arrowDuration;
  final Widget Function(double arrowProgress, double textWidth) buildArrows;
  final double? maxWidth;

  const HandwrittenSectionWithArrows({
    super.key,
    required this.text,
    required this.textStyle,
    this.delay = const Duration(milliseconds: 600),
    this.textDuration = const Duration(milliseconds: 800),
    this.arrowDuration = const Duration(milliseconds: 1000),
    required this.buildArrows,
    this.maxWidth,
  });

  @override
  State<HandwrittenSectionWithArrows> createState() =>
      _HandwrittenSectionWithArrowsState();
}

class _HandwrittenSectionWithArrowsState
    extends State<HandwrittenSectionWithArrows>
    with SingleTickerProviderStateMixin {
  late AnimationController _arrowController;
  late Animation<double> _arrowProgress;

  @override
  void initState() {
    super.initState();
    _arrowController = AnimationController(
      vsync: this,
      duration: widget.arrowDuration,
    );
    _arrowProgress = CurvedAnimation(
      parent: _arrowController,
      curve: Curves.linear,
    );
    Future.delayed(widget.delay, () {
      if (mounted) _arrowController.forward();
    });
  }

  @override
  void dispose() {
    _arrowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxAvailableWidth =
        widget.maxWidth ?? MediaQuery.of(context).size.width - 32;

    // Вычисляем оптимальный размер шрифта
    TextStyle effectiveStyle = widget.textStyle;
    final baseFontSize = widget.textStyle.fontSize ?? 16.0;

    // Проверяем нужно ли уменьшать размер шрифта
    for (int i = 0; i < 3; i++) {
      final testSize = baseFontSize - (i * 2.0);
      final testStyle = widget.textStyle.copyWith(fontSize: testSize);
      final textPainter = TextPainter(
        text: TextSpan(text: widget.text, style: testStyle),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout(minWidth: 0, maxWidth: double.infinity);

      if (textPainter.width <= maxAvailableWidth) {
        effectiveStyle = testStyle;
        break;
      }
    }

    final textPainter = TextPainter(
      text: TextSpan(text: widget.text, style: effectiveStyle),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: 0, maxWidth: double.infinity);
    final textWidth = textPainter.width;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Center(
          child: HandwrittenRevealText(
            text: widget.text,
            style: effectiveStyle,
            delay: widget.delay,
            duration: widget.textDuration,
            alignment: Alignment.center,
          ),
        ),
        SizedBox(height: 8.h(context)),
        AnimatedBuilder(
          animation: _arrowProgress,
          builder: (context, _) =>
              widget.buildArrows(_arrowProgress.value, textWidth),
        ),
      ],
    );
  }
}

class FloatingAnimation extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final double offset;

  const FloatingAnimation({
    super.key,
    required this.child,
    this.duration = const Duration(seconds: 2),
    this.offset = 10.0,
  });

  @override
  State<FloatingAnimation> createState() => _FloatingAnimationState();
}

class _FloatingAnimationState extends State<FloatingAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = Tween<double>(begin: 0, end: widget.offset).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _animation.value),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class StaggeredContentReveal extends StatelessWidget {
  final double progress;
  final List<Widget> children;

  const StaggeredContentReveal({
    super.key,
    required this.progress,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final n = children.length;
    final step = 1.0 / n;
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        for (int i = 0; i < n; i++)
          Opacity(
            opacity: ((progress - i * step) / step).clamp(0.0, 1.0),
            child: children[i],
          ),
      ],
    );
  }
}

/// Высота внутренней тени (градиент) сверху и снизу, как у попапов.
const double _mainBlockShadowHeight = 28.0;

class AnimatedMainBlock extends StatelessWidget {
  final Widget? child;
  final Widget Function(BuildContext context)? builder;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final bool showTopShadow;
  final bool showBottomShadow;

  const AnimatedMainBlock({
    super.key,
    this.child,
    this.builder,
    this.margin,
    this.padding,
    this.showTopShadow = true,
    this.showBottomShadow = true,
  }) : assert(child != null || builder != null, 'Provide child or builder');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final baseMargin = margin ?? EdgeInsets.zero;
    final content = builder != null ? builder!(context) : child!;
    final shadowColor = c.background;
    return Container(
      margin: baseMargin,
      child: ClipRect(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: c.background,
          padding: padding,
          child: Stack(
            children: [
              content,
              if (showTopShadow)
                // Внутренняя тень сверху (как у попапов)
                Positioned(
                  top: -1,
                  left: 0,
                  right: 0,
                  height: _mainBlockShadowHeight,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            shadowColor,
                            shadowColor.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (showBottomShadow)
                // Внутренняя тень снизу (как у попапов)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: _mainBlockShadowHeight,
                  child: IgnorePointer(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRect(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 1, sigmaY: 1),
                            child: const SizedBox.expand(),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                shadowColor,
                                shadowColor.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wraps a list item to shrink+fade at viewport edges during scroll.
class ScrollEdgeEffect extends StatefulWidget {
  final Widget child;

  /// Fade/scale zone height at the top of the viewport.
  final double topEdge;

  /// Fade/scale zone height at the bottom of the viewport.
  final double bottomEdge;

  const ScrollEdgeEffect({
    super.key,
    required this.child,
    this.topEdge = 70,
    this.bottomEdge = 50,
  });

  @override
  State<ScrollEdgeEffect> createState() => _ScrollEdgeEffectState();
}

class _ScrollEdgeEffectState extends State<ScrollEdgeEffect> {
  ScrollPosition? _scrollPosition;
  ScrollableState? _scrollable;
  double _factor = 1.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scrollable = Scrollable.of(context);
    final pos = _scrollable!.position;
    if (pos != _scrollPosition) {
      _scrollPosition?.removeListener(_onScroll);
      _scrollPosition = pos;
      _scrollPosition!.addListener(_onScroll);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onScroll();
    });
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (!mounted || _scrollable == null || _scrollPosition == null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final vpBox = _scrollable!.context.findRenderObject() as RenderBox?;
    if (vpBox == null || !vpBox.hasSize) return;

    final pixels = _scrollPosition!.pixels;
    final maxExtent = _scrollPosition!.maxScrollExtent;

    final itemGlobal = box.localToGlobal(Offset.zero);
    final vpGlobal = vpBox.localToGlobal(Offset.zero);

    final itemTop = itemGlobal.dy - vpGlobal.dy;
    final itemBottom = itemTop + box.size.height;
    final vpHeight = vpBox.size.height;

    double f = 1.0;
    if (pixels > 0 && itemTop < widget.topEdge) {
      f = (itemTop / widget.topEdge).clamp(0.0, 1.0);
    }
    if (pixels < maxExtent && itemBottom > vpHeight - widget.bottomEdge) {
      final bf =
          ((vpHeight - itemBottom + widget.bottomEdge) / widget.bottomEdge)
              .clamp(0.0, 1.0);
      if (bf < f) f = bf;
    }

    if ((f - _factor).abs() > 0.01) {
      setState(() => _factor = f);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: _factor.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: 0.78 + 0.22 * _factor,
        child: widget.child,
      ),
    );
  }
}

/// Wraps a list item to animate in with staggered opacity + scale.
/// Parent should drive [progress] from 0 to 1 (e.g. over totalDurationMs).
/// [totalItemCount] and [staggerStepMs] define stagger; [durationMs] is each item's in duration.
class StaggeredListItemAnimation extends StatelessWidget {
  final double progress;
  final int index;
  final int totalItemCount;
  final Widget child;
  final int staggerStepMs;
  final double durationMs;
  final double startScale;

  const StaggeredListItemAnimation({
    super.key,
    required this.progress,
    required this.index,
    required this.totalItemCount,
    required this.child,
    this.staggerStepMs = 45,
    this.durationMs = 400,
    this.startScale = 0.96,
  });

  @override
  Widget build(BuildContext context) {
    final totalDurationMs = durationMs + (totalItemCount - 1) * staggerStepMs;
    final t =
        ((progress * totalDurationMs - index * staggerStepMs) / durationMs)
            .clamp(0.0, 1.0);
    final curveT = Curves.easeOutCubic.transform(t);
    final opacity = curveT;
    final scale = startScale + (1 - startScale) * curveT;
    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

/// Параметры scale-анимации ([BouncyInkWell], [ScaleOnTap]): плавный цикл без резких easeOut.
abstract final class BouncyTapStyle {
  static const Duration duration = AppTokens.tapFeedback;
  static const double minScale = 0.976;

  /// Круглые и компактные контролы — чуть глубже [minScale], без резкого «удара».
  static const double compactMinScale = 0.942;

  static Animation<double> scaleAnimation(
    AnimationController controller, {
    double minScale = BouncyTapStyle.minScale,
  }) {
    return TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: minScale)
            .chain(CurveTween(curve: Curves.easeInOutQuart)),
        weight: 34,
      ),
      TweenSequenceItem(
        tween: Tween(begin: minScale, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOutQuart)),
        weight: 66,
      ),
    ]).animate(CurvedAnimation(parent: controller, curve: Curves.linear));
  }
}

/// Обёртка: при тапе проигрывает анимацию уменьшение→увеличение и вызывает [onTap].
/// По умолчанию [onTap] сразу при тапе (как [CircleButton]); при [callOnTapAfterAnimation] — после цикла.
class ScaleOnTap extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final bool callOnTapAfterAnimation;

  const ScaleOnTap({
    super.key,
    required this.child,
    required this.onTap,
    this.callOnTapAfterAnimation = false,
  });

  @override
  State<ScaleOnTap> createState() => _ScaleOnTapState();
}

class _ScaleOnTapState extends State<ScaleOnTap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  bool _tapConfirmed = false;
  bool _hadTapDownInCurrentGesture = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: BouncyTapStyle.duration,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _controller.reset();
        if (widget.callOnTapAfterAnimation && _tapConfirmed && mounted) {
          _tapConfirmed = false;
          widget.onTap();
        }
      }
    });
    _scale = BouncyTapStyle.scaleAnimation(_controller);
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

  void _handleTapDown(TapDownDetails _) {
    _hadTapDownInCurrentGesture = true;
    _startBounce();
  }

  void _handleTapCancel() {
    _hadTapDownInCurrentGesture = false;
    _tapConfirmed = false;
    if (_controller.isAnimating) {
      _controller.stop();
    }
    _controller.reset();
  }

  void _handleTap() {
    if (widget.callOnTapAfterAnimation) {
      _tapConfirmed = true;
      if (!_controller.isAnimating) {
        _tapConfirmed = false;
        widget.onTap();
      }
    } else {
      if (!_hadTapDownInCurrentGesture) {
        _startBounce();
      }
      if (mounted) widget.onTap();
    }
    _hadTapDownInCurrentGesture = false;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapCancel: _handleTapCancel,
      onTap: _handleTap,
      child: ScaleTransition(
        scale: _scale,
        child: widget.child,
      ),
    );
  }
}

/// Лёгкий scale bounce + ripple. Не использовать вокруг [TextField] / полей ввода.
///
/// Ритм и кривые по умолчанию совпадают с пульсом красной обводки полей (easeOut → easeIn,
/// полный цикл [duration]).
///
/// При [splashEnabled] == false — только bounce через [Transform.scale], без Material/InkWell
/// (для текста и ссылок на цветном фоне).
class BouncyInkWell extends StatefulWidget {
  const BouncyInkWell({
    super.key,
    required this.onTap,
    required this.child,
    this.materialColor = Colors.transparent,
    this.shape,
    this.borderRadius,
    this.side,
    this.minScale = BouncyTapStyle.minScale,
    this.duration = BouncyTapStyle.duration,
    this.splashEnabled = true,
  });

  final VoidCallback onTap;
  final Widget child;
  final Color materialColor;
  final ShapeBorder? shape;

  /// Если [shape] null — скругление прямоугольника (pill).
  final BorderRadius? borderRadius;
  final BorderSide? side;
  final double minScale;
  final Duration duration;
  final bool splashEnabled;

  @override
  State<BouncyInkWell> createState() => _BouncyInkWellState();
}

class _BouncyInkWellState extends State<BouncyInkWell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  late final Animation<double> _scale =
      BouncyTapStyle.scaleAnimation(_controller, minScale: widget.minScale);
  bool _hadTapDownInCurrentGesture = false;

  void _onAnimStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _controller.reset();
    }
  }

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_onAnimStatus);
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onAnimStatus);
    _controller.dispose();
    super.dispose();
  }

  void _startBounce() {
    if (_controller.isAnimating) {
      _controller.stop();
    }
    _controller.forward(from: 0);
  }

  void _handleTapDown(TapDownDetails _) {
    _hadTapDownInCurrentGesture = true;
    _startBounce();
  }

  void _handleTapCancel() {
    _hadTapDownInCurrentGesture = false;
    if (_controller.isAnimating) {
      _controller.stop();
    }
    _controller.reset();
  }

  void _handleTap() {
    widget.onTap();
    if (!_hadTapDownInCurrentGesture && !_controller.isAnimating) {
      _startBounce();
    }
    _hadTapDownInCurrentGesture = false;
  }

  ShapeBorder _effectiveShape() {
    if (widget.shape != null) {
      return widget.shape!;
    }
    if (widget.borderRadius != null) {
      return RoundedRectangleBorder(
        borderRadius: widget.borderRadius!,
        side: widget.side ?? BorderSide.none,
      );
    }
    return const RoundedRectangleBorder();
  }

  ShapeBorder? _inkWellShape() {
    if (widget.shape is CircleBorder) {
      return const CircleBorder();
    }
    if (widget.borderRadius != null) {
      return RoundedRectangleBorder(borderRadius: widget.borderRadius!);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final shape = _effectiveShape();
    final clip = widget.shape != null || widget.borderRadius != null;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scaled = Transform.scale(
          scale: _scale.value,
          alignment: Alignment.center,
          child: child,
        );
        if (!widget.splashEnabled) {
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapDown: _handleTapDown,
            onTapCancel: _handleTapCancel,
            onTap: _handleTap,
            child: scaled,
          );
        }
        return Transform.scale(
          scale: _scale.value,
          alignment: Alignment.center,
          child: Material(
            color: widget.materialColor,
            shape: shape,
            clipBehavior: clip ? Clip.antiAlias : Clip.none,
            child: InkWell(
              customBorder: _inkWellShape(),
              onTapDown: _handleTapDown,
              onTapCancel: _handleTapCancel,
              onTap: _handleTap,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
