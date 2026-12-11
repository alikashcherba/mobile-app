import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/locale/locale_controller.dart';
import 'package:brian_app/locale/supported_app_locales.dart';
import 'package:brian_app/main.dart' show localeController, themeProvider;
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/services/auth_service.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/widgets/accent_color_picker_sheet.dart';
import 'package:brian_app/widgets/language_picker_sheet.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.expand(
      child: DecoratedBox(
        decoration: BoxDecoration(color: c.background),
        child: SafeArea(
          child: AnimatedMainBlock(
            margin: EdgeInsets.zero,
            padding: EdgeInsets.zero,
            showTopShadow: false,
            child: Stack(
              children: [
                const ProfileScreenContent(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileScreenContent extends StatefulWidget {
  const ProfileScreenContent({super.key});

  @override
  State<ProfileScreenContent> createState() => _ProfileScreenContentState();
}

class _ProfileScreenContentState extends State<ProfileScreenContent>
    with TickerProviderStateMixin {
  bool _avatarExpanded = false;
  AnimationController? _avatarExpandController;
  final ScrollController _scrollController = ScrollController();
  bool _isAdjustingScroll = false;
  double _lastDragDelta = 0.0;
  static const _expandDuration = Duration(milliseconds: 420);
  static const _moveDownFraction = 0.22;

  /// Чувствительность: сколько пикселей свайпа = полный переход 0→1.
  /// Меньше значение -> быстрее раскрытие/схлопывание.
  static const _dragPixelsForFullTransition = 220.0;
  static const _settleThreshold = 0.35;
  static const _avatarEpsilon = 0.01;

  static double _collapsedAvatarSize(BuildContext context) => 88.w(context);
  double _collapsedBlockHeight(BuildContext context) {
    final circle = _collapsedAvatarSize(context);
    final spacing = 8.0;
    final nameHeight = 20.0;
    final idHeight = 14.0;
    final padding = 32.0;
    return circle + spacing + nameHeight + 4 + idHeight + padding;
  }

  static const _topBarHeight = 67.0;

  static String _successRatePercent(
      {required int completed, required int total}) {
    if (total <= 0) return '0%';
    final pct = (completed / total * 100).round();
    return '$pct%';
  }

  void _ensureAvatarExpandController() {
    if (_avatarExpandController != null) return;
    _avatarExpandController = AnimationController(
      vsync: this,
      duration: _expandDuration,
      value: 0,
    );
  }

  @override
  void initState() {
    super.initState();
    _ensureAvatarExpandController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _avatarExpandController?.dispose();
    super.dispose();
  }

  void _setAvatarExpandedSafely(bool expanded) {
    if (!mounted || _avatarExpanded == expanded) return;
    final binding = WidgetsBinding.instance;
    final phase = binding.schedulerPhase;
    final canSetNow = phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks;
    if (canSetNow) {
      setState(() => _avatarExpanded = expanded);
      return;
    }
    binding.addPostFrameCallback((_) {
      if (!mounted || _avatarExpanded == expanded) return;
      setState(() => _avatarExpanded = expanded);
    });
  }

  void _forwardDragRemainderToScroll(double dragDeltaRemainder) {
    if (!_scrollController.hasClients || dragDeltaRemainder == 0) return;
    final position = _scrollController.position;
    final targetOffset = (position.pixels + (-dragDeltaRemainder))
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((targetOffset - position.pixels).abs() < 0.01) return;
    _isAdjustingScroll = true;
    _scrollController.jumpTo(targetOffset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isAdjustingScroll = false;
    });
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (_isAdjustingScroll) return false;
    final c = _avatarExpandController;
    if (c == null) return false;

    if (notification is ScrollEndNotification) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _settleAvatarAfterDrag(c);
      });
      return false;
    }

    double? dragDelta;
    if (notification is ScrollUpdateNotification) {
      if (notification.dragDetails == null) return false;
      dragDelta = notification.dragDetails!.primaryDelta;
    } else if (notification is OverscrollNotification) {
      if (notification.dragDetails == null) return false;
      dragDelta = notification.dragDetails!.primaryDelta;
    } else {
      return false;
    }

    if (dragDelta == null || dragDelta == 0) return false;
    _lastDragDelta = dragDelta;
    final hasClients = _scrollController.hasClients;
    final isAtTop = !hasClients || _scrollController.offset <= 0.5;
    final isSwipeDown = dragDelta > 0;
    final isSwipeUp = dragDelta < 0;

    // Приоритет "как в Telegram":
    // - свайп вверх сначала схлопывает аватар;
    // - свайп вниз раскрывает аватар только когда список уже у верхней границы.
    final shouldDriveAvatar = (isSwipeUp && c.value > _avatarEpsilon) ||
        (isSwipeDown && isAtTop && c.value < (1.0 - _avatarEpsilon));
    if (!shouldDriveAvatar) return false;

    final prevValue = c.value;
    final nextValue =
        (prevValue + dragDelta / _dragPixelsForFullTransition).clamp(0.0, 1.0);
    if (nextValue == prevValue) return false;

    c.value = nextValue;
    final expanded = nextValue > _avatarEpsilon;
    _setAvatarExpandedSafely(expanded);

    return false;
  }

  void _settleAvatarAfterDrag(AnimationController c) {
    if (c.value <= 0.0 || c.value >= 1.0) return;

    double target;
    if (_lastDragDelta > 0) {
      target = c.value >= _settleThreshold ? 1.0 : 0.0;
    } else if (_lastDragDelta < 0) {
      target = c.value <= (1.0 - _settleThreshold) ? 0.0 : 1.0;
    } else {
      target = c.value >= 0.5 ? 1.0 : 0.0;
    }

    c.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
    final expanded = target > _avatarEpsilon;
    _setAvatarExpandedSafely(expanded);
  }

  void _onAvatarVerticalDragUpdate(DragUpdateDetails details) {
    final c = _avatarExpandController;
    if (c == null) return;
    final delta = details.primaryDelta;
    if (delta == null || delta == 0) return;

    final hasClients = _scrollController.hasClients;
    final isAtTop = !hasClients || _scrollController.offset <= 0.5;
    final isSwipeDown = delta > 0;
    final isSwipeUp = delta < 0;
    final shouldDriveAvatar = (isSwipeUp && c.value > _avatarEpsilon) ||
        (isSwipeDown && isAtTop && c.value < (1.0 - _avatarEpsilon));
    if (!shouldDriveAvatar) return;

    _lastDragDelta = delta;
    final prevValue = c.value;
    var nextValue =
        (prevValue + delta / _dragPixelsForFullTransition).clamp(0.0, 1.0);
    if (nextValue == prevValue) return;

    if (isSwipeUp && prevValue > _avatarEpsilon && nextValue <= _avatarEpsilon) {
      final dragNeededToCollapse = -prevValue * _dragPixelsForFullTransition;
      final dragRemainder = delta - dragNeededToCollapse;
      nextValue = 0.0;
      c.value = nextValue;
      _forwardDragRemainderToScroll(dragRemainder);
    } else {
      c.value = nextValue;
    }

    final expanded = nextValue > _avatarEpsilon;
    _setAvatarExpandedSafely(expanded);
  }

  void _onAvatarVerticalDragEnd(DragEndDetails details) {
    final c = _avatarExpandController;
    if (c == null) return;
    _settleAvatarAfterDrag(c);
  }

  @override
  Widget build(BuildContext context) {
    _ensureAvatarExpandController();
    final controller = _avatarExpandController!;
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: UsersData.userProfileUiRevision,
      builder: (context, _) {
        final currentUser = UsersData.currentUser;
        final int souls = UsersData.currentSouls;
        final idText = currentUser['tag'] as String? ?? '#------';
        final ratingRank = currentUser['ratingRank'] as int? ?? 42;
        final challengeCount = currentUser['challenges'] as int? ?? 12;
        final succDone = currentUser['successCompleted'] as int? ?? 8;
        final succTotal = currentUser['successTotal'] as int? ?? 12;

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Stack(
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: _onScrollNotification,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onVerticalDragUpdate: _onAvatarVerticalDragUpdate,
                  onVerticalDragEnd: _onAvatarVerticalDragEnd,
                  child: ListView(
                    controller: _scrollController,
                    shrinkWrap: true,
                    physics: controller.value > _avatarEpsilon
                        ? const NeverScrollableScrollPhysics()
                        : const ClampingScrollPhysics(),
                    padding: EdgeInsets.only(bottom: 60.h(context)),
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final side = constraints.maxWidth;
                          return AnimatedBuilder(
                            animation: controller,
                            builder: (context, _) {
                              final t = controller.value.clamp(0.0, 1.0);
                              final collapsedH = _collapsedBlockHeight(context);
                              final topContentOffset = 0.0;
                              // Высота блока: в свёрнутом состоянии +60 под круг, во втором — как раньше
                              final effectiveCollapsedH =
                                  collapsedH + topContentOffset;
                              final blockHeight = effectiveCollapsedH +
                                  (side - effectiveCollapsedH) * t;
                              return SizedBox(
                                width: side,
                                height: blockHeight,
                                child: _buildAnimatedAvatarBlock(
                                  context,
                                  currentUser,
                                  idText: idText,
                                  animationValue: t,
                                  blockHeight: blockHeight,
                                  blockWidth: side,
                                ),
                              );
                            },
                          );
                        },
                      ),
                      SizedBox(height: 32.h(context)),
                      // Stats (2 строки по 2 столбца: Rating, Challenges, Success rate, Souls)
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 32.0,
                        runSpacing: 20.0,
                        children: [
                          _buildStat(
                            context,
                            l10n.profileStatRating,
                            '#$ratingRank',
                            svgPath: AppIcons.RaitingLight,
                          ),
                          _buildStat(
                            context,
                            l10n.profileStatChallenges,
                            '$challengeCount',
                            svgPath: AppIcons.challengeLight,
                          ),
                          _buildStat(
                            context,
                            l10n.profileStatSuccessRate,
                            _successRatePercent(
                                completed: succDone, total: succTotal),
                            svgPath: AppIcons.tickSquareLight,
                          ),
                          _buildStat(
                            context,
                            l10n.profileStatSouls,
                            souls.toString(),
                            svgPath: AppIcons.flameLight,
                          ),
                        ],
                      ),
                      SizedBox(height: 32.h(context)),
                      ListenableBuilder(
                        listenable: themeProvider,
                        builder: (context, _) {
                          return Column(
                            children: [
                              _ProfilePreferenceSwitchRow(
                                iconPath: HapticService.instance.enabled
                                    ? AppIcons.vibrationOnLight
                                    : AppIcons.vibrationOffLight,
                                label: HapticService.instance.enabled
                                    ? l10n.vibrationOn
                                    : l10n.vibrationOff,
                                value: HapticService.instance.enabled,
                                onChanged: (v) {
                                  HapticService.instance.setEnabled(v);
                                  setState(() {});
                                },
                              ),
                              ListenableBuilder(
                                listenable: UsersData.userProfileUiRevision,
                                builder: (context, _) {
                                  if (!UsersData.canShowMockDataToggle) {
                                    return const SizedBox.shrink();
                                  }
                                  final mockOn =
                                      UsersData.devMockDataPresentationEnabled;
                                  return _ProfilePreferenceSwitchRow(
                                    iconPath: AppIcons.discoveryLight,
                                    label: mockOn
                                        ? 'Мок-данные: вкл'
                                        : 'Мок-данные: выкл',
                                    value: mockOn,
                                    onChanged: (v) async {
                                      HapticService.instance.selectionClick();
                                      await UsersData
                                          .setDevMockDataPresentationEnabled(v);
                                      if (context.mounted) setState(() {});
                                    },
                                  );
                                },
                              ),
                              _ProfileThemeModeBar(
                                mode: themeProvider.themeMode,
                                onSelect: themeProvider.setThemeMode,
                                labelLight: l10n.themeLight,
                                labelDark: l10n.themeDark,
                                labelSystem: l10n.themeSystem,
                              ),
                              ListenableBuilder(
                                listenable: localeController,
                                builder: (context, __) {
                                  return _ProfileLanguageRow(
                                    onOpenPicker: () async {
                                      HapticService.instance.selectionClick();
                                      await showAppLanguagePicker(context);
                                    },
                                  );
                                },
                              ),
                              _ProfilePrimaryColorRow(
                                label: l10n.primaryColor,
                                selected: themeProvider.primarySeed,
                                onOpenPicker: () async {
                                  HapticService.instance.selectionClick();
                                  final picked =
                                      await showAccentColorPickerSheet(
                                    context,
                                    initialColor: themeProvider.primarySeed,
                                  );
                                  if (picked != null && context.mounted) {
                                    await themeProvider.setPrimarySeed(picked);
                                  }
                                },
                              ),
                            ],
                          );
                        },
                      ),
                      SizedBox(height: 8.h(context)),
                      _buildMenuItem(context, l10n.menuHelpSupport, () {},
                          svgPath: AppIcons.infoSquareLight),
                      _buildMenuItem(context, l10n.menuPrivacyPolicy, () {
                        // TODO: открыть политику конфиденциальности
                      }, svgPath: AppIcons.documentLight),
                      _buildMenuItem(context, l10n.menuLogout, () async {
                        HapticService.instance.selectionClick();
                        try {
                          await AuthService().signOut();
                        } catch (_) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.snackLogoutError)),
                          );
                        }
                      }, svgPath: AppIcons.logoutLight, isDestructive: true),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16.w(context),
                right: 16.w(context),
                top: 16.h(context),
                child: AnimatedBuilder(
                  animation: controller,
                  builder: (context, _) {
                    final t = controller.value.clamp(0.0, 1.0);
                    return Row(
                      children: [
                        _buildEditProfilePillButton(
                          context,
                          avatarExpansion: t,
                          useExpandedStyle: t > 0.5,
                        ),
                        const Spacer(),
                        _buildHeaderIconButton(
                          context,
                          iconPath: AppIcons.closeSquareLight,
                          onTap: () => Navigator.of(context).pop(),
                          useExpandedStyle: t > 0.5,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Единый блок: кнопки сверху фиксированы, аватарка анимируется (круг вниз → расширение в квадрат).
  Widget _buildAnimatedAvatarBlock(
    BuildContext context,
    Map<String, dynamic> currentUser, {
    required String idText,
    required double animationValue,
    required double blockHeight,
    required double blockWidth,
  }) {
    final name = UsersData.currentDisplayName;
    final photoUrl = UsersData.currentPhotoUrl;
    final avatarBg = UsersData.avatarColor(currentUser);
    final c = context.colors;
    final t = animationValue.clamp(0.0, 1.0);
    final collapsedH = _collapsedBlockHeight(context);
    final circleSize = _collapsedAvatarSize(context);
    final circleRadius = circleSize / 2;
    final topContentOffset = 0.0;
    final contentCenterYCollapsed =
        _topBarHeight + (collapsedH - _topBarHeight) / 2;
    const moveDownPx = 24.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Только первый вид (круг) сдвинут вниз на 60; второе состояние на месте
        if (t < _moveDownFraction) ...[
          Transform.translate(
            offset: Offset(0, topContentOffset),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.translate(
                    offset: Offset(
                      0,
                      (t / _moveDownFraction) * moveDownPx,
                    ),
                    child: _buildProfileAvatarBox(
                      context,
                      name: name,
                      photoUrl: photoUrl,
                      avatarBg: avatarBg,
                      width: circleSize,
                      height: circleSize,
                      isCircle: true,
                    ),
                  ),
                  SizedBox(height: 8.h(context)),
                  Opacity(
                    opacity: (1 - (t / _moveDownFraction)).clamp(0.0, 1.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontFamily: 'Moscow Sans',
                            fontSize: 16.sp(context),
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2.h(context)),
                        Text(
                          idText,
                          style: TextStyle(
                            fontFamily: 'Moscow Sans',
                            fontSize: 12.sp(context),
                            fontWeight: FontWeight.w500,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (t >= _moveDownFraction) ...[
          _buildExpandingAvatarShape(
            context,
            name,
            photoUrl: photoUrl,
            avatarBg: avatarBg,
            t: t,
            blockWidth: blockWidth,
            blockHeight: blockHeight,
            contentCenterYCollapsed: contentCenterYCollapsed,
            circleRadius: circleRadius,
            moveDownPx: moveDownPx,
          ),
          if (t > 0.8)
            Positioned(
              left: 16.w(context),
              bottom: 16.h(context),
              child: Opacity(
                opacity: ((t - 0.8) / 0.2).clamp(0.0, 1.0),
                child: Container(
                  height: 35.w(context),
                  padding: EdgeInsets.symmetric(horizontal: 16.w(context)),
                  decoration: BoxDecoration(
                    color: c.background.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontSize: 16.sp(context),
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      SizedBox(width: 8.w(context)),
                      Text(
                        idText,
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontSize: 12.sp(context),
                          fontWeight: FontWeight.w500,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
        // Верхние action-кнопки вынесены в фиксированный слой экрана.
      ],
    );
  }

  Widget _buildExpandingAvatarShape(
    BuildContext context,
    String name, {
    String? photoUrl,
    required Color avatarBg,
    required double t,
    required double blockWidth,
    required double blockHeight,
    required double contentCenterYCollapsed,
    required double circleRadius,
    required double moveDownPx,
  }) {
    final progress =
        ((t - _moveDownFraction) / (1 - _moveDownFraction)).clamp(0.0, 1.0);
    final startLeft = blockWidth / 2 - circleRadius;
    final startTop = contentCenterYCollapsed - circleRadius + moveDownPx;
    final left = startLeft + (0 - startLeft) * progress;
    final top = startTop + (0 - startTop) * progress;
    final width = circleRadius * 2 + (blockWidth - circleRadius * 2) * progress;
    final height =
        circleRadius * 2 + (blockHeight - circleRadius * 2) * progress;
    final radius = circleRadius + (24 - circleRadius) * progress;
    return Positioned(
      left: left,
      top: top,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: _buildProfileAvatarBox(
          context,
          name: name,
          photoUrl: photoUrl,
          avatarBg: avatarBg,
          width: width,
          height: height,
          isCircle: false,
          letterFontSize:
              28.sp(context) + (64.sp(context) - 28.sp(context)) * progress,
        ),
      ),
    );
  }

  Widget _buildProfileAvatarBox(
    BuildContext context, {
    required String name,
    required String? photoUrl,
    required Color avatarBg,
    required double width,
    required double height,
    required bool isCircle,
    double? letterFontSize,
  }) {
    final normalizedUrl = photoUrl?.trim();
    final hasPhoto = normalizedUrl != null && normalizedUrl.isNotEmpty;
    final fallbackLetter = name.isNotEmpty ? name[0].toUpperCase() : 'E';
    final fallback = Center(
      child: Text(
        fallbackLetter,
        style: TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: letterFontSize ?? 28.sp(context),
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );

    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: avatarBg,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
      ),
      alignment: Alignment.center,
      child: !hasPhoto
          ? fallback
          : Image.network(
              normalizedUrl,
              fit: BoxFit.cover,
              width: width,
              height: height,
              errorBuilder: (_, __, ___) => fallback,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return fallback;
              },
            ),
    );
  }

  Widget _buildEditProfilePillButton(
    BuildContext context, {
    required double avatarExpansion,
    bool? useExpandedStyle,
  }) {
    return _EditProfilePillButton(
      avatarExpansion: avatarExpansion,
      expandedBackground: useExpandedStyle ?? _avatarExpanded,
      onTap: () {
        // TODO: экран редактирования профиля
      },
    );
  }

  Widget _buildHeaderIconButton(
    BuildContext context, {
    required String iconPath,
    required VoidCallback onTap,
    bool? useExpandedStyle,
  }) {
    final c = context.colors;
    final expanded = useExpandedStyle ?? _avatarExpanded;
    final Color? bg = expanded ? c.background.withValues(alpha: 0.75) : null;
    return CircleButton(
      size: 35.w(context),
      svgPath: iconPath,
      onTap: (_) {
        HapticService.instance.selectionClick();
        onTap();
      },
      backgroundColor: bg,
      iconColor: c.iconPrimary,
    );
  }

  Widget _buildStat(BuildContext context, String label, String value,
      {IconData? icon, String? svgPath}) {
    assert(icon != null || svgPath != null);
    final c = context.colors;
    return Column(
      children: [
        svgPath != null
            ? AppSvgIcon(path: svgPath, size: 28, color: c.primary)
            : Icon(icon!, color: c.primary, size: 28),
        SizedBox(height: 8.h(context)),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 20.sp(context),
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
        SizedBox(height: 4.h(context)),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 12.sp(context),
            color: c.textTertiary,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem(BuildContext context, String text, VoidCallback onTap,
      {IconData? icon, String? svgPath, bool isDestructive = false}) {
    assert(icon != null || svgPath != null);
    final c = context.colors;
    final iconColor = isDestructive ? Colors.red : c.iconPrimary;
    return _ShadowPressableTile(
      onTap: onTap,
      child: Row(
        children: [
          svgPath != null
              ? AppSvgIcon(path: svgPath, size: 22, color: iconColor)
              : Icon(
                  icon!,
                  color: iconColor,
                  size: 22,
                ),
          SizedBox(width: 16.w(context)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 16.sp(context),
                fontWeight: FontWeight.w500,
                color: isDestructive ? Colors.red : c.textPrimary,
              ),
            ),
          ),
          AppSvgIcon(
            path: AppIcons.chevronRightLight,
            size: 20,
            color: c.textHint,
          ),
        ],
      ),
    );
  }
}

/// Кнопка с тенью и анимацией нажатия (тень пропадает при нажатии).
class _ShadowPressableTile extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;

  const _ShadowPressableTile({
    required this.onTap,
    required this.child,
  });

  @override
  State<_ShadowPressableTile> createState() => _ShadowPressableTileState();
}

class _ShadowPressableTileState extends State<_ShadowPressableTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _shadowStrength;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _shadowStrength = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      onTap: () {
        HapticService.instance.selectionClick();
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _shadowStrength,
        builder: (context, _) {
          final strength = _shadowStrength.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: c.fillSubtle,
              borderRadius: BorderRadius.circular(16),
              border: c.cardStyleBorder,
              boxShadow: strength > 0
                  ? c.cardShadowWithDepth
                      .map((s) => BoxShadow(
                            color: s.color.withValues(
                                alpha: (s.color.a * strength).clamp(0.0, 1.0)),
                            blurRadius: s.blurRadius * strength,
                            offset: s.offset,
                            spreadRadius: s.spreadRadius,
                          ))
                      .toList()
                  : null,
            ),
            child: widget.child,
          );
        },
      ),
    );
  }
}

/// Edit profile: bounce как у [CircleButton], без splash; в покое иконка и текст — [AppColors.iconPrimary], при сжатии — [AppColors.textPrimary].
class _EditProfilePillButton extends StatefulWidget {
  const _EditProfilePillButton({
    required this.avatarExpansion,
    required this.expandedBackground,
    required this.onTap,
  });

  final double avatarExpansion;
  final bool expandedBackground;
  final VoidCallback onTap;

  @override
  State<_EditProfilePillButton> createState() => _EditProfilePillButtonState();
}

class _EditProfilePillButtonState extends State<_EditProfilePillButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppTokens.tapFeedback,
    );
    _scale = BouncyTapStyle.scaleAnimation(
      _controller,
      minScale: BouncyTapStyle.compactMinScale,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _controller.reset();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticService.instance.selectionClick();
    widget.onTap();
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final h = 35.w(context);
    final bg = widget.expandedBackground
        ? c.background.withValues(alpha: 0.75)
        : c.surface;
    final iconSize = h * 0.48;
    final t = widget.avatarExpansion.clamp(0.0, 1.0);
    final labelT = Curves.easeInOut.transform(
      ((t - 0.34) / 0.5).clamp(0.0, 1.0),
    );
    final padCollapsed = ((h - iconSize) / 2).clamp(6.0, 14.0);
    final padExpanded = 10.w(context);
    final horizontalPadding =
        lerpDouble(padCollapsed, padExpanded, labelT) ?? padExpanded;

    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: ScaleTransition(
        scale: _scale,
        alignment: Alignment.center,
        child: AnimatedBuilder(
          animation: _scale,
          builder: (context, _) {
            final pressed = _scale.value < 1.0;
            final fg = pressed ? c.textPrimary : c.iconPrimary;
            return Container(
              height: h,
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSvgIcon(
                    path: AppIcons.editSquareLight,
                    size: iconSize,
                    color: fg,
                  ),
                  ClipRect(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: labelT,
                      child: Opacity(
                        opacity: labelT,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(width: 6.w(context)),
                            Text(
                              AppLocalizations.of(context).editProfile,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Moscow Sans',
                                fontSize: 12.sp(context),
                                fontWeight: FontWeight.w600,
                                color: fg,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Язык интерфейса: флажок, подпись; по умолчанию — как на телефоне (без китайского в списке).
class _ProfileLanguageRow extends StatelessWidget {
  const _ProfileLanguageRow({required this.onOpenPicker});

  final VoidCallback onOpenPicker;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final platform = WidgetsBinding.instance.platformDispatcher.locale;
    final effective = localeController.localeOverride ??
        LocaleController.resolvedForDisplay(platform);
    final opt = AppLanguageOption.forLocale(effective);
    final flag = opt?.flagEmoji ?? '🌐';
    final selectedLanguage = opt?.nativeName ?? 'English';

    return GestureDetector(
      onTap: onOpenPicker,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: c.fillSubtle,
          borderRadius: BorderRadius.circular(16),
          border: c.cardStyleBorder,
          boxShadow: c.cardShadowWithDepth,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l10n.languageTitle,
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontSize: 16.sp(context),
                  fontWeight: FontWeight.w500,
                  color: c.textPrimary,
                ),
              ),
            ),
            Text(
              selectedLanguage,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 14.sp(context),
                fontWeight: FontWeight.w500,
                color: c.textSecondary,
              ),
            ),
            SizedBox(width: 8.w(context)),
            Text(flag, style: const TextStyle(fontSize: 20)),
            SizedBox(width: 8.w(context)),
            AppSvgIcon(
              path: AppIcons.chevronRightLight,
              size: 20,
              color: c.textHint,
            ),
          ],
        ),
      ),
    );
  }
}

/// Строка настроек: слева подпись, справа кружок текущего акцента; тап открывает палитру.
class _ProfilePrimaryColorRow extends StatelessWidget {
  const _ProfilePrimaryColorRow({
    required this.label,
    required this.selected,
    required this.onOpenPicker,
  });

  final String label;
  final Color selected;
  final Future<void> Function() onOpenPicker;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: () => onOpenPicker(),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: c.fillSubtle,
          borderRadius: BorderRadius.circular(16),
          border: c.cardStyleBorder,
          boxShadow: c.cardShadowWithDepth,
        ),
        child: Row(
          children: [
            Icon(Icons.palette_outlined, size: 22, color: c.iconPrimary),
            SizedBox(width: 16.w(context)),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontSize: 16.sp(context),
                  fontWeight: FontWeight.w500,
                  color: c.textPrimary,
                ),
              ),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected,
                border: Border.all(color: c.borderStrong, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Тема: три отдельные плитки в ряд — как строка с вибрацией ([fillSubtle] + бордер + тень); выбранная — [primary].
class _ProfileThemeModeBar extends StatelessWidget {
  const _ProfileThemeModeBar({
    required this.mode,
    required this.onSelect,
    required this.labelLight,
    required this.labelDark,
    required this.labelSystem,
  });

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onSelect;
  final String labelLight;
  final String labelDark;
  final String labelSystem;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: _ThemeModeBarSegment(
              label: labelLight,
              svgPath: AppIcons.sunLight,
              selected: mode == ThemeMode.light,
              onTap: () {
                HapticService.instance.selectionClick();
                onSelect(ThemeMode.light);
              },
            ),
          ),
          SizedBox(width: 8.w(context)),
          Expanded(
            child: _ThemeModeBarSegment(
              label: labelDark,
              svgPath: AppIcons.moon,
              selected: mode == ThemeMode.dark,
              onTap: () {
                HapticService.instance.selectionClick();
                onSelect(ThemeMode.dark);
              },
            ),
          ),
          SizedBox(width: 8.w(context)),
          Expanded(
            child: _ThemeModeBarSegment(
              label: labelSystem,
              systemIcon: true,
              selected: mode == ThemeMode.system,
              onTap: () {
                HapticService.instance.selectionClick();
                onSelect(ThemeMode.system);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeModeBarSegment extends StatelessWidget {
  const _ThemeModeBarSegment({
    required this.label,
    required this.selected,
    required this.onTap,
    this.svgPath,
    this.systemIcon = false,
  }) : assert(svgPath != null || systemIcon);

  final String label;
  final String? svgPath;
  final bool systemIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.onPrimary : c.textPrimary;
    final ig = selected ? c.onPrimary : c.iconPrimary;
    final path = svgPath;

    return BouncyInkWell(
      onTap: onTap,
      materialColor: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? c.primary : c.fillSubtle,
          borderRadius: BorderRadius.circular(16),
          border: c.cardStyleBorder,
          boxShadow: c.cardShadowWithDepth,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (path != null)
              AppSvgIcon(path: path, size: 22, color: ig)
            else
              Icon(
                Icons.brightness_auto_rounded,
                size: 22,
                color: ig,
              ),
            SizedBox(width: 6.w(context)),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontSize: 16.sp(context),
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Строка: иконка — название — свич. Визуально как [_ShadowPressableTile] в покое (Help & Support).
class _ProfilePreferenceSwitchRow extends StatelessWidget {
  const _ProfilePreferenceSwitchRow({
    required this.iconPath,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String iconPath;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.fillSubtle,
        borderRadius: BorderRadius.circular(16),
        border: c.cardStyleBorder,
        boxShadow: c.cardShadowWithDepth,
      ),
      child: Row(
        children: [
          AppSvgIcon(path: iconPath, size: 22, color: c.iconPrimary),
          SizedBox(width: 16.w(context)),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 16.sp(context),
                fontWeight: FontWeight.w500,
                color: c.textPrimary,
              ),
            ),
          ),
          _AppStyleSwitch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _AppStyleSwitch extends StatelessWidget {
  const _AppStyleSwitch({
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  static const _animDuration = Duration(milliseconds: 260);
  static const Curve _animCurve = Curves.easeOutBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final trackW = 60.w(context);
    const trackH = 32.0;
    const thumb = 26.0;
    const pad = 3.0;

    final onShadows = <BoxShadow>[
      BoxShadow(
        color: c.primary.withValues(alpha: 0.45),
        blurRadius: 12,
        spreadRadius: -1,
        offset: const Offset(0, 4),
      ),
      BoxShadow(
        color: c.innerShadow.withValues(alpha: c.isDark ? 0.35 : 0.12),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ];
    final offShadows = c.cardShadowWithDepth;

    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () {
          HapticService.instance.selectionClick();
          onChanged(!value);
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: _animDuration,
          curve: Curves.easeOutCubic,
          width: trackW,
          height: trackH,
          padding: const EdgeInsets.all(pad),
          decoration: BoxDecoration(
            color: value ? c.primary : c.fillMedium,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: value ? c.primary : c.borderStrong,
              width: value ? 2 : 1.4,
            ),
            boxShadow: value ? onShadows : offShadows,
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: _animDuration,
                curve: _animCurve,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: _animDuration,
                  curve: Curves.easeOutCubic,
                  width: thumb,
                  height: thumb,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: value ? c.onPrimary : c.surfaceEmpty,
                    boxShadow: [
                      BoxShadow(
                        color: c.innerShadow.withValues(
                          alpha: value
                              ? (c.isDark ? 0.5 : 0.18)
                              : (c.isDark ? 0.4 : 0.1),
                        ),
                        blurRadius: value ? 6 : 8,
                        offset: const Offset(0, 2),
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
