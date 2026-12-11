import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:brian_app/data/friends_data.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/challenge_judges.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/challenge_search_oval_field.dart';
import 'package:brian_app/l10n/app_localizations.dart';

/// Панель выбора друзей-судей: поиск, счётчик справа; без выбора — закрытие по X, после выбора — галочка.
/// [onCloseRequest] — родитель запускает обратную анимацию (после сохранения выбора).
class JudgeFriendsPickerPanel extends StatefulWidget {
  final Map<String, dynamic> challenge;
  final VoidCallback onJudgesChanged;
  final VoidCallback onCloseRequest;
  final ValueChanged<List<Map<String, dynamic>?>>? onPreviewJudgesChanged;

  /// Стык с блоком судей снизу: скругление только сверху.
  final bool clipTopCornersOnly;

  /// Стык с блоком судей сверху: скругление только снизу (панель под рядом судей).
  final bool clipBottomCornersOnly;

  /// Без горизонтальных отступов у списка и строки поиска (на всю ширину блока).
  final bool flushHorizontalEdges;

  /// Прямые углы снаружи (без скругления клипа панели).
  final bool noOuterRounding;

  const JudgeFriendsPickerPanel({
    super.key,
    required this.challenge,
    required this.onJudgesChanged,
    required this.onCloseRequest,
    this.onPreviewJudgesChanged,
    this.clipTopCornersOnly = false,
    this.clipBottomCornersOnly = false,
    this.flushHorizontalEdges = false,
    this.noOuterRounding = false,
  });

  @override
  State<JudgeFriendsPickerPanel> createState() =>
      _JudgeFriendsPickerPanelState();
}

class _JudgeFriendsPickerPanelState extends State<JudgeFriendsPickerPanel>
    with TickerProviderStateMixin {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  late final AnimationController _limitFeedbackController;
  late final Animation<double> _limitBounceScale;

  static const Color _limitRed = Color(0xFFE53935);

  late List<Map<String, dynamic>> _allFriends;
  late List<Map<String, dynamic>> _visible;
  late Map<String, Map<String, dynamic>> _friendByName;
  late List<Map<String, dynamic>?> _baseSlots;
  late int _baseFilled;
  late int _maxAddable;

  final LinkedHashSet<String> _selected = LinkedHashSet<String>();

  @override
  void initState() {
    super.initState();
    _limitFeedbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 820),
    );
    _limitBounceScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 22),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 0.92), weight: 18),
      TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.04), weight: 15),
      TweenSequenceItem(tween: Tween(begin: 1.04, end: 1.0), weight: 45),
    ]).animate(
      CurvedAnimation(
        parent: _limitFeedbackController,
        curve: Curves.linear,
      ),
    );
    _limitFeedbackController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _limitFeedbackController.reset();
        if (mounted) setState(() {});
      }
    });

    final slots = normalizeJudgesToSlots(widget.challenge['judges']);
    _baseSlots = List<Map<String, dynamic>?>.from(slots);
    _baseFilled = countValidJudgeSlots(_baseSlots);
    _maxAddable = kMaxJudgeSlots - _baseFilled;
    final judgeNames = _baseSlots
        .whereType<Map<String, dynamic>>()
        .map((j) => j['name'] as String?)
        .whereType<String>()
        .toSet();
    _allFriends = UsersData.friends
        .where((f) => !judgeNames.contains(f['name']))
        .toList();
    _visible = List<Map<String, dynamic>>.from(_allFriends);
    _friendByName = {
      for (final f in UsersData.friends)
        if (f['name'] is String)
          f['name'] as String: Map<String, dynamic>.from(f),
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _emitPreview();
    });
  }

  @override
  void dispose() {
    _limitFeedbackController.dispose();
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _triggerLimitFeedback() {
    if (_limitFeedbackController.isAnimating) return;
    setState(() {});
    _limitFeedbackController.forward(from: 0);
  }

  Color _counterColorForLimitPulse(double t, Color base) {
    if (t <= 0) return base;
    if (t < 0.38) {
      return Color.lerp(
            base,
            _limitRed,
            Curves.easeOut.transform(t / 0.38),
          ) ??
          base;
    }
    if (t < 0.82) {
      return Color.lerp(
            _limitRed,
            base,
            Curves.easeInCubic.transform((t - 0.38) / 0.44),
          ) ??
          base;
    }
    return base;
  }

  Widget _limitWaveOverlay() {
    return AnimatedBuilder(
      animation: _limitFeedbackController,
      builder: (context, _) {
        final v = _limitFeedbackController.value;
        if (v <= 0) return const SizedBox.shrink();
        final sweep = Curves.easeInOutCubic.transform(v);
        final x = -1.35 + 2.75 * sweep;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(x, 0),
              end: Alignment(x + 0.65, 0),
              colors: [
                Colors.transparent,
                _limitRed.withValues(alpha: 0.48),
                Colors.transparent,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }

  void _onSearchChanged(String text) {
    final q = text.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _visible = List<Map<String, dynamic>>.from(_allFriends);
      } else {
        _visible = _allFriends.where((f) {
          final name = (f['name'] as String? ?? '').toLowerCase();
          return name.contains(q);
        }).toList();
      }
    });
  }

  int get _counterNumerator =>
      (_baseFilled + _selected.length).clamp(0, kMaxJudgeSlots);

  /// Есть ли ещё места для выбора в этом пикере (свободные слоты не исчерпаны).
  bool get _hasFreePickerSlots =>
      _maxAddable > 0 && _selected.length < _maxAddable;

  void _toggleFriend(String name) {
    setState(() {
      if (_selected.contains(name)) {
        _selected.remove(name);
      } else {
        if (_maxAddable <= 0) return;
        if (_selected.length >= _maxAddable) return;
        _selected.add(name);
      }
    });
    _emitPreview();
  }

  List<Map<String, dynamic>?> _previewSlots() {
    final slots = List<Map<String, dynamic>?>.from(_baseSlots);
    final emptyIndices = <int>[];
    for (var i = 0; i < kMaxJudgeSlots; i++) {
      if (slots[i] == null) emptyIndices.add(i);
    }
    var ei = 0;
    for (final name in _selected) {
      if (ei >= emptyIndices.length) break;
      final friend = _friendByName[name];
      if (friend == null) continue;
      final avatarColor = FriendsData.avatarColor(friend);
      slots[emptyIndices[ei]] = {
        'name': name,
        'avatarColor': avatarColor.toARGB32(),
      };
      ei++;
    }
    return slots;
  }

  void _emitPreview() {
    widget.onPreviewJudgesChanged?.call(_previewSlots());
  }

  void _flushSelectionToChallenge() {
    widget.challenge['judges'] = _previewSlots();
    widget.onJudgesChanged();
  }

  void _onClosePressed() {
    _flushSelectionToChallenge();
    _searchController.clear();
    _onSearchChanged('');
    widget.onCloseRequest();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final searchPadTop = 10.h(context);
    final searchPadBottom = 8.h(context);
    final fadeH = 20.h(context);
    final gridTopPad =
        searchPadTop + ChallengeSearchOvalField.height + searchPadBottom;
    final gradientOverlayHeight = gridTopPad + fadeH;
    final hx = widget.flushHorizontalEdges ? 0.0 : 24.w(context);
    final listBottomPad = widget.flushHorizontalEdges
        ? MediaQuery.paddingOf(context).bottom
        : 16.h(context);
    /// Как сверху: зона списка + полоса затухания к фону попапа.
    final bottomGradientHeight = listBottomPad + fadeH;
    final rowHPad = widget.flushHorizontalEdges ? 0.0 : 4.w(context);

    Widget listContent() {
      if (_visible.isEmpty) {
        return Padding(
          padding: EdgeInsets.only(top: gridTopPad),
          child: Center(
            child: Text(
              AppLocalizations.of(context).noMatches,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 15.sp(context),
                color: c.textSecondary,
              ),
            ),
          ),
        );
      }
      return ListView.builder(
        physics: const ClampingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          hx,
          gridTopPad,
          hx,
          listBottomPad,
        ),
        itemCount: _visible.length,
        itemBuilder: (context, index) {
          final friend = _visible[index];
          final name = friend['name'] as String? ?? '';
          final avatarColor = FriendsData.avatarColor(friend);
          final isOn = _selected.contains(name);
          final canTurnOn =
              isOn || (_maxAddable > 0 && _selected.length < _maxAddable);
          return Padding(
            padding: EdgeInsets.only(bottom: 8.h(context)),
            child: _FriendPickerBounceTile(
              name: name,
              avatarColor: avatarColor,
              isOn: isOn,
              slotsOpen: _hasFreePickerSlots,
              rowHPad: rowHPad,
              verticalPad: 8.h(context),
              gapAfterAvatar: 14.w(context),
              onTap: () {
                if (isOn) {
                  _toggleFriend(name);
                } else if (canTurnOn) {
                  _toggleFriend(name);
                } else {
                  _triggerLimitFeedback();
                }
              },
            ),
          );
        },
      );
    }

    final clipRadius = widget.noOuterRounding
        ? BorderRadius.zero
        : widget.clipTopCornersOnly
            ? BorderRadius.vertical(
                top: Radius.circular(AppTokens.popupCornerRadius),
              )
            : widget.clipBottomCornersOnly
                ? BorderRadius.vertical(
                    bottom: Radius.circular(AppTokens.popupCornerRadius),
                  )
                : AppTokens.popupBorderRadius;
    // Попап — surface; овал поиска — background; кнопка закрытия — лавандовый фон приложения.
    final popupBg = c.surface;
    final ovalFill = c.background;
    final closeButtonFill = c.background;

    return ClipRRect(
      borderRadius: clipRadius,
      child: ColoredBox(
        color: popupBg,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(child: listContent()),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: gradientOverlayHeight,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        popupBg,
                        popupBg.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: bottomGradientHeight,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        popupBg.withValues(alpha: 0),
                        popupBg,
                      ],
                      stops: const [0.35, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  hx,
                  searchPadTop,
                  hx,
                  searchPadBottom,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: ChallengeSearchOvalField.height,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: IgnorePointer(
                                child: AnimatedOpacity(
                                  opacity: _selected.isNotEmpty ? 1.0 : 0.0,
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOutCubic,
                                  child: AnimatedPadding(
                                    duration: const Duration(milliseconds: 260),
                                    curve: Curves.easeOutCubic,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: _selected.isNotEmpty
                                          ? 0.0
                                          : (widget.flushHorizontalEdges
                                              ? 0.0
                                              : 6.w(context)),
                                    ),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          20.w(context),
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          20.w(context),
                                        ),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            ColoredBox(color: popupBg),
                                            Positioned.fill(
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                    color: c.borderSubtle
                                                        .withValues(alpha: 0.4),
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    20.w(context),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            IgnorePointer(
                                              child: _limitWaveOverlay(),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            ChallengeSearchOvalField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              onChanged: _onSearchChanged,
                              hintText: AppLocalizations.of(context).searchHint,
                              fillColor: ovalFill,
                              flat: true,
                              rectangular: true,
                              trailing: Padding(
                                padding: EdgeInsets.only(right: 10.w(context)),
                                child: AnimatedBuilder(
                                  animation: _limitFeedbackController,
                                  builder: (context, _) {
                                    final t = _limitFeedbackController.value;
                                    final scale = _limitBounceScale.value;
                                    return Transform.scale(
                                      scale: scale,
                                      child: Text(
                                        '$_counterNumerator/$kMaxJudgeSlots',
                                        style: TextStyle(
                                          fontFamily: 'Moscow Sans',
                                          fontSize: 15.sp(context),
                                          fontWeight: FontWeight.w700,
                                          color: _counterColorForLimitPulse(
                                            t,
                                            c.textPrimary,
                                          ),
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w(context)),
                    ChallengeSearchBarCloseButton(
                      onTap: _onClosePressed,
                      useCheckIcon: _selected.isNotEmpty,
                      fillColor: closeButtonFill,
                      flat: true,
                      rectangular: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Строка друга: лёгкий bounce при тапе (вместо Material ripple).
class _FriendPickerBounceTile extends StatefulWidget {
  const _FriendPickerBounceTile({
    required this.name,
    required this.avatarColor,
    required this.isOn,
    required this.slotsOpen,
    required this.rowHPad,
    required this.verticalPad,
    required this.gapAfterAvatar,
    required this.onTap,
  });

  final String name;
  final Color avatarColor;
  final bool isOn;
  final bool slotsOpen;
  final double rowHPad;
  final double verticalPad;
  final double gapAfterAvatar;
  final VoidCallback onTap;

  @override
  State<_FriendPickerBounceTile> createState() =>
      _FriendPickerBounceTileState();
}

class _FriendPickerBounceTileState extends State<_FriendPickerBounceTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final Animation<double> _bounceScale;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: BouncyTapStyle.duration,
    );
    _bounceScale = BouncyTapStyle.scaleAnimation(_bounceController);
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _handleTap() {
    widget.onTap();
    _bounceController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: AnimatedBuilder(
        animation: _bounceScale,
        builder: (context, child) {
          return Transform.scale(
            scale: _bounceScale.value,
            alignment: Alignment.center,
            child: child,
          );
        },
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: widget.verticalPad,
            horizontal: widget.rowHPad,
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: widget.avatarColor,
                child: Text(
                  widget.name.isNotEmpty
                      ? widget.name[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontWeight: FontWeight.w700,
                    color: widget.avatarColor.computeLuminance() > 0.58
                        ? c.textPrimary
                        : Colors.white,
                  ),
                ),
              ),
              SizedBox(width: widget.gapAfterAvatar),
              Expanded(
                child: Text(
                  widget.name,
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontSize: 16.sp(context),
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              PickerCheckPill(
                selected: widget.isOn,
                slotsOpen: widget.slotsOpen,
                selectedCheckColor: c.surface,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Индикатор выбора в попапе друзей-судей ([JudgeFriendsPickerPanel]).
class PickerCheckPill extends StatelessWidget {
  final bool selected;

  /// Пока есть свободные слоты — невыбранные круги «горят» (primary). Когда слоты
  /// закончились — невыбранные «гаснут».
  final bool slotsOpen;

  /// Статичная красная обводка (ошибка выбора), пока пользователь не исправит.
  final bool errorOutline;
  final Color? selectedCheckColor;

  const PickerCheckPill({
    super.key,
    required this.selected,
    required this.slotsOpen,
    this.errorOutline = false,
    this.selectedCheckColor,
  });

  static const Color _errorRed = Color(0xFFE53935);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final borderRadius = BorderRadius.circular(8);

    if (selected) {
      return Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          color: c.primary,
          border: Border.all(color: c.primary, width: 2),
        ),
        child: Center(
          child: Icon(
            Icons.check,
            size: 16,
            color: selectedCheckColor ?? Colors.white,
          ),
        ),
      );
    }

    if (slotsOpen) {
      final borderColor = errorOutline ? _errorRed : c.primary;
      return Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          color: Colors.transparent,
          border: Border.all(color: borderColor, width: 2),
        ),
      );
    }

    return Opacity(
      opacity: 0.38,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          color: Colors.transparent,
          border: Border.all(
            color: c.borderSubtle,
            width: 2,
          ),
        ),
      ),
    );
  }
}
