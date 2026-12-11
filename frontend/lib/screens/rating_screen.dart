import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/expand_page_route.dart';
import 'package:brian_app/widgets/expandable_search_bar.dart';
import 'package:brian_app/widgets/snap_scroll_with_haptic.dart';
import 'package:brian_app/screens/profile_screen.dart';
import 'package:brian_app/screens/wallet_screen.dart';
import 'package:brian_app/screens/notifications_screen.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/l10n/app_localizations.dart';

class RatingScreen extends StatefulWidget {
  final bool contentOnly;

  /// Текст поиска (фильтрация при 2+ символах).
  final String searchQuery;

  /// Индекс сортировки: 0=убывание, 1=возрастание, 2=моё место.
  final int sortIndex;

  /// Колбэк при выборе пункта сортировки.
  final ValueChanged<int>? onSortIndexSelected;

  const RatingScreen({
    super.key,
    this.contentOnly = false,
    this.searchQuery = '',
    this.sortIndex = 0,
    this.onSortIndexSelected,
  });

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen>
    with TickerProviderStateMixin {
  bool _introAnimDone = false;
  bool _showTopShadow = false;
  AnimationController? _pulseController;

  void _onUserProfileUiRevision() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    UsersData.userProfileUiRevision.addListener(_onUserProfileUiRevision);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulseController!.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    UsersData.userProfileUiRevision.removeListener(_onUserProfileUiRevision);
    _pulseController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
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
                key: ValueKey('rating_${widget.sortIndex}'),
                child: _buildRatingList(context),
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
              openExpandPage(btnCtx,
                  title: l10n.notificationsTitle,
                  child: const NotificationsScreenContent());
            },
          ),
          _buildTitleRow(context, c),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildTitleRow(BuildContext context, AppColors c) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTokens.spacing20,
        6.h(context),
        AppTokens.spacing20,
        14.h(context),
      ),
      child: Row(
        children: [
          Text(
            AppLocalizations.of(context).ratingTitle,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 24.sp(context),
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredRating {
    final sorted = UsersData.sortedByScore;
    final q = widget.searchQuery.trim().toLowerCase();
    if (q.length < 2) return sorted;
    return sorted
        .where((u) => (u['name'] as String? ?? '').toLowerCase().contains(q))
        .toList();
  }

  /// Фото для ячейки рейтинга: у «ты» — как в шапке ([UsersData.currentPhotoUrl]); у остальных — [photoUrl] из карты.
  String? _ratingUserPhotoUrl(Map<String, dynamic> user) {
    final isYou = user['isYou'] == true;
    if (isYou) return UsersData.currentPhotoUrl;
    final u = user['photoUrl'];
    if (u is String && u.trim().isNotEmpty) return u.trim();
    return null;
  }

  Widget _ratingAvatarCircleContent(
    BuildContext context, {
    required Map<String, dynamic> user,
    required double size,
    required Color circleColor,
    required Color avatarColor,
    required bool isYou,
  }) {
    final c = context.colors;
    final name = (user['name'] as String?) ?? '';
    final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final url = _ratingUserPhotoUrl(user);

    final letterStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      color: isYou
          ? Colors.white
          : (avatarColor.computeLuminance() > 0.58
              ? c.textPrimary
              : Colors.white),
      fontWeight: FontWeight.w700,
      fontSize: size * 0.375,
    );

    Widget letterFallback() => Container(
          width: size,
          height: size,
          color: circleColor,
          alignment: Alignment.center,
          child: Text(letter, style: letterStyle),
        );

    if (url != null && url.isNotEmpty) {
      return ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => letterFallback(),
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                width: size,
                height: size,
                color: circleColor,
                alignment: Alignment.center,
                child: SizedBox(
                  width: size * 0.35,
                  height: size * 0.35,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }
    return letterFallback();
  }

  /// Список с учётом выбранной сортировки: 0=убывание, 1=возрастание, 2=моё место вверху.
  List<Map<String, dynamic>> get _displayRating {
    final list = _filteredRating;
    switch (widget.sortIndex) {
      case 1:
        return list.reversed.toList();
      case 2:
        final current = UsersData.currentUser;
        final idx = list.indexWhere((u) => u['name'] == current['name']);
        if (idx <= 0) return list;
        final copy = List<Map<String, dynamic>>.from(list);
        copy.removeAt(idx);
        copy.insert(0, current);
        return copy;
      default:
        return list;
    }
  }

  Widget _buildRatingList(BuildContext context) {
    final sorted = _displayRating;
    final q = widget.searchQuery.trim();
    if (sorted.isEmpty && q.length >= 2) {
      return Center(
        child: Text(
          AppLocalizations.of(context).noResults,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 16.sp(context),
            color: context.colors.textSecondary,
          ),
        ),
      );
    }
    // Пустой рейтинг без поиска: в списке только вы — вы на 1-м месте.
    final List<Map<String, dynamic>> effective;
    if (sorted.isEmpty) {
      if (UsersData.list.isEmpty) {
        return Center(
          child: Text(
            AppLocalizations.of(context).noRatingData,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 16.sp(context),
              color: context.colors.textSecondary,
            ),
          ),
        );
      }
      effective = [UsersData.currentUser];
    } else {
      effective = sorted;
    }

    if (effective.length == 1) {
      return _buildSoloFirstPlace(context, effective.first);
    }

    return SnapScrollWithHaptic(
      stepSize: 72.h(context),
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
          child: Builder(
            builder: (context) {
              final itemCount = effective.length >= 3
                  ? effective.length - 2
                  : effective.length;
              return ListView.builder(
                controller: scrollController,
                padding: EdgeInsets.fromLTRB(
                  20.w(context),
                  20.h(context),
                  20.w(context),
                  20.h(context),
                ),
                itemCount: itemCount,
                itemBuilder: (context, index) {
                  final bool showPodium = effective.length >= 3 && index == 0;
                  final Widget item;
                  if (showPodium) {
                    item = _buildPodium(
                      context,
                      effective[0],
                      effective[1],
                      effective[2],
                    );
                  } else {
                    final int userIndex =
                        effective.length >= 3 ? index + 2 : index;
                    final user = effective[userIndex];
                    item = _buildRatingItem(context, user, userIndex + 1);
                  }
                  return ScrollEdgeEffect(
                    child: _introAnimDone
                        ? item
                        : SlideInAnimation(
                            delay: Duration(milliseconds: 100 * index),
                            begin: const Offset(0, 30),
                            child: item,
                          ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  /// Один участник в таблице — только вы: показываем как 1-е место на подиуме (центр, золото).
  Widget _buildSoloFirstPlace(
    BuildContext context,
    Map<String, dynamic> user,
  ) {
    return SnapScrollWithHaptic(
      stepSize: 72.h(context),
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
          child: ListView(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(
              20.w(context),
              20.h(context),
              20.w(context),
              20.h(context),
            ),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Spacer(flex: 1),
                  Expanded(
                    flex: 2,
                    child: _buildPodiumColumn(
                      context,
                      user: user,
                      rank: 1,
                      rankGradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_goldStart, _goldEnd],
                      ),
                      pulseValue: _pulseController?.value ?? 0.5,
                    ),
                  ),
                  const Spacer(flex: 1),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Премиальные цвета для топ-3: золото, серебро, бронза с градиентами
  static const Color _goldStart = Color(0xFFFFE55C);
  static const Color _goldEnd = Color(0xFFF5A623);
  static const Color _silverStart = Color(0xFFF0F4F8);
  static const Color _silverEnd = Color(0xFFB8C5D0);
  static const Color _bronzeStart = Color(0xFFD4A574); // светлая бронза
  static const Color _bronzeEnd = Color(0xFF9C6615); // глубокая бронза

  /// Топ-3 в виде колонок: слева 2-е, по центру 1-е, справа 3-е. Премиальный вид с градиентами и свечением.
  Widget _buildPodium(
    BuildContext context,
    Map<String, dynamic> first,
    Map<String, dynamic> second,
    Map<String, dynamic> third,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.spacing12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _buildPodiumColumn(
              context,
              user: second,
              rank: 2,
              rankGradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_silverEnd, Color.fromARGB(255, 219, 226, 232)],
              ),
            ),
          ),
          SizedBox(width: 10.w(context)),
          Expanded(
            child: _buildPodiumColumn(
              context,
              user: first,
              rank: 1,
              rankGradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_goldStart, _goldEnd],
              ),
              pulseValue: _pulseController?.value ?? 0.5,
            ),
          ),
          SizedBox(width: 10.w(context)),
          Expanded(
            child: _buildPodiumColumn(
              context,
              user: third,
              rank: 3,
              rankGradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_bronzeStart, _bronzeEnd],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const double _podiumAvatarBaseSize = 48.0;

  Widget _buildPodiumColumn(
    BuildContext context, {
    required Map<String, dynamic> user,
    required int rank,
    required Gradient rankGradient,
    double? pulseValue,
  }) {
    final c = context.colors;
    final name = user['name'] as String;
    final score = user['score'] as int;
    final isYou = user['isYou'] == true;
    final scale = Responsive.scale(context);
    final double avatarSize = (rank == 1
            ? _podiumAvatarBaseSize * 1.9
            : rank == 2
                ? _podiumAvatarBaseSize * 1.55
                : _podiumAvatarBaseSize * 1.28) *
        scale;
    final bool isFirst = rank == 1;
    final double badgeSize = (rank == 1 ? 32 : 26) * scale;
    const Alignment badgeAlign = Alignment(0, 0.88);

    // Для 1-го места — одна мягкая статичная тень, без мигания
    final List<BoxShadow> cardShadows = [
      if (isFirst)
        BoxShadow(
          color: c.background.withValues(alpha: 0.35),
          blurRadius: 12,
          spreadRadius: -2,
          offset: const Offset(0, 4),
        )
      else
        BoxShadow(
          color: c.background.withValues(alpha: 0.4),
          blurRadius: 10,
          spreadRadius: -1,
          offset: const Offset(0, 3),
        ),
    ];

    final Widget cardContent = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.radius24),
        boxShadow: cardShadows,
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTokens.radius24),
          color: Colors.transparent,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: AppTokens.spacing12,
          vertical: isFirst ? AppTokens.spacing16 : AppTokens.spacing12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _avatarWithBadge(
              context,
              c: c,
              user: user,
              isYou: isYou,
              avatarColor: UsersData.avatarColor(user),
              avatarSize: avatarSize,
              rankGradient: rankGradient,
              rank: rank,
              isPodium: true,
              badgeSize: badgeSize,
              badgeAlign: badgeAlign,
            ),
            SizedBox(height: 18.h(context)),
            Text(
              name,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontWeight: rank == 1 ? FontWeight.w800 : FontWeight.w600,
                fontSize: (rank == 1 ? 16 : 14).sp(context),
                color: c.textPrimary,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 6.h(context)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 12.w(context),
                  vertical: 4.h(context),
                ),
                decoration: BoxDecoration(
                  gradient: rankGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: rankGradient.colors.last.withValues(alpha: 0.4),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$score',
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: (rank == 1 ? 24 : 20).sp(context),
                      ),
                    ),
                    SizedBox(width: 6.w(context)),
                    Builder(
                      builder: (context) {
                        final bool isTopThree = rank >= 1 && rank <= 3;

                        if (isTopThree) {
                          final double baseSize =
                              (rank == 1 ? 22 : 18).w(context);
                          final double scaleFlame =
                              rank == 1 && pulseValue != null
                                  ? 0.94 + 0.12 * pulseValue!
                                  : 1.0;
                          final double lift = rank == 1 && pulseValue != null
                              ? (pulseValue! - 0.5) * -2.0
                              : 0.0;

                          return Transform.translate(
                            offset: Offset(0, lift),
                            child: Transform.scale(
                              scale: scaleFlame,
                              child: SizedBox(
                                width: baseSize,
                                height: baseSize,
                                child: Image.asset(
                                  'assets/images/Flame.gif',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          );
                        }

                        return AppSvgIcon(
                          path: AppIcons.flame,
                          size: (rank == 1 ? 22 : 18).w(context),
                          color: Theme.of(context)
                                  .extension<AppColors>()
                                  ?.onPrimary ??
                              Colors.white,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return cardContent;
  }

  Widget _avatarWithBadge(
    BuildContext context, {
    required AppColors c,
    required Map<String, dynamic> user,
    required bool isYou,
    required Color avatarColor,
    required double avatarSize,
    Gradient? rankGradient,
    Color? rankColor,
    required int rank,
    bool isPodium = false,
    required double badgeSize,
    required Alignment badgeAlign,
  }) {
    final double badgeLeft =
        avatarSize * (1 + badgeAlign.x) / 2 - badgeSize / 2;
    final double badgeBottom = avatarSize * (1 - badgeAlign.y) - badgeSize;
    final Color circleColor = avatarColor;
    final bool showBadge = isPodium || rank > 3;
    final Color badgeTextColor = rank == 2
        ? Colors.white
        : (rankGradient != null ? Colors.white : c.surface);

    return SizedBox(
      width: avatarSize,
      height: avatarSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              width: avatarSize,
              height: avatarSize,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: circleColor,
                boxShadow: [
                  BoxShadow(
                    color: c.background.withValues(alpha: 0.6),
                    blurRadius: rank == 1 ? 14 : 8,
                    spreadRadius: rank == 1 ? 2 : 1,
                  ),
                  if (isPodium && rank >= 1 && rank <= 3)
                    BoxShadow(
                      color: (rank == 1
                              ? const Color(0xFFF5A623)
                              : (rankGradient?.colors.last ??
                                  const Color(0xFFF5A623)))
                          .withValues(alpha: rank == 1 ? 0.25 : 0.22),
                      blurRadius: rank == 1 ? 16 : 14,
                      spreadRadius: 0,
                    ),
                ],
              ),
              child: _ratingAvatarCircleContent(
                context,
                user: user,
                size: avatarSize,
                circleColor: circleColor,
                avatarColor: avatarColor,
                isYou: isYou,
              ),
            ),
          ),
          if (showBadge)
            Positioned(
              left: badgeLeft.clamp(0.0, avatarSize - badgeSize),
              bottom: badgeBottom,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: rankGradient,
                  color: rankGradient == null ? rankColor : null,
                  boxShadow: isPodium
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    '$rank',
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      color: badgeTextColor,
                      fontWeight: FontWeight.w800,
                      fontSize: badgeSize * 0.55,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRatingItem(
      BuildContext context, Map<String, dynamic> user, int rank) {
    final c = context.colors;
    final isYou = user['isYou'] == true;
    Color rankColor;
    if (rank == 1) {
      rankColor = const Color(0xFFFFD700);
    } else if (rank == 2) {
      rankColor = const Color(0xFFC0C0C0);
    } else if (rank == 3) {
      rankColor = const Color(0xFFCD7F32);
    } else {
      rankColor = c.textTertiary;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.spacing8),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spacing12, vertical: AppTokens.spacing12),
        decoration: BoxDecoration(
          color: isYou
              ? Color.alphaBlend(
                  c.primary.withValues(alpha: 0.22),
                  c.surfaceNav90,
                )
              : c.surfaceNav90,
          borderRadius: BorderRadius.circular(AppTokens.radius24),
          boxShadow: c.cardShadowWithDepth,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 44.w(context),
              child: rank > 3
                  ? Center(
                      child: Text(
                        '$rank',
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          color: rankColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 16.sp(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                      ),
                    )
                  : null,
            ),
            SizedBox(width: 10.w(context)),
            Builder(
              builder: (context) {
                final d = 40.w(context);
                final bg = UsersData.avatarColor(user);
                return Container(
                  width: d,
                  height: d,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bg,
                    boxShadow: rank <= 3
                        ? [
                            BoxShadow(
                              color: c.background.withValues(alpha: 0.5),
                              blurRadius: 10,
                              spreadRadius: 0,
                            ),
                          ]
                        : null,
                  ),
                  child: ClipOval(
                    child: SizedBox(
                      width: d,
                      height: d,
                      child: _ratingAvatarCircleContent(
                        context,
                        user: user,
                        size: d,
                        circleColor: bg,
                        avatarColor: UsersData.avatarColor(user),
                        isYou: isYou,
                      ),
                    ),
                  ),
                );
              },
            ),
            SizedBox(width: 12.w(context)),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    user['name'] as String,
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontWeight: FontWeight.w600,
                      fontSize: 15.sp(context),
                      color: c.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2.h(context)),
                  Text(
                    '${user['challenges']} ${AppLocalizations.of(context).challengesCompletedSuffix}',
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      color: c.textHint,
                      fontSize: 12.sp(context),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${user['score']}',
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    color: rank <= 3 ? Colors.white : c.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 20.sp(context),
                  ),
                ),
                SizedBox(width: 6.w(context)),
                if (rank <= 3)
                  SizedBox(
                    width: 18.w(context),
                    height: 18.w(context),
                    child: Image.asset(
                      'assets/images/Flame.gif',
                      fit: BoxFit.contain,
                    ),
                  )
                else
                  AppSvgIcon(
                    path: AppIcons.flame,
                    size: 18.w(context),
                    color: c.primary,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Фиксированный заголовок Rating (профиль, баланс, уведомления, название).
class RatingScreenHeader extends StatefulWidget {
  const RatingScreenHeader({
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

  /// Текст поиска (фильтрация при 2+ символах на экране рейтинга).
  final ValueChanged<String>? onSearchQueryChanged;

  final int sortIndex;
  final ValueChanged<int>? onSortIndexSelected;

  @override
  State<RatingScreenHeader> createState() => _RatingScreenHeaderState();
}

class _RatingScreenHeaderState extends State<RatingScreenHeader>
    with TickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 420);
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
    final n = 1;
    _letterAnimsRtl = List.generate(
      n,
      (i) {
        final fromRight = n - 1 - i;
        final start = 0.28 + fromRight * 0.1;
        final end = (start + 0.18).clamp(0.0, 1.0);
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
        final start = fromLeft * 0.12;
        final end = (start + 0.18).clamp(0.0, 1.0);
        return Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(
            parent: _animController!,
            curve: Interval(start, end, curve: Curves.elasticOut),
          ),
        );
      },
    );
    if (widget.isActive ?? true) _animController!.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextTitle = AppLocalizations.of(context).ratingTitle;
    if (_title == nextTitle) return;
    _title = nextTitle;
    final n = _title.length;
    _letterAnimsRtl = List.generate(
      n,
      (i) {
        final fromRight = n - 1 - i;
        final start = 0.28 + fromRight * 0.1;
        final end = (start + 0.18).clamp(0.0, 1.0);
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
        final start = fromLeft * 0.12;
        final end = (start + 0.18).clamp(0.0, 1.0);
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
  void didUpdateWidget(RatingScreenHeader oldWidget) {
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
    final top = 112.h(context) + padding.top;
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

  void _onSortSelect(int index) {
    setState(() {
      if (index == 0) {
        // toggle between desc (0) and asc (1)
        if (_menuSortIndex == 0) {
          _menuSortIndex = 1;
        } else if (_menuSortIndex == 1) {
          _menuSortIndex = 0;
        } else {
          _menuSortIndex = 0;
        }
      } else {
        _menuSortIndex = 2; // My place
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
                    l10n.sortByScore,
                    0,
                    _onSortSelect,
                    svgPath: AppIcons.chartLight,
                  ),
                  _buildSortFlyoutItem(
                    context,
                    l10n.sortMyPlace,
                    2,
                    _onSortSelect,
                    svgPath: AppIcons.profileLight,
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
      BuildContext context, String text, int index, void Function(int) onSelect,
      {IconData? icon, String? svgPath}) {
    assert(icon != null || svgPath != null);
    final c = context.colors;
    final isScoreItem = index == 0;
    final isSelected = _menuSortIndex == index ||
        (isScoreItem && (_menuSortIndex == 0 || _menuSortIndex == 1));
    final bool isAscending =
        isScoreItem && (_menuSortIndex == 1); // 0=desc,1=asc
    return GestureDetector(
      onTap: () => onSelect(index),
      behavior: HitTestBehavior.opaque,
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              svgPath != null
                  ? AppSvgIcon(path: svgPath, size: 20, color: c.iconPrimary)
                  : Icon(icon!, color: c.iconPrimary, size: 20),
              SizedBox(width: 12.w(context)),
              Text(
                text,
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontSize: 14.sp(context),
                  color: c.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (isScoreItem && isSelected) ...[
                const SizedBox(width: AppTokens.spacing8),
                AppSvgIcon(
                  path: isAscending
                      ? AppIcons.arrowUpLight
                      : AppIcons.arrowDownLight,
                  size: 18,
                  color: c.iconSecondary,
                ),
              ],
            ],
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
            AppTokens.spacing20,
            6.h(context),
            AppTokens.spacing20,
            14.h(context),
          ),
          child: ExpandableSearchRow(
            hintText: AppLocalizations.of(context).searchRating,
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
