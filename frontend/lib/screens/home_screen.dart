import 'package:flutter/material.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/screens/profile_screen.dart';
import 'package:brian_app/screens/wallet_screen.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/screens/notifications_screen.dart';
import 'package:brian_app/screens/challenge_detail_screen.dart';
import 'package:brian_app/widgets/snap_scroll_with_haptic.dart';
import 'package:brian_app/screens/calendar_screen.dart';
import 'package:brian_app/widgets/expand_page_route.dart';
import 'package:brian_app/widgets/expandable_search_bar.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/utils/challenge_judges.dart';
import 'package:brian_app/data/challenge_categories.dart';
import 'package:brian_app/data/home_demo_challenges.dart';
import 'package:brian_app/services/challenge_service.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/widgets/animated_category_gradient.dart';
import 'package:brian_app/widgets/paywall_style_arrow.dart';
import 'package:brian_app/widgets/home_challenge_list_card.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'dart:async';

String _challengeCountLabel(BuildContext context, int count) {
  return AppLocalizations.of(context).categoryChallengeCount(count);
}

/// Дата окончания: `deadline` (список/календарь) или `till` (создание челленджа).
DateTime? challengeEndDate(Map<String, dynamic> c) {
  final d = c['deadline'];
  if (d is DateTime) return d;
  final t = c['till'];
  if (t is DateTime) return t;
  return null;
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

void _stampArchiveOutcomeIfNeeded(Map<String, dynamic> m) {
  if (m.containsKey('archiveSucceeded')) return;
  final title = '${m['title'] ?? ''}';
  m['archiveSucceeded'] = title.hashCode.abs() % 2 == 0;
}

/// Карточка челленджа в списке (главная / архив как категория).
typedef ArchiveChallengeListCardBuilder = Widget Function(
    BuildContext context, Map<String, dynamic> challenge);

class HomeScreen extends StatefulWidget {
  final Future<void> Function(Map<String, dynamic>)? onChallengeCreated;
  final ValueChanged<bool>? onEmptyStateChanged;

  /// Если true, строится только основной блок (список/пустое состояние), без верхних двух строк.
  final bool contentOnly;

  /// Вызывается при открытии/закрытии меню сортировки (для анимации блюра в MainNavigation).
  final ValueChanged<bool>? onSortMenuOpen;

  /// Notifier со списком челленджей — календарь в заголовке читает .value при открытии (только активные).
  final ValueNotifier<List<Map<String, dynamic>>>? challengesNotifier;

  /// Закончившиеся челленджи (с главного списка сюда); список по кнопке-папке.
  final ValueNotifier<List<Map<String, dynamic>>>? archivedChallengesNotifier;

  /// Текст поиска (фильтрация по 2+ символам на стороне MainNavigation).
  final String searchQuery;

  /// Индекс сортировки: 0=по дате создания, 1=по дедлайну, 2=по стоимости.
  final int sortIndex;

  /// Колбэк при выборе пункта сортировки в меню (состояние в MainNavigation).
  final ValueChanged<int>? onSortIndexSelected;

  /// Регистрация билдера карточки для архива (шапка Home в MainNavigation); в dispose передаётся null.
  final ValueChanged<ArchiveChallengeListCardBuilder?>?
      onArchiveCardBuilderRegistered;

  /// true — сетка категорий; false — список карточек (при [contentOnly] задаётся с MainNavigation).
  final bool showCategoryGrid;

  final ValueChanged<bool>? onShowCategoryGridChanged;

  /// Фильтр списка по id категории из [kChallengeCategories]; null — все.
  final String? categoryFilterId;

  final ValueChanged<String?>? onCategoryFilterChanged;

  /// Список архива на месте основного списка (как категория).
  final bool showArchiveList;

  /// [contentOnly]: выбор «Archive» в сетке — один вызов вместо отдельного экрана.
  final VoidCallback? onSelectArchiveList;

  /// Тот же [ValueNotifier], что у списка друзей: сдвиг главной под чатом с другом (в т.ч. из «Verdict by» в архиве).
  final ValueNotifier<double>? friendChatUnderlayNotifier;

  const HomeScreen({
    super.key,
    this.onChallengeCreated,
    this.onEmptyStateChanged,
    this.contentOnly = false,
    this.onSortMenuOpen,
    this.challengesNotifier,
    this.archivedChallengesNotifier,
    this.onArchiveCardBuilderRegistered,
    this.searchQuery = '',
    this.sortIndex = 0,
    this.onSortIndexSelected,
    this.showCategoryGrid = false,
    this.onShowCategoryGridChanged,
    this.categoryFilterId,
    this.onCategoryFilterChanged,
    this.showArchiveList = false,
    this.onSelectArchiveList,
    this.friendChatUnderlayNotifier,
  });

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final List<Map<String, dynamic>> _challenges;
  StreamSubscription<List<Map<String, dynamic>>>? _firebaseChallengesSub;

  final List<Map<String, dynamic>> _archivedChallenges = [];
  ValueNotifier<List<Map<String, dynamic>>>? _ownedArchivedNotifier;

  ValueNotifier<List<Map<String, dynamic>>> get _archiveListNotifier =>
      widget.archivedChallengesNotifier ?? _ownedArchivedNotifier!;

  bool _showSortMenu = false;
  OverlayEntry? _sortMenuOverlay;
  int _sortSelectedIndex = 0;
  int _sortDirectionIndex = 0; // 0=desc, 1=asc mapped per field
  bool _localShowCategoryGrid = true;
  String? _localCategoryFilterId;
  bool _localShowArchiveList = false;

  /// false: первый кадр с пустым home синхронизирует [onEmptyStateChanged] с MainNavigation.
  bool _wasEmpty = false;
  late final Timer _tickTimer;
  late final AnimationController _listIntroController;

  void _syncChallengeNotifiers() {
    widget.challengesNotifier?.value =
        List<Map<String, dynamic>>.from(_challenges);
    _archiveListNotifier.value =
        List<Map<String, dynamic>>.from(_archivedChallenges);
  }

  bool get _showCategoryGrid {
    if (!widget.contentOnly) return _localShowCategoryGrid;
    return widget.showCategoryGrid;
  }

  String? get _categoryFilterId {
    if (!widget.contentOnly) return _localCategoryFilterId;
    return widget.categoryFilterId;
  }

  bool get _showArchiveList {
    if (!widget.contentOnly) return _localShowArchiveList;
    return widget.showArchiveList;
  }

  void _setShowCategoryGrid(bool v) {
    if (!widget.contentOnly) {
      setState(() {
        _localShowCategoryGrid = v;
        if (v) {
          _localCategoryFilterId = null;
          _localShowArchiveList = false;
        }
      });
      return;
    }
    widget.onShowCategoryGridChanged?.call(v);
  }

  void _setCategoryFilter(String? id) {
    if (!widget.contentOnly) {
      setState(() {
        _localCategoryFilterId = id;
        if (id != null) _localShowArchiveList = false;
      });
      return;
    }
    widget.onCategoryFilterChanged?.call(id);
  }

  void _openArchiveAsCategory() {
    HapticService.instance.selectionClick();
    if (!widget.contentOnly) {
      setState(() {
        _localShowArchiveList = true;
        _localCategoryFilterId = null;
        _localShowCategoryGrid = false;
      });
      return;
    }
    widget.onSelectArchiveList?.call();
  }

  /// Показывать сетку категорий (при активном поиске — список результатов).
  /// Не требует наличия челленджей: при пустом списке пользователь всё равно видит категории.
  bool get _effectiveShowCategoryGrid =>
      _showCategoryGrid && widget.searchQuery.trim().length < 2;

  /// Свайп вправо по списку — к сетке категорий; свайп влево обрабатывает [PageView] (Друзья / Рейтинг).
  bool get _canSwipeRightToCategoryGrid {
    if (_effectiveShowCategoryGrid) return false;
    if (widget.searchQuery.trim().length >= 2) return false;
    if (_challenges.isEmpty && !_showArchiveList) return false;
    return true;
  }

  /// Убирает просроченные из [_challenges] в [_archivedChallenges].
  void _partitionExpiredChallengesSync() {
    final today = _dateOnly(DateTime.now());
    final active = <Map<String, dynamic>>[];
    final arch = <Map<String, dynamic>>[];
    for (final raw in List<Map<String, dynamic>>.from(_challenges)) {
      final end = challengeEndDate(raw);
      if (end != null && _dateOnly(end).isBefore(today)) {
        final m = Map<String, dynamic>.from(raw);
        m.putIfAbsent('archivedAt', () => DateTime.now());
        _stampArchiveOutcomeIfNeeded(m);
        arch.add(m);
      } else {
        active.add(raw);
      }
    }
    arch.sort((a, b) {
      final ea = challengeEndDate(a);
      final eb = challengeEndDate(b);
      if (ea == null || eb == null) return 0;
      return eb.compareTo(ea);
    });
    _challenges
      ..clear()
      ..addAll(active);
    _archivedChallenges
      ..clear()
      ..addAll(arch);
  }

  void _moveExpiredToArchiveTick() {
    final today = _dateOnly(DateTime.now());
    final keep = <Map<String, dynamic>>[];
    final moving = <Map<String, dynamic>>[];
    for (final c in _challenges) {
      final end = challengeEndDate(c);
      if (end != null && _dateOnly(end).isBefore(today)) {
        final copy = Map<String, dynamic>.from(c)
          ..putIfAbsent('archivedAt', () => DateTime.now());
        _stampArchiveOutcomeIfNeeded(copy);
        moving.add(copy);
      } else {
        keep.add(c);
      }
    }
    if (moving.isEmpty) return;
    _challenges
      ..clear()
      ..addAll(keep);
    _archivedChallenges.insertAll(0, moving);
    _archivedChallenges.sort((a, b) {
      final ea = challengeEndDate(a);
      final eb = challengeEndDate(b);
      if (ea == null || eb == null) return 0;
      return eb.compareTo(ea);
    });
    _syncChallengeNotifiers();
  }

  Map<String, dynamic> _fallbackJudgeMap() {
    if (UsersData.isLiveSession) {
      final me = UsersData.currentUser;
      return {
        'name': me['name'] as String? ?? 'You',
        'avatarColor': me['avatarColor'] ?? 0xFF38ADF5,
        'uid': me['uid'],
        'isYou': true,
        'photoUrl': me['photoUrl'],
      };
    }
    return const <String, dynamic>{
      'name': 'DarkNinja',
      'avatarColor': 0xFFFF6B6B,
    };
  }

  void _ensureChallengeHasJudge(Map<String, dynamic> challenge) {
    final slots = normalizeJudgesToSlots(challenge['judges']);
    if (countValidJudgeSlots(slots) == 0) {
      slots[0] = Map<String, dynamic>.from(_fallbackJudgeMap());
    }
    challenge['judges'] = slots;
  }

  void _onUserProfileUiRevision() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    UsersData.userProfileUiRevision.addListener(_onUserProfileUiRevision);
    _challenges = UsersData.isLiveSession
        ? <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(kDemoHomeChallenges);
    if (widget.archivedChallengesNotifier == null) {
      _ownedArchivedNotifier = ValueNotifier<List<Map<String, dynamic>>>([]);
    }
    for (final c in _challenges) {
      _ensureChallengeHasJudge(c);
    }
    _partitionExpiredChallengesSync();
    _syncChallengeNotifiers();
    if (UsersData.isLiveSession) {
      _firebaseChallengesSub =
          ChallengeService.instance.watchUserChallenges().listen(
        (remote) {
          if (!mounted) return;
          setState(() {
            _challenges
              ..clear()
              ..addAll(remote);
            for (final c in _challenges) {
              _ensureChallengeHasJudge(c);
            }
          });
          _partitionExpiredChallengesSync();
          _syncChallengeNotifiers();
        },
        onError: (_) {},
      );
    }
    final n = _challenges.length;
    final totalMs = AppTokens.listStaggerDuration.inMilliseconds +
        (n > 0 ? (n - 1) * AppTokens.listStaggerStep.inMilliseconds : 0);
    _listIntroController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _listIntroController.forward();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _moveExpiredToArchiveTick();
      if (!mounted) return;
      // Без addPostFrameCallback: отложенный колбэк кадра мог выполниться после dispose()
      // (таймер уже отменён), что давало setState на defunct element.
      setState(() {});
    });
    if (widget.onArchiveCardBuilderRegistered != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onArchiveCardBuilderRegistered!(
            (ctx, ch) => _buildChallengeCard(ctx, ch));
      });
    }
  }

  @override
  void dispose() {
    UsersData.userProfileUiRevision.removeListener(_onUserProfileUiRevision);
    _sortMenuOverlay?.remove();
    _sortMenuOverlay = null;
    _firebaseChallengesSub?.cancel();
    _tickTimer.cancel();
    _listIntroController.stop(canceled: true);
    _listIntroController.dispose();
    widget.onArchiveCardBuilderRegistered?.call(null);
    _ownedArchivedNotifier?.dispose();
    super.dispose();
  }

  void _markSortOverlaySafe() {
    final o = _sortMenuOverlay;
    if (o != null && o.mounted) {
      o.markNeedsBuild();
    }
  }

  void removeChallenge(Map<String, dynamic> challenge) {
    final id = challenge['id']?.toString();
    setState(() {
      _challenges.removeWhere((c) {
        if (id != null && id.isNotEmpty) {
          return c['id']?.toString() == id;
        }
        return identical(c, challenge);
      });
    });
    _syncChallengeNotifiers();
  }

  void addChallenge(Map<String, dynamic> challenge) {
    final map = Map<String, dynamic>.from(challenge);
    final till = map['till'];
    if (till is DateTime && map['deadline'] == null) {
      map['deadline'] = till;
    }
    if (map['date'] == null && till is DateTime) {
      map['date'] =
          '${till.day.toString().padLeft(2, '0')}.${till.month.toString().padLeft(2, '0')}.${till.year}';
    }
    _ensureChallengeHasJudge(map);
    final now = DateTime.now();
    map['_createdAtMs'] ??= now.millisecondsSinceEpoch;
    map['createdAtDate'] ??= now;
    setState(() {
      _challenges.add(map);
    });
    _syncChallengeNotifiers();
  }

  void _openSortMenu() {
    setState(() => _showSortMenu = true);
    widget.onSortMenuOpen?.call(true);
    final overlayState = Overlay.of(context, rootOverlay: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_showSortMenu || _sortMenuOverlay != null) return;
      _sortMenuOverlay = OverlayEntry(
        builder: (ctx) => _buildSortMenuOverlay(ctx),
      );
      overlayState.insert(_sortMenuOverlay!);
    });
  }

  void _closeSortMenu() {
    _sortMenuOverlay?.remove();
    _sortMenuOverlay = null;
    if (mounted) {
      setState(() => _showSortMenu = false);
      widget.onSortMenuOpen?.call(false);
    }
  }

  Widget _buildSortMenuOverlay(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final top = 120.0 + padding.top;
    return SizedBox.expand(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeSortMenu,
            ),
          ),
          Positioned(
            top: top,
            right: 20,
            child: _buildSortMenuFlyout(context, onClose: _closeSortMenu),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showHomeEmptyUi =
        _challenges.isEmpty && !_showArchiveList && !_effectiveShowCategoryGrid;
    final isEmpty = showHomeEmptyUi;
    if (isEmpty != _wasEmpty) {
      _wasEmpty = isEmpty;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onEmptyStateChanged?.call(isEmpty);
      });
    }

    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedMainBlock(
            margin: EdgeInsets.zero,
            showTopShadow: false,
            showBottomShadow: true,
            builder: (context) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: showHomeEmptyUi
                  ? KeyedSubtree(
                      key: const ValueKey('empty'),
                      child: _buildEmptyState(context, 1.0),
                    )
                  : _effectiveShowCategoryGrid
                      ? KeyedSubtree(
                          key: ValueKey('catgrid_${widget.sortIndex}'),
                          child: _buildCategoryGrid(context),
                        )
                      : KeyedSubtree(
                          key: ValueKey(
                              'list_${widget.sortIndex}_${_categoryFilterId ?? "all"}_${widget.searchQuery}_${_showArchiveList ? "arch" : "act"}'),
                          child: _buildChallengesList(context),
                        ),
            ),
          ),
        ),
      ],
    );

    if (widget.contentOnly) {
      return SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: content),
          ],
        ),
      );
    }

    return SafeArea(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BrianTopBar(
                onProfileTap: (btnCtx) {
                  openExpandPage(
                    btnCtx,
                    title: AppLocalizations.of(context).profileTitle,
                    scrollable: false,
                    hideStandardHeader: true,
                    fillFromTopOfScreen: true,
                    clipWithRoundedCorners: false,
                    child: const ProfileScreen(),
                  );
                },
                onBalanceTap: (btnCtx) {
                  openExpandPage(
                    btnCtx,
                    title: AppLocalizations.of(context).walletTitle,
                    scrollable: false,
                    child: const WalletScreenPopupContent(),
                  );
                },
                onNotificationTap: (btnCtx) {
                  openExpandPage(btnCtx,
                      title: AppLocalizations.of(context).notificationsTitle,
                      child: const NotificationsScreenContent());
                },
              ),
              _buildFilterRow(context),
              Expanded(child: content),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow(BuildContext context) {
    final c = context.colors;
    const btn1T = AlwaysStoppedAnimation<double>(1.0);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20.w(context),
        8.h(context),
        20.w(context),
        0.h(context),
      ),
      child: Row(
        children: [
          Text(
            homeChallengesLineTitle(
              AppLocalizations.of(context),
              showCategoryGrid: _showCategoryGrid,
              categoryFilterId: _categoryFilterId,
              showArchiveList: _showArchiveList,
            ),
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 24.sp(context),
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
          const Spacer(),
          _HomeCategoryViewToggle(
            btn1T: btn1T,
            showCategoryGrid: _showCategoryGrid,
            onShowCategoryGridChanged: _setShowCategoryGrid,
          ),
          SizedBox(width: 8.w(context)),
          CircleButton(
            svgPath: AppIcons.calendarLight,
            onTap: (ctx) {
              openExpandPage(
                ctx,
                title: AppLocalizations.of(context).deadlinesCalendarTitle,
                scrollable: false,
                bodyContentPadding: EdgeInsets.zero,
                child: CalendarScreenContent(challenges: _challenges),
              );
            },
          ),
          SizedBox(width: 8.w(context)),
          CircleButton(svgPath: AppIcons.filterLight, onTap: (_) {}),
          SizedBox(width: 8.w(context)),
          CircleButton(
            svgPath: AppIcons.sortLight,
            onTap: (_) => _openSortMenu(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, double revealProgress) {
    final c = context.colors;
    // Как нижний док на главных вкладках: min-высота ряда ≈ 64×_centerButtonScale (см. main_navigation).
    const kNavDockCenterScale = 1.15;
    final halfNavDockHeight = 0.5 * (64.h(context) * kNavDockCenterScale);
    // Не вызывать .h() из вложенного LayoutBuilder.builder — возможен невалидный контекст.
    final arrowPaintHeight = 132.h(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(
          child: StaggeredContentReveal(
            progress: revealProgress,
            children: [
              Text(
                AppLocalizations.of(context).noDeadlines,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  color: c.textPrimary,
                  fontSize: 22.sp(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 20.h(context)),
        Padding(
          padding: EdgeInsets.only(left: 4.w(context), right: 108.w(context)),
          child: HandwrittenSectionWithArrows(
            delay: const Duration(milliseconds: 500),
            textDuration: const Duration(milliseconds: 450),
            arrowDuration: const Duration(milliseconds: 550),
            text: AppLocalizations.of(context).createOne,
            textStyle: TextStyle(
              fontFamily: 'Caveat',
              color: c.primary,
              fontSize: 20.sp(context),
              fontWeight: FontWeight.w600,
            ),
            buildArrows: (progress, textWidth) {
              final screenW = MediaQuery.sizeOf(context).width;
              final sidePad = AppTokens.spacing20.w(context);
              final centerSlot = 57.6.w(context);
              final ovalGap = 19.w(context);
              final leftOvalW = (screenW - ovalGap * 2 - centerSlot) / 2;
              final plusCenterX = sidePad + leftOvalW * 0.26;
              final sectionPadLeft = 4.w(context);

              return LayoutBuilder(
                builder: (_, constraints) {
                  final w = constraints.maxWidth;
                  final h = arrowPaintHeight;
                  final textLeft = ((w - textWidth) / 2).clamp(0.0, w);
                  final plusLocalX =
                      (plusCenterX - sectionPadLeft).clamp(0.0, w);

                  return SizedBox(
                    width: w,
                    height: h,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: 0,
                          left: 0,
                          child: PaywallStyleArrowWithHead(
                            width: w,
                            height: h,
                            start: Offset(w * 0.52, 8),
                            end: Offset(w * 0.70, h - 6),
                            color: c.primary,
                            drawProgress: progress,
                          ),
                        ),
                        Positioned(
                          top: 0,
                          left: 0,
                          child: PaywallStyleArrowWithHead(
                            width: w,
                            height: h,
                            start: Offset(textLeft, 8),
                            end: Offset(plusLocalX, h - 6),
                            color: c.primary,
                            drawProgress: progress,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        SizedBox(height: halfNavDockHeight),
      ],
    );
  }

  List<Map<String, dynamic>> get _filteredChallenges {
    final q = widget.searchQuery.trim().toLowerCase();
    if (q.length < 2) return _challenges;
    return _challenges
        .where((c) => (c['title'] as String? ?? '').toLowerCase().contains(q))
        .toList();
  }

  List<Map<String, dynamic>> get _filteredArchivedChallenges {
    final q = widget.searchQuery.trim().toLowerCase();
    if (q.length < 2)
      return List<Map<String, dynamic>>.from(_archivedChallenges);
    return _archivedChallenges
        .where((c) => (c['title'] as String? ?? '').toLowerCase().contains(q))
        .toList();
  }

  /// Парсит дату из строки DD.MM.YYYY.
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
    if (b is String) {
      return int.tryParse(b.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
    }
    return 0;
  }

  List<Map<String, dynamic>> _sortedList(List<Map<String, dynamic>> source) {
    final list = List<Map<String, dynamic>>.from(source);
    final sortKey = widget.sortIndex ~/ 2;
    final asc = widget.sortIndex.isOdd;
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

  List<Map<String, dynamic>> get _sortedChallenges =>
      _sortedList(_filteredChallenges);

  List<Map<String, dynamic>> get _sortedArchivedChallenges =>
      _sortedList(_filteredArchivedChallenges);

  List<Map<String, dynamic>> get _challengesForListDisplay {
    if (_showArchiveList) {
      return _sortedArchivedChallenges;
    }
    final list = _sortedChallenges;
    final fid = _categoryFilterId;
    if (fid == null) return list;
    return list
        .where((c) => categoryIdForChallenge(c) == fid)
        .toList(growable: false);
  }

  /// Размер иконки папки в полосе Archive (по двум строкам текста, ×1.5 к базовой высоте полосы).
  double _archiveBarFolderIconSize(BuildContext context) {
    const lineFactor = 1.2;
    const heightBoost = 1.5;
    final titleLine = 17.sp(context) * lineFactor;
    final subLine = 12.sp(context) * lineFactor;
    final gap = 3.h(context);
    return ((titleLine + gap + subLine) * heightBoost).clamp(42.0, 66.0);
  }

  Widget _buildCategoryGrid(BuildContext context) {
    final c = context.colors;
    final padBottom = 20.h(context) + MediaQuery.paddingOf(context).bottom;

    return SnapScrollWithHaptic(
      stepSize: 98,
      builder: (context, scrollController) {
        // cross/main: чуть больше 1 → ячейка чуть ниже при той же ширине, ближе к квадрату (архив ниже, не в сетке).
        const categoryTileAspectRatio = 1.06;
        final cross = 8.w(context);
        final main = 8.h(context);
        final hPad = AppTokens.spacing16;
        final tileInset = 2.w(context);

        Widget categoryTile(int index) {
          final def = kChallengeCategories[index];
          final count = countChallengesInCategory(_challenges, def.id);
          // Внешний радиус — у обводки; внутренний — у фона/градиента (совпадает с внутренним скруглением после Border.all).
          const categoryBorderW = 1.0;
          final outerR = AppTokens.radius20;
          final innerR = (outerR - categoryBorderW).clamp(0.0, outerR);
          final brOuter = BorderRadius.circular(outerR);
          final brInner = BorderRadius.circular(innerR);
          final isPriorityIllustration =
              def.id == 'fitness' || def.id == 'study';
          final borderColor = Color.lerp(
                def.gradientColors.first,
                def.gradientColors.last,
                0.35,
              ) ??
              def.gradientColors.first;
          final shadowColor = Color.lerp(
                def.gradientColors.first,
                def.gradientColors.last,
                0.55,
              ) ??
              def.gradientColors.last;
          return Padding(
            padding: EdgeInsets.all(tileInset),
            child: RepaintBoundary(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: brOuter,
                  boxShadow: [
                    BoxShadow(
                      color:
                          shadowColor.withValues(alpha: c.isDark ? 0.28 : 0.16),
                      blurRadius: 14,
                      spreadRadius: -3,
                      offset: const Offset(0, 6),
                    ),
                    ...c.cardShadowWithDepth,
                  ],
                ),
                child: BouncyInkWell(
                  borderRadius: brOuter,
                  onTap: () {
                    _setCategoryFilter(def.id);
                    _setShowCategoryGrid(false);
                  },
                  child: ClipRRect(
                    borderRadius: brOuter,
                    clipBehavior: Clip.antiAlias,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: brOuter,
                        border: Border.all(
                          color: borderColor,
                          width: categoryBorderW,
                        ),
                      ),
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        fit: StackFit.expand,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: CategoryBlobGradientPainter(
                                animation:
                                    const AlwaysStoppedAnimation<double>(0),
                                anchorColors: def.gradientColors,
                                phaseIndex: index,
                                borderRadius: innerR,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: brInner,
                                color: c.fillSubtle.withValues(
                                  alpha: c.isDark ? 0.14 : 0.06,
                                ),
                              ),
                            ),
                          ),
                          // Лёгкий scrim только под заголовок; иллюстрация снизу справа не затемняется.
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: brInner,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.38),
                                    Colors.black.withValues(alpha: 0.06),
                                    Colors.transparent,
                                  ],
                                  stops: const [0.0, 0.45, 1.0],
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              15.w(context),
                              13.h(context),
                              15.w(context),
                              12.h(context),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  categoryDisplayTitle(
                                    AppLocalizations.of(context),
                                    def.id,
                                    short: true,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Moscow Sans',
                                    fontSize: 16.sp(context),
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.12,
                                    shadows: const [
                                      Shadow(
                                        color: Color(0x66000000),
                                        blurRadius: 8,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 3.h(context)),
                                Text(
                                  _challengeCountLabel(context, count),
                                  style: TextStyle(
                                    fontFamily: 'Moscow Sans',
                                    fontSize: 12.sp(context),
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.95),
                                    shadows: const [
                                      Shadow(
                                        color: Color(0x55000000),
                                        blurRadius: 6,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            right: 8.w(context),
                            bottom: 4.h(context),
                            child: ColorFiltered(
                              colorFilter: const ColorFilter.matrix(<double>[
                                1.18,
                                0,
                                0,
                                0,
                                10,
                                0,
                                1.18,
                                0,
                                0,
                                10,
                                0,
                                0,
                                1.18,
                                0,
                                10,
                                0,
                                0,
                                0,
                                1,
                                0,
                              ]),
                              child: Image.asset(
                                def.illustrationAsset,
                                height: (isPriorityIllustration ? 126 : 117)
                                    .h(context),
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.layers_rounded,
                                  size: (isPriorityIllustration ? 98 : 90)
                                      .h(context),
                                  color: Colors.white.withValues(alpha: 0.5),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return CustomScrollView(
          controller: scrollController,
          clipBehavior: Clip.none,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 0),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: main,
                  crossAxisSpacing: cross,
                  childAspectRatio: categoryTileAspectRatio,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => categoryTile(index),
                  childCount: kChallengeCategories.length,
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                hPad,
                main + tileInset * 2,
                hPad,
                padBottom,
              ),
              sliver: SliverToBoxAdapter(
                child: ValueListenableBuilder<List<Map<String, dynamic>>>(
                  valueListenable: _archiveListNotifier,
                  builder: (context, archList, _) {
                    final n = archList.length;
                    final dark =
                        Theme.of(context).brightness == Brightness.dark;
                    final grayA = dark
                        ? const Color(0xFF52525B)
                        : const Color(0xFFE8E8EA);
                    final grayB = dark
                        ? const Color(0xFF3F3F46)
                        : const Color(0xFF9CA3AF);
                    final archiveBorderColor =
                        Color.lerp(grayA, grayB, 0.35) ?? grayA;
                    final archiveTextShadows = <Shadow>[
                      Shadow(
                        color:
                            Colors.black.withValues(alpha: dark ? 0.48 : 0.3),
                        offset: const Offset(0, 1),
                        blurRadius: 6,
                      ),
                    ];
                    final br = AppTokens.borderRadius24;
                    return BouncyInkWell(
                      borderRadius: br,
                      onTap: _openArchiveAsCategory,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: br,
                          boxShadow: c.cardShadowWithDepth,
                        ),
                        child: ClipRRect(
                          borderRadius: br,
                          clipBehavior: Clip.antiAlias,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w(context),
                              vertical: 15.h(context),
                            ),
                            decoration: BoxDecoration(
                              borderRadius: br,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [grayA, grayB],
                              ),
                              border: Border.all(
                                color: archiveBorderColor,
                                width: 1.6,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                AppSvgIcon(
                                  path: AppIcons.folderLight,
                                  size:
                                      (_archiveBarFolderIconSize(context) * 1.5)
                                          .clamp(36.0, 58.0),
                                  color: Colors.white,
                                ),
                                SizedBox(width: 8.w(context)),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      AppLocalizations.of(context).archiveTitle,
                                      style: TextStyle(
                                        fontFamily: 'Moscow Sans',
                                        fontSize: 17.sp(context),
                                        fontWeight: FontWeight.w800,
                                        height: 1.2,
                                        color: Colors.white,
                                        shadows: archiveTextShadows,
                                      ),
                                    ),
                                    SizedBox(height: 4.5.h(context)),
                                    Text(
                                      _challengeCountLabel(context, n),
                                      style: TextStyle(
                                        fontFamily: 'Moscow Sans',
                                        fontSize: 12.sp(context),
                                        fontWeight: FontWeight.w600,
                                        height: 1.2,
                                        color: Colors.white,
                                        shadows: archiveTextShadows,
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
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildChallengesList(BuildContext context) {
    final list = _challengesForListDisplay;
    final n = list.length;
    final q = widget.searchQuery.trim();
    Widget body;
    if (n == 0 && q.length >= 2) {
      body = Center(
        child: Text(
          AppLocalizations.of(context).noResults,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 16.sp(context),
            color: context.colors.textSecondary,
          ),
        ),
      );
    } else if (n == 0 && _showArchiveList && q.length < 2) {
      body = Center(
        child: Text(
          AppLocalizations.of(context).noArchivedChallenges,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 16.sp(context),
            color: context.colors.textSecondary,
          ),
        ),
      );
    } else if (n == 0 && _categoryFilterId != null) {
      body = Center(
        child: Text(
          AppLocalizations.of(context).nothingInThisCategory,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 16.sp(context),
            color: context.colors.textSecondary,
          ),
        ),
      );
    } else {
      body = SnapScrollWithHaptic(
        stepSize: 98,
        builder: (context, scrollController) {
          return ListView.builder(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(
              AppTokens.spacing20,
              0,
              AppTokens.spacing20,
              20.h(context) + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: n,
            itemBuilder: (context, index) {
              final card = _buildChallengeCard(context, list[index]);
              return AnimatedBuilder(
                animation: _listIntroController,
                builder: (context, _) {
                  return ScrollEdgeEffect(
                    child: RepaintBoundary(
                      child: StaggeredListItemAnimation(
                        progress: _listIntroController.value,
                        index: index,
                        totalItemCount: n,
                        staggerStepMs: AppTokens.listStaggerStep.inMilliseconds,
                        durationMs: AppTokens.listStaggerDuration.inMilliseconds
                            .toDouble(),
                        child: card,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      );
    }
    return _SwipeRightToCategoryGridDetector(
      enabled: _canSwipeRightToCategoryGrid,
      onBack: () {
        HapticService.instance.selectionClick();
        _setShowCategoryGrid(true);
      },
      child: body,
    );
  }

  Widget _buildChallengeCard(
      BuildContext context, Map<String, dynamic> challenge) {
    return HomeChallengeListCard(
      challenge: challenge,
      archiveMutedBackground: _showArchiveList,
      onOpenDetail: (ctx) {
        HapticService.instance.selectionClick();
        openChallengeDetailExpandPage(
          ctx,
          challenge,
          friendChatUnderlayNotifier: widget.friendChatUnderlayNotifier,
          onChallengeCancelled: (c) async {
            await ChallengeService.instance.cancelChallengeWithStakeRefund(c);
            removeChallenge(c);
          },
        ).then((_) {
          if (!mounted) return;
          setState(() {});
        });
      },
    );
  }


  /// Flyout from main block (same format as chat attach menu). Right edge aligns with sort button (padding 20).
  Widget _buildSortMenuFlyout(BuildContext context, {VoidCallback? onClose}) {
    final c = context.colors;
    void onSelect(int baseIndex) {
      // baseIndex: 0=creation,1=deadline,2=cost
      setState(() {
        if (_sortSelectedIndex == baseIndex) {
          // toggle direction for same field
          _sortDirectionIndex = _sortDirectionIndex == 0 ? 1 : 0;
        } else {
          _sortSelectedIndex = baseIndex;
          _sortDirectionIndex = 0;
        }
      });
      _markSortOverlaySafe();
    }

    return ScaleInAnimation(
      duration: AppTokens.duration220,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: AppTokens.borderRadius20,
          border: c.cardStyleBorder,
          boxShadow: c.cardShadowWithDepth,
        ),
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: AppTokens.borderRadius20,
            side: BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppTokens.spacing8,
                AppTokens.spacing12, AppTokens.spacing8, AppTokens.spacing8),
            child: IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSortFlyoutItem(
                    context,
                    'By creation date',
                    svgPath: AppIcons.calendarLight,
                    index: 0,
                    isAscending:
                        _sortSelectedIndex == 0 && _sortDirectionIndex == 1,
                    onSelect: onSelect,
                  ),
                  _buildSortFlyoutItem(
                    context,
                    'By deadline date',
                    svgPath: AppIcons.timeSquareLight,
                    index: 1,
                    isAscending:
                        _sortSelectedIndex == 1 && _sortDirectionIndex == 1,
                    onSelect: onSelect,
                  ),
                  _buildSortFlyoutItem(
                    context,
                    'By cost',
                    svgPath: AppIcons.walletLight,
                    index: 2,
                    isAscending:
                        _sortSelectedIndex == 2 && _sortDirectionIndex == 1,
                    onSelect: onSelect,
                  ),
                  const SizedBox(height: AppTokens.spacing4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSortFlyoutItem(
    BuildContext context,
    String text, {
    String? svgPath,
    required int index,
    required bool isAscending,
    required void Function(int) onSelect,
  }) {
    final c = context.colors;
    final isSelected = _sortSelectedIndex == index;
    const chevronSize = 18.0;
    const chevronGap = AppTokens.spacing8;
    return BouncyInkWell(
      borderRadius: AppTokens.borderRadius12,
      splashEnabled: false,
      onTap: () => onSelect(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spacing8, vertical: AppTokens.spacing4),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.spacing12, vertical: AppTokens.spacing8),
          decoration: BoxDecoration(
            color: isSelected ? c.fillSubtle : Colors.transparent,
            borderRadius: AppTokens.borderRadius12,
          ),
          child: SizedBox(
            width: double.infinity,
            child: Row(
              mainAxisSize: MainAxisSize.max,
              children: [
                if (svgPath != null)
                  AppSvgIcon(path: svgPath, size: 20, color: c.iconPrimary),
                const SizedBox(width: AppTokens.spacing12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 14.sp(context),
                      color: c.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                SizedBox(width: chevronGap),
                SizedBox(
                  width: chevronSize,
                  height: chevronSize,
                  child: Center(
                    child: Opacity(
                      opacity: isSelected ? 1.0 : 0.0,
                      child: AppSvgIcon(
                        path: isAscending
                            ? AppIcons.arrowUpLight
                            : AppIcons.arrowDownLight,
                        size: chevronSize,
                        color: c.iconSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


/// Свайп вправо по списку — сетка категорий (свайп влево остаётся для [PageView]: Друзья, Рейтинг).
class _SwipeRightToCategoryGridDetector extends StatefulWidget {
  const _SwipeRightToCategoryGridDetector({
    required this.enabled,
    required this.onBack,
    required this.child,
  });

  final bool enabled;
  final VoidCallback onBack;
  final Widget child;

  @override
  State<_SwipeRightToCategoryGridDetector> createState() =>
      _SwipeRightToCategoryGridDetectorState();
}

class _SwipeRightToCategoryGridDetectorState
    extends State<_SwipeRightToCategoryGridDetector> {
  bool _tracking = false;
  double _panDx = 0;
  double _panDy = 0;

  void _reset() {
    _tracking = false;
    _panDx = 0;
    _panDy = 0;
  }

  void _tryBack() {
    if (!_tracking) return;
    final dx = _panDx;
    final dy = _panDy;
    _reset();
    const minDist = 72.0;
    if (dx < minDist) return;
    if (dy > dx * 1.35) return;
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        _tracking = true;
        _panDx = 0;
        _panDy = 0;
      },
      onPointerMove: (e) {
        if (!_tracking) return;
        _panDx += e.delta.dx;
        _panDy += e.delta.dy.abs();
      },
      onPointerUp: (_) => _tryBack(),
      onPointerCancel: (_) => _reset(),
      child: widget.child,
    );
  }
}

/// Кнопка переключения сетки категорий ↔ список карточек.
class _HomeCategoryViewToggle extends StatelessWidget {
  const _HomeCategoryViewToggle({
    required this.btn1T,
    required this.showCategoryGrid,
    required this.onShowCategoryGridChanged,
  });

  final Animation<double> btn1T;
  final bool showCategoryGrid;
  final ValueChanged<bool> onShowCategoryGridChanged;

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: btn1T,
      child: CircleButton(
        svgPath: showCategoryGrid ? AppIcons.listLight : AppIcons.categoryLight,
        svgPathPressed:
            showCategoryGrid ? AppIcons.listLight : AppIcons.categoryLight,
        onTap: (_) => onShowCategoryGridChanged(!showCategoryGrid),
      ),
    );
  }
}

/// Фиксированный заголовок Home (профиль, баланс, уведомления, название, круглые кнопки + меню сортировки).
class HomeScreenHeader extends StatefulWidget {
  const HomeScreenHeader({
    super.key,
    this.isActive = true,
    this.animateLeftToRight = false,
    this.onSortMenuOpen,
    this.challengesNotifier,
    this.onSearchQueryChanged,
    this.sortIndex = 0,
    this.onSortIndexSelected,
    this.showCategoryGrid = false,
    this.onShowCategoryGridChanged,
    this.headlineTitle = 'All Challenges',
  });

  final bool? isActive;
  final bool animateLeftToRight;

  /// Вторая строка (рядом с поиском): «Categories», «All Challenges» или имя категории.
  final String headlineTitle;

  /// При открытии календаря читается .value — только активные дедлайны.
  final ValueNotifier<List<Map<String, dynamic>>>? challengesNotifier;

  /// Вызывается при открытии/закрытии меню сортировки (для анимации блюра в MainNavigation).
  final ValueChanged<bool>? onSortMenuOpen;

  /// Текст поиска меняется при вводе (фильтрация при 2+ символах на главной).
  final ValueChanged<String>? onSearchQueryChanged;

  /// Текущий индекс сортировки (0=дата создания, 1=дедлайн, 2=стоимость).
  final int sortIndex;

  /// Колбэк при выборе пункта сортировки.
  final ValueChanged<int>? onSortIndexSelected;

  /// Сетка категорий на главной; при false — список карточек.
  final bool showCategoryGrid;

  final ValueChanged<bool>? onShowCategoryGridChanged;

  @override
  State<HomeScreenHeader> createState() => _HomeScreenHeaderState();
}

class _HomeScreenHeaderState extends State<HomeScreenHeader>
    with TickerProviderStateMixin {
  bool _showSortMenu = false;
  OverlayEntry? _sortMenuOverlay;

  /// Текущий выбранный пункт в открытом меню (синхронизируется при открытии и при выборе).
  int _menuSortIndex = 0;
  static const _duration = Duration(milliseconds: 580);
  AnimationController? _animController;
  List<Animation<double>>? _letterAnimsRtl;
  List<Animation<double>>? _letterAnimsLtr;
  Animation<double>? _btn1TRtl;
  Animation<double>? _btn1TLtr;

  void _rebuildTitleAnimations({required bool forwardIfActive}) {
    _animController?.dispose();
    _animController = AnimationController(vsync: this, duration: _duration);
    final title = widget.headlineTitle;
    final n = title.length;
    if (n == 0) {
      _letterAnimsRtl = [];
      _letterAnimsLtr = [];
    } else {
      _letterAnimsRtl = List.generate(
        n,
        (i) {
          final fromRight = n - 1 - i;
          final start = 0.38 + fromRight * 0.042;
          final end = (start + 0.12).clamp(0.0, 1.0);
          return Tween<double>(begin: 0, end: 1).animate(
            CurvedAnimation(
              parent: _animController!,
              curve: Interval(start, end, curve: Curves.elasticOut),
            ),
          );
        },
      );
      _letterAnimsLtr = List.generate(
        n,
        (i) {
          final fromLeft = i;
          final start = fromLeft * 0.038;
          final end = (start + 0.12).clamp(0.0, 1.0);
          return Tween<double>(begin: 0, end: 1).animate(
            CurvedAnimation(
              parent: _animController!,
              curve: Interval(start, end, curve: Curves.elasticOut),
            ),
          );
        },
      );
    }
    _btn1TRtl = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animController!,
        curve: const Interval(0.24, 0.42, curve: Curves.elasticOut),
      ),
    );
    _btn1TLtr = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animController!,
        curve: const Interval(0.42, 0.58, curve: Curves.elasticOut),
      ),
    );
    if (forwardIfActive && (widget.isActive ?? true)) {
      _animController!.forward();
    }
  }

  @override
  void initState() {
    super.initState();
    _rebuildTitleAnimations(forwardIfActive: true);
  }

  @override
  void didUpdateWidget(HomeScreenHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.headlineTitle != widget.headlineTitle) {
      _rebuildTitleAnimations(forwardIfActive: widget.isActive ?? true);
    }
    final active = widget.isActive ?? true;
    final wasActive = oldWidget.isActive ?? true;
    if (active && !wasActive) {
      _animController?.reset();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _animController?.forward();
      });
    }
  }

  @override
  void dispose() {
    _sortMenuOverlay?.remove();
    _sortMenuOverlay = null;
    _animController?.dispose();
    super.dispose();
  }

  void _markSortOverlaySafe() {
    final o = _sortMenuOverlay;
    if (o != null && o.mounted) {
      o.markNeedsBuild();
    }
  }

  void _openSortMenu() {
    setState(() {
      _showSortMenu = true;
      _menuSortIndex = widget.sortIndex;
    });
    widget.onSortMenuOpen?.call(true);
    if (!mounted || !_showSortMenu || _sortMenuOverlay != null) return;
    final overlayState = Overlay.of(context, rootOverlay: true);
    _sortMenuOverlay = OverlayEntry(
      builder: (ctx) => _buildSortMenuOverlay(ctx),
    );
    overlayState.insert(_sortMenuOverlay!);
  }

  void _closeSortMenu() {
    _sortMenuOverlay?.remove();
    _sortMenuOverlay = null;
    if (mounted) {
      setState(() => _showSortMenu = false);
      widget.onSortMenuOpen?.call(false);
    }
  }

  Widget _buildSortMenuOverlay(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final top = 112.0 + padding.top;
    return SizedBox.expand(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeSortMenu,
            ),
          ),
          Positioned(
            top: top,
            right: 20,
            child: _buildSortMenuFlyout(context, onClose: _closeSortMenu),
          ),
        ],
      ),
    );
  }

  void _onSortSelect(int baseIndex) {
    setState(() {
      final currentBase = _menuSortIndex ~/ 2;
      if (currentBase == baseIndex) {
        // toggle direction
        _menuSortIndex = _menuSortIndex ^ 1;
      } else {
        // new field, default to descending (even index)
        _menuSortIndex = baseIndex * 2;
      }
    });
    widget.onSortIndexSelected?.call(_menuSortIndex);
    _markSortOverlaySafe();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ltr = widget.animateLeftToRight;
    final title = widget.headlineTitle;
    final letterAnims = (ltr ? _letterAnimsLtr : _letterAnimsRtl);
    final letterAnimsSafe =
        (letterAnims != null && letterAnims.length == title.length)
            ? letterAnims
            : List.generate(
                title.length, (_) => const AlwaysStoppedAnimation<double>(1.0));
    final btn1T = (ltr ? _btn1TLtr : _btn1TRtl) ??
        const AlwaysStoppedAnimation<double>(1.0);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRect(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BrianTopBar(
                onProfileTap: (btnCtx) {
                  openExpandPage(
                    btnCtx,
                    title: AppLocalizations.of(context).profileTitle,
                    scrollable: false,
                    hideStandardHeader: true,
                    fillFromTopOfScreen: true,
                    clipWithRoundedCorners: false,
                    child: const ProfileScreen(),
                  );
                },
                onBalanceTap: (btnCtx) {
                  openExpandPage(
                    btnCtx,
                    title: AppLocalizations.of(context).walletTitle,
                    scrollable: false,
                    child: const WalletScreenPopupContent(),
                  );
                },
                onNotificationTap: (btnCtx) {
                  openExpandPage(
                    btnCtx,
                    title: AppLocalizations.of(context).notificationsTitle,
                    child: const NotificationsScreenContent(),
                  );
                },
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    20.w(context), 6.h(context), 20.w(context), 14.h(context)),
                child: ExpandableSearchRow(
                  hintText: AppLocalizations.of(context).searchChallenges,
                  leftWhenCollapsed: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(title.length, (i) {
                        final t = letterAnimsSafe[i];
                        return FadeTransition(
                          opacity: t,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.3, end: 1).animate(t),
                            child: Text(
                              title[i],
                              style: TextStyle(
                                fontFamily: 'Moscow Sans',
                                fontSize: 24.sp(context),
                                fontWeight: FontWeight.w800,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const Spacer(),
                  ],
                  middleWhenCollapsed: [
                    if (widget.onShowCategoryGridChanged != null) ...[
                      _HomeCategoryViewToggle(
                        btn1T: btn1T,
                        showCategoryGrid: widget.showCategoryGrid,
                        onShowCategoryGridChanged:
                            widget.onShowCategoryGridChanged!,
                      ),
                      SizedBox(width: 8.w(context)),
                    ],
                    ScaleTransition(
                      scale: btn1T,
                      child: CircleButton(
                        svgPath: AppIcons.calendarLight,
                        onTap: (ctx) {
                          final list =
                              widget.challengesNotifier?.value ?? const [];
                          openExpandPage(
                            ctx,
                            title: 'Challenge Calendar',
                            scrollable: false,
                            bodyContentPadding: EdgeInsets.zero,
                            child: CalendarScreenContent(challenges: list),
                          );
                        },
                      ),
                    ),
                    SizedBox(width: 8.w(context)),
                  ],
                  sortOnTap: _openSortMenu,
                  onSearchQueryChanged: widget.onSearchQueryChanged,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSortMenuFlyout(BuildContext context, {VoidCallback? onClose}) {
    final c = context.colors;
    return ScaleInAnimation(
      duration: AppTokens.duration220,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppTokens.borderRadius20,
          side: BorderSide.none,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppTokens.spacing8,
              AppTokens.spacing12, AppTokens.spacing8, AppTokens.spacing8),
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSortFlyoutItem(
                  context,
                  'By date',
                  svgPath: AppIcons.calendarLight,
                  index: 0,
                  onSelect: _onSortSelect,
                ),
                _buildSortFlyoutItem(
                  context,
                  'By cost',
                  svgPath: AppIcons.walletLight,
                  index: 1,
                  onSelect: _onSortSelect,
                ),
                _buildSortFlyoutItem(
                  context,
                  'By favorite',
                  svgPath: AppIcons.heartLight,
                  index: 2,
                  onSelect: _onSortSelect,
                ),
                _buildSortFlyoutItem(
                  context,
                  'By category',
                  svgPath: AppIcons.activityLight,
                  index: 3,
                  onSelect: _onSortSelect,
                ),
                const SizedBox(height: AppTokens.spacing4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSortFlyoutItem(
    BuildContext context,
    String text, {
    String? svgPath,
    required int index,
    required void Function(int) onSelect,
  }) {
    final c = context.colors;
    final base = index;
    final isSelected = (_menuSortIndex ~/ 2) == base;
    final isAscending = isSelected && _menuSortIndex.isOdd;
    const chevronSize = 18.0;
    const chevronGap = AppTokens.spacing8;
    return BouncyInkWell(
      borderRadius: AppTokens.borderRadius12,
      splashEnabled: false,
      onTap: () => onSelect(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spacing8, vertical: AppTokens.spacing4),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.spacing12, vertical: AppTokens.spacing8),
          decoration: BoxDecoration(
            color: isSelected ? c.fillSubtle : Colors.transparent,
            borderRadius: AppTokens.borderRadius12,
          ),
          child: SizedBox(
            width: double.infinity,
            child: Row(
              mainAxisSize: MainAxisSize.max,
              children: [
                if (svgPath != null)
                  AppSvgIcon(path: svgPath, size: 20, color: c.iconPrimary),
                const SizedBox(width: AppTokens.spacing12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 14.sp(context),
                      color: c.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                SizedBox(width: chevronGap),
                SizedBox(
                  width: chevronSize,
                  height: chevronSize,
                  child: Center(
                    child: Opacity(
                      opacity: isSelected ? 1.0 : 0.0,
                      child: AppSvgIcon(
                        path: isAscending
                            ? AppIcons.arrowUpLight
                            : AppIcons.arrowDownLight,
                        size: chevronSize,
                        color: c.iconSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Замкнутое кольцо таймера: трек + прогресс, скруглённые концы, без стрелок.
