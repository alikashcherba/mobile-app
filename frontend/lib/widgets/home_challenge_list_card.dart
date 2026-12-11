import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:brian_app/data/friends_data.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/aura_currency.dart';
import 'package:brian_app/utils/challenge_archive_status.dart';
import 'package:brian_app/utils/challenge_emoji.dart';
import 'package:brian_app/utils/challenge_gradient.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/emoji_glyph.dart';

DateTime? _challengeEndDate(Map<String, dynamic> c) {
  final d = c['deadline'];
  if (d is DateTime) return d;
  final t = c['till'];
  if (t is DateTime) return t;
  return null;
}

DateTime? _parseChallengeDate(dynamic value) {
  if (value is DateTime) return value;
  if (value is String) {
    final parts = value.split('.');
    if (parts.length == 3) {
      final parsed = DateTime.tryParse('${parts[2]}-${parts[1]}-${parts[0]}');
      if (parsed != null) return parsed;
    }
  }
  return null;
}

/// Карточка челленджа — тот же вид, что в списке на главной.
class HomeChallengeListCard extends StatefulWidget {
  const HomeChallengeListCard({
    super.key,
    required this.challenge,
    this.archiveMutedBackground = false,
    this.margin = const EdgeInsets.only(bottom: AppTokens.spacing8),
    this.onOpenDetail,
    this.interactive = true,
  });

  final Map<String, dynamic> challenge;
  final bool archiveMutedBackground;
  final EdgeInsetsGeometry margin;
  final void Function(BuildContext context)? onOpenDetail;
  final bool interactive;

  @override
  State<HomeChallengeListCard> createState() => _HomeChallengeListCardState();
}

class _HomeChallengeListCardState extends State<HomeChallengeListCard> {
  bool get _showArchiveList => widget.archiveMutedBackground;

  void _onFavoriteToggle(bool value) {
    setState(() => widget.challenge['isFavorite'] = value);
  }

  @override
  Widget build(BuildContext context) {
    return _buildCard(context);
  }

  Duration _periodFromEvery(String? every) {
    switch (every) {
      case 'day':
      case 'monday':
      case 'tuesday':
      case 'wednesday':
      case 'thursday':
      case 'friday':
      case 'saturday':
      case 'sunday':
        return const Duration(days: 1);
      case 'week':
        return const Duration(days: 7);
      case 'month':
        return const Duration(days: 30);
      case 'year':
        return const Duration(days: 365);
      default:
        return const Duration(days: 1);
    }
  }

  static const double _archiveBackgroundOpacity = 0.3;

  /// В архиве приглушается только цветной фон карточки; таймер, текст и тени — как обычно.
  List<Color> _archiveBackgroundGradient(List<Color> colors) {
    if (!_showArchiveList) return colors;
    return colors
        .map(
          (c) => c.withValues(
            alpha: (c.a * _archiveBackgroundOpacity).clamp(0.0, 1.0),
          ),
        )
        .toList();
  }

  Widget _buildCard(BuildContext context) {
    final challenge = widget.challenge;
    final isFavorite = challenge['isFavorite'] == true;
    final deadline = challenge['deadline'] as DateTime? ??
        (challenge['till'] is DateTime ? challenge['till'] as DateTime : null);
    final createdRaw = challenge['createdAtDate'];
    final created = createdRaw is DateTime
        ? createdRaw
        : _parseChallengeDate(challenge['date']);
    Duration remaining = Duration.zero;
    double timerProgress = 0.0;
    if (deadline != null) {
      final now = DateTime.now();
      if (deadline.isAfter(now)) {
        remaining = deadline.difference(now);
      }
      var totalSeconds = created != null
          ? deadline.difference(created).inSeconds
          : 0;
      if (totalSeconds <= 0) {
        totalSeconds = math.max(remaining.inSeconds, 86400);
      }
      timerProgress = (remaining.inSeconds / totalSeconds).clamp(0.0, 1.0);
    }

    final bool isRecurring = (challenge['recurring'] == true) ||
        (challenge['oneTime'] == false && challenge['oneTime'] != null);

    if (isRecurring) {
      return _buildRecurringCard(context, created);
    }

    final cardKey = GlobalKey();
    final title = challenge['title'] ?? "You can't get 5.5 GPA";
    final bet = '${challenge['bet'] ?? '20'}';
    final gradientFg = challengeGradientColorsForChallenge(challenge);
    final gradientBg = _archiveBackgroundGradient(gradientFg);

    return _HeartRippleCardWrapper(
      margin: widget.margin,
      borderRadius: AppTokens.borderRadius24,
      builder: (triggerRipple) => Builder(
        builder: (ctx) => BouncyInkWell(
          borderRadius: AppTokens.borderRadius24,
          splashEnabled: false,
          onTap: widget.interactive && widget.onOpenDetail != null
              ? () {
                  HapticService.instance.selectionClick();
                  widget.onOpenDetail!(ctx);
                }
              : () {},
          child: Container(
            key: cardKey,
            decoration: BoxDecoration(
              borderRadius: AppTokens.borderRadius24,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientBg,
              ),
              boxShadow: _showArchiveList
                  ? null
                  : [
                      BoxShadow(
                        color: gradientFg[1].withValues(alpha: 0.24),
                        blurRadius: 14,
                        spreadRadius: -3,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: ClipRRect(
              borderRadius: AppTokens.borderRadius24,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.14),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.14),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      14.w(context),
                      14.h(context),
                      12.w(context),
                      12.h(context),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: 2.h(context)),
                          child: _buildGradientOneShotDonutTimer(
                            context,
                            challenge,
                            timerProgress.clamp(0.0, 1.0),
                            remaining,
                            Color.lerp(gradientFg[0], gradientFg[1], 0.5)!,
                            suppressShadows: _showArchiveList,
                            arcTextOverride: _showArchiveList
                                ? (archiveChallengeSucceeded(challenge)
                                    ? AppLocalizations.of(context)
                                        .archiveSucceeded
                                    : AppLocalizations.of(context)
                                        .archiveFailed)
                                : null,
                          ),
                        ),
                        SizedBox(width: 12.w(context)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: _buildChallengeCardCollapsedTitle(
                                      context,
                                      title,
                                      gradientFg,
                                      suppressTextShadow: _showArchiveList,
                                    ),
                                  ),
                                  _ChallengeFavoriteButtonWidget(
                                    isFavorite: isFavorite,
                                    lightOnDark: true,
                                    onToggle: _onFavoriteToggle,
                                    cardKey: cardKey,
                                    onRippleTrigger: triggerRipple,
                                  ),
                                ],
                              ),
                              SizedBox(height: 10.h(context)),
                              _buildGradientMetaDataRow(
                                context,
                                challenge,
                                bet,
                                drawAvatarShadows: !_showArchiveList,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _initialForJudgeName(dynamic name) {
    if (name is! String || name.isEmpty) return '?';
    return name[0].toUpperCase();
  }

  /// Актуальный ник/аватар «я» и совпадение с друзьями из [UsersData].
  Map<String, dynamic> _mergeJudgeWithUsersData(Map<String, dynamic> judge) {
    return UsersData.mergeJudgeWithLiveProfile(judge);
  }

  Widget _buildJudgeAvatarCircle(
    BuildContext context,
    Map<String, dynamic> judge,
    double diameter, {
    bool drawShadow = true,
  }) {
    final merged = _mergeJudgeWithUsersData(judge);
    final avatarPath = merged['avatar'] as String?;
    final photoUrl = (merged['photoUrl'] as String?)?.trim();
    final bg = FriendsData.avatarColor(merged);
    final name = merged['name'];
    final letter = _initialForJudgeName(name);

    if (photoUrl != null && photoUrl.isNotEmpty) {
      return Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: drawShadow
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.network(
          photoUrl,
          fit: BoxFit.cover,
          width: diameter,
          height: diameter,
          errorBuilder: (_, __, ___) => Container(
            color: bg,
            alignment: Alignment.center,
            child: Text(
              letter,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: diameter * 0.38,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        boxShadow: drawShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
        image: avatarPath != null
            ? DecorationImage(
                image: AssetImage(avatarPath),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: avatarPath == null
          ? Center(
              child: Text(
                letter,
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontSize: diameter * 0.38,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildChallengeJudgesAvatarStack(
    BuildContext context,
    Map<String, dynamic> challenge, {
    bool drawAvatarShadows = true,
  }) {
    final judgesRaw = challenge['judges'] as List? ?? [];
    final judges = <Map<String, dynamic>>[];
    for (final e in judgesRaw) {
      if (e is Map<String, dynamic> && e['name'] != null) judges.add(e);
    }
    final size = 24.w(context);
    final overlap = 11.w(context);

    if (judges.isEmpty) {
      return Text(
        '—',
        style: TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: 13.sp(context),
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.55),
        ),
      );
    }

    final n = judges.length > 5 ? 5 : judges.length;
    final width = size + (n - 1) * (size - overlap);
    return SizedBox(
      height: size,
      width: width,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (int i = 0; i < n; i++)
            Positioned(
              left: i * (size - overlap),
              child: _buildJudgeAvatarCircle(
                context,
                judges[i],
                size,
                drawShadow: drawAvatarShadows,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChallengeBetPill(BuildContext context, String bet) {
    return AuraAmountLabel.stake(
      bet,
      textStyle: TextStyle(
        fontFamily: 'Moscow Sans',
        fontSize: 16.sp(context),
        fontWeight: FontWeight.w800,
        color: Colors.white,
        letterSpacing: -0.3,
      ),
    );
  }

  bool _challengeIsRecurring(Map<String, dynamic> challenge) {
    return (challenge['recurring'] == true) ||
        (challenge['oneTime'] == false && challenge['oneTime'] != null);
  }

  String _formatMetaOneTimeDate(Map<String, dynamic> challenge) {
    final d =
        _challengeEndDate(challenge) ?? _parseChallengeDate(challenge['date']);
    if (d == null) return '--.--.----';
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    return '$dd.$mm.$yyyy';
  }

  String _formatMetaRecurringEvery(Map<String, dynamic> challenge) {
    final every = (challenge['every'] as String? ?? 'day').toLowerCase().trim();
    switch (every) {
      case 'day':
        return 'Every day';
      case 'week':
        return 'Every week';
      case 'month':
        return 'Every month';
      case 'year':
        return 'Every year';
      case 'monday':
        return 'Every Mon';
      case 'tuesday':
        return 'Every Tue';
      case 'wednesday':
        return 'Every Wed';
      case 'thursday':
        return 'Every Thu';
      case 'friday':
        return 'Every Fri';
      case 'saturday':
        return 'Every Sat';
      case 'sunday':
        return 'Every Sun';
      default:
        return 'Every day';
    }
  }

  /// Судьи, тип (Recurring / One time) и ставка в одной строке (ставка справа, под кнопкой избранного).
  Widget _buildGradientMetaDataRow(
    BuildContext context,
    Map<String, dynamic> challenge,
    String bet, {
    bool drawAvatarShadows = true,
  }) {
    final isRecurring = _challengeIsRecurring(challenge);
    final centerLabel = isRecurring
        ? _formatMetaRecurringEvery(challenge)
        : _formatMetaOneTimeDate(challenge);
    final statusStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: 15.0.sp(context),
      fontWeight: isRecurring ? FontWeight.w600 : FontWeight.w700,
      color: Colors.white.withValues(alpha: 0.92),
      letterSpacing: isRecurring ? 0.0 : 0.15,
    );
    // Как у [_ChallengeFavoriteButtonWidget]: кнопка 36.w, иконка 20.w — правый край SVG
    // на  (36−20)/2  левее правого края кнопки; ставку сдвигаем так же.
    final heartIconRightInset = (36.w(context) - 20.w(context)) / 2;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: _buildChallengeJudgesAvatarStack(
              context,
              challenge,
              drawAvatarShadows: drawAvatarShadows,
            ),
          ),
        ),
        SizedBox(width: 8.w(context)),
        Expanded(
          child: Align(
            alignment: Alignment.center,
            child: SizedBox(
              width: 114.w(context),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  centerLabel,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.visible,
                  style: statusStyle,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 8.w(context)),
        Padding(
          padding: EdgeInsets.only(right: heartIconRightInset),
          child: _buildChallengeBetPill(context, bet),
        ),
      ],
    );
  }

  /// Сокращённый заголовок на карточке: одна строка, справа плавный переход в градиент фона.
  Widget _buildChallengeCardCollapsedTitle(
    BuildContext context,
    String title,
    List<Color> gradient, {
    bool suppressTextShadow = false,
  }) {
    final style = TextStyle(
      fontFamily: 'Moscow Sans',
      fontWeight: FontWeight.w800,
      fontSize: 17.sp(context),
      height: 1.2,
      color: Colors.white,
      letterSpacing: -0.2,
      shadows: suppressTextShadow
          ? null
          : [
              Shadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
    );
    final fadeEnd =
        Color.lerp(gradient[0], gradient[1], 0.7)!.withValues(alpha: 0);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (Rect bounds) {
        return LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.white,
            Colors.white,
            fadeEnd,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(bounds);
      },
      child: Text(
        title,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.clip,
        style: style,
      ),
    );
  }

  /// Кольцо reload + текст по дуге + эмодзи в центре.
  Widget _buildGradientOneShotDonutTimer(
    BuildContext context,
    Map<String, dynamic> challenge,
    double progress,
    Duration remaining,
    Color cardFillColor, {
    bool suppressShadows = false,

    /// В архиве — вместо подписи таймера по дуге (Succeeded / Failed).
    String? arcTextOverride,
  }) {
    final sz = 72.w(context);
    final timerCircleColor = cardFillColor.withValues(alpha: 0.30);
    final arcText = arcTextOverride ?? _formatCountdownArcLabel(remaining);
    final arcFontSize = arcTextOverride != null
        ? 8.5.sp(context)
        : (arcText.length > 26 ? 7.5.sp(context) : 8.5.sp(context));
    final arcTextColor = Colors.white.withValues(alpha: 0.92);
    return SizedBox(
      width: sz,
      height: sz,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          CustomPaint(
            size: Size(sz, sz),
            painter: _ChallengeReloadTimerPainter(
              progress: progress,
              trackColor: timerCircleColor,
              progressColor: cardFillColor.withValues(alpha: 0.6),
              unfilledInnerShadowColor: timerCircleColor,
              drawRingShadow: !suppressShadows,
            ),
          ),
          CustomPaint(
            size: Size(sz, sz),
            painter: _ChallengeArcTextPainter(
              text: arcText,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: arcFontSize,
                fontWeight: FontWeight.w700,
                color: arcTextColor,
                shadows: suppressShadows
                    ? null
                    : [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              EmojiGlyph(
                challengeEmojiFor(challenge),
                fontSize: 22.sp(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Recurring: замкнутое кольцо + эмодзи в центре.
  Widget _buildGradientRecurringDonutTimer(
    BuildContext context,
    Map<String, dynamic> challenge,
    double progress,
    String arcLabel,
    Color cardFillColor, {
    bool suppressShadows = false,

    /// В архиве — вместо подписи таймера по дуге (Succeeded / Failed).
    String? arcTextOverride,
  }) {
    final sz = 72.w(context);
    final timerCircleColor = cardFillColor.withValues(alpha: 0.10);
    final arcText = arcTextOverride ?? arcLabel;
    final arcFontSize = arcTextOverride != null
        ? 8.5.sp(context)
        : (arcText.length > 26 ? 7.5.sp(context) : 8.5.sp(context));
    final arcTextColor = Colors.white.withValues(alpha: 0.92);
    return SizedBox(
      width: sz,
      height: sz,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          CustomPaint(
            size: Size(sz, sz),
            painter: _ChallengeReloadTimerPainter(
              progress: progress,
              trackColor: timerCircleColor,
              progressColor: cardFillColor.withValues(alpha: 0.5),
              unfilledInnerShadowColor: timerCircleColor,
              drawRingShadow: !suppressShadows,
            ),
          ),
          CustomPaint(
            size: Size(sz, sz),
            painter: _ChallengeArcTextPainter(
              text: arcText,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: arcFontSize,
                fontWeight: FontWeight.w700,
                color: arcTextColor,
                shadows: suppressShadows
                    ? null
                    : [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              EmojiGlyph(
                challengeEmojiFor(challenge),
                fontSize: 22.sp(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecurringCard(
    BuildContext context,
    DateTime? created,
  ) {
    final challenge = widget.challenge;
    final isFavorite = challenge['isFavorite'] == true;
    final title = challenge['title'] as String? ?? "You can't get 5.5 GPA";
    final bet = challenge['bet'] ?? '20';
    final every = challenge['every'] as String? ?? 'day';
    final period = _periodFromEvery(every);
    final now = DateTime.now();
    final start = created ?? now;
    Duration sinceStart = now.difference(start);
    if (sinceStart.isNegative) sinceStart = Duration.zero;
    final periodSeconds = period.inSeconds.clamp(1, 1 << 31);
    final cycles = sinceStart.inSeconds ~/ periodSeconds;
    final cycleStart = start.add(Duration(seconds: cycles * periodSeconds));
    final nextProofAt = cycleStart.add(period);
    final remainingToNext =
        nextProofAt.isAfter(now) ? nextProofAt.difference(now) : Duration.zero;
    final nextProofProgress =
        (remainingToNext.inSeconds / periodSeconds).clamp(0.0, 1.0);
    final arcLabel = _formatCountdownArcLabel(remainingToNext);

    final cardKey = GlobalKey();
    final gradientFg = challengeGradientColorsForChallenge(challenge);
    final gradientBg = _archiveBackgroundGradient(gradientFg);

    return _HeartRippleCardWrapper(
      margin: widget.margin,
      borderRadius: AppTokens.borderRadius24,
      builder: (triggerRipple) => Builder(
        builder: (ctx) => BouncyInkWell(
          borderRadius: AppTokens.borderRadius24,
          splashEnabled: false,
          onTap: widget.interactive && widget.onOpenDetail != null
              ? () {
                  HapticService.instance.selectionClick();
                  widget.onOpenDetail!(ctx);
                }
              : () {},
          child: Container(
            key: cardKey,
            decoration: BoxDecoration(
              borderRadius: AppTokens.borderRadius24,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientBg,
              ),
              boxShadow: _showArchiveList
                  ? null
                  : [
                      BoxShadow(
                        color: gradientFg[1].withValues(alpha: 0.24),
                        blurRadius: 14,
                        spreadRadius: -3,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: ClipRRect(
              borderRadius: AppTokens.borderRadius24,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.14),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.14),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      14.w(context),
                      14.h(context),
                      12.w(context),
                      12.h(context),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: 2.h(context)),
                          child: _buildGradientRecurringDonutTimer(
                            context,
                            challenge,
                            nextProofProgress.clamp(0.0, 1.0),
                            arcLabel,
                            Color.lerp(gradientFg[0], gradientFg[1], 0.5)!,
                            suppressShadows: _showArchiveList,
                            arcTextOverride: _showArchiveList
                                ? (archiveChallengeSucceeded(challenge)
                                    ? AppLocalizations.of(context)
                                        .archiveSucceeded
                                    : AppLocalizations.of(context)
                                        .archiveFailed)
                                : null,
                          ),
                        ),
                        SizedBox(width: 12.w(context)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: _buildChallengeCardCollapsedTitle(
                                      context,
                                      title,
                                      gradientFg,
                                      suppressTextShadow: _showArchiveList,
                                    ),
                                  ),
                                  _ChallengeFavoriteButtonWidget(
                                    isFavorite: isFavorite,
                                    lightOnDark: true,
                                    onToggle: _onFavoriteToggle,
                                    cardKey: cardKey,
                                    onRippleTrigger: triggerRipple,
                                  ),
                                ],
                              ),
                              SizedBox(height: 10.h(context)),
                              _buildGradientMetaDataRow(
                                context,
                                challenge,
                                '$bet',
                                drawAvatarShadows: !_showArchiveList,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Подпись по дуге таймера: `2d. 22h 47min. 30s.`
String _formatCountdownArcLabel(Duration d) {
  if (d.inSeconds <= 0) return '0s.';
  var sec = d.inSeconds;
  final days = sec ~/ 86400;
  sec %= 86400;
  final hours = sec ~/ 3600;
  sec %= 3600;
  final mins = sec ~/ 60;
  final secs = sec % 60;

  final parts = <String>[];
  if (days > 0) parts.add('${days}d.');
  if (hours > 0 || days > 0) parts.add('${hours}h');
  if (mins > 0 || hours > 0 || days > 0) parts.add('${mins}min.');
  parts.add('${secs}s.');
  return parts.join(' ');
}
class _ChallengeReloadTimerPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final Color unfilledInnerShadowColor;
  final bool drawRingShadow;

  static const double _strokeWidth = 15.0;

  _ChallengeReloadTimerPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.unfilledInnerShadowColor,
    this.drawRingShadow = false,
  });

  /// Тень под дугой заливки (цвет карточки).
  void _drawProgressOuterGlow(
    Canvas canvas,
    Rect rect,
    double startAngle,
    double sweep,
  ) {
    if (!drawRingShadow || sweep <= 0.002) return;
    canvas.save();
    canvas.translate(0, 3.5);
    canvas.drawArc(
      rect,
      startAngle,
      sweep,
      false,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth + 3
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.restore();
  }

  /// Лёгкая внутренняя тень по незаполненной части кольца.
  void _drawUnfilledInnerShadow(
    Canvas canvas,
    Rect rect,
    double startAngle,
    double sweep,
  ) {
    if (!drawRingShadow || sweep <= 0.002) return;
    final center = rect.center;
    final baseRadius = rect.width / 2;
    final halfStroke = _strokeWidth / 2;

    // Тень "с внешнего края внутрь" незаполненного трека.
    final outerEdgeRect = Rect.fromCircle(
      center: center,
      radius: baseRadius + halfStroke - 1.2,
    );
    canvas.drawArc(
      outerEdgeRect,
      startAngle,
      sweep,
      false,
      Paint()
        ..color = unfilledInnerShadowColor.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.butt
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Тень "с внутреннего края внутрь" незаполненного трека.
    final innerEdgeRect = Rect.fromCircle(
      center: center,
      radius: baseRadius - halfStroke + 1.2,
    );
    canvas.drawArc(
      innerEdgeRect,
      startAngle,
      sweep,
      false,
      Paint()
        ..color = unfilledInnerShadowColor.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.butt
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - _strokeWidth / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    const startAngle = -math.pi / 2;
    const totalSweep = 2 * math.pi;

    canvas.drawArc(
      rect,
      startAngle,
      totalSweep,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    final p = progress.clamp(0.0, 1.0);
    final unfilledSweep = totalSweep * (1.0 - p);
    if (unfilledSweep > 0.002) {
      _drawUnfilledInnerShadow(canvas, rect, startAngle, unfilledSweep);
    }
    if (p > 0.005) {
      final progressStart = startAngle + totalSweep * (1.0 - p);
      final sweep = totalSweep * p;
      if (sweep > 0.002) {
        _drawProgressOuterGlow(canvas, rect, progressStart, sweep);
        canvas.drawArc(
          rect,
          progressStart,
          sweep,
          false,
          Paint()
            ..color = progressColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = _strokeWidth
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChallengeReloadTimerPainter old) =>
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.progressColor != progressColor ||
      old.unfilledInnerShadowColor != unfilledInnerShadowColor ||
      old.drawRingShadow != drawRingShadow;
}

/// Рисует текст по дуге окружности с тем же радиусом и углом, что и кольцо таймера.
class _ChallengeArcTextPainter extends CustomPainter {
  final String text;
  final TextStyle style;

  _ChallengeArcTextPainter({
    required this.text,
    required this.style,
  });

  static const _strokeWidth = 14.0;
  static const _textRadiusFactor = 1;

  @override
  void paint(Canvas canvas, Size size) {
    if (text.isEmpty) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2 - _strokeWidth / 2) * _textRadiusFactor;
    const startAngle = -math.pi / 2;
    const totalSweep = 2 * math.pi;

    final n = text.length;
    if (n <= 0) return;

    const lowerHalfStart = 0.25;
    const lowerHalfSpan = 0.50;
    final textStartAngle =
        startAngle + totalSweep * lowerHalfStart + math.pi / 90;
    final textSweepAngle = totalSweep * lowerHalfSpan;

    final reversed = text.split('').reversed.toList();
    for (int i = 0; i < n; i++) {
      final char = reversed[i];
      final t = (i + 0.5) / n;
      final angle = textStartAngle + t * textSweepAngle;

      final dx = center.dx + radius * math.cos(angle);
      final dy = center.dy + radius * math.sin(angle);

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(angle - math.pi / 2);
      final charPainter = TextPainter(
        text: TextSpan(text: char, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      charPainter.paint(
        canvas,
        Offset(-charPainter.width / 2, -charPainter.height / 2),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ChallengeArcTextPainter oldDelegate) =>
      oldDelegate.text != text || oldDelegate.style != style;
}

// ─────────────────────────── Heart Ripple ───────────────────────────

/// Красивая многослойная волна от правого верхнего угла карточки (белая).
///
/// Три слоя:
///  1. Soft bloom — радиальный градиент, быстро нарастает и угасает
///  2. Leading ring — яркое чёткое кольцо на фронте волны
///  3. Trail ring — второе кольцо с отставанием 18 % (эхо)
class _HeartRipplePainter extends CustomPainter {
  final double progress; // 0..1 (из CurvedAnimation с easeOut)
  final Offset origin; // normalised (0..1, 0..1)

  static const Color _rippleColor = Color(0xFFFFFFFF);

  _HeartRipplePainter({required this.progress, required this.origin});

  static double _maxRadius(Size size, Offset center) {
    final corners = [
      Offset(0, 0),
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    return corners.map((c) => (c - center).distance).reduce(math.max);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final center = Offset(origin.dx * size.width, origin.dy * size.height);
    final maxR = _maxRadius(size, center);

    // Одна плавная волна (волновой фронт + заполнение)
    // Она растет от начала до конца
    final currentRadius = maxR * progress;

    // Прозрачность: плавно нарастает до 0.4 прогресса, потом плавно затухает
    final opacityFactor =
        (progress < 0.3 ? (progress / 0.3) : (1.0 - (progress - 0.3) / 0.7))
            .clamp(0.0, 1.0);

    final baseOpacity = 0.18 * opacityFactor;

    // Рисуем мягкое "ядро" волны
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          _rippleColor.withValues(alpha: baseOpacity),
          _rippleColor.withValues(alpha: baseOpacity * 0.4),
          _rippleColor.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.7, 1.0],
      ).createShader(Rect.fromCircle(
          center: center, radius: currentRadius.clamp(0.1, double.infinity)))
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, currentRadius, paint);

    // И тонкий мягкий ободок волны для выразительности
    final ringPaint = Paint()
      ..color = _rippleColor.withValues(alpha: baseOpacity * 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0);

    canvas.drawCircle(center, currentRadius, ringPaint);
  }

  @override
  bool shouldRepaint(_HeartRipplePainter old) =>
      old.progress != progress || old.origin != origin;
}

/// Обёртка карточки с волновой анимацией при нажатии сердца.
/// [builder] получает функцию `triggerRipple(Offset normalizedOrigin)`,
/// которую нужно вызвать с нормализованными координатами (0..1) точки старта.
class _HeartRippleCardWrapper extends StatefulWidget {
  /// builder получает колбэк [triggerRipple], принимающий нормализованный
  /// Offset центра сердца внутри карточки.
  final Widget Function(void Function(Offset) triggerRipple) builder;
  final EdgeInsetsGeometry margin;
  final BorderRadius borderRadius;

  const _HeartRippleCardWrapper({
    required this.builder,
    required this.margin,
    required this.borderRadius,
  });

  @override
  State<_HeartRippleCardWrapper> createState() =>
      _HeartRippleCardWrapperState();
}

class _HeartRippleCardWrapperState extends State<_HeartRippleCardWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rippleCtrl;
  late final Animation<double> _rippleAnim;
  // Линейная анимация — кривую даёт сам Painter через формулу opacity
  Offset _rippleOrigin = const Offset(0.88, 0.15); // fallback

  @override
  void initState() {
    super.initState();
    _rippleCtrl = AnimationController(
      vsync: this,
      // Длинная продолжительность для плавности "нарастания и затухания"
      duration: const Duration(milliseconds: 1200),
    );
    _rippleAnim = CurvedAnimation(
      parent: _rippleCtrl,
      curve: Curves.easeInOutSine,
    );
  }

  @override
  void dispose() {
    _rippleCtrl.dispose();
    super.dispose();
  }

  void _triggerRipple(Offset normalizedOrigin) {
    _rippleOrigin = normalizedOrigin;
    _rippleCtrl.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: widget.margin,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          widget.builder(_triggerRipple),
          Positioned.fill(
            child: ClipRRect(
              borderRadius: widget.borderRadius,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _rippleAnim,
                  builder: (context, _) => CustomPaint(
                    painter: _HeartRipplePainter(
                      progress: _rippleAnim.value,
                      origin: _rippleOrigin,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Кнопка-сердце. При добавлении в избранное вычисляет свой центр
/// относительно [cardKey] и запускает волну ровно оттуда.
class _ChallengeFavoriteButtonWidget extends StatelessWidget {
  final bool isFavorite;
  final ValueChanged<bool> onToggle;

  /// Чтобы найти позицию кнопки внутри карточки.
  final GlobalKey cardKey;
  final void Function(Offset)? onRippleTrigger;

  const _ChallengeFavoriteButtonWidget({
    required this.isFavorite,
    required this.onToggle,
    required this.cardKey,
    this.onRippleTrigger,
    this.lightOnDark = false,
  });

  /// Светлые иконки на тёмном градиенте карточки.
  final bool lightOnDark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final iconPath = isFavorite ? AppIcons.heart : AppIcons.heartLight;
    final color = isFavorite
        ? Colors.white
        : (lightOnDark
            ? Colors.white.withValues(alpha: 0.92)
            : c.iconSecondary);

    return ScaleOnTap(
      onTap: () {
        if (!isFavorite && onRippleTrigger != null) {
          // Вычисляем нормализованную позицию центра кнопки внутри карточки
          try {
            final btnBox = context.findRenderObject() as RenderBox?;
            final cardBox =
                cardKey.currentContext?.findRenderObject() as RenderBox?;
            if (btnBox != null && cardBox != null) {
              final btnCenter = btnBox.size.center(Offset.zero);
              final globalCenter = btnBox.localToGlobal(btnCenter);
              final cardTopLeft = cardBox.localToGlobal(Offset.zero);
              final local = globalCenter - cardTopLeft;
              final norm = Offset(
                (local.dx / cardBox.size.width).clamp(0.0, 1.0),
                (local.dy / cardBox.size.height).clamp(0.0, 1.0),
              );
              onRippleTrigger!(norm);
            } else {
              onRippleTrigger!(const Offset(0.88, 0.15));
            }
          } catch (_) {
            onRippleTrigger!(const Offset(0.88, 0.15));
          }
        }
        onToggle(!isFavorite);
      },
      child: SizedBox(
        width: 36.w(context),
        height: 36.h(context),
        child: Center(
          child: AppSvgIcon(
            path: iconPath,
            size: 20.w(context),
            color: color,
          ),
        ),
      ),
    );
  }
}
