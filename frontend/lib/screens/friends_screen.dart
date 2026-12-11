import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/screens/friend_chat_screen.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/expand_page_route.dart';
import 'package:brian_app/widgets/expandable_search_bar.dart';
import 'package:brian_app/screens/profile_screen.dart';
import 'package:brian_app/screens/wallet_screen.dart';
import 'package:brian_app/screens/notifications_screen.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/snap_scroll_with_haptic.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/data/friends_data.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/widgets/paywall_style_arrow.dart';
import 'package:brian_app/l10n/app_localizations.dart';

class FriendsScreen extends StatefulWidget {
  final ValueChanged<bool>? onEmptyStateChanged;
  final bool contentOnly;

  /// Notifier для смещения подложки (MainNavigation) при открытом чате с другом.
  final ValueNotifier<double>? friendChatUnderlayNotifier;

  /// Текст поиска (фильтрация при 2+ символах).
  final String searchQuery;

  /// Индекс сортировки: 0=непрочитанные первыми, 1=по рейтингу, 2=по алфавиту.
  final int sortIndex;

  /// Колбэк при выборе пункта сортировки.
  final ValueChanged<int>? onSortIndexSelected;

  const FriendsScreen({
    super.key,
    this.onEmptyStateChanged,
    this.contentOnly = false,
    this.friendChatUnderlayNotifier,
    this.searchQuery = '',
    this.sortIndex = 0,
    this.onSortIndexSelected,
  });

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  late List<Map<String, dynamic>> _friends;
  AppLocalizations get _l10n => AppLocalizations.of(context);

  void _onUsersDataRevision() {
    if (!mounted) return;
    setState(() {
      _friends = List<Map<String, dynamic>>.from(UsersData.friends);
    });
  }

  @override
  void initState() {
    super.initState();
    UsersData.userProfileUiRevision.addListener(_onUsersDataRevision);
    _friends = List<Map<String, dynamic>>.from(UsersData.friends);
  }

  @override
  void dispose() {
    UsersData.userProfileUiRevision.removeListener(_onUsersDataRevision);
    super.dispose();
  }

  /// Изначально false, чтобы первый кадр с пустым списком вызвал [onEmptyStateChanged](true)
  /// и MainNavigation показал анимацию при переключении на вкладку.
  bool _wasEmpty = false;
  bool _introAnimDone = false;
  bool _showTopShadow = false;

  void _addFriend(Map<String, dynamic> friend) {
    final entry = <String, dynamic>{
      'name': friend['name'],
      'avatarColor': friend['avatarColor'] ?? kAppPrimarySeed.toARGB32(),
      'lastMessage': friend['lastMessage'] ?? '',
      'unread': friend['unread'] ?? 0,
      'score': friend['score'] ?? 0,
      'challenges': friend['challenges'] ?? 0,
      'isYou': false,
      if (friend['uid'] != null) 'uid': friend['uid'],
      if (friend['photoUrl'] != null) 'photoUrl': friend['photoUrl'],
      if (friend['tag'] != null) 'tag': friend['tag'],
      if (friend['avatar'] != null) 'avatar': friend['avatar'],
    };
    setState(() {
      UsersData.list.add(entry);
      _friends = List<Map<String, dynamic>>.from(UsersData.friends);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEmpty = _friends.isEmpty;
    if (isEmpty != _wasEmpty) {
      _wasEmpty = isEmpty;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onEmptyStateChanged?.call(isEmpty);
      });
    }

    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -16,
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedMainBlock(
            margin: EdgeInsets.zero,
            showTopShadow: _showTopShadow,
            padding: const EdgeInsets.only(top: AppTokens.spacing8),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: KeyedSubtree(
                key: ValueKey('friends_${widget.sortIndex}'),
                child: _buildFriendsContent(),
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
          children: [Positioned.fill(child: content)],
        ),
      );
    }

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BrianTopBar(
            onProfileTap: (btnCtx) {
              openExpandPage(
                btnCtx,
                title: _l10n.profileTitle,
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
                title: _l10n.walletTitle,
                scrollable: false,
                child: const WalletScreenPopupContent(),
              );
            },
            onNotificationTap: (btnCtx) {
              openExpandPage(btnCtx,
                  title: _l10n.notificationsTitle,
                  child: const NotificationsScreenContent());
            },
          ),
          _buildTitleRow(),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildTitleRow() {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20.w(context),
        8.h(context),
        20.w(context),
        16.h(context),
      ),
      child: Row(
        children: [
          Text(
            _l10n.friendsTitle,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
          const Spacer(),
          // Sort button
          CircleButton(
            svgPath: AppIcons.sortLight,
            onTap: (_) {},
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final c = context.colors;
    const kNavDockCenterScale = 1.3;
    final halfNavDockHeight = 0.4 * (64.h(context) * kNavDockCenterScale);
    final arrowPaintHeight = 132.h(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(
          child: Text(
            _l10n.noFriends,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              color: c.textPrimary,
              fontSize: 22.sp(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(height: 20.h(context)),
        Padding(
          padding: EdgeInsets.only(left: 4.w(context), right: 108.w(context)),
          child: HandwrittenSectionWithArrows(
            delay: const Duration(milliseconds: 500),
            textDuration: const Duration(milliseconds: 450),
            arrowDuration: const Duration(milliseconds: 550),
            text: _l10n.addSome,
            textStyle: TextStyle(
              fontFamily: 'Caveat',
              color: c.primary,
              fontSize: 20.sp(context),
              fontWeight: FontWeight.w600,
            ),
            buildArrows: (progress, textWidth) => LayoutBuilder(
              builder: (_, constraints) {
                final w = constraints.maxWidth;
                final h = arrowPaintHeight;
                final start = Offset(w * 0.52, 8);
                final end = Offset(w * 0.70, h - 6);
                return PaywallStyleArrowWithHead(
                  width: w,
                  height: h,
                  start: start,
                  end: end,
                  color: c.primary,
                  drawProgress: progress,
                );
              },
            ),
          ),
        ),
        SizedBox(height: halfNavDockHeight),
      ],
    );
  }

  List<Map<String, dynamic>> get _filteredFriends {
    final q = widget.searchQuery.trim().toLowerCase();
    if (q.length < 2) return _friends;
    return _friends
        .where((f) => (f['name'] as String? ?? '').toLowerCase().contains(q))
        .toList();
  }

  List<Map<String, dynamic>> get _sortedFriends {
    final list = List<Map<String, dynamic>>.from(_filteredFriends);
    // sortIndex encoding:
    // 0 / 1 -> Unread first desc / asc
    // 2 / 3 -> By rating desc / asc
    // 4 / 5 -> By alphabet desc / asc
    final sortKey = widget.sortIndex ~/ 2;
    final asc = widget.sortIndex.isOdd;
    switch (sortKey) {
      case 0:
        list.sort((a, b) {
          final au = (a['unread'] as int?) ?? 0;
          final bu = (b['unread'] as int?) ?? 0;
          return asc ? au.compareTo(bu) : bu.compareTo(au);
        });
        break;
      case 1:
        list.sort((a, b) {
          final ascore = (a['score'] as int?) ?? 0;
          final bscore = (b['score'] as int?) ?? 0;
          return asc ? ascore.compareTo(bscore) : bscore.compareTo(ascore);
        });
        break;
      case 2:
        list.sort((a, b) {
          final an = ((a['name'] as String?) ?? '').toLowerCase();
          final bn = ((b['name'] as String?) ?? '').toLowerCase();
          return asc ? an.compareTo(bn) : bn.compareTo(an);
        });
        break;
      default:
        break;
    }
    return list;
  }

  Widget _buildFriendsContent() {
    if (_friends.isEmpty) return _buildEmptyState();
    final list = _sortedFriends;
    final q = widget.searchQuery.trim();
    if (list.isEmpty && q.length >= 2) {
      return Center(
        child: Text(
          _l10n.noResults,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 16.sp(context),
            color: context.colors.textSecondary,
          ),
        ),
      );
    }
    return _buildFriendsList(list);
  }

  Widget _buildFriendsList(List<Map<String, dynamic>> list) {
    return SnapScrollWithHaptic(
      stepSize: 80,
      onAtTopChanged: (atTop) {
        if (_showTopShadow == !atTop) return;
        setState(() {
          _showTopShadow = !atTop;
        });
      },
      builder: (context, scrollController) {
        return NotificationListener<ScrollStartNotification>(
          onNotification: (_) {
            if (!_introAnimDone) setState(() => _introAnimDone = true);
            return false;
          },
          child: ListView.builder(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              20.h(context) + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final item = _buildFriendChat(list[index]);
              return ScrollEdgeEffect(
                child: _introAnimDone
                    ? item
                    : SlideInAnimation(
                        delay: Duration(milliseconds: 100 * index),
                        child: item,
                      ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildFriendChat(Map<String, dynamic> friend) {
    final c = context.colors;
    return Builder(
      builder: (ctx) => GestureDetector(
        onTap: () {
          openSlidePage(
            ctx,
            page: FriendChatScreenContent(
              friendName: friend['name'] ?? _l10n.friendFallback,
              friendUid: friend['uid'] as String?,
              friendProfile: Map<String, dynamic>.from(friend),
              underlayOffsetNotifier: widget.friendChatUnderlayNotifier,
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: AppTokens.spacing8),
          padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.spacing12, vertical: AppTokens.spacing12),
          decoration: BoxDecoration(
            color: c.surfaceNav90,
            borderRadius: AppTokens.borderRadius24,
            boxShadow: c.cardShadowWithDepth,
          ),
          child: Row(
            children: [
              FriendsData.avatarCircle(
                context,
                row: friend,
                diameter: 44.w(context),
              ),
              const SizedBox(width: 12),
              // Name + last message
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      friend['name'] ?? _l10n.friendFallback,
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        fontWeight: FontWeight.w600,
                        fontSize: 15.sp(context),
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      friend['lastMessage'] ?? '',
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.textTertiary,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Unread count
              if (friend['unread'] != null && friend['unread'] > 0)
                Container(
                  width: 28.w(context),
                  height: 28.h(context),
                  decoration: BoxDecoration(
                    color: c.background,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${friend['unread']}',
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.sp(context),
                      ),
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

/// Фиксированный заголовок Friends (профиль, баланс, уведомления, название, круглые кнопки).
class FriendsScreenHeader extends StatefulWidget {
  const FriendsScreenHeader({
    super.key,
    this.isActive = true,
    this.animateLeftToRight = false,
    this.onSortMenuOpen,
    this.onSearchQueryChanged,
    this.sortIndex = 0,
    this.onSortIndexSelected,
  });

  final bool? isActive;
  final bool animateLeftToRight;

  /// Вызывается при открытии/закрытии меню сортировки (для анимации блюра в MainNavigation).
  final ValueChanged<bool>? onSortMenuOpen;

  /// Текст поиска (фильтрация при 2+ символах на экране друзей).
  final ValueChanged<String>? onSearchQueryChanged;

  final int sortIndex;
  final ValueChanged<int>? onSortIndexSelected;

  @override
  State<FriendsScreenHeader> createState() => _FriendsScreenHeaderState();
}

class _FriendsScreenHeaderState extends State<FriendsScreenHeader>
    with TickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 500);
  String _title = '';
  bool _showSortMenu = false;
  OverlayEntry? _sortMenuOverlay;
  int _menuSortIndex = 0;
  AnimationController? _animController;
  List<Animation<double>>? _letterAnimsRtl;
  List<Animation<double>>? _letterAnimsLtr;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: _duration);
    if (widget.isActive ?? true) _animController!.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextTitle = AppLocalizations.of(context).friendsTitle;
    if (_title == nextTitle) return;
    _title = nextTitle;
    final n = _title.split('').length;
    _letterAnimsRtl = List.generate(
      n,
      (i) {
        final fromRight = n - 1 - i;
        final start = 0.32 + fromRight * 0.045;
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
        final start = fromLeft * 0.04;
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

  @override
  void didUpdateWidget(FriendsScreenHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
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
    _animController?.dispose();
    super.dispose();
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
            child: _buildSortMenuFlyout(context),
          ),
        ],
      ),
    );
  }

  void _onSortSelect(int baseIndex) {
    setState(() {
      final currentBase = _menuSortIndex ~/ 2;
      if (currentBase == baseIndex) {
        _menuSortIndex = _menuSortIndex ^ 1; // toggle asc/desc
      } else {
        _menuSortIndex = baseIndex * 2; // default desc
      }
    });
    widget.onSortIndexSelected?.call(_menuSortIndex);
    _sortMenuOverlay?.markNeedsBuild();
  }

  Widget _buildSortMenuFlyout(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return ScaleInAnimation(
      duration: AppTokens.duration220,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: AppTokens.borderRadius20,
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
                    l10n.sortByMessages,
                    svgPath: AppIcons.messageLight,
                    index: 0,
                    onSelect: _onSortSelect,
                  ),
                  _buildSortFlyoutItem(
                    context,
                    l10n.sortByRating,
                    svgPath: AppIcons.RaitingLight,
                    index: 1,
                    onSelect: _onSortSelect,
                  ),
                  _buildSortFlyoutItem(
                    context,
                    l10n.sortByAlphabet,
                    index: 2,
                    onSelect: _onSortSelect,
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
    required void Function(int) onSelect,
  }) {
    final c = context.colors;
    final base = index;
    final isSelected = (_menuSortIndex ~/ 2) == base;
    final isAscending = isSelected && _menuSortIndex.isOdd;
    const chevronSize = 18.0;
    const chevronGap = AppTokens.spacing8;
    return GestureDetector(
      onTap: () => onSelect(index),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spacing8, vertical: AppTokens.spacing4),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spacing12,
            vertical: AppTokens.spacing8,
          ),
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
                  AppSvgIcon(path: svgPath, size: 20, color: c.iconPrimary)
                else if (text == AppLocalizations.of(context).sortByAlphabet)
                  Text(
                    'Aa',
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 16.sp(context),
                      fontWeight: FontWeight.w500,
                      color: c.iconPrimary,
                    ),
                  ),
                const SizedBox(width: 12),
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final ltr = widget.animateLeftToRight;
    final letterAnims = (ltr ? _letterAnimsLtr : _letterAnimsRtl) ??
        List.generate(
            _title.length, (_) => const AlwaysStoppedAnimation<double>(1.0));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BrianTopBar(
          onProfileTap: (btnCtx) {
            openExpandPage(
              btnCtx,
              title: l10n.profileTitle,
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
              title: l10n.walletTitle,
              scrollable: false,
              child: const WalletScreenPopupContent(),
            );
          },
          onNotificationTap: (btnCtx) {
            openExpandPage(
              btnCtx,
              title: l10n.notificationsTitle,
              child: const NotificationsScreenContent(),
            );
          },
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
              20.w(context), 6.h(context), 20.w(context), 10.h(context)),
          child: ExpandableSearchRow(
            hintText: AppLocalizations.of(context).searchFriends,
            leftWhenCollapsed: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(_title.length, (i) {
                  final t = letterAnims[i];
                  return FadeTransition(
                    opacity: t,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.3, end: 1).animate(t),
                      child: Text(
                        _title[i],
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
            sortOnTap: _openSortMenu,
            onSearchQueryChanged: widget.onSearchQueryChanged,
          ),
        ),
      ],
    );
  }
}
