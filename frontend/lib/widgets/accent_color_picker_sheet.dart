import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_tokens.dart';

/// Полноэкранная / высокая нижняя палитра в духе Telegram: сетка оттенок×насыщенность,
/// ползунок яркости, поле HEX, отмена / применить.
Future<Color?> showAccentColorPickerSheet(
  BuildContext context, {
  required Color initialColor,
}) {
  return showModalBottomSheet<Color>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AccentColorPickerSheetBody(initialColor: initialColor),
  );
}

String _rgbHexUpper(Color color) {
  final argb = color.toARGB32();
  final r = (argb >> 16) & 0xff;
  final g = (argb >> 8) & 0xff;
  final b = argb & 0xff;
  return '#${r.toRadixString(16).padLeft(2, '0').toUpperCase()}'
      '${g.toRadixString(16).padLeft(2, '0').toUpperCase()}'
      '${b.toRadixString(16).padLeft(2, '0').toUpperCase()}';
}

Color? _tryParseHexRgb(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return null;
  if (s.startsWith('#')) s = s.substring(1);
  if (s.length == 6) {
    final v = int.tryParse(s, radix: 16);
    if (v == null) return null;
    return Color(0xff000000 | v);
  }
  return null;
}

class _AccentColorPickerSheetBody extends StatefulWidget {
  const _AccentColorPickerSheetBody({required this.initialColor});

  final Color initialColor;

  @override
  State<_AccentColorPickerSheetBody> createState() =>
      _AccentColorPickerSheetBodyState();
}

class _AccentColorPickerSheetBodyState
    extends State<_AccentColorPickerSheetBody> {
  late double _hue;
  late double _saturation;
  late double _value;
  final TextEditingController _hexController = TextEditingController();
  final FocusNode _hexFocus = FocusNode();
  final List<Color> _pinned = <Color>[];
  late List<Color> _presetColors;
  final ScrollController _presetScroll = ScrollController();
  final ScrollController _pinnedScroll = ScrollController();
  bool _presetScrolling = false;
  bool _pinnedScrolling = false;
  int? _selectedPresetIndex;
  int? _selectedPinnedIndex;

  Color get _current =>
      HSVColor.fromAHSV(1.0, _hue, _saturation, _value).toColor();

  @override
  void initState() {
    super.initState();
    final hsv = HSVColor.fromColor(widget.initialColor);
    _hue = hsv.hue;
    _saturation = hsv.saturation;
    _value = hsv.value;
    _hexController.text = _rgbHexUpper(_current);
    _hexFocus.addListener(_onHexFocusChange);
    _presetScroll.addListener(_onPresetScrollTick);
    _pinnedScroll.addListener(_onPinnedScrollTick);
    _presetColors = List<Color>.from(kAccentPresetPalette);
  }

  void _onPresetScrollTick() {
    if (_presetScrolling && mounted) setState(() {});
  }

  void _onPinnedScrollTick() {
    if (_pinnedScrolling && mounted) setState(() {});
  }

  void _onHexFocusChange() {
    if (!_hexFocus.hasFocus) {
      _applyHexInput(_hexController.text);
    }
  }

  @override
  void dispose() {
    _presetScroll.removeListener(_onPresetScrollTick);
    _pinnedScroll.removeListener(_onPinnedScrollTick);
    _presetScroll.dispose();
    _pinnedScroll.dispose();
    _hexFocus.removeListener(_onHexFocusChange);
    _hexFocus.dispose();
    _hexController.dispose();
    super.dispose();
  }

  void _applyHexInput(String text) {
    final parsed = _tryParseHexRgb(text);
    if (parsed == null) return;
    final hsv = HSVColor.fromColor(parsed);
    setState(() {
      _hue = hsv.hue;
      _saturation = hsv.saturation;
      _value = hsv.value;
      _hexController.text = _rgbHexUpper(_current);
      _selectedPinnedIndex = null;
      _selectedPresetIndex = null;
    });
  }

  void _setFromHsv(double hue, double saturation, double value) {
    setState(() {
      _hue = hue.clamp(0.0, 360.0);
      _saturation = saturation.clamp(0.0, 1.0);
      _value = value.clamp(0.0, 1.0);
      if (!_hexFocus.hasFocus) {
        _hexController.text = _rgbHexUpper(_current);
      }
      _selectedPinnedIndex = null;
      _selectedPresetIndex = null;
    });
  }

  void _onSpectrumPan(Offset local, Size size) {
    final w = size.width.clamp(1.0, double.infinity);
    final h = size.height.clamp(1.0, double.infinity);
    final hue = (local.dx / w) * 360.0;
    final sat = (local.dy / h).clamp(0.0, 1.0);
    _setFromHsv(hue, sat, _value);
  }

  void _onValuePan(Offset local, Size size) {
    final w = size.width.clamp(1.0, double.infinity);
    final v = 1.0 - (local.dx / w).clamp(0.0, 1.0);
    _setFromHsv(_hue, _saturation, v);
  }

  void _pinCurrent() {
    final col = _current;
    if (_pinned.contains(col)) return;
    setState(() {
      _pinned.insert(0, col);
      if (_pinned.length > 10) _pinned.removeLast();
      _selectedPinnedIndex = null;
      _selectedPresetIndex = null;
    });
    HapticFeedback.selectionClick();
  }

  void _selectPinned(int index) {
    final col = _pinned[index];
    final hsv = HSVColor.fromColor(col);
    setState(() {
      _selectedPresetIndex = null;
      _selectedPinnedIndex = index;
      _hue = hsv.hue;
      _saturation = hsv.saturation;
      _value = hsv.value;
      if (!_hexFocus.hasFocus) {
        _hexController.text = _rgbHexUpper(_current);
      }
    });
    HapticFeedback.selectionClick();
  }

  void _selectPresetAt(int index) {
    final col = _presetColors[index];
    final hsv = HSVColor.fromColor(col);
    setState(() {
      _selectedPinnedIndex = null;
      _selectedPresetIndex = index;
      _hue = hsv.hue;
      _saturation = hsv.saturation;
      _value = hsv.value;
      if (!_hexFocus.hasFocus) {
        _hexController.text = _rgbHexUpper(_current);
      }
    });
    HapticFeedback.selectionClick();
  }

  void _deleteSelectedSwatch() {
    final pi = _selectedPresetIndex;
    if (pi != null && pi >= 0 && pi < _presetColors.length) {
      setState(() {
        _presetColors.removeAt(pi);
        _selectedPresetIndex = null;
      });
      HapticFeedback.lightImpact();
      return;
    }
    final pj = _selectedPinnedIndex;
    if (pj != null && pj >= 0 && pj < _pinned.length) {
      setState(() {
        _pinned.removeAt(pj);
        _selectedPinnedIndex = null;
      });
      HapticFeedback.lightImpact();
    }
  }

  Widget _edgeFadedHorizontalList({
    required ScrollController controller,
    required bool scrolling,
    required Color fadeColor,
    required double height,
    required Widget listChild,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final max =
            controller.hasClients ? controller.position.maxScrollExtent : 0.0;
        final off = controller.hasClients ? controller.offset : 0.0;
        final showLeft = scrolling && max > 0 && off > 2;
        final showRight = scrolling && max > 0 && off < max - 2;
        return SizedBox(
          width: constraints.maxWidth,
          height: height,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              listChild,
              if (showLeft)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 22,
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
                  width: 22,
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
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    final maxH = MediaQuery.sizeOf(context).height * 0.92;

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Material(
          color: c.surface,
          borderRadius: AppTokens.popupBorderRadius,
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.borderMedium,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _current,
                        border: Border.all(
                          color: c.borderStrong,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _hexController,
                        focusNode: _hexFocus,
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: c.textPrimary,
                        ),
                        cursorColor: c.primary,
                        decoration: InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: c.fillSubtle,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: c.borderMedium),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: c.borderMedium),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                                BorderSide(color: c.primary, width: 1.5),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9a-fA-F#]')),
                          LengthLimitingTextInputFormatter(7),
                        ],
                        onSubmitted: _applyHexInput,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _pinCurrent,
                      icon: Icon(Icons.add, color: c.iconPrimary),
                      tooltip: 'Save swatch',
                    ),
                  ],
                ),
                if (_presetColors.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  NotificationListener<ScrollNotification>(
                    onNotification: (ScrollNotification n) {
                      if (n.metrics.axis != Axis.horizontal) return false;
                      if (n is ScrollStartNotification) {
                        setState(() => _presetScrolling = true);
                      } else if (n is ScrollEndNotification) {
                        setState(() => _presetScrolling = false);
                      }
                      return false;
                    },
                    child: _edgeFadedHorizontalList(
                      controller: _presetScroll,
                      scrolling: _presetScrolling,
                      fadeColor: c.surface,
                      height: 36,
                      listChild: ListView.separated(
                        controller: _presetScroll,
                        scrollDirection: Axis.horizontal,
                        itemCount: _presetColors.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, i) {
                          final col = _presetColors[i];
                          final selectedForDelete = _selectedPresetIndex == i;
                          final colorMatch =
                              col.toARGB32() == _current.toARGB32();
                          return GestureDetector(
                            onTap: () => _selectPresetAt(i),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: col,
                                border: Border.all(
                                  color: selectedForDelete
                                      ? c.primary
                                      : (colorMatch
                                          ? c.borderMedium
                                          : c.borderStrong),
                                  width: selectedForDelete
                                      ? 2.5
                                      : (colorMatch ? 2.0 : 1.5),
                                ),
                              ),
                              child: col.computeLuminance() > 0.92
                                  ? Center(
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: c.borderMedium,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
                if (_pinned.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  NotificationListener<ScrollNotification>(
                    onNotification: (ScrollNotification n) {
                      if (n.metrics.axis != Axis.horizontal) return false;
                      if (n is ScrollStartNotification) {
                        setState(() => _pinnedScrolling = true);
                      } else if (n is ScrollEndNotification) {
                        setState(() => _pinnedScrolling = false);
                      }
                      return false;
                    },
                    child: _edgeFadedHorizontalList(
                      controller: _pinnedScroll,
                      scrolling: _pinnedScrolling,
                      fadeColor: c.surface,
                      height: 36,
                      listChild: ListView.separated(
                        controller: _pinnedScroll,
                        scrollDirection: Axis.horizontal,
                        itemCount: _pinned.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, i) {
                          final col = _pinned[i];
                          final selected = _selectedPinnedIndex == i;
                          return GestureDetector(
                            onTap: () => _selectPinned(i),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: col,
                                border: Border.all(
                                  color: selected ? c.primary : c.borderStrong,
                                  width: selected ? 2.5 : 1.5,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, cons) {
                    final sz = Size(cons.maxWidth, 200);
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: sz,
                            painter: _HueSaturationGridPainter(),
                          ),
                          Positioned(
                            left: (_hue / 360.0) * sz.width - 10,
                            top: _saturation * sz.height - 10,
                            child: IgnorePointer(
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.35),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanDown: (d) =>
                                  _onSpectrumPan(d.localPosition, sz),
                              onPanUpdate: (d) =>
                                  _onSpectrumPan(d.localPosition, sz),
                              onTapDown: (d) =>
                                  _onSpectrumPan(d.localPosition, sz),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, cons) {
                    final w = cons.maxWidth;
                    const trackH = 28.0;
                    const arrowSize = 18.0;
                    const gap = 4.0;
                    final full = HSVColor.fromAHSV(1.0, _hue, _saturation, 1.0)
                        .toColor();
                    final thumbLeft = ((1.0 - _value) * w - arrowSize / 2)
                        .clamp(0.0, w - arrowSize);
                    final trackTop = arrowSize + gap;

                    return SizedBox(
                      width: w,
                      height: arrowSize + gap + trackH + gap + arrowSize,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 0,
                            top: trackTop,
                            width: w,
                            height: trackH,
                            child: Stack(
                              children: [
                                CustomPaint(
                                  size: Size(w, trackH),
                                  painter: _ValueTrackPainter(
                                    leftColor: full,
                                    rightColor: Colors.black,
                                  ),
                                ),
                                Positioned.fill(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.translucent,
                                    onPanDown: (d) {
                                      _onValuePan(
                                        Offset(d.localPosition.dx, trackH / 2),
                                        Size(w, trackH),
                                      );
                                    },
                                    onPanUpdate: (d) {
                                      _onValuePan(
                                        Offset(d.localPosition.dx, trackH / 2),
                                        Size(w, trackH),
                                      );
                                    },
                                    onTapDown: (d) {
                                      _onValuePan(
                                        Offset(d.localPosition.dx, trackH / 2),
                                        Size(w, trackH),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: thumbLeft,
                            top: 0,
                            width: arrowSize,
                            height: arrowSize,
                            child: IgnorePointer(
                              child: SvgPicture.asset(
                                AppIcons.arrowUpLight,
                                width: arrowSize,
                                height: arrowSize,
                                colorFilter: ColorFilter.mode(
                                  c.textPrimary,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: thumbLeft,
                            top: trackTop + trackH + gap,
                            width: arrowSize,
                            height: arrowSize,
                            child: IgnorePointer(
                              child: SvgPicture.asset(
                                AppIcons.arrowDownLight,
                                width: arrowSize,
                                height: arrowSize,
                                colorFilter: ColorFilter.mode(
                                  c.textPrimary,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontWeight: FontWeight.w600,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                    if (_selectedPresetIndex != null ||
                        _selectedPinnedIndex != null)
                      TextButton(
                        onPressed: _deleteSelectedSwatch,
                        child: Text(
                          'Delete',
                          style: TextStyle(
                            fontFamily: 'Moscow Sans',
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFEF4444),
                          ),
                        ),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).pop<Color>(_current),
                      child: Text(
                        'Apply',
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontWeight: FontWeight.w600,
                          color: c.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HueSaturationGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final steps = size.width.ceil().clamp(48, 360);
    final colW = size.width / steps;
    for (var i = 0; i < steps; i++) {
      final t = steps <= 1 ? 0.0 : i / (steps - 1);
      final hue = t * 360.0;
      final rect = Rect.fromLTWH(colW * i, 0, colW + 1, size.height);
      final shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          HSVColor.fromAHSV(1, hue, 0, 1).toColor(),
          HSVColor.fromAHSV(1, hue, 1, 1).toColor(),
        ],
      ).createShader(rect);
      canvas.drawRect(rect, Paint()..shader = shader);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ValueTrackPainter extends CustomPainter {
  _ValueTrackPainter({required this.leftColor, required this.rightColor});

  final Color leftColor;
  final Color rightColor;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(8),
    );
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [leftColor, rightColor],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(r, paint);
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.black.withValues(alpha: 0.08);
    canvas.drawRRect(r, border);
  }

  @override
  bool shouldRepaint(covariant _ValueTrackPainter oldDelegate) {
    return oldDelegate.leftColor != leftColor ||
        oldDelegate.rightColor != rightColor;
  }
}
