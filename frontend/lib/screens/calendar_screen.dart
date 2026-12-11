import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/screens/background_helper.dart';
import 'package:brian_app/screens/challenge_detail_screen.dart';
import 'package:brian_app/data/challenge_categories.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/utils/challenge_emoji.dart';
import 'package:brian_app/utils/challenge_gradient.dart';
import 'package:brian_app/widgets/emoji_glyph.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height,
      decoration: AppBackground.mainGradientThemed(context),
      child: SafeArea(
        child: Column(
          children: [
            BrianTopBar(
              leftWidget: CircleButton(
                svgPath: AppIcons.arrowLeftLight,
                onTap: (_) => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: AnimatedMainBlock(
                margin: EdgeInsets.only(bottom: 98.h(context)),
                padding: EdgeInsets.zero,
                showTopShadow: false,
                child: const CalendarScreenContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CalendarScreenContent extends StatefulWidget {
  /// Список дедлайнов с главной (активные).
  final List<Map<String, dynamic>>? challenges;

  const CalendarScreenContent({super.key, this.challenges});

  @override
  State<CalendarScreenContent> createState() => _CalendarScreenContentState();
}

class _CalendarScreenContentState extends State<CalendarScreenContent> {
  DateTime _selectedDate = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  int _sortIndex = 0;

  List<Map<String, dynamic>> get _challenges => widget.challenges ?? const [];
  static DateTime? _parseDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return null;
    final parts = dateStr.split('.');
    if (parts.length != 3) return null;
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d == null || m == null || y == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime(y, m, d);
  }

  static int _betValue(Map<String, dynamic> c) {
    final b = c['bet'];
    if (b is int) return b;
    if (b is String) return int.tryParse(b.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
    return 0;
  }

  List<Map<String, dynamic>> get _sortedChallenges {
    final list = List<Map<String, dynamic>>.from(_challenges);
    final sortKey = _sortIndex ~/ 2;
    final asc = _sortIndex.isOdd;
    final categoryOrder = <String, int>{
      for (var i = 0; i < kChallengeCategories.length; i++)
        kChallengeCategories[i].id: i,
    };
    switch (sortKey) {
      case 0:
        list.sort((a, b) {
          final da = _parseDate(a['date'] as String?) ?? DateTime(0);
          final db = _parseDate(b['date'] as String?) ?? DateTime(0);
          return asc ? da.compareTo(db) : db.compareTo(da);
        });
        break;
      case 1:
        list.sort((a, b) {
          final av = _betValue(a);
          final bv = _betValue(b);
          return asc ? av.compareTo(bv) : bv.compareTo(av);
        });
        break;
      case 2:
        list.sort((a, b) {
          final af = (a['isFavorite'] == true) ? 1 : 0;
          final bf = (b['isFavorite'] == true) ? 1 : 0;
          return asc ? af.compareTo(bf) : bf.compareTo(af);
        });
        break;
      case 3:
        list.sort((a, b) {
          final ar = categoryOrder[categoryIdForChallenge(a)] ?? 999;
          final br = categoryOrder[categoryIdForChallenge(b)] ?? 999;
          final byCategory = asc ? ar.compareTo(br) : br.compareTo(ar);
          if (byCategory != 0) return byCategory;
          final da = _parseDate(a['date'] as String?) ?? DateTime(0);
          final db = _parseDate(b['date'] as String?) ?? DateTime(0);
          return da.compareTo(db);
        });
        break;
      default:
        break;
    }
    return list;
  }

  /// Данные для гант-отрисовки.
  List<
      ({
        DateTime start,
        DateTime end,
        String title,
        String emoji,
        Map<String, dynamic> challenge,
      })> get _deadlineItems {
    final list = <({
      DateTime start,
      DateTime end,
      String title,
      String emoji,
      Map<String, dynamic> challenge,
    })>[];
    for (final c in _sortedChallenges) {
      final end = c['deadline'] as DateTime? ?? c['till'] as DateTime?;
      if (end == null) continue;
      final endNorm = DateTime(end.year, end.month, end.day);
      DateTime startNorm = endNorm;
      final dateStr = c['date'] as String?;
      if (dateStr != null) {
        final parts = dateStr.split('.');
        if (parts.length == 3) {
          final d = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          final y = int.tryParse(parts[2]);
          if (d != null && m != null && y != null) {
            startNorm = DateTime(y, m, d);
          }
        }
      }
      if (startNorm.isAfter(endNorm)) startNorm = endNorm;
      list.add((
        start: startNorm,
        end: endNorm,
        title: c['title']?.toString() ?? '',
        emoji: challengeEmojiFor(c),
        challenge: c,
      ));
    }
    return list;
  }

  @override
  void initState() {
    super.initState();
    _focusedDay = _selectedDate;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        //SizedBox(height: 8.h(context)),
        // Calendar widget
        Expanded(
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.zero,
            child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                Expanded(
                  child: TableCalendar(
                    firstDay: DateTime(1970, 1, 1),
                    lastDay: DateTime(2100, 12, 31),
                    focusedDay: _focusedDay,
                    selectedDayPredicate: (day) => _isSameDay(_selectedDate, day),
                    deadlineItems: _deadlineItems,
                    onMonthChanged: (month) {
                      setState(() => _focusedDay = month);
                    },
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDate = selectedDay;
                        _focusedDay = selectedDay;
                      });
                    },
                sortIndex: _sortIndex,
                onSortIndexChanged: (value) {
                  setState(() => _sortIndex = value);
                },
                    calendarStyle: CalendarStyle(
                      todayDecoration: BoxDecoration(
                        color: c.primary.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      selectedDecoration: BoxDecoration(
                        color: c.textPrimary,
                        shape: BoxShape.circle,
                      ),
                      selectedTextStyle: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.background,
                      ),
                      defaultTextStyle: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.textPrimary,
                      ),
                      weekendTextStyle: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.textSecondary,
                      ),
                      outsideTextStyle: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.textHint,
                      ),
                    ),
                    headerStyle: HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: TextStyle(
                        fontFamily: 'Moscow Sans',
                        fontSize: 18.sp(context),
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                      leftIconVisible: true,
                      rightIconVisible: true,
                      leftIconPadding: const EdgeInsets.all(8),
                      rightIconPadding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(),
                    ),
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.textSecondary,
                        fontSize: 12.sp(context),
                      ),
                      weekendStyle: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.textTertiary,
                        fontSize: 12.sp(context),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  bool _isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

// Gantt-like timeline calendar
class TableCalendar extends StatefulWidget {
  final DateTime firstDay;
  final DateTime lastDay;
  final DateTime focusedDay;
  final bool Function(DateTime) selectedDayPredicate;
  final Function(DateTime, DateTime) onDaySelected;

  final List<
      ({
        DateTime start,
        DateTime end,
        String title,
        String emoji,
        Map<String, dynamic> challenge,
      })>? deadlineItems;

  /// Смена месяца по стрелкам.
  final void Function(DateTime month)? onMonthChanged;
  final int sortIndex;
  final ValueChanged<int>? onSortIndexChanged;

  final CalendarStyle calendarStyle;
  final HeaderStyle headerStyle;
  final DaysOfWeekStyle daysOfWeekStyle;

  const TableCalendar({
    super.key,
    required this.firstDay,
    required this.lastDay,
    required this.focusedDay,
    required this.selectedDayPredicate,
    required this.onDaySelected,
    this.deadlineItems,
    this.onMonthChanged,
    this.sortIndex = 0,
    this.onSortIndexChanged,
    required this.calendarStyle,
    required this.headerStyle,
    required this.daysOfWeekStyle,
  });

  @override
  State<TableCalendar> createState() => _TableCalendarState();
}

class _TableCalendarState extends State<TableCalendar>
    with SingleTickerProviderStateMixin {
  double _dayWidth = 44.0;
  static const double _dayHeaderHeight = 50.0;
  static const double _laneHeight = 30.0;
  static const double _laneGap = 5.0;
  static const double _monthYearCornerRadius = 12.0;
  static const double _pickerSelectedItemCornerRadius = 6;
  static const double _pickerItemOuterHorizontalPadding = 6.0;
  static const double _pickerItemInnerHorizontalPadding = 12.0;

  late final ScrollController _timelineController;
  DateTime? _lastNotifiedMonth;
  double _viewportWidth = 0;
  bool _isSnapping = false;
  int? _lastSnappedDayIndex;
  final GlobalKey _monthKey = GlobalKey();
  final GlobalKey _yearKey = GlobalKey();
  final GlobalKey _sortKey = GlobalKey();
  OverlayEntry? _pickerMenuOverlay;
  OverlayEntry? _sortMenuOverlay;
  late final AnimationController _pickerMenuController;
  bool _showTopScrollShadow = false;
  int _menuSortIndex = 0;

  DateTime get _timelineStart {
    final items = widget.deadlineItems ?? const [];
    if (items.isEmpty)
      return DateTime(widget.focusedDay.year, widget.focusedDay.month, 1);
    DateTime minStart = items.first.start;
    for (final it in items) {
      if (it.start.isBefore(minStart)) minStart = it.start;
    }
    return DateTime(minStart.year, minStart.month, minStart.day);
  }

  DateTime get _timelineEnd => DateTime(2100, 12, 31);

  int _indexForDate(DateTime date) => date.difference(_timelineStart).inDays;

  DateTime _dateForIndex(int index) =>
      _timelineStart.add(Duration(days: index));

  void _notifyMonthFromScroll() {
    if (!_timelineController.hasClients || _viewportWidth <= 0) return;
    final centerOffset = _timelineController.offset + (_viewportWidth / 2);
    final index = (centerOffset / _dayWidth).floor();
    final maxIndex = _timelineEnd.difference(_timelineStart).inDays;
    final clamped = index.clamp(0, maxIndex);
    final date = _dateForIndex(clamped);
    final monthStart = DateTime(date.year, date.month, 1);
    if (_lastNotifiedMonth == null ||
        _lastNotifiedMonth!.year != monthStart.year ||
        _lastNotifiedMonth!.month != monthStart.month) {
      _lastNotifiedMonth = monthStart;
      widget.onMonthChanged?.call(monthStart);
    }
  }

  void _scrollToMonthStart(DateTime monthDate, {bool animate = true}) {
    if (!_timelineController.hasClients) return;
    final monthStart = DateTime(monthDate.year, monthDate.month, 1);
    final dayIndex = _indexForDate(monthStart)
        .clamp(0, _timelineEnd.difference(_timelineStart).inDays);
    final targetOffset = dayIndex * _dayWidth;
    if (animate) {
      _timelineController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _timelineController.jumpTo(targetOffset);
    }
  }

  void _dragTimeline(double deltaDx) {
    if (!_timelineController.hasClients) return;
    final target = (_timelineController.offset - deltaDx).clamp(
      0.0,
      _timelineController.position.maxScrollExtent,
    );
    _timelineController.jumpTo(target);
  }

  void _applyPickedMonthYear(int year, int month) {
    final picked = DateTime(year, month, 1);
    final clamped = DateTime(
      picked.isBefore(widget.firstDay) ? widget.firstDay.year : picked.year,
      picked.isBefore(widget.firstDay) ? widget.firstDay.month : picked.month,
      1,
    );
    widget.onMonthChanged?.call(clamped);
    _scrollToMonthStart(clamped);
  }

  ({double left, double top}) _menuOffsetFromKey(
    GlobalKey key, {
    required double menuWidth,
  }) {
    final buttonContext = key.currentContext;
    final overlayContext = Overlay.of(context).context;
    final button = buttonContext!.findRenderObject() as RenderBox;
    final overlay = overlayContext.findRenderObject() as RenderBox;
    final rect = Rect.fromPoints(
      button.localToGlobal(Offset.zero, ancestor: overlay),
      button.localToGlobal(button.size.bottomRight(Offset.zero),
          ancestor: overlay),
    );
    final minLeft = 12.0;
    final maxLeft =
        (overlay.size.width - menuWidth - 12).clamp(minLeft, double.infinity);
    final left =
        (rect.center.dx - (menuWidth / 2)).clamp(minLeft, maxLeft).toDouble();
    return (left: left, top: rect.bottom + 6);
  }

  double _popupWidthForItems(
    BuildContext context, {
    required List<String> labels,
    double horizontalPadding = 20,
    double trailingSpace = 0,
    double minWidth = 200,
    TextStyle? textStyle,
  }) {
    final baseStyle = textStyle ?? DefaultTextStyle.of(context).style;
    var maxTextWidth = 0.0;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: baseStyle),
        textDirection: Directionality.of(context),
        maxLines: 1,
      )..layout();
      if (painter.width > maxTextWidth) maxTextWidth = painter.width;
    }
    // Keep compact like sort popup, but do not exceed viewport.
    final screenWidth = MediaQuery.sizeOf(context).width;
    final width = maxTextWidth + horizontalPadding + trailingSpace;
    return width.clamp(minWidth, screenWidth - 24);
  }

  Future<void> _closePickerMenu({bool animate = true}) async {
    final overlay = _pickerMenuOverlay;
    if (overlay == null) return;
    if (animate) {
      await _pickerMenuController.reverse();
    } else {
      _pickerMenuController.value = 0;
    }
    overlay.remove();
    if (identical(_pickerMenuOverlay, overlay)) {
      _pickerMenuOverlay = null;
    }
  }

  void _showPickerMenu({
    required GlobalKey key,
    required List<String> labels,
    required int selectedValue,
    required ValueChanged<int> onPicked,
    required int minValue,
    required double minPopupWidth,
  }) {
    const rowHeight = 48.0;
    _closePickerMenu(animate: false);
    final popupWidth = _popupWidthForItems(
      context,
      labels: labels,
      horizontalPadding: (_pickerItemOuterHorizontalPadding * 2) +
          (_pickerItemInnerHorizontalPadding * 2),
      minWidth: minPopupWidth,
      textStyle: TextStyle(
        fontFamily: 'Moscow Sans',
        fontSize: 16.sp(context),
        fontWeight: FontWeight.w600,
      ),
    );
    final offset = _menuOffsetFromKey(
      key,
      menuWidth: popupWidth,
    );
    final overlay = Overlay.of(context, rootOverlay: false);
    final animation = CurvedAnimation(
      parent: _pickerMenuController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _pickerMenuOverlay = OverlayEntry(
      builder: (ctx) {
        final c = ctx.colors;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _closePickerMenu(),
              ),
            ),
            Positioned(
              left: offset.left,
              top: offset.top,
              width: popupWidth,
              child: Material(
                color: Colors.transparent,
                child: FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale:
                        Tween<double>(begin: 0.97, end: 1).animate(animation),
                    alignment: Alignment.topCenter,
                    child: Container(
                      constraints:
                          const BoxConstraints(maxHeight: rowHeight * 5),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius:
                            BorderRadius.circular(_monthYearCornerRadius),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: ListView.builder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: labels.length,
                        itemBuilder: (context, index) {
                          final value = minValue + index;
                          return SizedBox(
                            height: rowHeight,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () async {
                                await _closePickerMenu();
                                onPicked(value);
                              },
                              child: _buildPickerPopupItem(
                                title: labels[index],
                                isSelected: value == selectedValue,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_pickerMenuOverlay!);
    _pickerMenuController.forward(from: 0);
  }

  Future<void> _openMonthMenu(String locale) async {
    _closeSortMenu();
    final labels = [
      for (var m = 1; m <= 12; m++)
        DateFormat.MMMM(locale).format(DateTime(2000, m, 1))
    ];
    _showPickerMenu(
      key: _monthKey,
      labels: labels,
      selectedValue: widget.focusedDay.month,
      minValue: 1,
      minPopupWidth: 0,
      onPicked: (picked) {
        _applyPickedMonthYear(widget.focusedDay.year, picked);
      },
    );
  }

  Future<void> _openYearMenu() async {
    _closeSortMenu();
    final labels = [for (var y = _timelineStart.year; y <= 2100; y++) '$y'];
    _showPickerMenu(
      key: _yearKey,
      labels: labels,
      selectedValue: widget.focusedDay.year,
      minValue: _timelineStart.year,
      minPopupWidth: 0,
      onPicked: (picked) {
        _applyPickedMonthYear(picked, widget.focusedDay.month);
      },
    );
  }

  void _openSortMenu() {
    if (_sortMenuOverlay != null) {
      _closeSortMenu();
      return;
    }
    _closePickerMenu(animate: false);
    const labels = ['By date', 'By cost', 'By favorite', 'By category'];
    final textStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: 14.sp(context),
      fontWeight: FontWeight.w500,
    );
    var maxTextWidth = 0.0;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: textStyle),
        textDirection: Directionality.of(context),
        maxLines: 1,
      )..layout();
      if (painter.width > maxTextWidth) maxTextWidth = painter.width;
    }
    // popup padding + row padding + icon + text + chevron (+ safe gap)
    final contentWidth = (8 * 2) + (10 * 2) + 20 + 10 + maxTextWidth + 18 + 8;
    final popupWidth =
        contentWidth.clamp(0.0, MediaQuery.sizeOf(context).width - 24);
    final offset = _menuOffsetFromKey(_sortKey, menuWidth: popupWidth);
    _sortMenuOverlay = OverlayEntry(
      builder: (ctx) {
        final c = ctx.colors;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeSortMenu,
              ),
            ),
            Positioned(
              left: offset.left,
              top: offset.top,
              width: popupWidth,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(_monthYearCornerRadius),
                    boxShadow: c.cardShadowWithDepth,
                  ),
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSortFlyoutItem(
                        ctx,
                        label: labels[0],
                        iconPath: AppIcons.calendarLight,
                        baseIndex: 0,
                      ),
                      _buildSortFlyoutItem(
                        ctx,
                        label: labels[1],
                        iconPath: AppIcons.walletLight,
                        baseIndex: 1,
                      ),
                      _buildSortFlyoutItem(
                        ctx,
                        label: labels[2],
                        iconPath: AppIcons.heartLight,
                        baseIndex: 2,
                      ),
                      _buildSortFlyoutItem(
                        ctx,
                        label: labels[3],
                        iconPath: AppIcons.activityLight,
                        baseIndex: 3,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    Overlay.of(context, rootOverlay: false).insert(_sortMenuOverlay!);
  }

  void _closeSortMenu() {
    _sortMenuOverlay?.remove();
    _sortMenuOverlay = null;
  }

  void _onSortSelect(int baseIndex) {
    setState(() {
      final currentBase = _menuSortIndex ~/ 2;
      if (currentBase == baseIndex) {
        _menuSortIndex = _menuSortIndex ^ 1;
      } else {
        _menuSortIndex = baseIndex * 2;
      }
    });
    widget.onSortIndexChanged?.call(_menuSortIndex);
    _sortMenuOverlay?.markNeedsBuild();
  }

  Widget _buildSortFlyoutItem(
    BuildContext context, {
    required String label,
    required String iconPath,
    required int baseIndex,
  }) {
    final c = context.colors;
    final isSelected = (_menuSortIndex ~/ 2) == baseIndex;
    final isAscending = isSelected && _menuSortIndex.isOdd;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _onSortSelect(baseIndex),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? c.fillSubtle : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              AppSvgIcon(path: iconPath, size: 20, color: c.iconPrimary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontSize: 14.sp(context),
                    fontWeight: FontWeight.w500,
                    color: c.textPrimary,
                  ),
                ),
              ),
              SizedBox(
                width: 18,
                height: 18,
                child: Opacity(
                  opacity: isSelected ? 1 : 0,
                  child: AppSvgIcon(
                    path:
                        isAscending ? AppIcons.arrowUpLight : AppIcons.arrowDownLight,
                    size: 18,
                    color: c.iconSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snapToNearestDay() {
    if (!_timelineController.hasClients || _isSnapping) return;
    final current = _timelineController.offset;
    final max = _timelineController.position.maxScrollExtent;
    final nearestIndex = (current / _dayWidth).round();
    final target = (nearestIndex * _dayWidth).clamp(0.0, max);
    if ((target - current).abs() < 0.5) return;
    _isSnapping = true;
    _timelineController
        .animateTo(
      target,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
    )
        .whenComplete(() {
      if (_lastSnappedDayIndex != nearestIndex) {
        _lastSnappedDayIndex = nearestIndex;
        HapticFeedback.selectionClick();
      }
      _isSnapping = false;
    });
  }

  Widget _buildPickerPopupItem({
    required String title,
    required bool isSelected,
  }) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _pickerItemOuterHorizontalPadding,
        vertical: 4,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: _pickerItemInnerHorizontalPadding,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected ? c.fillSubtle : Colors.transparent,
          borderRadius: BorderRadius.circular(
            isSelected ? _pickerSelectedItemCornerRadius : 0,
          ),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 16.sp(context),
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _timelineController = ScrollController();
    _pickerMenuController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 150),
    );
    _timelineController.addListener(_notifyMonthFromScroll);
    _menuSortIndex = widget.sortIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToMonthStart(widget.focusedDay, animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant TableCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sortIndex != widget.sortIndex) {
      _menuSortIndex = widget.sortIndex;
      if (_sortMenuOverlay != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _sortMenuOverlay?.markNeedsBuild();
        });
      }
    }
  }

  @override
  void dispose() {
    _sortMenuOverlay?.remove();
    _closePickerMenu(animate: false);
    _pickerMenuController.dispose();
    _timelineController.removeListener(_notifyMonthFromScroll);
    _timelineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final locale = Localizations.localeOf(context).toString();
    final items = widget.deadlineItems ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ScaleOnTap(
                  key: _monthKey,
                  onTap: () => _openMonthMenu(locale),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(_monthYearCornerRadius),
                      boxShadow: c.cardShadowWithDepth,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          DateFormat.MMMM(locale).format(widget.focusedDay),
                          style: widget.headerStyle.titleTextStyle,
                        ),
                        const SizedBox(width: 6),
                        AppSvgIcon(
                          path: AppIcons.arrowDownLight,
                          size: 14,
                          color: c.textPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ScaleOnTap(
                  key: _yearKey,
                  onTap: _openYearMenu,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(_monthYearCornerRadius),
                      boxShadow: c.cardShadowWithDepth,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${widget.focusedDay.year}',
                          style: widget.headerStyle.titleTextStyle,
                        ),
                        const SizedBox(width: 6),
                        AppSvgIcon(
                          path: AppIcons.arrowDownLight,
                          size: 14,
                          color: c.textPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ScaleOnTap(
                  key: _sortKey,
                  onTap: _openSortMenu,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(_monthYearCornerRadius),
                      boxShadow: c.cardShadowWithDepth,
                    ),
                    child: Center(
                      child: AppSvgIcon(
                        path: AppIcons.sortLight,
                        size: 18,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        SizedBox(height: 16.h(context)),
        Expanded(
          child: _buildGanttTimeline(context, locale, items),
        ),
      ],
    );
  }

  Widget _buildGanttTimeline(
    BuildContext context,
    String locale,
    List<
            ({
              DateTime start,
              DateTime end,
              String title,
              String emoji,
              Map<String, dynamic> challenge,
            })>
        items,
  ) {
    final timelineStart = _timelineStart;
    final timelineEnd = _timelineEnd;
    final totalDays = timelineEnd.difference(timelineStart).inDays + 1;

    final segments = <({
      int startIndex,
      int endIndex,
      ({
        DateTime start,
        DateTime end,
        String title,
        String emoji,
        Map<String, dynamic> challenge,
      }) item,
    })>[];
    for (final item in items) {
      final start =
          item.start.isBefore(timelineStart) ? timelineStart : item.start;
      final end = item.end.isAfter(timelineEnd) ? timelineEnd : item.end;
      if (end.isBefore(start)) continue;
      segments.add((
        startIndex: start.difference(timelineStart).inDays,
        endIndex: end.difference(timelineStart).inDays,
        item: item,
      ));
    }
    final lanes = <List<({int startIndex, int endIndex, dynamic item})>>[];
    for (final seg in segments) {
      var placed = false;
      for (final lane in lanes) {
        final hasOverlap = lane.any((existing) =>
            !(seg.endIndex < existing.startIndex ||
                seg.startIndex > existing.endIndex));
        if (!hasOverlap) {
          lane.add(seg);
          placed = true;
          break;
        }
      }
      if (!placed) {
        lanes.add([seg]);
      }
    }
    for (final lane in lanes) {
      lane.sort((a, b) => a.startIndex.compareTo(b.startIndex));
    }

    final lanesHeight = lanes.isEmpty
        ? _laneHeight
        : (lanes.length * _laneHeight) + ((lanes.length - 1) * _laneGap);

    return LayoutBuilder(
      builder: (context, constraints) {
        _dayWidth = constraints.maxWidth / 14;
        const extraRightDaysVisible = 0.0;
        final extraRightWidth = _dayWidth * extraRightDaysVisible;
        final timelineWidth = constraints.maxWidth + extraRightWidth;
        _viewportWidth = constraints.maxWidth + extraRightWidth;
        final naturalHeight = _dayHeaderHeight + 8 + lanesHeight;
        const maxRowsViewport = 100;
        final reservedRowsHeight =
            (maxRowsViewport * _laneHeight) + ((maxRowsViewport - 1) * _laneGap);
        final reservedHeight = _dayHeaderHeight + 8 + reservedRowsHeight;
        final totalHeight =
            constraints.maxHeight.isFinite
                ? math.max(constraints.maxHeight, math.max(naturalHeight, reservedHeight))
                : math.max(naturalHeight, reservedHeight);
        const graphTopPadding = 4.0;
        final lanesViewportHeight = totalHeight - _dayHeaderHeight - 8;
        return NotificationListener<ScrollUpdateNotification>(
          onNotification: (notification) {
            final isVertical =
                axisDirectionToAxis(notification.metrics.axisDirection) ==
                    Axis.vertical;
            if (!isVertical) return false;
            final next = notification.metrics.pixels > 0.5;
            if (next != _showTopScrollShadow) {
              setState(() => _showTopScrollShadow = next);
            }
            return false;
          },
          child: Stack(
            children: [
              SingleChildScrollView(
                child: SizedBox(
                  width: timelineWidth,
                  height: totalHeight,
                  child: AnimatedBuilder(
                    animation: _timelineController,
                    builder: (context, _) {
              final offset = _timelineController.hasClients
                  ? _timelineController.offset
                  : 0.0;
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              final todayInRange =
                  !today.isBefore(timelineStart) && !today.isAfter(timelineEnd);
              final todayLeft = todayInRange
                  ? (today.difference(timelineStart).inDays * _dayWidth) -
                      offset
                  : null;
              final firstVisibleDay =
                  ((offset / _dayWidth).floor() - 1).clamp(0, totalDays - 1);
              final lastVisibleDay = (((offset + _viewportWidth) / _dayWidth)
                          .ceil() +
                      1)
                  .clamp(0, totalDays - 1);
                      return ClipRect(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onHorizontalDragUpdate: (details) =>
                              _dragTimeline(details.delta.dx),
                          onHorizontalDragEnd: (_) => _snapToNearestDay(),
                          child: SizedBox(
                            height: totalHeight,
                            child: Stack(
                              children: [
                      for (var i = firstVisibleDay; i <= lastVisibleDay; i++)
                        Positioned(
                          left: (i * _dayWidth) - offset + 1,
                          top: graphTopPadding,
                          width: _dayWidth - 2,
                          height: math.max(0, totalHeight - graphTopPadding),
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: context.colors.surface.withValues(alpha: 1),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(6),
                                  topRight: Radius.circular(6),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: context.colors.textPrimary
                                        .withValues(alpha: 0.1),
                                    blurRadius: 1,
                                    offset: const Offset(0, 0),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (todayLeft != null)
                        Positioned(
                          left: todayLeft + 1,
                          top: graphTopPadding,
                          width: _dayWidth - 2,
                          height: math.max(0, totalHeight - graphTopPadding),
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                color: context.colors.primary,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(6),
                                  topRight: Radius.circular(6),
                                ),
                              ),
                            ),
                          ),
                        ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: _dayHeaderHeight,
                            child: Stack(
                              children: [
                                NotificationListener<ScrollEndNotification>(
                                  onNotification: (_) {
                                    _snapToNearestDay();
                                    return false;
                                  },
                                  child: ListView.builder(
                                    controller: _timelineController,
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: totalDays,
                                    itemExtent: _dayWidth,
                                    itemBuilder: (context, i) {
                                      final date =
                                          timelineStart.add(Duration(days: i));
                                      final isSelected =
                                          widget.selectedDayPredicate(date);
                                      final isToday = date.year == now.year &&
                                          date.month == now.month &&
                                          date.day == now.day;
                                      final dateTextStyle = isToday
                                          ? widget
                                              .calendarStyle.defaultTextStyle
                                              .copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            )
                                          : (isSelected
                                              ? (widget.calendarStyle
                                                      .selectedTextStyle ??
                                                  widget.calendarStyle
                                                      .defaultTextStyle)
                                              : widget.calendarStyle
                                                  .defaultTextStyle);
                                      final weekdayLabel =
                                          DateFormat.E(locale).format(date);
                                      final weekdayLetter = weekdayLabel.isEmpty
                                          ? ''
                                          : weekdayLabel[0].toUpperCase();
                                      final weekdayStyle = widget
                                          .daysOfWeekStyle.weekdayStyle
                                          .copyWith(
                                        fontSize: 10.sp(context),
                                        color: isToday
                                            ? Colors.white70
                                            : context.colors.textSecondary,
                                      );
                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () =>
                                            widget.onDaySelected(date, date),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              '${date.day}',
                                              style: dateTextStyle.copyWith(
                                                color: isToday
                                                    ? Colors.white
                                                    : context
                                                        .colors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              weekdayLetter,
                                              style: weekdayStyle,
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                _buildEdgeFades(context),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: lanesViewportHeight,
                            child: Stack(
                              children: [
                                for (var laneIndex = 0;
                                    laneIndex < lanes.length;
                                    laneIndex++)
                                  for (final seg in lanes[laneIndex])
                                    if (((seg.endIndex + 1) * _dayWidth - offset) >=
                                            -16 &&
                                        ((seg.startIndex * _dayWidth) - offset) <=
                                            _viewportWidth + 16)
                                      _buildLaneSegment(
                                        context: context,
                                        seg: seg,
                                        laneIndex: laneIndex,
                                        offset: offset,
                                        viewportWidth: _viewportWidth,
                                      ),
                                _buildEdgeFades(context),
                              ],
                            ),
                          ),
                        ],
                      ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (_showTopScrollShadow)
                Positioned(
                  top: -1,
                  left: 0,
                  right: 0,
                  height: 18,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            context.colors.background.withValues(alpha: 1),
                            context.colors.background.withValues(alpha: 0),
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

  Widget _buildEdgeFades(BuildContext context) {
    return const SizedBox.shrink();
  }

  Widget _buildLaneSegment({
    required BuildContext context,
    required dynamic seg,
    required int laneIndex,
    required double offset,
    required double viewportWidth,
  }) {
    final challenge = seg.item.challenge as Map<String, dynamic>;
    final segmentColors = challengeGradientColorsForChallenge(challenge);
    final categoryShadowColor =
        Color.lerp(segmentColors.first, segmentColors.last, 0.5) ??
            segmentColors.first;
    final barLeft = ((seg.startIndex as int) * _dayWidth) + 1 - offset;
    final barWidth =
        (((seg.endIndex as int) - (seg.startIndex as int) + 1) * _dayWidth) - 2;
    final barRight = barLeft + barWidth;
    final laneTop = laneIndex * (_laneHeight + _laneGap);
    final labelWidth = (barWidth - 10).clamp(72.0, 180.0).toDouble();
    const labelEdgeInset = 6.0;
    final minVisibleLeft = labelEdgeInset;
    final maxVisibleLeft = viewportWidth - labelWidth - labelEdgeInset;
    final minInBar = barLeft + labelEdgeInset;
    final maxInBar = barRight - labelWidth - labelEdgeInset;
    final preferredLeft = (viewportWidth - labelWidth) / 2;
    final minBound = math.max(minInBar, minVisibleLeft);
    final maxBound = math.min(maxInBar, maxVisibleLeft);
    final labelLeft = (minBound <= maxBound
            ? preferredLeft.clamp(minBound, maxBound)
            : preferredLeft.clamp(minInBar, maxInBar))
        .toDouble();
    const epsilon = 0.5;
    final pinnedToViewportLeft = (labelLeft - minVisibleLeft).abs() < epsilon &&
        (labelLeft - minInBar).abs() > epsilon;
    final pinnedToViewportRight =
        (labelLeft - maxVisibleLeft).abs() < epsilon &&
            (labelLeft - maxInBar).abs() > epsilon;
    final faded = pinnedToViewportLeft || pinnedToViewportRight;

    return Stack(
      children: [
        Positioned(
          left: barLeft,
          top: laneTop,
          width: barWidth,
          height: _laneHeight,
          child: GestureDetector(
            onTap: () => openChallengeDetailExpandPage(
              context,
              challenge,
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: segmentColors,
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  ...context.colors.cardShadowWithDepth,
                  BoxShadow(
                    color: categoryShadowColor.withValues(alpha: 0.28),
                    blurRadius: 10,
                    spreadRadius: 0.6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: labelLeft,
          top: laneTop,
          width: labelWidth,
          height: _laneHeight,
          child: IgnorePointer(
            child: Opacity(
              opacity: faded ? 0.7 : 1.0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  EmojiGlyph(
                    seg.item.emoji,
                    fontSize: 12.sp(context),
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      seg.item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        fontSize: 10.sp(context),
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 1),
                  const AppSvgIcon(
                    path: AppIcons.arrowRightLight,
                    size: 8,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Calendar style classes
class CalendarStyle {
  final BoxDecoration? todayDecoration;
  final BoxDecoration? selectedDecoration;
  final TextStyle defaultTextStyle;
  final TextStyle? weekendTextStyle;
  final TextStyle? outsideTextStyle;
  final TextStyle? selectedTextStyle;
  final TextStyle? todayTextStyle;

  const CalendarStyle({
    this.todayDecoration,
    this.selectedDecoration,
    required this.defaultTextStyle,
    this.weekendTextStyle,
    this.outsideTextStyle,
    this.selectedTextStyle,
    this.todayTextStyle,
  });
}

class HeaderStyle {
  final bool formatButtonVisible;
  final bool titleCentered;
  final TextStyle titleTextStyle;
  final bool leftIconVisible;
  final bool rightIconVisible;
  final EdgeInsets leftIconPadding;
  final EdgeInsets rightIconPadding;
  final BoxDecoration decoration;

  const HeaderStyle({
    required this.formatButtonVisible,
    required this.titleCentered,
    required this.titleTextStyle,
    required this.leftIconVisible,
    required this.rightIconVisible,
    required this.leftIconPadding,
    required this.rightIconPadding,
    required this.decoration,
  });
}

class DaysOfWeekStyle {
  final TextStyle weekdayStyle;
  final TextStyle weekendStyle;

  const DaysOfWeekStyle({
    required this.weekdayStyle,
    required this.weekendStyle,
  });
}
