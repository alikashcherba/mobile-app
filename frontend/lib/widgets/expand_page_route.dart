import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/theme/app_icons.dart';

/// Отступ контента попапа ОТ SafeArea-сверху (высота топ-бара + заголовок).
/// Фактический top = MediaQuery.paddingOf(context).top + kPopupTopInset.
/// Уменьшен, чтобы попап-экраны (кошелёк, календарь, профиль, уведомления и т.п.)
/// визуально открывались почти на весь экран.
const double kPopupTopInset = 0;

/// Для маршрутов без свайпа — notifier с нулём, чтобы не плодить экземпляры.
final _zeroDragOffset = ValueNotifier<double>(0);

/// Защита от двойного [Navigator.push] при двойном срабатывании (тот же [title] подряд).
String? _lastOpenExpandTitle;
DateTime? _lastOpenExpandTime;

Future<T?> openExpandPage<T>(
  BuildContext sourceContext, {
  required String title,
  required Widget child,
  Widget? headerTrailing,
  bool scrollable = true,
  double sourceRadius = 20,

  /// Не показывать строку «заголовок + круглая закрыть» (например профиль рендерит свой верх).
  bool hideStandardHeader = false,

  /// Шапка с градиентом (детали челленджа): заголовок и [headerBelowTitle] на градиенте, [child] — на обычном фоне снизу.
  BoxDecoration? headerBackgroundDecoration,
  Widget? headerBelowTitle,
  /// Кастомный заголовок вместо [Text] (например однострочный с fade в градиент).
  Widget? headerTitle,
  TextStyle? titleTextStyle,
  Color? bodyBackgroundColor,
  double bodyTopRadius = AppTokens.radius24,

  /// Карточка попапа от y=0 (под статус-бар). Нужно для градиентной шапки челленджа.
  bool fillFromTopOfScreen = false,

  /// Отключает скругление и клип карточки (например, полноэкранный профиль).
  bool clipWithRoundedCorners = true,

  /// Слой поверх всей карточки (шапка + body), не клипнутый белым контейнером.
  final ValueNotifier<Widget?>? stackOverlaySlot,

  /// Когда [value] == true, стандартная шапка (заголовок + круглая закрыть) скрыта — дочерний экран сам рисует оверлей.
  final ValueNotifier<bool>? hidePageHeader,

  /// Отступы вокруг [child] в белом body (только ветка с градиентной шапкой и scrollable: false).
  EdgeInsetsGeometry bodyContentPadding =
      const EdgeInsets.all(AppTokens.spacing20),

  /// Вертикальный зазор между градиентной зоной и верхом белой панели (если задан [headerBelowTitle]).
  double gradientToBodyTopGap = AppTokens.spacing24 + AppTokens.spacing24,

  /// Нижний отступ контента в скролле градиента (под [headerBelowTitle]); иначе 0.
  double gradientHeaderScrollBottomPadding = AppTokens.spacing24,

  /// Вертикальный скролл в зоне градиента (заголовок + [headerBelowTitle]).
  bool gradientHeaderScrollable = true,

  /// Вертикальное деление: градиент (шапка + [headerBelowTitle]) и белая панель. По умолчанию 1 : 3.
  int gradientAreaFlex = 1,
  int bodyAreaFlex = 3,

  /// Белая панель только по высоте контента (без пустого белого под текстом); снизу снова виден градиент.
  /// Имеет смысл при [scrollable]: false и градиентной шапке (экран итога в архиве).
  bool bodyLooseHeight = false,

  /// Сдвиг белой панели вверх (px), чтобы визуально поднять закруглённый прямоугольник (архив с итогом).
  double bodyVisualOverlapTop = 0,

  /// Нижний край белой панели всегда у нижнего края экрана; высота только
  /// [bodyAreaFlex] / ([gradientAreaFlex] + [bodyAreaFlex]) × высота (плюс [bodyVisualOverlapTop]).
  /// Градиент и [headerBelowTitle] скроллятся в оставшейся области ([gradientHeaderScrollable] должен быть true).
  bool bodyPinnedToBottom = false,
}) {
  final now = DateTime.now();
  if (_lastOpenExpandTitle == title &&
      _lastOpenExpandTime != null &&
      now.difference(_lastOpenExpandTime!) <
          const Duration(milliseconds: 380)) {
    return Future<T?>.value(null);
  }
  _lastOpenExpandTitle = title;
  _lastOpenExpandTime = now;

  HapticService.instance.selectionClick();
  final dragOffset = ValueNotifier<double>(0);
  return Navigator.of(sourceContext, rootNavigator: true).push<T>(
    PopupPageRoute<T>(
      page: _ExpandablePage(
        title: title,
        hideStandardHeader: hideStandardHeader,
        headerTrailing: headerTrailing,
        scrollable: scrollable,
        dragOffset: dragOffset,
        headerBackgroundDecoration: headerBackgroundDecoration,
        headerBelowTitle: headerBelowTitle,
        headerTitle: headerTitle,
        titleTextStyle: titleTextStyle,
        bodyBackgroundColor: bodyBackgroundColor,
        bodyTopRadius: bodyTopRadius,
        stackOverlaySlot: stackOverlaySlot,
        hidePageHeader: hidePageHeader,
        bodyContentPadding: bodyContentPadding,
        gradientToBodyTopGap: gradientToBodyTopGap,
        gradientHeaderScrollBottomPadding: gradientHeaderScrollBottomPadding,
        gradientHeaderScrollable: gradientHeaderScrollable,
        gradientAreaFlex: gradientAreaFlex,
        bodyAreaFlex: bodyAreaFlex,
        bodyLooseHeight: bodyLooseHeight,
        bodyVisualOverlapTop: bodyVisualOverlapTop,
        bodyPinnedToBottom: bodyPinnedToBottom,
        child: child,
      ),
      dragOffset: dragOffset,
      fillFromTopOfScreen: fillFromTopOfScreen,
      clipWithRoundedCorners: clipWithRoundedCorners,
    ),
  );
}

Future<T?> openExpandPageRaw<T>(
  BuildContext sourceContext, {
  required Widget page,
  double sourceRadius = 20,
  Color? cardColor,
  bool circularReveal = false,
}) {
  HapticService.instance.selectionClick();
  return Navigator.of(sourceContext, rootNavigator: true).push<T>(
    PopupPageRoute<T>(page: page, cardColor: cardColor),
  );
}

/// Маршрут со slide-переходом и прозрачным фоном (под ним виден предыдущий экран).
class _SlidePageRoute<T> extends PageRouteBuilder<T> {
  _SlidePageRoute({required Widget page})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: AppTokens.slideForward,
          reverseTransitionDuration: AppTokens.slideReverse,
          opaque: false,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curve = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1.0, 0.0),
                end: Offset.zero,
              ).animate(curve),
              child: child,
            );
          },
        );
}

/// Slide transition (right → left). Route is non-opaque so the previous screen (e.g. friends list) stays visible under transparent areas when swiping back.
Future<T?> openSlidePage<T>(BuildContext context, {required Widget page}) {
  HapticService.instance.selectionClick();
  return Navigator.of(context, rootNavigator: true)
      .push<T>(_SlidePageRoute<T>(page: page));
}

/// Попап-маршрут: экран открывается сразу на полную высоту с отступом [kPopupTopInset] сверху (без анимации круга).
class PopupPageRoute<T> extends PageRoute<T> {
  final Widget page;
  final Color? cardColor;

  /// Когда задан, смещение по Y для свайпа вниз (двигается весь попап с фоном и скруглением).
  final ValueNotifier<double>? dragOffset;

  /// true: верх карточки совпадает с верхом экрана (градиент под статус-баром).
  final bool fillFromTopOfScreen;
  final bool clipWithRoundedCorners;

  PopupPageRoute({
    required this.page,
    this.cardColor,
    this.dragOffset,
    this.fillFromTopOfScreen = false,
    this.clipWithRoundedCorners = true,
  });

  @override
  Duration get transitionDuration => AppTokens.popupForward;

  @override
  Duration get reverseTransitionDuration => AppTokens.popupReverse;

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => true;

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) =>
      page;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInOutQuart,
    );
    final radius = AppTokens.popupBorderRadius;
    final cardContent = clipWithRoundedCorners
        ? Container(
            decoration: BoxDecoration(
              borderRadius: radius,
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: FadeTransition(
                opacity: curve,
                child: child,
              ),
            ),
          )
        : FadeTransition(
            opacity: curve,
            child: child,
          );
    final notifier = dragOffset ?? _zeroDragOffset;
    return _PopupTransitionLayout(
      curve: curve,
      notifier: notifier,
      cardContent: cardContent,
      fillFromTopOfScreen: fillFromTopOfScreen,
    );
  }
}

/// Удерживает попап на месте при открытии внутренней модалки: замеряет
/// эталонную позицию и компенсирует смещение обратным Transform.translate.
class _PopupTransitionLayout extends StatefulWidget {
  final CurvedAnimation curve;
  final ValueNotifier<double> notifier;
  final Widget cardContent;
  final bool fillFromTopOfScreen;

  const _PopupTransitionLayout({
    required this.curve,
    required this.notifier,
    required this.cardContent,
    this.fillFromTopOfScreen = false,
  });

  @override
  State<_PopupTransitionLayout> createState() => _PopupTransitionLayoutState();
}

class _PopupTransitionLayoutState extends State<_PopupTransitionLayout> {
  double? _frozenHeight;
  double? _frozenWidth;
  final GlobalKey _stackKey = GlobalKey();

  /// Глобальная Y координата верха карточки — фиксируем при открытии попапа.
  double? _targetCardTopGlobal;

  /// Текущий top-left оверлея (Stack) в глобальных координатах — обновляем при каждом замере.
  Offset? _overlayTopLeft;

  /// Не копить addPostFrameCallback на каждый build (AnimatedBuilder → десятки/сек), иначе
  /// после закрытия маршрута возможны setState на defunct element.
  bool _overlayMeasureScheduled = false;

  void _scheduleOverlayMeasure() {
    if (!mounted || widget.curve.value < 0.999 || _overlayMeasureScheduled) {
      return;
    }
    _overlayMeasureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _overlayMeasureScheduled = false;
        return;
      }
      _overlayMeasureScheduled = false;
      _measureAndUpdateOverlay();
    });
  }

  void _measureAndUpdateOverlay() {
    if (!mounted || widget.curve.value < 0.999) return;
    final ctx = _stackKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final topLeft = box.localToGlobal(Offset.zero);
    final safeTop = MediaQuery.paddingOf(ctx).top;
    if (_targetCardTopGlobal == null) {
      setState(() {
        _targetCardTopGlobal = topLeft.dy +
            (widget.fillFromTopOfScreen ? 0.0 : (safeTop + kPopupTopInset));
        _overlayTopLeft = topLeft;
      });
      return;
    }
    if (_overlayTopLeft == null || _overlayTopLeft!.dy != topLeft.dy) {
      setState(() => _overlayTopLeft = topLeft);
    }
  }

  @override
  Widget build(BuildContext context) {
    if ((_frozenHeight == null || _frozenWidth == null) &&
        widget.curve.value >= 0.999) {
      final view = View.maybeOf(context);
      if (view != null) {
        final physical = view.physicalSize;
        final dpr = MediaQuery.devicePixelRatioOf(context);
        if (physical.width > 0 && physical.height > 0) {
          _frozenHeight = physical.height / dpr;
          _frozenWidth = physical.width / dpr;
        }
      }
      if (_frozenHeight == null) {
        final size = MediaQuery.sizeOf(context);
        _frozenHeight = size.height;
        _frozenWidth = size.width;
      }
    }
    final overlayHeight = _frozenHeight ?? MediaQuery.sizeOf(context).height;
    final overlayWidth = _frozenWidth ?? MediaQuery.sizeOf(context).width;

    Widget content = AnimatedBuilder(
      animation: widget.curve,
      builder: (context, _) {
        final safeTop = MediaQuery.paddingOf(context).top;
        final targetTop =
            widget.fillFromTopOfScreen ? 0.0 : (safeTop + kPopupTopInset);
        final animatedTop = overlayHeight * (1 - widget.curve.value) +
            targetTop * widget.curve.value;
        final drag = widget.notifier.value;
        final baseCardTop = animatedTop + drag;
        final cardHeight =
            (overlayHeight - baseCardTop).clamp(0.0, double.infinity);
        // Когда попап открыт — привязываем верх карточки к зафиксированной глобальной Y,
        // чтобы при открытии внутренней модалки (список судей) попап не смещался вниз.
        final bool useFixedGlobal = widget.curve.value >= 0.999 &&
            _targetCardTopGlobal != null &&
            _overlayTopLeft != null;
        final double cardTop = useFixedGlobal
            ? (_targetCardTopGlobal! - _overlayTopLeft!.dy)
                .clamp(0.0, overlayHeight - 1)
            : baseCardTop;
        final double cardHeightFinal = useFixedGlobal
            ? (overlayHeight - cardTop).clamp(0.0, double.infinity)
            : cardHeight;
        return ListenableBuilder(
          listenable: widget.notifier,
          builder: (context, _) => Stack(
            key: _stackKey,
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: cardTop,
                left: 0,
                right: 0,
                height: cardHeightFinal,
                child: SizedBox(
                  width: overlayWidth,
                  child: widget.cardContent,
                ),
              ),
            ],
          ),
        );
      },
    );
    _scheduleOverlayMeasure();
    return content;
  }
}

class _ExpandablePage extends StatefulWidget {
  final String title;
  final bool hideStandardHeader;
  final Widget? headerTrailing;
  final Widget child;
  final bool scrollable;
  final ValueNotifier<double> dragOffset;

  final BoxDecoration? headerBackgroundDecoration;
  final Widget? headerBelowTitle;
  final Widget? headerTitle;
  final TextStyle? titleTextStyle;
  final Color? bodyBackgroundColor;
  final double bodyTopRadius;
  final ValueNotifier<Widget?>? stackOverlaySlot;
  final ValueNotifier<bool>? hidePageHeader;
  final EdgeInsetsGeometry bodyContentPadding;
  final double gradientToBodyTopGap;
  final double gradientHeaderScrollBottomPadding;

  /// После hot reload старый [Element] иногда отдаёт null — в UI трактуем как `true`.
  final bool? gradientHeaderScrollable;
  final int gradientAreaFlex;
  final int bodyAreaFlex;
  final bool bodyLooseHeight;
  final double bodyVisualOverlapTop;
  final bool bodyPinnedToBottom;

  const _ExpandablePage({
    required this.title,
    this.hideStandardHeader = false,
    this.headerTrailing,
    required this.dragOffset,
    this.scrollable = true,
    this.headerBackgroundDecoration,
    this.headerBelowTitle,
    this.headerTitle,
    this.titleTextStyle,
    this.bodyBackgroundColor,
    this.bodyTopRadius = AppTokens.radius24,
    this.stackOverlaySlot,
    this.hidePageHeader,
    this.bodyContentPadding = const EdgeInsets.all(AppTokens.spacing20),
    this.gradientToBodyTopGap = AppTokens.spacing24 + AppTokens.spacing24,
    this.gradientHeaderScrollBottomPadding = AppTokens.spacing24,
    this.gradientHeaderScrollable = true,
    this.gradientAreaFlex = 1,
    this.bodyAreaFlex = 3,
    this.bodyLooseHeight = false,
    this.bodyVisualOverlapTop = 0,
    this.bodyPinnedToBottom = false,
    required this.child,
  });

  @override
  State<_ExpandablePage> createState() => _ExpandablePageState();
}

class _ExpandablePageState extends State<_ExpandablePage>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  bool _showTopShadow = false;
  bool _showBottomShadow = false;

  /// Порог смахивания вниз (px) для закрытия попапа (только при перетаскивании шапки).
  static const double _swipeDownCloseThreshold = 150;

  AnimationController? _springBackController;
  double _dragStartForSpring = 0;

  @override
  void initState() {
    super.initState();
    _springBackController = AnimationController(
      vsync: this,
      duration: AppTokens.popupReverse,
    );
    _springBackController!.addListener(_onSpringBackTick);
    _springBackController!.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.dragOffset.value = 0;
        _springBackController?.reset();
      }
    });
    if (widget.scrollable) {
      _scrollController.addListener(_onScroll);
    }
  }

  void _onSpringBackTick() {
    if (!mounted || _springBackController == null) return;
    final t = Curves.easeOutCubic.transform(_springBackController!.value);
    widget.dragOffset.value = _dragStartForSpring * (1 - t);
  }

  void _onScroll() {
    if (!mounted) return;
    final top = _scrollController.offset > 0;
    final bottom = _scrollController.position.pixels <
        _scrollController.position.maxScrollExtent;
    if (top != _showTopShadow || bottom != _showBottomShadow) {
      setState(() {
        _showTopShadow = top;
        _showBottomShadow = bottom;
      });
    }
  }

  @override
  void dispose() {
    _springBackController?.removeListener(_onSpringBackTick);
    _springBackController?.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    widget.stackOverlaySlot?.dispose();
    super.dispose();
  }

  static const _shadowHeight = 28.0;

  SystemUiOverlayStyle _popupOverlayStyle(AppColors c) {
    final isDark = c.isDark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  Widget _buildHeader(BuildContext context, AppColors c) {
    if (widget.hideStandardHeader) {
      return const SizedBox.shrink();
    }

    Widget titleBar() {
      final gradientHeader = widget.headerBackgroundDecoration != null;
      final titleStyle = gradientHeader
          ? (widget.titleTextStyle ??
              Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: Colors.white))
          : Theme.of(context).textTheme.titleLarge;

      return LayoutBuilder(
        builder: (context, constraints) {
          const kHeaderMinHeight = 80.0;
          final maxH = constraints.maxHeight;
          // И градиентная шапка челленджа: при сильном сжатии (клавиатура, split view)
          // без FittedBox Column с заголовком и кнопками переполняет родителя.
          final useScale = maxH.isFinite && maxH > 0 && maxH < kHeaderMinHeight;
          final content = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: _onVerticalDragUpdate,
            onVerticalDragEnd: _onVerticalDragEnd,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spacing20,
                    vertical: AppTokens.spacing12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: widget.headerTitle ??
                            Text(
                              widget.title,
                              softWrap: true,
                              style: titleStyle,
                            ),
                      ),
                      if (widget.headerTrailing != null) ...[
                        const SizedBox(width: AppTokens.spacing12),
                        widget.headerTrailing!,
                      ],
                      const SizedBox(width: AppTokens.spacing12),
                      CircleButton(
                        size: 35,
                        svgPath: AppIcons.closeSquareLight,
                        svgPathPressed: AppIcons.closeSquare,
                        backgroundColor:
                            gradientHeader ? c.gradientHeaderControlFill : null,
                        iconColor:
                            gradientHeader ? c.gradientHeaderControlIcon : null,
                        onTap: (context) {
                          HapticService.instance.selectionClick();
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
          final maxW = constraints.maxWidth;
          return ClipRect(
            child: useScale
                ? SizedBox(
                    height: maxH,
                    width: maxW,
                    child: FittedBox(
                      fit: BoxFit.fitHeight,
                      alignment: Alignment.center,
                      child: SizedBox(width: maxW, child: content),
                    ),
                  )
                : content,
          );
        },
      );
    }

    if (widget.hidePageHeader != null) {
      return ValueListenableBuilder<bool>(
        valueListenable: widget.hidePageHeader!,
        builder: (context, hidden, _) {
          if (hidden) return const SizedBox.shrink();
          return titleBar();
        },
      );
    }

    return titleBar();
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (!mounted) return;
    final n = widget.dragOffset;
    n.value += details.delta.dy;
    if (n.value < 0) n.value = 0;
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    _applyDragEnd(details.velocity.pixelsPerSecond.dy);
  }

  void _applyDragEnd([double velocityDy = 0]) {
    final value = widget.dragOffset.value;
    final shouldClose =
        value >= _swipeDownCloseThreshold || (velocityDy > 300 && value > 20);
    if (shouldClose && mounted) {
      HapticService.instance.selectionClick();
      Navigator.of(context).pop();
    } else if (mounted && value > 0) {
      _dragStartForSpring = value;
      _springBackController?.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bodyBg = widget.bodyBackgroundColor ?? c.background;
    final shadowColor = bodyBg;

    if (widget.headerBackgroundDecoration != null) {
      final headerDeco = widget.headerBackgroundDecoration!;
      final gradientHeaderScrollable = widget.gradientHeaderScrollable ?? true;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: _popupOverlayStyle(c),
        child: Material(
          color: Colors.transparent,
          child: MediaQuery.removeViewInsets(
            context: context,
            removeLeft: true,
            removeTop: true,
            removeRight: true,
            removeBottom: true,
            child: SafeArea(
              top: false,
              bottom: false,
              left: !widget.hideStandardHeader,
              right: !widget.hideStandardHeader,
              child: ClipRect(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isCollapsed = constraints.maxHeight < 120;
                    final header = _buildHeader(context, c);
                    final topInset = MediaQuery.paddingOf(context).top;
                    if (isCollapsed) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(
                                maxHeight: constraints.maxHeight),
                            child: DecoratedBox(
                              decoration: headerDeco,
                              child: Padding(
                                padding: EdgeInsets.only(top: topInset),
                                child: header,
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    final useLooseBodyHeight =
                        widget.bodyLooseHeight && !widget.scrollable;
                    final topBodyPad = widget.bodyPinnedToBottom
                        ? 0.0
                        : (widget.headerBelowTitle != null
                            ? widget.gradientToBodyTopGap
                            : 0.0);
                    final paddedBodyCore = Padding(
                      padding: EdgeInsets.only(top: topBodyPad),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: bodyBg,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(widget.bodyTopRadius),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: c.innerShadow.withValues(
                                alpha: c.isDark ? 0.28 : 0.09,
                              ),
                              blurRadius: c.isDark ? 20 : 16,
                              offset: const Offset(0, -4),
                            ),
                            ...c.cardShadow,
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(widget.bodyTopRadius),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Positioned.fill(
                                child: widget.scrollable
                                    ? ListView(
                                        clipBehavior: Clip.hardEdge,
                                        controller: _scrollController,
                                        padding: const EdgeInsets.fromLTRB(
                                          AppTokens.spacing20,
                                          AppTokens.spacing16,
                                          AppTokens.spacing20,
                                          AppTokens.spacing20,
                                        ),
                                        children: [widget.child],
                                      )
                                    : Padding(
                                        padding: widget.bodyContentPadding,
                                        child: widget.child,
                                      ),
                              ),
                              if (_showTopShadow)
                                Positioned(
                                  top: -1,
                                  left: 0,
                                  right: 0,
                                  height: _shadowHeight,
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
                              if (_showBottomShadow)
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  height: _shadowHeight,
                                  child: IgnorePointer(
                                    child: DecoratedBox(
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
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                    final paddedBody = (!widget.bodyPinnedToBottom &&
                            widget.bodyVisualOverlapTop > 0)
                        ? Transform.translate(
                            offset: Offset(
                              0,
                              -widget.bodyVisualOverlapTop,
                            ),
                            child: paddedBodyCore,
                          )
                        : paddedBodyCore;

                    final pinBottom =
                        widget.bodyPinnedToBottom && gradientHeaderScrollable;
                    if (pinBottom) {
                      final totalFlex =
                          widget.gradientAreaFlex + widget.bodyAreaFlex;
                      final hSlot = constraints.maxHeight *
                          widget.bodyAreaFlex /
                          totalFlex;
                      final topGap = widget.headerBelowTitle != null
                          ? widget.gradientToBodyTopGap
                          : 0.0;
                      final whiteHeight =
                          (hSlot - topGap + widget.bodyVisualOverlapTop)
                              .clamp(0.0, constraints.maxHeight);
                      return Stack(
                        fit: StackFit.expand,
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: headerDeco,
                            ),
                          ),
                          Positioned.fill(
                            child: SingleChildScrollView(
                              clipBehavior: Clip.hardEdge,
                              physics: const BouncingScrollPhysics(),
                              padding: EdgeInsets.only(
                                top: topInset,
                                bottom: hSlot +
                                    widget.gradientHeaderScrollBottomPadding,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  header,
                                  if (widget.headerBelowTitle != null)
                                    widget.headerBelowTitle!,
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: whiteHeight,
                            child: paddedBody,
                          ),
                          if (widget.stackOverlaySlot != null)
                            Positioned.fill(
                              child: ValueListenableBuilder<Widget?>(
                                valueListenable: widget.stackOverlaySlot!,
                                builder: (context, overlayChild, _) {
                                  return overlayChild ??
                                      const SizedBox.shrink();
                                },
                              ),
                            ),
                        ],
                      );
                    }

                    final bodyFlexSlot = useLooseBodyHeight
                        ? Flexible(
                            fit: FlexFit.loose,
                            flex: widget.bodyAreaFlex,
                            child: paddedBody,
                          )
                        : Expanded(
                            flex: widget.bodyAreaFlex,
                            child: paddedBody,
                          );
                    return Stack(
                      fit: StackFit.expand,
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: headerDeco,
                          ),
                        ),
                        Positioned.fill(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Flexible(
                                flex: widget.gradientAreaFlex,
                                child: gradientHeaderScrollable
                                    ? SingleChildScrollView(
                                        clipBehavior: Clip.hardEdge,
                                        physics: const BouncingScrollPhysics(),
                                        child: Padding(
                                          padding: EdgeInsets.only(
                                            top: topInset,
                                            bottom: widget.headerBelowTitle !=
                                                    null
                                                ? widget
                                                    .gradientHeaderScrollBottomPadding
                                                : 0,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              header,
                                              if (widget.headerBelowTitle !=
                                                  null)
                                                widget.headerBelowTitle!,
                                            ],
                                          ),
                                        ),
                                      )
                                    : ClipRect(
                                        child: DecoratedBox(
                                          decoration: headerDeco,
                                          child: LayoutBuilder(
                                            builder: (context, hdrConstraints) {
                                              return Align(
                                                alignment: Alignment.topCenter,
                                                child: Padding(
                                                  padding: EdgeInsets.only(
                                                    top: topInset,
                                                    bottom: widget
                                                                .headerBelowTitle !=
                                                            null
                                                        ? widget
                                                            .gradientHeaderScrollBottomPadding
                                                        : 0,
                                                  ),
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    alignment:
                                                        Alignment.topCenter,
                                                    child: ConstrainedBox(
                                                      constraints:
                                                          BoxConstraints(
                                                        maxWidth: hdrConstraints
                                                            .maxWidth,
                                                      ),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .stretch,
                                                        children: [
                                                          header,
                                                          if (widget
                                                                  .headerBelowTitle !=
                                                              null)
                                                            widget
                                                                .headerBelowTitle!,
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                              ),
                              bodyFlexSlot,
                            ],
                          ),
                        ),
                        if (widget.stackOverlaySlot != null)
                          Positioned.fill(
                            child: ValueListenableBuilder<Widget?>(
                              valueListenable: widget.stackOverlaySlot!,
                              builder: (context, overlayChild, _) {
                                return overlayChild ?? const SizedBox.shrink();
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
    }

    final pageBackgroundColor = widget.hideStandardHeader
        ? Colors.transparent
        : (widget.bodyBackgroundColor ?? c.background);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _popupOverlayStyle(c),
      child: Material(
        color: pageBackgroundColor,
        child: MediaQuery.removeViewInsets(
          context: context,
          removeLeft: true,
          removeTop: true,
          removeRight: true,
          removeBottom: true,
          child: SafeArea(
            top: false,
            bottom: false,
            left: !widget.hideStandardHeader,
            right: !widget.hideStandardHeader,
            child: ClipRect(
              child: LayoutBuilder(
                builder: (context, constraints) {
                final isCollapsed = constraints.maxHeight < 120;

                final header = _buildHeader(context, c);

                if (isCollapsed) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints:
                            BoxConstraints(maxHeight: constraints.maxHeight),
                        child: header,
                      ),
                    ],
                  );
                }

                return ClipRect(
                  child: Column(
                    children: [
                      header,
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Positioned.fill(
                              child: widget.scrollable
                                  ? ListView(
                                      controller: _scrollController,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppTokens.spacing20,
                                      ),
                                      children: [widget.child],
                                    )
                                  : widget.child,
                            ),
                            if (_showTopShadow)
                              Positioned(
                                top: -1,
                                left: 0,
                                right: 0,
                                height: _shadowHeight,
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
                            if (_showBottomShadow)
                              Positioned(
                                bottom: 0,
                                left: 0,
                                right: 0,
                                height: _shadowHeight,
                                child: IgnorePointer(
                                  child: DecoratedBox(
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
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
