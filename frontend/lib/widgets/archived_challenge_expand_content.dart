import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/challenge_archive_status.dart';
import 'package:brian_app/utils/challenge_judges.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/challenge_narrative_lines.dart';
import 'package:brian_app/widgets/expand_page_route.dart';
import 'package:brian_app/widgets/judges_block.dart';
import 'package:brian_app/data/friends_data.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/screens/friend_chat_screen.dart';
import 'package:brian_app/utils/aura_currency.dart';

/// Градиентная зона: крупный призрак, статус, сумма.
class ArchivedChallengeHeaderHero extends StatelessWidget {
  const ArchivedChallengeHeaderHero({
    super.key,
    required this.challenge,
    required this.succeeded,
  });

  final Map<String, dynamic> challenge;
  final bool succeeded;

  @override
  Widget build(BuildContext context) {
    final ghostH = Responsive.ghostHeroHeight(context);
    final amountStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: 24.sp(context),
      fontWeight: FontWeight.w700,
      color: Colors.white.withValues(alpha: 0.95),
      letterSpacing: 0.3,
    );

    Widget ghostImage() {
      final base = Image.asset(
        'assets/images/ghost.png',
        height: ghostH,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(
          Icons.sentiment_neutral_rounded,
          size: 96.sp(context),
          color: Colors.white.withValues(alpha: 0.9),
        ),
      );
      if (succeeded) return base;
      return Image.asset(
        'assets/images/dead_ghost.png',
        height: ghostH,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            0.35,
            0.35,
            0.35,
            0,
            40,
            0.25,
            0.25,
            0.25,
            0,
            0,
            0.25,
            0.25,
            0.25,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
          ]),
          child: base,
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTokens.spacing20,
        28.h(context),
        AppTokens.spacing20,
        0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ghostImage(),
          SizedBox(height: 14.h(context)),
          Text(
            succeeded ? 'Great success!' : 'Not this time',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 28.sp(context),
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.15,
            ),
          ),
          SizedBox(height: 8.h(context)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                succeeded ? '+' : '-',
                style: amountStyle,
              ),
              AuraAmountLabel.stake(
                challenge['bet'] ?? 20,
                iconSize: 22.sp(context),
                gap: 6.w(context),
                textStyle: amountStyle,
              ),
            ],
          ),
          SizedBox(height: 12.h(context)),
        ],
      ),
    );
  }
}

/// Белая панель: даты, вердикт судей (как при выборе), нарратив, кнопка.
class ArchivedChallengeExpandBody extends StatelessWidget {
  const ArchivedChallengeExpandBody({
    super.key,
    required this.challenge,
    required this.succeeded,
    this.friendChatUnderlayNotifier,
  });

  final Map<String, dynamic> challenge;
  final bool succeeded;

  /// Сдвиг подложки [MainNavigation] при свайпе чата (как в списке друзей).
  final ValueNotifier<double>? friendChatUnderlayNotifier;

  static const _pillRadius = 18.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent =
        succeeded ? const Color(0xFF12B981) : const Color(0xFFE53935);
    final dateLine = challengeArchivedDateRangeLine(challenge);
    final slots = normalizeJudgesToSlots(challenge['judges']);
    final judges = <Map<String, dynamic>>[];
    for (final e in slots) {
      if (e != null) judges.add(e);
    }

    final mainContent = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(_pillRadius),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 18.w(context),
              vertical: 14.h(context),
            ),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                dateLine,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontSize: 20.sp(context),
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: 22.h(context)),
        Text(
          'Verdict by',
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 12.sp(context),
            fontWeight: FontWeight.w600,
            color: c.textTertiary,
            letterSpacing: 0.4,
          ),
        ),
        SizedBox(height: 12.h(context)),
        _ArchivedJudgesPickerRow(
          judges: judges,
          friendChatUnderlayNotifier: friendChatUnderlayNotifier,
        ),
        SizedBox(height: 45.h(context)),
        ChallengeNarrativeLines(challenge: challenge, c: c),
        SizedBox(height: 20.h(context)),
      ],
    );

    final footer = SafeArea(
      top: false,
      minimum: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.only(top: 16.h(context)),
        child: SizedBox(
          width: double.infinity,
          height: 52.h(context),
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).maybePop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: c.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
            ),
            child: Text(
              'I\'ll try my best next time',
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 16.sp(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );

    // Оценка высоты футера: при flex 1:1 на низком экране слот тела может быть
    // меньше футера — Column с Expanded переполняется; тогда один скролл на всё.
    final minFooterHeight = MediaQuery.viewPaddingOf(context).bottom +
        16.h(context) +
        52.h(context) +
        8;

    // Вся высота белой зоны родителя; контент натурального размера (без FittedBox).
    // Скролл только если текст не влезает на очень низком экране.
    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final useFullScroll = !h.isFinite || h < minFooterHeight + 64;

        if (useFullScroll) {
          return SingleChildScrollView(
            clipBehavior: Clip.none,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                mainContent,
                footer,
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                // Иначе BoxShadow у зелёной «таблетки» с датами клипается и выглядит как прямоугольник.
                clipBehavior: Clip.none,
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.zero,
                child: mainContent,
              ),
            ),
            footer,
          ],
        );
      },
    );
  }
}

/// Как [JudgesBlock]: тот же размер круга и подпись; тап — чат с другом.
class _ArchivedJudgesPickerRow extends StatelessWidget {
  const _ArchivedJudgesPickerRow({
    required this.judges,
    this.friendChatUnderlayNotifier,
  });

  final List<Map<String, dynamic>> judges;
  final ValueNotifier<double>? friendChatUnderlayNotifier;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (judges.isEmpty) {
      return Text(
        '—',
        style: TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: 15.sp(context),
          fontWeight: FontWeight.w600,
          color: c.textHint,
        ),
      );
    }

    return Wrap(
      spacing: 10.w(context),
      runSpacing: 10.h(context),
      alignment: WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.start,
      children: [
        for (final judge in judges)
          _ArchivedJudgePickerTile(
            judge: judge,
            friendChatUnderlayNotifier: friendChatUnderlayNotifier,
          ),
      ],
    );
  }
}

class _ArchivedJudgePickerTile extends StatefulWidget {
  const _ArchivedJudgePickerTile({
    required this.judge,
    this.friendChatUnderlayNotifier,
  });

  final Map<String, dynamic> judge;
  final ValueNotifier<double>? friendChatUnderlayNotifier;

  @override
  State<_ArchivedJudgePickerTile> createState() =>
      _ArchivedJudgePickerTileState();
}

class _ArchivedJudgePickerTileState extends State<_ArchivedJudgePickerTile>
    with SingleTickerProviderStateMixin {
  /// Как [CircleButton] / [BouncyTapStyle]: плавное сжатие и возврат.
  late final AnimationController _tapController;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _tapController = AnimationController(
      vsync: this,
      duration: AppTokens.tapFeedback,
    );
    _scale = BouncyTapStyle.scaleAnimation(
      _tapController,
      minScale: BouncyTapStyle.compactMinScale,
    );
  }

  @override
  void dispose() {
    _tapController.dispose();
    super.dispose();
  }

  void _openChat() {
    final name = widget.judge['name'] as String? ?? '';
    if (name.isEmpty) return;
    final merged = UsersData.mergeJudgeWithLiveProfile(
      Map<String, dynamic>.from(widget.judge),
    );
    openSlidePage(
      context,
      page: SizedBox.expand(
        child: FriendChatScreenContent(
          friendName: name,
          friendUid: merged['uid'] as String?,
          friendProfile: merged,
          underlayOffsetNotifier: widget.friendChatUnderlayNotifier,
          // Как со списка друзей: не перекрывать весь экран непрозрачным слоем — иначе не видно свайп.
          edgeToEdgeBackground: false,
        ),
      ),
    );
  }

  void _onAvatarTap() {
    final name = widget.judge['name'] as String? ?? '';
    if (name.isEmpty || _tapController.isAnimating) return;
    _openChat();
    _tapController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = widget.judge['name'] as String? ?? '';
    final row = UsersData.mergeJudgeWithLiveProfile(
      Map<String, dynamic>.from(widget.judge),
    );

    final circle = FriendsData.avatarCircle(
      context,
      row: row,
      diameter: kJudgesBlockCircleDp.w(context),
      border: null,
    );

    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _onAvatarTap,
              child: ScaleTransition(
                scale: _scale,
                alignment: Alignment.center,
                child: circle,
              ),
            ),
            SizedBox(height: 6.h(context)),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: name.isEmpty ? null : _openChat,
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: kJudgesBlockLabelWidthDp.w(context),
                  child: Text(
                    name,
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 11.sp(context),
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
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
