import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/screens/background_helper.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/judges_block.dart';
import 'package:brian_app/widgets/judge_friends_picker_sheet.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/utils/challenge_archive_status.dart';
import 'package:brian_app/utils/challenge_gradient.dart';
import 'package:brian_app/widgets/archived_challenge_expand_content.dart';
import 'package:brian_app/widgets/challenge_narrative_lines.dart';
import 'package:brian_app/widgets/challenge_gradient_fade_title.dart';
import 'package:brian_app/widgets/expand_page_route.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/utils/aura_currency.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/widgets/challenge_proof_submit_sheet.dart';
import 'package:brian_app/widgets/challenge_heart_ripple.dart';

/// Макс. ширина плашки ставки в блоке Details.
const double kChallengeDetailBetCardMaxWidth = 100;

/// Развёрнутый челлендж: градиентная шапка (заголовок + таймер), снизу — контент на [surface].
/// Архив с итогом — отдельный экран (призрак, сумма, вердикт судей).
Future<T?> openChallengeDetailExpandPage<T>(
  BuildContext context,
  Map<String, dynamic> challenge, {
  ValueNotifier<double>? friendChatUnderlayNotifier,
  Future<void> Function(Map<String, dynamic> challenge)? onChallengeCancelled,
}) {
  if (challengeHasArchivedResult(challenge)) {
    return _openArchivedChallengeDetailExpandPage<T>(
      context,
      challenge,
      friendChatUnderlayNotifier: friendChatUnderlayNotifier,
    );
  }

  final rawTitle = challenge['title'];
  final title = rawTitle is String && rawTitle.trim().isNotEmpty
      ? rawTitle.trim()
      : AppLocalizations.of(context).challengeFallbackTitle;
  final c = context.colors;
  final gradientColors = challengeGradientColorsForChallenge(challenge);
  final expandTitleStyle = TextStyle(
    fontFamily: 'Moscow Sans',
    fontSize: 22.sp(context),
    fontWeight: FontWeight.w800,
    color: Colors.white,
    height: 1.2,
    letterSpacing: -0.2,
  );
  final heartRippleAreaKey = GlobalKey();
  final heartRippleOverlay = ValueNotifier<Widget?>(null);
  return openExpandPage<T>(
    context,
    fillFromTopOfScreen: true,
    title: title,
    headerTitle: ChallengeGradientFadeTitle(
      title: title,
      gradientColors: gradientColors,
      style: expandTitleStyle,
    ),
    headerTrailing: ChallengeDetailLikeIcon(
      challenge: challenge,
      lightOnGradient: true,
      rippleAreaKey: heartRippleAreaKey,
      rippleOverlaySlot: heartRippleOverlay,
    ),
    headerBackgroundDecoration: BoxDecoration(
      gradient: challengeLinearGradientForChallenge(challenge),
    ),
    titleTextStyle: expandTitleStyle,
    heartRippleAreaKey: heartRippleAreaKey,
    stackOverlaySlot: heartRippleOverlay,
    headerBelowTitle: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.spacing20),
      child: ChallengeDetailExpandHeaderCountdown(challenge: challenge),
    ),
    bodyBackgroundColor: c.surface,
    scrollable: false,
    bodyContentPadding: const EdgeInsets.fromLTRB(
      AppTokens.spacing20,
      AppTokens.spacing20,
      AppTokens.spacing20,
      0,
    ),
    child: StatefulBuilder(
      builder: (context, setBodyState) {
        return ChallengeDetailBodySection(
          challenge: challenge,
          onJudgesChanged: () => setBodyState(() {}),
          useFullScreenJudgePicker: true,
          onChallengeCancelled: onChallengeCancelled != null
              ? () => onChallengeCancelled(challenge)
              : null,
        );
      },
    ),
  );
}

Future<T?> _openArchivedChallengeDetailExpandPage<T>(
  BuildContext context,
  Map<String, dynamic> challenge, {
  ValueNotifier<double>? friendChatUnderlayNotifier,
}) {
  final succeeded = archiveChallengeSucceeded(challenge);
  final rawTitle = challenge['title'];
  final title = rawTitle is String && rawTitle.trim().isNotEmpty
      ? rawTitle.trim()
      : AppLocalizations.of(context).challengeFallbackTitle;
  final c = context.colors;
  final headerColor =
      succeeded ? const Color(0xFF12B981) : const Color(0xFFE53935);
  final expandTitleStyle = TextStyle(
    fontFamily: 'Moscow Sans',
    fontSize: 22.sp(context),
    fontWeight: FontWeight.w800,
    color: Colors.white,
    height: 1.2,
    letterSpacing: -0.2,
  );
  final heartRippleAreaKey = GlobalKey();
  final heartRippleOverlay = ValueNotifier<Widget?>(null);

  return openExpandPage<T>(
    context,
    fillFromTopOfScreen: true,
    title: title,
    headerTitle: ChallengeGradientFadeTitle(
      title: title,
      gradientColors: [headerColor, headerColor],
      style: expandTitleStyle,
    ),
    headerTrailing: ChallengeDetailLikeIcon(
      challenge: challenge,
      lightOnGradient: true,
      rippleAreaKey: heartRippleAreaKey,
      rippleOverlaySlot: heartRippleOverlay,
    ),
    headerBackgroundDecoration: BoxDecoration(color: headerColor),
    titleTextStyle: expandTitleStyle,
    heartRippleAreaKey: heartRippleAreaKey,
    stackOverlaySlot: heartRippleOverlay,
    headerBelowTitle: ArchivedChallengeHeaderHero(
      challenge: challenge,
      succeeded: succeeded,
    ),
    bodyBackgroundColor: c.surface,
    scrollable: false,
    bodyLooseHeight: false,
    gradientToBodyTopGap: 0,
    gradientHeaderScrollBottomPadding: AppTokens.spacing4,
    // true: без FittedBox(scaleDown) — иначе шапка (кнопки, заголовок, призрак) визуально сжимается.
    gradientHeaderScrollable: true,
    // Доля body задаёт только высоту белой панели; низ всегда у края экрана.
    gradientAreaFlex: 3,
    bodyAreaFlex: 3,
    bodyPinnedToBottom: true,
    // Поднимаем белую карточку вверх (к зоне «-15$»), без уменьшения текста внутри.
    bodyVisualOverlapTop: 0.h(context),
    bodyTopRadius: 28,
    bodyContentPadding: const EdgeInsets.fromLTRB(
      AppTokens.spacing20,
      AppTokens.spacing20,
      AppTokens.spacing20,
      AppTokens.spacing12,
    ),
    child: ArchivedChallengeExpandBody(
      challenge: challenge,
      succeeded: succeeded,
      friendChatUnderlayNotifier: friendChatUnderlayNotifier,
    ),
  );
}

class ChallengeDetailScreen extends StatefulWidget {
  final Map<String, dynamic> challenge;

  const ChallengeDetailScreen({super.key, required this.challenge});

  @override
  State<ChallengeDetailScreen> createState() => _ChallengeDetailScreenState();
}

class _ChallengeDetailScreenState extends State<ChallengeDetailScreen> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Duration _getRemainingTime() {
    final deadline = widget.challenge['deadline'] as DateTime?;
    if (deadline == null) return const Duration(days: 7);
    final now = DateTime.now();
    if (deadline.isBefore(now)) return Duration.zero;
    return deadline.difference(now);
  }

  double _getProgress() {
    final deadline = widget.challenge['deadline'] as DateTime?;
    final dateStr = widget.challenge['date'] as String?;
    if (deadline == null || dateStr == null) return 0;
    final parts = dateStr.split('.');
    if (parts.length != 3) return 0;
    final created = DateTime.tryParse('${parts[2]}-${parts[1]}-${parts[0]}');
    if (created == null) return 0;
    final total = deadline.difference(created).inSeconds;
    if (total <= 0) return 0;
    return (_getRemainingTime().inSeconds / total).clamp(0.0, 1.0);
  }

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
                padding: EdgeInsets.all(24.w(context)),
                child: SingleChildScrollView(
                  child: ChallengeDetailScreenContent(
                    challenge: widget.challenge,
                    remaining: _getRemainingTime(),
                    progress: _getProgress(),
                    onJudgesChanged: () => setState(() {}),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Иконка лайка для шапки деталей челленджа: круглый бокс 35×35, фон как у кнопки закрытия.
class ChallengeDetailLikeIcon extends StatefulWidget {
  final Map<String, dynamic> challenge;

  /// Белая иконка и «стеклянный» круг на градиентной шапке попапа.
  final bool lightOnGradient;
  final GlobalKey? rippleAreaKey;
  final ValueNotifier<Widget?>? rippleOverlaySlot;

  const ChallengeDetailLikeIcon({
    super.key,
    required this.challenge,
    this.lightOnGradient = false,
    this.rippleAreaKey,
    this.rippleOverlaySlot,
  });

  @override
  State<ChallengeDetailLikeIcon> createState() =>
      _ChallengeDetailLikeIconState();
}

class _ChallengeDetailLikeIconState extends State<ChallengeDetailLikeIcon>
    with SingleTickerProviderStateMixin {
  static const double _boxSize = 35;
  static const double _iconSize = 20;

  late final AnimationController _rippleCtrl;
  late final Animation<double> _rippleAnim;
  Offset _rippleOrigin = const Offset(0.88, 0.15);

  @override
  void initState() {
    super.initState();
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _rippleAnim = CurvedAnimation(
      parent: _rippleCtrl,
      curve: Curves.easeInOutSine,
    );
    _rippleCtrl.addStatusListener(_onRippleStatus);
    _rippleAnim.addListener(_syncRippleOverlay);
  }

  @override
  void dispose() {
    _rippleAnim.removeListener(_syncRippleOverlay);
    _rippleCtrl.removeStatusListener(_onRippleStatus);
    _rippleCtrl.dispose();
    widget.rippleOverlaySlot?.value = null;
    super.dispose();
  }

  void _onRippleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        widget.rippleOverlaySlot != null) {
      widget.rippleOverlaySlot!.value = null;
    }
  }

  void _syncRippleOverlay() {
    final slot = widget.rippleOverlaySlot;
    final areaKey = widget.rippleAreaKey;
    if (slot == null || areaKey == null || _rippleAnim.value <= 0) {
      return;
    }
    slot.value = IgnorePointer(
      child: ChallengeHeartRippleOverlayAlign(
        areaKey: areaKey,
        progress: _rippleAnim.value,
        origin: _rippleOrigin,
      ),
    );
  }

  void _triggerRipple() {
    final areaKey = widget.rippleAreaKey;
    if (areaKey == null || widget.rippleOverlaySlot == null) return;
    _rippleOrigin = challengeHeartRippleOrigin(
      buttonContext: context,
      areaKey: areaKey,
    );
    _rippleCtrl.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isFavorite = widget.challenge['isFavorite'] == true;
    final iconPath = isFavorite ? AppIcons.heart : AppIcons.heartLight;
    final color = isFavorite
        ? (widget.lightOnGradient ? c.gradientHeaderControlIcon : Colors.white)
        : (widget.lightOnGradient
            ? c.gradientHeaderControlIcon.withValues(alpha: 0.95)
            : c.iconSecondary);

    return Material(
      color: Colors.transparent,
      child: ScaleOnTap(
        onTap: () {
          if (!isFavorite) {
            _triggerRipple();
          }
          setState(() {
            widget.challenge['isFavorite'] = !isFavorite;
          });
        },
        child: Container(
          width: _boxSize,
          height: _boxSize,
          decoration: BoxDecoration(
            color: widget.lightOnGradient
                ? c.gradientHeaderControlFill
                : c.surface,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: AppSvgIcon(
              path: iconPath,
              size: _iconSize,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

/// Диаметр центральной кнопки Add proof (dp → .h в build).
const double _kChallengeDetailCenterFabDp = 86;

/// Скругление как у карточек Created/ends и Bet ([_GradientInfoCardWithInnerShadow]).
const double _kChallengeDetailCardCornerRadius = 20;

/// Ряд из трёх действий: «Отмена» | «Add proof» | «Challenge» (те же скругления, что у карточек деталей).
Widget _buildChallengeDetailActionsRow(
  BuildContext context, {
  required VoidCallback onProofTap,
  required Future<bool?> Function(BuildContext) challengeCancelDialog,
}) {
  final c = context.colors;
  final centerSize =
      _safeLayoutDim(_kChallengeDetailCenterFabDp.h(context), fallback: 72);
  final gapFromCenter = _safeLayoutDim(12.w(context), fallback: 8);
  final sideOvalHeight = _safeLayoutDim(54.h(context), fallback: 48);

  return Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      _expandNavOvalButton(
        context: context,
        height: sideOvalHeight,
        backgroundColor: Colors.red.shade400.withValues(alpha: 0.12),
        border: null,
        onTap: () async {
          final shouldClose = await challengeCancelDialog(context);
          if (shouldClose == true && context.mounted) {
            Navigator.of(context).pop();
          }
        },
        child: _expandCancelOvalRowContent(context),
      ),
      SizedBox(width: gapFromCenter),
      _expandCenterProofFab(
        context,
        onTap: onProofTap,
        diameter: centerSize,
      ),
      SizedBox(width: gapFromCenter),
      _expandNavOvalButton(
        context: context,
        height: sideOvalHeight,
        backgroundColor: c.primary.withValues(alpha: 0.82),
        border: c.cardStyleBorder,
        onTap: () {},
        child: _expandChallengeFriendOvalRowContent(context),
      ),
    ],
  );
}

class _ButtonRowLayout extends StatelessWidget {
  const _ButtonRowLayout({
    required this.onProofTap,
    required this.challengeCancelDialog,
  });

  final VoidCallback onProofTap;
  final Future<bool?> Function(BuildContext) challengeCancelDialog;

  @override
  Widget build(BuildContext context) {
    final centerSize =
        _safeLayoutDim(_kChallengeDetailCenterFabDp.h(context), fallback: 72);
    return Padding(
      padding: EdgeInsets.only(top: 14.h(context)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          if (!constraints.hasBoundedWidth || !w.isFinite || w <= 0) {
            return SizedBox(height: centerSize);
          }
          return SizedBox(
            width: w,
            height: centerSize,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: _buildChallengeDetailActionsRow(
                  context,
                  onProofTap: onProofTap,
                  challengeCancelDialog: challengeCancelDialog,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Нижняя панель развёрнутого челленджа: три кнопки одной группой по центру (без фона панели).
class _ExpandChallengeBottomBar extends StatelessWidget {
  const _ExpandChallengeBottomBar({
    required this.onProofTap,
    required this.challengeCancelDialog,
  });

  final VoidCallback onProofTap;
  final Future<bool?> Function(BuildContext) challengeCancelDialog;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final centerSize =
        _safeLayoutDim(_kChallengeDetailCenterFabDp.h(context), fallback: 72);

    return Padding(
      padding: EdgeInsets.only(
        top: 14.h(context),
        bottom: bottomInset + 14.h(context),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          if (!constraints.hasBoundedWidth || !w.isFinite || w <= 0) {
            return SizedBox(height: centerSize);
          }
          return SizedBox(
            width: w,
            height: centerSize,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: _buildChallengeDetailActionsRow(
                  context,
                  onProofTap: onProofTap,
                  challengeCancelDialog: challengeCancelDialog,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

double _safeLayoutDim(double v, {required double fallback}) {
  if (!v.isFinite || v <= 0) return fallback;
  return v;
}

Widget _expandNavOvalButton({
  required BuildContext context,
  required double height,
  required Color backgroundColor,
  Border? border,
  required VoidCallback onTap,
  required Widget child,
}) {
  final hPad = 16.w(context);
  final safeH = height.isFinite && height > 0 ? height : 48.0;
  final br = BorderRadius.circular(_kChallengeDetailCardCornerRadius);
  // Тень на внешнем слое + ClipRRect: иначе Ink обрезает тень.
  return Container(
    decoration: BoxDecoration(
      borderRadius: br,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.10),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: br,
      child: BouncyInkWell(
        borderRadius: br,
        materialColor: backgroundColor,
        onTap: onTap,
        child: IntrinsicWidth(
          child: Container(
            height: safeH,
            padding: EdgeInsets.symmetric(horizontal: hPad),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: br,
              border: border,
            ),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// Содержимое кнопки «Отмена»: иконка слева, две строки справа.
Widget _expandCancelOvalRowContent(BuildContext context) {
  final red = Colors.red.shade400;
  return FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.center,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSvgIcon(
          path: AppIcons.closeSquareLight,
          size: 24,
          color: red,
        ),
        SizedBox(width: 10.w(context)),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 13.sp(context),
                fontWeight: FontWeight.w700,
                color: red,
                height: 1.05,
              ),
            ),
            Text(
              'challenge',
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 11.sp(context),
                fontWeight: FontWeight.w600,
                color: red.withValues(alpha: 0.9),
                height: 1.05,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _expandChallengeFriendOvalRowContent(BuildContext context) {
  final bg = context.colors.background;
  return FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.center,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSvgIcon(
          path: AppIcons.challengeLight,
          size: 26,
          color: bg,
        ),
        SizedBox(width: 10.w(context)),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Challenge',
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 13.sp(context),
                fontWeight: FontWeight.w700,
                color: bg,
                height: 1.05,
              ),
            ),
            Text(
              'a Friend',
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 11.sp(context),
                fontWeight: FontWeight.w600,
                color: bg.withValues(alpha: 0.92),
                height: 1.05,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _expandCenterProofFab(
  BuildContext context, {
  required VoidCallback onTap,
  required double diameter,
}) {
  final c = context.colors;
  final d = diameter.isFinite && diameter > 0 ? diameter : 72.0;
  final br = BorderRadius.circular(_kChallengeDetailCardCornerRadius);
  return Container(
    width: d,
    height: d,
    decoration: BoxDecoration(
      borderRadius: br,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.10),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: br,
      child: BouncyInkWell(
        borderRadius: br,
        materialColor: c.fillSubtle,
        onTap: onTap,
        child: Container(
          width: d,
          height: d,
          decoration: BoxDecoration(
            color: c.fillSubtle,
            borderRadius: br,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppSvgIcon(
                path: AppIcons.plusLight,
                size: 36,
                color: c.primary,
              ),
              SizedBox(height: 6.h(context)),
              Text(
                'Add proof',
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontSize: 12.sp(context),
                  fontWeight: FontWeight.w700,
                  color: c.primary,
                  height: 1.05,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _challengeCreatedEndDateLine(Map<String, dynamic> challenge) {
  final createdStr = challenge['date'] as String? ?? 'Today';
  final deadline = challenge['deadline'] as DateTime?;
  if (deadline == null) return createdStr;
  final d = deadline.day.toString().padLeft(2, '0');
  final m = deadline.month.toString().padLeft(2, '0');
  final y = deadline.year.toString();
  final endStr = '$d.$m.$y';
  return '$createdStr - $endStr';
}

/// Таймер в шапке развёрнутого челленджа (градиент): обновление раз в секунду.
class ChallengeDetailExpandHeaderCountdown extends StatefulWidget {
  final Map<String, dynamic> challenge;

  const ChallengeDetailExpandHeaderCountdown(
      {super.key, required this.challenge});

  @override
  State<ChallengeDetailExpandHeaderCountdown> createState() =>
      _ChallengeDetailExpandHeaderCountdownState();
}

class _ChallengeDetailExpandHeaderCountdownState
    extends State<ChallengeDetailExpandHeaderCountdown> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Duration _getRemainingTime() {
    final deadline = widget.challenge['deadline'] as DateTime?;
    if (deadline == null) return const Duration(days: 7);
    final now = DateTime.now();
    if (deadline.isBefore(now)) return Duration.zero;
    return deadline.difference(now);
  }

  @override
  Widget build(BuildContext context) {
    return ChallengeDetailCountdownSection(
      remaining: _getRemainingTime(),
      onGradient: true,
    );
  }
}

/// Блок счётчиков (дни / часы / мин / сек) — на градиенте белый текст, в обычном режиме — из темы.
class ChallengeDetailCountdownSection extends StatelessWidget {
  final Duration remaining;
  final bool onGradient;

  const ChallengeDetailCountdownSection({
    super.key,
    required this.remaining,
    this.onGradient = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final totalDays = remaining.inDays;
    final hours = remaining.inHours % 24;
    final minutes = remaining.inMinutes % 60;
    final seconds = remaining.inSeconds % 60;
    final showYears = totalDays >= 365;
    final showMonths = totalDays >= 30;
    final years = totalDays ~/ 365;
    final restDays = totalDays % 365;
    final months = restDays ~/ 30;
    final days = restDays % 30;

    final bool isExtended = showYears || showMonths;
    final double digitScale = isExtended ? 0.75 : 1.0;

    final digitColor = onGradient ? Colors.white : null;
    final labelColor = onGradient ? Colors.white.withValues(alpha: 0.82) : null;
    final colonColor = onGradient ? Colors.white : null;

    Widget colon() => SizedBox(
          height: 100.h(context),
          child: Align(
            alignment: Alignment.center,
            child: Text(
              ':',
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 48.sp(context) * digitScale,
                fontWeight: FontWeight.w400,
                height: 1.0,
                color: colonColor ?? c.primary,
              ),
            ),
          ),
        );

    final countdownChildren = <Widget>[
      if (showYears) ...[
        Expanded(
          child: _AnimatedCounterUnit(
            value: years,
            label: 'Years',
            scale: digitScale,
            digitColor: digitColor,
            labelColor: labelColor,
          ),
        ),
        SizedBox(width: 4.w(context)),
      ],
      if (showMonths) ...[
        Expanded(
          child: _AnimatedCounterUnit(
            value: months,
            label: 'Mon',
            scale: digitScale,
            digitColor: digitColor,
            labelColor: labelColor,
          ),
        ),
        SizedBox(width: 4.w(context)),
      ],
      Expanded(
        child: _AnimatedCounterUnit(
          value: showMonths ? days : totalDays,
          label: 'Days',
          scale: digitScale,
          digitColor: digitColor,
          labelColor: labelColor,
        ),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: _AnimatedCounterUnit(
          value: hours,
          label: 'Hours',
          scale: digitScale,
          digitColor: digitColor,
          labelColor: labelColor,
        ),
      ),
      colon(),
      Expanded(
        child: _AnimatedCounterUnit(
          value: minutes,
          label: 'Min',
          scale: digitScale,
          digitColor: digitColor,
          labelColor: labelColor,
        ),
      ),
      colon(),
      Expanded(
        child: _AnimatedCounterUnit(
          value: seconds,
          label: 'Sec',
          scale: digitScale,
          digitColor: digitColor,
          labelColor: labelColor,
        ),
      ),
    ];

    // На градиенте .h() даёт ~3–4 px — визуально «нет» отступа; используем токены.
    final topPad = onGradient ? AppTokens.spacing8 : 8.h(context);
    final bottomPad = onGradient ? AppTokens.spacing24 : 8.h(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: topPad),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: countdownChildren,
        ),
        SizedBox(height: bottomPad),
      ],
    );
  }
}

/// Градиентная плашка деталей с внутренней тенью как у «вдавленного» поля:
/// затемнение вдоль **верхнего** внутреннего края, мягко уходит к центру (аналог inset shadow сверху).
class _GradientInfoCardWithInnerShadow extends StatelessWidget {
  const _GradientInfoCardWithInnerShadow({
    required this.gradient,
    required this.borderRadius,
    required this.padding,
    required this.child,
  });

  final LinearGradient gradient;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(borderRadius);
    return ClipRRect(
      borderRadius: r,
      clipBehavior: Clip.antiAlias,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: gradient,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.18),
                  width: 1,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.09),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.48],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.16),
                          Colors.black.withValues(alpha: 0.04),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.11, 0.28],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Нижняя часть деталей: карточки, судьи, кнопки — на обычном фоне (попап челленджа).
class ChallengeDetailBodySection extends StatefulWidget {
  final Map<String, dynamic> challenge;
  final VoidCallback? onJudgesChanged;

  /// Для expand-страницы: пикер друзей на весь viewport, выезд снизу вместе с блоком судей.
  final bool useFullScreenJudgePicker;

  /// После подтверждения «Отмена» — удалить челлендж и закрыть экран.
  final Future<void> Function()? onChallengeCancelled;

  const ChallengeDetailBodySection({
    super.key,
    required this.challenge,
    this.onJudgesChanged,
    this.useFullScreenJudgePicker = false,
    this.onChallengeCancelled,
  });

  @override
  State<ChallengeDetailBodySection> createState() =>
      _ChallengeDetailBodySectionState();
}

class _ChallengeDetailBodySectionState extends State<ChallengeDetailBodySection>
    with SingleTickerProviderStateMixin {
  final GlobalKey _judgesKey = GlobalKey();

  late final AnimationController _pickerAnim;
  late final CurvedAnimation _pickerSizeCurve;
  bool _pickerMounted = false;

  double _sheetMaxH = 400;
  double _maxScrollPush = 0;
  double _scrollBase = 0;

  static const Duration _pickerOpenDuration = Duration(milliseconds: 340);
  static const Duration _pickerCloseDuration = Duration(milliseconds: 280);

  @override
  void initState() {
    super.initState();
    _pickerAnim = AnimationController(
      vsync: this,
      duration: _pickerOpenDuration,
      reverseDuration: _pickerCloseDuration,
    );
    _pickerSizeCurve = CurvedAnimation(
      parent: _pickerAnim,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    if (!widget.useFullScreenJudgePicker) {
      _pickerAnim.addListener(_onPickerAnimTick);
    }
    _pickerAnim.addStatusListener(_onPickerAnimStatus);
  }

  @override
  void dispose() {
    if (!widget.useFullScreenJudgePicker) {
      _pickerAnim.removeListener(_onPickerAnimTick);
    }
    _pickerAnim.removeStatusListener(_onPickerAnimStatus);
    _pickerSizeCurve.dispose();
    _pickerAnim.dispose();
    super.dispose();
  }

  void _onPickerAnimStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && _pickerMounted) {
      setState(() => _pickerMounted = false);
    }
  }

  void _notifyJudgesChanged() {
    widget.onJudgesChanged?.call();
  }

  Future<void> _onAddProofTap() async {
    HapticService.instance.selectionClick();
    await openChallengeProofSubmitPage(context, widget.challenge);
    if (mounted) setState(() {});
  }

  void _onPickerAnimTick() {
    if (!_pickerMounted) return;
    final position = Scrollable.maybeOf(context)?.position;
    if (position == null) return;
    final t = _pickerAnim.value;
    final target = (_scrollBase + _maxScrollPush * t)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((position.pixels - target).abs() > 0.5) {
      position.jumpTo(target);
    }
  }

  void _preparePickerMetrics() {
    final mediaH = MediaQuery.sizeOf(context).height;
    _sheetMaxH = mediaH * 0.72;
    final box = _judgesKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final judgesTop = box.localToGlobal(Offset.zero).dy;
      final topClamp = MediaQuery.paddingOf(context).top + 96;
      final room = (judgesTop - topClamp).clamp(0.0, _sheetMaxH);
      _maxScrollPush = room;
    } else {
      _maxScrollPush = 0;
    }
  }

  /// Завершённый челлендж: развёрнутый вид без прокрутки белой панели.
  bool _expandBodyNoScroll() {
    if (challengeHasArchivedResult(widget.challenge)) return true;
    final deadline = widget.challenge['deadline'] as DateTime?;
    if (deadline == null) return false;
    return !deadline.isAfter(DateTime.now());
  }

  void _openJudgePicker() {
    if (_pickerAnim.isAnimating) return;
    if (_pickerMounted && _pickerAnim.value >= 1.0) return;

    setState(() => _pickerMounted = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!widget.useFullScreenJudgePicker) {
        _preparePickerMetrics();
        final position = Scrollable.maybeOf(context)?.position;
        _scrollBase = position?.pixels ?? 0;
      }
      _pickerAnim.forward(from: 0);
    });
  }

  void _closeJudgePicker() {
    if (_pickerAnim.isDismissed) return;
    _pickerAnim.reverse();
  }

  /// Высота ряда судей (круг + подпись), чтобы сохранить скролл при открытом пикере.
  double _judgesRowPlaceholderHeight(BuildContext context) {
    return 56.h(context) + 6.h(context) + 18.h(context);
  }

  Widget _judgesHeading(BuildContext context, AppColors c) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Text(
        'Judges',
        style: TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: 12.sp(context),
          fontWeight: FontWeight.w600,
          color: c.textTertiary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  /// Полный текст челленджа по центру белой области под судьями (expand-страница).
  Widget _buildChallengeNarrativeCentered(BuildContext context, AppColors c) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w(context)),
      child: ChallengeNarrativeLines(
        challenge: widget.challenge,
        c: c,
      ),
    );
  }

  /// Резерв под нижнюю панель развёрнутого челленджа (кнопки), чтобы не переполнять Column.
  static const double _kExpandBottomBarLayoutReserve = 132;

  /// Скролл деталей + оверлей пикера судей (нужен родитель с конечной высотой).
  Widget _buildFullScreenDetailsStack(
    BuildContext context,
    AppColors c,
    LinearGradient categoryPanelGradient,
  ) {
    final noScroll = _expandBodyNoScroll();

    final detailsColumn = Column(
      mainAxisSize: noScroll ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Text(
            'Details',
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 12.sp(context),
              fontWeight: FontWeight.w600,
              color: c.textTertiary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Row(
          children: [
            _buildInfoCard(
              context,
              _challengeCreatedEndDateLine(widget.challenge),
              'Created / ends',
              fill: true,
              panelGradient: categoryPanelGradient,
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(
                  maxWidth: kChallengeDetailBetCardMaxWidth),
              child: _buildInfoCard(
                context,
                '${AuraCurrency.stakeToAura(widget.challenge['bet'] ?? 20)}',
                AppLocalizations.of(context).challengeDetailStakeLabel,
                valueLeadingSvgPath: AppIcons.flame,
                fill: false,
                panelGradient: categoryPanelGradient,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h(context)),
        _judgesHeading(context, c),
        if (!_pickerMounted)
          JudgesBlock(
            challenge: widget.challenge,
            onJudgesChanged: _notifyJudgesChanged,
            onAddJudge: (_) => _openJudgePicker(),
          )
        else
          SizedBox(height: _judgesRowPlaceholderHeight(context)),
      ],
    );

    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        // Без SliverFillRemaining: он тянет intrinsic height до LayoutBuilder и падает.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 6,
              child: noScroll
                  ? detailsColumn
                  : SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: detailsColumn,
                    ),
            ),
            Expanded(
              flex: 5,
              child: noScroll
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          0,
                          8.h(context),
                          0,
                          16.h(context),
                        ),
                        child: _buildChallengeNarrativeCentered(context, c),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                            ),
                            child: Center(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  0,
                                  8.h(context),
                                  0,
                                  16.h(context),
                                ),
                                child: _buildChallengeNarrativeCentered(
                                    context, c),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        if (_pickerMounted)
          Positioned.fill(
            child: _buildFullScreenPickerInsideBody(context),
          ),
      ],
    );
  }

  /// Оверлей только внутри белого блока деталей (не на градиентную шапку).
  /// Судьи сверху, панель поиска ниже; лист до нижнего края блока.
  Widget _buildFullScreenPickerInsideBody(BuildContext context) {
    final c = context.colors;

    return LayoutBuilder(
      builder: (context, viewport) {
        final sheetH = viewport.maxHeight.clamp(0.0, double.infinity);
        final sheetW = viewport.maxWidth.clamp(0.0, double.infinity);

        return AnimatedBuilder(
          animation: _pickerAnim,
          builder: (context, _) {
            final t = _pickerAnim.value;
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: t > 0.01 ? _closeJudgePicker : null,
                    child: const ColoredBox(color: Colors.transparent),
                  ),
                ),
                SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(_pickerSizeCurve),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      height: sheetH,
                      width: sheetW,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ColoredBox(
                            color: c.surface,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                16.w(context),
                                10.h(context),
                                16.w(context),
                                8.h(context),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 2,
                                      bottom: 10,
                                    ),
                                    child: Text(
                                      'Judges',
                                      style: TextStyle(
                                        fontFamily: 'Moscow Sans',
                                        fontSize: 12.sp(context),
                                        fontWeight: FontWeight.w600,
                                        color: c.textTertiary,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                  JudgesBlock(
                                    challenge: widget.challenge,
                                    onJudgesChanged: _notifyJudgesChanged,
                                    onAddJudge: (_) => _openJudgePicker(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: JudgeFriendsPickerPanel(
                              challenge: widget.challenge,
                              noOuterRounding: true,
                              flushHorizontalEdges: true,
                              onPreviewJudgesChanged: (slots) {
                                widget.challenge['judges'] =
                                    List<Map<String, dynamic>?>.from(slots);
                                _notifyJudgesChanged();
                              },
                              onJudgesChanged: _notifyJudgesChanged,
                              onCloseRequest: _closeJudgePicker,
                            ),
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final stakeAmount =
        AuraCurrency.stakeToAura(widget.challenge['bet'] ?? 20).toString();
    final categoryPanelGradient =
        challengeLinearGradientForChallenge(widget.challenge);

    if (widget.useFullScreenJudgePicker) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final maxH = constraints.maxHeight;
          final barReserve =
              _pickerMounted ? 0.0 : _kExpandBottomBarLayoutReserve;
          final tight = maxH.isFinite && maxH < barReserve + 180;
          final noScroll = _expandBodyNoScroll();

          if (tight) {
            final stackH = math.max(200.0, maxH - barReserve);
            final stack = SizedBox(
              height: stackH,
              child: _buildFullScreenDetailsStack(
                context,
                c,
                categoryPanelGradient,
              ),
            );
            final bar = !_pickerMounted
                ? _ExpandChallengeBottomBar(
                    onProofTap: _onAddProofTap,
                    challengeCancelDialog: _showCancelChallengeDialog,
                  )
                : null;
            if (noScroll) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  stack,
                  if (bar != null) bar,
                ],
              );
            }
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  stack,
                  if (bar != null) bar,
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildFullScreenDetailsStack(
                  context,
                  c,
                  categoryPanelGradient,
                ),
              ),
              if (!_pickerMounted)
                _ExpandChallengeBottomBar(
                  onProofTap: _onAddProofTap,
                  challengeCancelDialog: _showCancelChallengeDialog,
                ),
            ],
          );
        },
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Text(
            'Details',
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 12.sp(context),
              fontWeight: FontWeight.w600,
              color: c.textTertiary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Row(
          children: [
            _buildInfoCard(
              context,
              _challengeCreatedEndDateLine(widget.challenge),
              'Created / ends',
              fill: true,
              panelGradient: categoryPanelGradient,
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(
                  maxWidth: kChallengeDetailBetCardMaxWidth),
              child: _buildInfoCard(
                context,
                stakeAmount,
                AppLocalizations.of(context).challengeDetailStakeLabel,
                valueLeadingSvgPath: AppIcons.flame,
                fill: false,
                panelGradient: categoryPanelGradient,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h(context)),
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Text(
            'Judges',
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 12.sp(context),
              fontWeight: FontWeight.w600,
              color: c.textTertiary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        KeyedSubtree(
          key: _judgesKey,
          child: JudgesBlock(
            challenge: widget.challenge,
            onJudgesChanged: widget.onJudgesChanged,
            onAddJudge: (_) => _openJudgePicker(),
          ),
        ),
        if (_pickerMounted)
          SizeTransition(
            axis: Axis.vertical,
            axisAlignment: -1,
            sizeFactor: _pickerSizeCurve,
            child: SizedBox(
              height: _sheetMaxH,
              child: JudgeFriendsPickerPanel(
                challenge: widget.challenge,
                noOuterRounding: true,
                flushHorizontalEdges: true,
                onPreviewJudgesChanged: (slots) {
                  widget.challenge['judges'] =
                      List<Map<String, dynamic>?>.from(slots);
                  _notifyJudgesChanged();
                },
                onJudgesChanged: () => widget.onJudgesChanged?.call(),
                onCloseRequest: _closeJudgePicker,
              ),
            ),
          ),
        SizedBox(height: 28.h(context)),
        _ButtonRowLayout(
          onProofTap: _onAddProofTap,
          challengeCancelDialog: _showCancelChallengeDialog,
        ),
        SizedBox(height: 200.h(context)),
      ],
    );
  }

  Future<bool?> _showCancelChallengeDialog(BuildContext context) async {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          l10n.challengeDetailCancelTitle,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontWeight: FontWeight.w700,
            color: c.textPrimary,
          ),
        ),
        content: Text(
          l10n.challengeDetailCancelBody,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            color: c.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.challengeDetailKeep,
                style:
                    TextStyle(color: c.primary, fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.challengeDetailCancelAction,
                style: TextStyle(
                    color: Colors.red.shade400, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.onChallengeCancelled?.call();
    }
    return confirmed;
  }

  Widget _buildInfoCardColumn(
    BuildContext context,
    String value,
    String label,
    bool fill, {
    required Color valueColor,
    required Color labelColor,
    String? valueLeadingSvgPath,
  }) {
    return Column(
      mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (valueLeadingSvgPath != null) ...[
              AppSvgIcon(
                path: valueLeadingSvgPath,
                size: 16.sp(context),
                color: valueColor,
              ),
              SizedBox(width: 4.w(context)),
            ],
            Flexible(
              child: Text(
                value,
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontSize: 18.sp(context),
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        SizedBox(height: 2.h(context)),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 11.sp(context),
            color: labelColor,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(
    BuildContext context,
    String value,
    String label, {
    IconData? icon,
    String? svgPath,
    String? valueLeadingSvgPath,
    bool fill = true,
    LinearGradient? panelGradient,
  }) {
    final c = context.colors;
    final showIcon = icon != null || svgPath != null;
    final onCategoryPanel = panelGradient != null;
    final valueColor = onCategoryPanel ? Colors.white : c.textPrimary;
    final labelColor = onCategoryPanel
        ? Colors.white.withValues(alpha: 0.78)
        : c.iconSecondary;
    final iconBg = onCategoryPanel
        ? Colors.white.withValues(alpha: 0.22)
        : c.primary.withValues(alpha: 0.15);
    final iconFg = onCategoryPanel ? Colors.white : c.primary;

    final row = Row(
      mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (showIcon) ...[
          Container(
            width: 40.w(context),
            height: 40.h(context),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: icon != null
                  ? Icon(icon, color: iconFg, size: 20)
                  : AppSvgIcon(path: svgPath!, size: 20, color: iconFg),
            ),
          ),
          const SizedBox(width: 12),
        ],
        if (fill)
          Expanded(
            child: _buildInfoCardColumn(
              context,
              value,
              label,
              true,
              valueColor: valueColor,
              labelColor: labelColor,
              valueLeadingSvgPath: valueLeadingSvgPath,
            ),
          )
        else
          _buildInfoCardColumn(
            context,
            value,
            label,
            false,
            valueColor: valueColor,
            labelColor: labelColor,
            valueLeadingSvgPath: valueLeadingSvgPath,
          ),
      ],
    );

    final Widget content;
    if (panelGradient != null) {
      content = _GradientInfoCardWithInnerShadow(
        gradient: panelGradient,
        borderRadius: _kChallengeDetailCardCornerRadius,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        child: row,
      );
    } else {
      content = Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: c.fillSubtle,
          borderRadius:
              BorderRadius.circular(_kChallengeDetailCardCornerRadius),
        ),
        child: row,
      );
    }
    return fill ? Expanded(child: content) : content;
  }
}

class ChallengeDetailScreenContentWidget extends StatefulWidget {
  final Map<String, dynamic> challenge;

  const ChallengeDetailScreenContentWidget(
      {super.key, required this.challenge});

  @override
  State<ChallengeDetailScreenContentWidget> createState() =>
      _ChallengeDetailScreenContentWidgetState();
}

class _ChallengeDetailScreenContentWidgetState
    extends State<ChallengeDetailScreenContentWidget> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Duration _getRemainingTime() {
    final deadline = widget.challenge['deadline'] as DateTime?;
    if (deadline == null) return const Duration(days: 7);
    final now = DateTime.now();
    if (deadline.isBefore(now)) return Duration.zero;
    return deadline.difference(now);
  }

  double _getProgress() {
    final deadline = widget.challenge['deadline'] as DateTime?;
    final dateStr = widget.challenge['date'] as String?;
    if (deadline == null || dateStr == null) return 0;
    final parts = dateStr.split('.');
    if (parts.length != 3) return 0;
    final created = DateTime.tryParse('${parts[2]}-${parts[1]}-${parts[0]}');
    if (created == null) return 0;
    final total = deadline.difference(created).inSeconds;
    if (total <= 0) return 0;
    return (_getRemainingTime().inSeconds / total).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _getRemainingTime();
    return ChallengeDetailScreenContent(
      challenge: widget.challenge,
      remaining: remaining,
      progress: _getProgress(),
    );
  }
}

class ChallengeDetailScreenContent extends StatelessWidget {
  final Map<String, dynamic> challenge;
  final Duration remaining;
  final double progress;
  final VoidCallback? onJudgesChanged;

  const ChallengeDetailScreenContent({
    super.key,
    required this.challenge,
    required this.remaining,
    required this.progress,
    this.onJudgesChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChallengeDetailCountdownSection(
          remaining: remaining,
          onGradient: false,
        ),
        SizedBox(height: 24.h(context)),
        ChallengeDetailBodySection(
          challenge: challenge,
          onJudgesChanged: onJudgesChanged,
        ),
      ],
    );
  }
}

class _AnimatedCounterUnit extends StatefulWidget {
  final int value;
  final String label;
  final double scale;
  final Color? digitColor;
  final Color? labelColor;

  const _AnimatedCounterUnit({
    required this.value,
    required this.label,
    this.scale = 1.0,
    this.digitColor,
    this.labelColor,
  });

  @override
  State<_AnimatedCounterUnit> createState() => _AnimatedCounterUnitState();
}

class _AnimatedCounterUnitState extends State<_AnimatedCounterUnit>
    with SingleTickerProviderStateMixin {
  late int _previousValue;
  late AnimationController _controller;
  late Animation<double> _oldScale;
  late Animation<double> _oldOpacity;
  late Animation<double> _newScale;
  late Animation<double> _newOpacity;

  @override
  void initState() {
    super.initState();
    _previousValue = widget.value;
    _controller = AnimationController(
      duration: const Duration(milliseconds: 340),
      vsync: this,
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _oldScale = Tween<double>(begin: 1.0, end: 0.68).animate(curved);
    _oldOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(curved);
    _newScale = Tween<double>(begin: 0.72, end: 1.0).animate(curved);
    _newOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
  }

  @override
  void didUpdateWidget(_AnimatedCounterUnit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _previousValue && !_controller.isAnimating) {
      _controller.forward(from: 0).then((_) {
        if (mounted) setState(() => _previousValue = widget.value);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Без незначащих нулей: 9, 8, 7 вместо 09, 08, 07.
    final valueStr = widget.value.toString();
    final previousStr = _previousValue.toString();
    final digitStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: 55.sp(context) * widget.scale,
      fontWeight: FontWeight.w500,
      color: widget.digitColor ?? c.primary,
      height: 1.0,
    );
    final labelStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: 12.sp(context) * widget.scale,
      fontWeight: FontWeight.w600,
      color: widget.labelColor ?? c.textTertiary,
    );

    final isAnimating =
        _controller.isAnimating || widget.value != _previousValue;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          height: 100.h(context),
          width: double.infinity,
          child: isAnimating
                ? AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Transform.scale(
                            scale: _oldScale.value,
                            alignment: Alignment.center,
                            child: Opacity(
                              opacity: _oldOpacity.value,
                              child: Text(previousStr, style: digitStyle),
                            ),
                          ),
                          Transform.scale(
                            scale: _newScale.value,
                            alignment: Alignment.center,
                            child: Opacity(
                              opacity: _newOpacity.value,
                              child: Text(valueStr, style: digitStyle),
                            ),
                          ),
                        ],
                      );
                    },
                  )
                : Center(child: Text(valueStr, style: digitStyle)),
        ),
        SizedBox(height: 4.h(context)),
        Text(
          widget.label,
          style: labelStyle,
          maxLines: 1,
          overflow: TextOverflow.visible,
          softWrap: false,
        ),
      ],
    );
  }
}
