import 'dart:async';
import 'dart:ui' show lerpDouble;
import 'dart:math' show pi;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/ghost_button_icon.dart';

/// Единая строка ввода: три элемента — левая кнопка, овал, правая кнопка.
/// Овал на нижнем слое, кнопки на верхнем. Анимация только этих трёх элементов.
class ChatInputBar extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onAttachTap;
  final void Function(String text) onSend;
  final void Function(Duration duration)? onVoiceRecordComplete;
  final void Function()? onVoiceRecordCancel;
  final void Function(int lineCount)? onDisplayLineCountChanged;
  final String hintText;

  /// Необязательное меню вложений, отображаемое над строкой ввода.
  final Widget? attachMenu;

  /// Зазор между меню вложений и строкой ввода (по умолчанию 8). В сокращённом виде обычно 5.
  final double? attachMenuGap;

  /// true = меню вложений открыто → иконка призрака скрыта; закрыто → иконка видна.
  final bool isAttachMenuOpen;

  /// Режим бота: без записи голоса, только отправка текста.
  final bool isBot;

  const ChatInputBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onAttachTap,
    required this.onSend,
    this.onVoiceRecordComplete,
    this.onVoiceRecordCancel,
    this.onDisplayLineCountChanged,
    this.hintText = 'Type your message',
    this.attachMenu,
    this.attachMenuGap,
    this.isAttachMenuOpen = false,
    this.isBot = false,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar>
    with TickerProviderStateMixin {
  static const int _maxLines = 12;
  static const double _ovalHeight = 48.0;

  /// Скругление как у однострочной капсулы; не масштабируется с высотой при 2+ строках.
  static const double _ovalCornerRadius = _ovalHeight / 2;
  static const double _buttonSize = 48.0;
  static const double _recordingButtonSize = 68.0;

  /// Дистанция протаскивания влево до конца пути: кнопка исчезает, показывается "Canceled".
  static const double _cancelDragDistance = 120.0;

  /// Отпустили до середины пути — запись продолжается; после середины — отмена.
  static const double _cancelReleaseThreshold = _cancelDragDistance / 2;

  /// Задержка показа "Canceled" перед выходом из режима записи (подтверждение отмены).
  static const Duration _cancelConfirmDelay = Duration(milliseconds: 380);

  /// Задержка удержания кнопки перед стартом записи (тап не запускает запись).
  static const Duration _recordHoldDelay = Duration(milliseconds: 280);
  static const _recordDuration = Duration(milliseconds: 280);
  static const _recordRowDuration = Duration(milliseconds: 220);

  bool _isRecording = false;
  double _recordingDragDelta = 0.0;
  double _lastCancelProgressForHaptic = 0.0;

  Timer? _recordingTimer;
  Timer? _cancelConfirmTimer;
  Timer? _recordHoldTimer;
  Duration _recordingDuration = Duration.zero;

  /// Высота бара в момент входа в запись — не меняем её, чтобы овал и кнопки не сдвигались.
  double _savedBarHeight = 56.0;

  AnimationController? _recordController;
  Animation<double>? _recordT;
  AnimationController? _recordRowController;
  Animation<double>? _recordRowT;

  /// Возврат кнопки записи в центр после отпускания без отмены (свайп влево).
  AnimationController? _cancelReturnController;
  Animation<double>? _cancelReturnT;
  double _cancelSnapStartDelta = 0.0;

  /// 0 = пусто, 1 = есть текст: овал расширен вправо, правая кнопка = отправить.
  AnimationController? _sendExpandController;

  /// Число визуальных строк с учётом переноса (1..12); задаёт высоту овала/бара.
  int _displayLineCount = 1;

  /// Оптимальный размер шрифта для вмещения текста в одну строку.
  double _optimalFontSize = 15.0;

  final ScrollController _inputScrollController = ScrollController();

  void _ensureRecordControllers() {
    if (_recordController == null) {
      _recordController = AnimationController(
        vsync: this,
        duration: _recordDuration,
      );
      _recordT = CurvedAnimation(
        parent: _recordController!,
        curve: Curves.easeOutCubic,
      );
      _recordRowController = AnimationController(
        vsync: this,
        duration: _recordRowDuration,
      );
      _recordRowT = CurvedAnimation(
        parent: _recordRowController!,
        curve: Curves.easeOutCubic,
      );
    }
    if (_cancelReturnController == null) {
      _cancelReturnController = AnimationController(
        vsync: this,
        duration: AppTokens.duration280,
      );
      _cancelReturnT = CurvedAnimation(
        parent: _cancelReturnController!,
        curve: Curves.easeOutBack,
      );
      _cancelReturnController!.addListener(() {
        if (!mounted) return;
        if (_cancelReturnController!.status == AnimationStatus.completed) {
          setState(() => _recordingDragDelta = 0);
        } else {
          setState(() {
            _recordingDragDelta = _cancelSnapStartDelta +
                (0 - _cancelSnapStartDelta) * _cancelReturnT!.value;
          });
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    _ensureRecordControllers();
    _sendExpandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    if (_hasText) _sendExpandController!.value = 1.0;
  }

  void _onTextChanged() {
    if (_hasText && _sendExpandController!.value < 1.0) {
      _sendExpandController!.forward();
    } else if (!_hasText && _sendExpandController!.value > 0.0) {
      _sendExpandController!.reverse();
    }
    // Reset font size to default when text is cleared
    if (!_hasText && _optimalFontSize != 15.0) {
      setState(() => _optimalFontSize = 15.0);
    } else {
      setState(() {});
    }
  }

  bool get _hasText => widget.controller.text.trim().isNotEmpty;

  double get _inputHeight =>
      _ovalHeight + (_displayLineCount.clamp(1, _maxLines) - 1) * 18.0;

  double get _minBarHeight => widget.isBot ? _buttonSize : 56.0;

  /// Считает число визуальных строк с учётом переноса по словам.
  int _getWrappedLineCount(BuildContext context, double maxWidth,
      {double fontSize = 15, String? textOverride}) {
    final text = textOverride ?? widget.controller.text;
    if (text.isEmpty) return 1;
    final style = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: fontSize.sp(context),
    );
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: _maxLines,
      textDirection: TextDirection.ltr,
    );
    painter.layout(maxWidth: maxWidth);
    final lines = painter.computeLineMetrics();
    return lines.length.clamp(1, _maxLines);
  }

  /// Находит минимальный размер шрифта для вмещения текста в одну строку.
  /// Если текст уже вмещается в одну строку при базовом размере, возвращает базовый размер.
  double _getOptimalFontSize(BuildContext context, double maxWidth) {
    // В чате с ботом — фиксированный размер, перенос по ширине до кнопки «Отправить».
    if (widget.isBot) return 15.0;

    // Для расчета используем hint text, если поле пусто, иначе текст в поле
    final text = widget.controller.text.isEmpty
        ? widget.hintText
        : widget.controller.text;
    if (text.isEmpty) return 15.0;

    // Базовый размер
    const double baseFontSize = 15.0;
    const double minFontSize = 12.0; // Увеличено с 9 до 12

    // Проверим, вмещается ли текст в одну строку при базовом размере
    if (_getWrappedLineCount(context, maxWidth,
            fontSize: baseFontSize, textOverride: text) ==
        1) {
      return baseFontSize;
    }

    // Бинарный поиск минимального размера шрифта для одной строки
    double low = minFontSize;
    double high = baseFontSize;
    double result = baseFontSize;

    while (high - low > 0.5) {
      final mid = (low + high) / 2;
      final lineCount = _getWrappedLineCount(context, maxWidth,
          fontSize: mid, textOverride: text);

      if (lineCount == 1) {
        result = mid;
        high = mid;
      } else {
        low = mid;
      }
    }

    return result.clamp(minFontSize, baseFontSize);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _inputScrollController.dispose();
    _stopRecordingTimer();
    _cancelConfirmTimer?.cancel();
    _recordHoldTimer?.cancel();
    _recordController?.dispose();
    _recordRowController?.dispose();
    _cancelReturnController?.dispose();
    _sendExpandController?.dispose();
    super.dispose();
  }

  void _startRecording() {
    if (_isRecording || widget.isBot) return;
    _ensureRecordControllers();
    setState(() {
      _isRecording = true;
      _recordingDuration = Duration.zero;
      _recordingDragDelta = 0;
      _lastCancelProgressForHaptic = 0.0;
      _savedBarHeight = _inputHeight.clamp(56.0, double.infinity);
    });
    _recordingTimer = Timer.periodic(const Duration(milliseconds: 10), (_) {
      if (!mounted || !_isRecording) return;
      setState(() => _recordingDuration += const Duration(milliseconds: 10));
    });
    HapticService.instance.selectionClick();
    _recordController!.reset();
    _recordRowController!.reset();
    _recordController!.forward().then((_) {
      if (mounted) _recordRowController!.forward();
    });
  }

  Future<void> _animateExitRecording({bool cancel = false}) async {
    _cancelConfirmTimer?.cancel();
    _cancelConfirmTimer = null;
    final duration = _recordingDuration;
    _stopRecordingTimer();
    await _recordRowController?.reverse();
    if (!mounted) return;
    await _recordController?.reverse();
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _recordingDragDelta = 0;
    });
    if (cancel) {
      widget.onVoiceRecordCancel?.call();
    } else {
      widget.onVoiceRecordComplete?.call(duration);
    }
  }

  void _stopRecording({bool cancel = false}) {
    if (!_isRecording) return;
    _animateExitRecording(cancel: cancel);
  }

  void _stopRecordingTimer() {
    _recordingTimer?.cancel();
    _recordingTimer = null;
  }

  void _onSendTap() {
    final text = widget.controller.text.trim();
    if (text.isEmpty) return;
    widget.onSend(text);
    widget.controller.clear();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final cs = (d.inMilliseconds.remainder(1000) / 10)
        .floor()
        .toString()
        .padLeft(2, '0');
    return '$m:$s.$cs';
  }

  @override
  Widget build(BuildContext context) {
    Widget buildCoreBar() {
      if (_isRecording) {
        _ensureRecordControllers();
        return AnimatedBuilder(
          animation: Listenable.merge([
            _recordT!,
            _recordRowT!,
            _cancelReturnController!,
          ]),
          builder: (_, __) => _buildBar(
            context,
            recording: true,
            t: _recordT!.value,
            rowT: _recordRowT!.value,
          ),
        );
      }
      return AnimatedBuilder(
        animation: _sendExpandController!,
        builder: (_, __) => _buildBar(
          context,
          recording: false,
          t: 0,
          rowT: 0,
          sendT: Curves.easeOutCubic.transform(_sendExpandController!.value),
        ),
      );
    }

    final coreBar = buildCoreBar();
    if (widget.attachMenu != null) {
      // Меню привязано к левой кнопке (призрак/вложения): тот же left, что и у левой кнопки в Row, не к овалу/полю ввода.
      final barHeight = _isRecording
          ? _savedBarHeight
          : _inputHeight.clamp(_minBarHeight, double.infinity);
      final leftButtonLeft = 0.w(
          context); // как у Padding(horizontal: gap) в Row с кнопками в _buildBar
      const menuAreaHeight = 240.0; // место под меню над баром
      // Доп. отступ между низом меню и верхом полосы кнопок; одинаковый для полного и компактного вида.
      final attachBottom = (widget.isBot ? _buttonSize : _recordingButtonSize) +
          (widget.attachMenuGap ?? 8.0);
      return SizedBox(
        height: barHeight + menuAreaHeight,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomLeft,
          children: [
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: barHeight,
              child: coreBar,
            ),
            Positioned(
              left: leftButtonLeft,
              bottom: attachBottom,
              child: Align(
                alignment: Alignment.centerLeft,
                child: widget.attachMenu!,
              ),
            ),
          ],
        ),
      );
    }

    return coreBar;
  }

  /// Один общий layout: нижний слой — овал, верхний — две кнопки.
  Widget _buildBar(
    BuildContext context, {
    required bool recording,
    required double t,
    required double rowT,
    double sendT = 0.0,
  }) {
    final c = context.colors;
    final fieldColor = c.surface;
    final borderColor = c.borderMedium;
    final gap = 0.w(context);
    final inset = _buttonSize + gap;
    final buttonRowHeight = recording
        ? _recordingButtonSize
        : (widget.isBot ? _buttonSize : _recordingButtonSize);
    final coreBarHeight = _inputHeight.clamp(_minBarHeight, double.infinity);
    final barHeight = recording
        ? _savedBarHeight
        : (coreBarHeight > buttonRowHeight ? coreBarHeight : buttonRowHeight);
    // Овал расширяется вверх при новых строках (до 12), потом внутренний скролл в TextField.
    final ovalBottom = widget.isBot ? 0.0 : 10.0;
    final ovalHeight = widget.isBot
        ? barHeight
        : (barHeight - 10).clamp(_ovalHeight, double.infinity);
    final ovalBorderRadius = BorderRadius.circular(_ovalCornerRadius);
    // Овал и кнопки привязаны к низу — не сдвигаются вверх
    final ovalLeft = recording ? inset * (1 - t) : inset;
    final ovalRight = recording ? inset * (1 - t) : inset;
    // При вводе текста овал расширяется вправо и останавливается у правой кнопки.
    const rightEdgeInsetExpanded = 10.0;
    const botCompactRightInset = 15.0;
    // Режим бота: фон овала расширяется за кнопку «Отправить» (как в чате с друзьями),
    // поле ввода — фиксированной ширины.
    final ovalRightInset = recording
        ? ovalRight
        : widget.isBot
            ? (inset + botCompactRightInset) * (1 - sendT) +
                rightEdgeInsetExpanded * sendT
            : (ovalRight + 15) * (1 - sendT) + rightEdgeInsetExpanded * sendT;
    final gradientStart =
        c.isDark ? c.surface : c.primary.withValues(alpha: 0.75);

    final cancelProgress = recording
        ? (-_recordingDragDelta / _cancelDragDistance).clamp(0.0, 1.0)
        : 0.0;

    Widget buildOvalLayer(double? botTextAreaWidth) {
      final decoration = BoxDecoration(
        borderRadius: ovalBorderRadius,
        color: recording ? null : fieldColor,
        gradient: recording
            ? LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.center,
                colors: [gradientStart, c.primary],
                stops: const [0.5, 1],
              )
            : null,
      );

      if (widget.isBot && !recording && botTextAreaWidth != null) {
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(child: Container(decoration: decoration)),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: botTextAreaWidth,
              child: _buildOvalTextContent(c, fieldColor, borderColor),
            ),
          ],
        );
      }

      return Container(
        decoration: decoration,
        clipBehavior: Clip.hardEdge,
        child: recording
            ? _buildOvalRecordingContent(context, c, rowT, cancelProgress)
            : _buildOvalTextContent(c, fieldColor, borderColor),
      );
    }

    return SizedBox(
      height: barHeight,
      child: LayoutBuilder(
        builder: (context, barConstraints) {
          final barWidth = barConstraints.maxWidth;
          final ovalLeftPos = recording ? ovalLeft : ovalLeft + 10.w(context);
          final botTextAreaWidth = widget.isBot && !recording
              ? (barWidth - ovalLeftPos - inset - botCompactRightInset)
                  .clamp(1.0, double.infinity)
              : null;

          final stack = Stack(
            clipBehavior: Clip.none,
            children: [
              // ─── Нижний слой: один овал (на том же месте, прижат к низу) ───
              Positioned(
                left: ovalLeftPos,
                right: recording ? ovalRight : ovalRightInset,
                bottom: ovalBottom,
                height: ovalHeight,
                child: buildOvalLayer(botTextAreaWidth),
              ),

              // ─── Верхний слой: только две кнопки (на тех же местах, прижаты к низу) ───
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: buttonRowHeight,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: gap),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildLeftButton(context, c, borderColor, recording, t,
                          cancelProgress),
                      SizedBox(width: gap),
                      const Expanded(child: SizedBox.shrink()),
                      SizedBox(width: gap),
                      _buildRightButton(context, c, borderColor, recording, t,
                          sendT, cancelProgress),
                    ],
                  ),
                ),
              ),
            ],
          );

          return stack;
        },
      ),
    );
  }

  Widget _buildOvalTextContent(
      AppColors c, Color fieldColor, Color borderColor) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // В режиме бота овал уже не заходит под кнопки — ширина текста = ширина овала минус padding.
        final leftPad = 14.w(context);
        final rightPad = 8.w(context);
        final textMaxWidth = widget.isBot
            ? (constraints.maxWidth - leftPad - rightPad)
                .clamp(1.0, double.infinity)
            : (constraints.maxWidth - leftPad - (12.w(context) + _buttonSize))
                .clamp(1.0, double.infinity);

        // Чуть уже реальной ширины, чтобы перенос в TextField срабатывал не позже подсчёта строк.
        final measureWidth = widget.isBot
            ? (textMaxWidth - 4).clamp(1.0, double.infinity)
            : (textMaxWidth - 19).clamp(1.0, double.infinity);

        final newCount =
            _getWrappedLineCount(context, measureWidth, fontSize: 15.0);
        final hintFontSize = _getOptimalFontSize(context, measureWidth);

        if (_displayLineCount != newCount) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _displayLineCount != newCount) {
              setState(() => _displayLineCount = newCount);
              widget.onDisplayLineCountChanged?.call(newCount);
            }
          });
        }

        if ((_optimalFontSize - hintFontSize).abs() > 0.1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && (_optimalFontSize - hintFontSize).abs() > 0.1) {
              setState(() => _optimalFontSize = hintFontSize);
            }
          });
        }

        return SizedBox.expand(
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            maxLines: widget.isBot ? _maxLines : null,
            minLines: 1,
            scrollController: _inputScrollController,
            scrollPhysics: const ClampingScrollPhysics(),
            keyboardType: TextInputType.multiline,
            textInputAction:
                widget.isBot ? TextInputAction.send : TextInputAction.newline,
            onSubmitted: widget.isBot
                ? (_) {
                    if (_hasText) _onSendTap();
                  }
                : null,
            inputFormatters: widget.isBot
                ? [FilteringTextInputFormatter.deny(RegExp(r'[\r\n]'))]
                : null,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              color: c.textPrimary,
              fontSize: 15.sp(context),
              height: 1.2,
            ),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: TextStyle(
                fontFamily: 'Moscow Sans',
                color: c.textTertiary,
                fontSize: _optimalFontSize.sp(context),
              ),
              border: InputBorder.none,
              isDense: true,
              // В bot-режиме овал уже отдельно отведён от правой кнопки через Positioned(right),
              // поэтому не нужен дополнительный большой внутренний отступ справа.
              // Иначе визуально получается "перекос" (справа воздуха больше, чем слева).
              // В обычном режиме оставляем запас под правую кнопку как раньше.
              contentPadding: EdgeInsets.only(
                left: 14.w(context),
                right: 8.w(context),
                top: widget.isBot ? 14.h(context) : 15.h(context),
                bottom: widget.isBot ? 14.h(context) : 20.h(context),
              ),
            ),
          ),
        );
      },
    );
  }

  static const _slideDistance = 120.0;

  Widget _buildOvalRecordingContent(
      BuildContext context, AppColors c, double rowT, double cancelProgress) {
    final showCanceled = cancelProgress >= 1.0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Transform.translate(
            offset: Offset(_slideDistance * (1.5 - rowT), 0),
            child: Opacity(
              opacity: (1.0 - cancelProgress).clamp(0.0, 1.0),
              child: Transform.scale(
                scale: 1.0 - 0.12 * cancelProgress,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.fiber_manual_record,
                      size: 8.w(context),
                      color: c.onPrimary.withValues(alpha: 0.9),
                    ),
                    SizedBox(width: 6.w(context)),
                    SizedBox(
                      width: 64.w(context),
                      height: 20.h(context),
                      child: Center(
                        child: Text(
                          _formatDuration(_recordingDuration),
                          style: TextStyle(
                            fontFamily: 'Moscow Sans',
                            color: c.onPrimary,
                            fontSize: 14.sp(context),
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    SizedBox(width: 16.w(context)),
                    Icon(
                      Icons.chevron_left,
                      size: 18.w(context),
                      color: c.onPrimary.withValues(alpha: 0.7),
                    ),
                    SizedBox(width: 2.w(context)),
                    Text(
                      'Swipe to cancel',
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.onPrimary.withValues(alpha: 0.7),
                        fontSize: 13.sp(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (showCanceled)
          Positioned(
            right: 16.w(context),
            top: 0,
            bottom: 0,
            child: Center(
              child: Text(
                'Canceled',
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  color: c.onPrimary,
                  fontSize: 14.sp(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Левая кнопка: призрак → корзина при записи. Иконка призрака привязана к меню: есть меню — нет иконки, меню закрыто — иконка видна.
  Widget _buildLeftButton(BuildContext context, AppColors c, Color borderColor,
      bool recording, double t,
      [double cancelProgress = 0.0]) {
    final showTrash = recording && t > 0;
    final showCanceledIcon = showTrash && cancelProgress >= 1.0;
    final showAttachButton = !recording || t < 1;
    final showGhostIcon = showAttachButton && !widget.isAttachMenuOpen;

    final buttonSize = _buttonSize.w(context);
    return SizedBox(
      width: buttonSize,
      height: buttonSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (showAttachButton)
            Opacity(
              opacity: recording ? 1 - t : 1,
              child: GestureDetector(
                onTap: recording
                    ? null
                    : () {
                        // Не вызываем requestFocus при открытии меню — это вызывало
                        // мигание клавиатуры (открытие/закрытие). Фокус сохраняется сам.
                        widget.onAttachTap();
                      },
                child: Container(
                  width: buttonSize,
                  height: buttonSize,
                  decoration: BoxDecoration(
                    color: c.surface,
                    shape: BoxShape.circle,
                  ),
                  padding: EdgeInsets.all(12.w(context)),
                  alignment: Alignment.center,
                  child: showGhostIcon
                      ? const GhostButtonIcon(flipX: true)
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          if (showTrash)
            Opacity(
              opacity: t,
              child: GestureDetector(
                onTap: t > 0.5 ? () => _stopRecording(cancel: true) : null,
                child: Container(
                  width: buttonSize,
                  height: buttonSize,
                  decoration: const BoxDecoration(
                    color: Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: showCanceledIcon
                        ? AppSvgIcon(
                            path: AppIcons.delete,
                            size: 24.w(context),
                            color: c.onPrimary,
                          )
                        : AppSvgIcon(
                            path: AppIcons.deleteLight,
                            size: 22.w(context),
                            color: c.onPrimary,
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Правая кнопка: при пустом поле — зажать = запись; при записи — влево отмена, отпустил — отправить.
  Widget _buildRightButton(BuildContext context, AppColors c, Color borderColor,
      bool recording, double t, double sendT,
      [double cancelProgress = 0.0]) {
    // В режиме бота убираем запись голоса и всегда показываем кнопку отправки.
    if (widget.isBot) {
      final hasText = _hasText;
      final size = _buttonSize;
      final Color color = c.surface;
      final Color iconColor = c.iconPrimary;

      final iconWidget = Transform.rotate(
        angle: pi / 4,
        child: AppSvgIcon(
          path: AppIcons.sendLight,
          size: 22.w(context),
          color: iconColor,
        ),
      );

      final buttonContent = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
        child: Center(child: iconWidget),
      );

      // Высота слота = кнопка (48), как у овала — иначе лишняя высота ломает layout дока.
      return GestureDetector(
        onTap: hasText ? _onSendTap : null,
        child: SizedBox(
          width: _buttonSize,
          height: _buttonSize,
          child: Center(
            child: Opacity(
              opacity: hasText ? 1.0 : 0.4,
              child: buttonContent,
            ),
          ),
        ),
      );
    }

    final showSend = !recording && sendT > 0.5;
    final baseSize = recording
        ? _buttonSize + t * (_recordingButtonSize - _buttonSize)
        : _buttonSize;
    final size = recording
        ? baseSize * (1 - cancelProgress * 0.3).clamp(0.0, 1.0)
        : baseSize;
    final Color color;
    if (!recording) {
      color = c.surface;
    } else if (cancelProgress > 0.5) {
      color = Color.lerp(
        c.primary,
        c.primary,
        ((cancelProgress - 0.5) * 2).clamp(0.0, 1.0),
      )!;
    } else {
      color = Color.lerp(c.surface, c.primary, t)!;
    }
    final useBold = recording && t > 0.5;
    final buttonGone = recording && cancelProgress >= 1.0;
    final iconColor = (recording && cancelProgress > 0.5)
        ? Color.lerp(c.onPrimary, Colors.white,
            ((cancelProgress - 0.5) * 2).clamp(0.0, 1.0))!
        : c.iconPrimary;

    Widget iconWidget;
    if (showSend) {
      iconWidget = Transform.rotate(
        angle: pi / 4,
        child: AppSvgIcon(
          path: AppIcons.sendLight,
          size: 22.w(context),
          color: iconColor,
        ),
      );
    } else {
      iconWidget = AppSvgIcon(
        path: useBold ? AppIcons.stop : AppIcons.voiceLight,
        size: (useBold ? 26 : 22).w(context),
        color: useBold ? c.onPrimary : c.iconPrimary,
      );
    }

    Widget buttonContent = buttonGone
        ? const SizedBox.shrink()
        : Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: recording && cancelProgress > 0.3
                  ? [
                      BoxShadow(
                        color:
                            c.primary.withValues(alpha: 0.35 * cancelProgress),
                        blurRadius: 8,
                        spreadRadius: 0,
                      ),
                    ]
                  : null,
            ),
            child: Center(child: iconWidget),
          );

    if (recording && !buttonGone) {
      buttonContent = Transform.translate(
        offset: Offset(_recordingDragDelta, 0),
        child: buttonContent,
      );
    }

    // Режим текста: одна кнопка «Отправить»
    if (showSend) {
      return GestureDetector(
        onTap: _onSendTap,
        child: Container(
          width: _recordingButtonSize,
          height: _recordingButtonSize,
          alignment: Alignment.center,
          child: buttonContent,
        ),
      );
    }

    // Режим голоса: запись только при удержании кнопки; тап не запускает запись
    return GestureDetector(
      onPanStart: (_) {
        _recordHoldTimer?.cancel();
        _recordHoldTimer = Timer(_recordHoldDelay, () {
          if (!mounted) return;
          _recordHoldTimer = null;
          _startRecording();
        });
      },
      onPanUpdate: (details) {
        if (!_isRecording) {
          _recordHoldTimer?.cancel();
          _recordHoldTimer = null;
          return;
        }
        if (_cancelReturnController?.isAnimating ?? false) {
          _cancelReturnController!.stop();
          _cancelReturnController!.reset();
        }
        setState(() {
          _recordingDragDelta += details.delta.dx;
          _recordingDragDelta = _recordingDragDelta.clamp(-200.0, 0.0);
          final progress =
              (-_recordingDragDelta / _cancelDragDistance).clamp(0.0, 1.0);
          if (progress >= 1.0 && _lastCancelProgressForHaptic < 1.0) {
            HapticService.instance.selectionClick();
          }
          _lastCancelProgressForHaptic = progress;
        });
      },
      onPanEnd: (_) {
        if (!_isRecording) {
          _recordHoldTimer?.cancel();
          _recordHoldTimer = null;
          return;
        }
        if (_recordingDragDelta < -_cancelReleaseThreshold) {
          _cancelConfirmTimer?.cancel();
          setState(() {
            _recordingDragDelta = -_cancelDragDistance;
            _lastCancelProgressForHaptic = 1.0;
          });
          _cancelConfirmTimer = Timer(_cancelConfirmDelay, () {
            if (!mounted || !_isRecording) return;
            _cancelConfirmTimer = null;
            _stopRecording(cancel: true);
          });
        } else if (_recordingDragDelta.abs() > 2) {
          _cancelSnapStartDelta = _recordingDragDelta;
          _cancelReturnController!.reset();
          _cancelReturnController!.forward().then((_) {
            if (mounted && _isRecording) _stopRecording(cancel: false);
          });
        } else {
          setState(() => _recordingDragDelta = 0);
          _stopRecording(cancel: false);
        }
      },
      onPanCancel: () {
        _recordHoldTimer?.cancel();
        _recordHoldTimer = null;
        if (_isRecording) _stopRecording(cancel: true);
      },
      child: Container(
        width: _recordingButtonSize,
        height: _recordingButtonSize,
        alignment: Alignment.center,
        child: buttonContent,
      ),
    );
  }
}

// --- Attach peek menu (строится в слое chat input, не в навбаре) ---

/// Элемент меню вложений над строкой ввода.
class AttachMenuItem {
  final String? svgPath;
  final IconData? icon;
  final String text;
  final VoidCallback? onTap;

  const AttachMenuItem({
    this.svgPath,
    this.icon,
    required this.text,
    this.onTap,
  }) : assert(svgPath != null || icon != null);
}

/// Меню «can i get a peek?» / «type @Brian to ask» над [ChatInputBar].
/// Призрак + подпись сверху. Если в поле ввода > 3 строк — только круглые кнопки с иконками; иначе — пункты с текстом по горизонтали.
class AttachPeekMenu extends StatelessWidget {
  final Animation<double> animation;
  final String ghostLabel;
  final List<AttachMenuItem> items;
  final VoidCallback onClose;

  /// Количество строк в поле ввода. Если > 3 — показываются только круглые кнопки без текста.
  final int? inputLineCount;

  /// Явная ширина компактного меню (иконки без текста). Обычно равна ширине
  /// кнопки вызова меню (левый круг в ChatInputBar).
  final double? compactWidth;

  const AttachPeekMenu({
    super.key,
    required this.animation,
    required this.ghostLabel,
    required this.items,
    required this.onClose,
    this.inputLineCount,
    this.compactWidth,
  });

  bool get _isCompact => inputLineCount != null && inputLineCount! > 2;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ScaleInAnimation(
      duration: const Duration(milliseconds: 260),
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          final ghostYOffset = lerpDouble(28, 0, animation.value) ?? 0;
          final ghostScale = lerpDouble(0.9, 1.0, animation.value) ?? 1.0;
          final menuYOffset = lerpDouble(24, 0, animation.value) ?? 0;
          final opacity = animation.value;

          return Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(0, menuYOffset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding:
                        EdgeInsets.fromLTRB(10.w(context), 0, 0, 4.h(context)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.translate(
                          offset: Offset(0, ghostYOffset),
                          child: Transform.scale(
                            scale: ghostScale,
                            child: Transform(
                              alignment: Alignment.center,
                              transform:
                                  Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
                              child: Image.asset('assets/images/ghost.png',
                                  width: 28.w(context), height: 28.h(context)),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w(context)),
                        HandwrittenRevealTextByProgress(
                          text: ghostLabel,
                          progress: animation,
                          alignment: Alignment.centerLeft,
                          style: TextStyle(
                            fontFamily: 'Schoolbell',
                            fontWeight: FontWeight.w700,
                            fontSize: 14.sp(context),
                            color: c.primary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 5.h(context)),
                  Material(
                    color: c.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppTokens.inputFieldBorderRadius,
                      side: BorderSide.none,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        0,
                        4.h(context),
                        0,
                        0,
                      ),
                      child: _buildMenuContent(context, c),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static const double _gapBetweenButtons = 6.0;

  Widget _buildMenuContent(BuildContext context, AppColors c) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          _isCompact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) SizedBox(height: _gapBetweenButtons),
          _AttachPeekMenuItem(
            item: items[i],
            onClose: onClose,
            hideText: _isCompact,
          ),
        ],
        SizedBox(height: 4.h(context)),
      ],
    );

    if (!_isCompact) {
      return IntrinsicWidth(child: column);
    }

    // Компактное меню: фиксированная ширина, равная ширине кнопки вызова
    // (левая круглая кнопка ChatInputBar), чтобы на всех разрешениях
    // они совпадали визуально.
    final width = compactWidth ?? 48.0.w(context);
    return SizedBox(
      width: width,
      child: column,
    );
  }
}

class _AttachPeekMenuItem extends StatelessWidget {
  final AttachMenuItem item;
  final VoidCallback onClose;
  final bool hideText;

  const _AttachPeekMenuItem({
    required this.item,
    required this.onClose,
    this.hideText = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final outerH = 6.0.w(context);
    final innerH = 8.0.w(context);
    final itemHeight = 36.0.h(context);
    // Слот под иконку: в компактном меню влезает в ширину колонки (48.w − паддинги).
    final iconSlotWidth = 20.0.w(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: outerH, vertical: 0),
      child: BouncyInkWell(
        borderRadius: AppTokens.inputFieldBorderRadius,
        splashEnabled: false,
        onTap: () {
          item.onTap?.call();
          onClose();
        },
        child: Container(
          padding:
              EdgeInsets.symmetric(horizontal: innerH, vertical: 8.h(context)),
          constraints: BoxConstraints.tightFor(height: itemHeight),
          decoration: BoxDecoration(
            borderRadius: AppTokens.inputFieldBorderRadius,
            color: Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: iconSlotWidth,
                child: Center(
                  child: _buildIcon(context, c, compact: hideText),
                ),
              ),
              if (!hideText) ...[
                SizedBox(width: 12.w(context)),
                Text(
                  item.text,
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontSize: 14.sp(context),
                    color: c.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(BuildContext context, AppColors c,
      {required bool compact}) {
    final size = 18.0.w(context);
    if (item.svgPath != null) {
      return AppSvgIcon(
        path: item.svgPath!,
        size: size,
        color: c.iconPrimary,
      );
    }
    return Icon(
      item.icon!,
      color: c.iconPrimary,
      size: size,
    );
  }
}

// (compact icon-only view теперь использует тот же `_AttachPeekMenuItem` с флагом `hideText`.)
