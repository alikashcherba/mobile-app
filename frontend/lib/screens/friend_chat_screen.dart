import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/widgets/expand_page_route.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/widgets/chat_input_bar.dart';
import 'package:brian_app/widgets/chat_input_dock.dart';
import 'package:brian_app/screens/notifications_screen.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/data/friends_data.dart';
import 'package:brian_app/data/users_data.dart';

class FriendChatScreenContent extends StatefulWidget {
  final String friendName;
  /// Снимок строки из [UsersData.list] (имя, [photoUrl], [avatarColor], [uid]).
  final Map<String, dynamic>? friendProfile;
  final String? friendUid;
  final ValueNotifier<double>? underlayOffsetNotifier;

  /// Непрозрачный фон на весь экран (в т.ч. под статус-баром), если маршрут поверх полупрозрачного слоя.
  final bool edgeToEdgeBackground;

  const FriendChatScreenContent({
    super.key,
    required this.friendName,
    this.friendProfile,
    this.friendUid,
    this.underlayOffsetNotifier,
    this.edgeToEdgeBackground = false,
  });

  @override
  State<FriendChatScreenContent> createState() =>
      _FriendChatScreenContentState();
}

class _FriendChatScreenContentState extends State<FriendChatScreenContent>
    with TickerProviderStateMixin {
  Map<String, dynamic> _resolvedFriend() {
    return FriendsData.resolvePeerRow(
      displayName: widget.friendName,
      uid: widget.friendUid,
      snapshot: widget.friendProfile,
    );
  }

  final TextEditingController _textController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  bool _showAttachMenu = false;
  int _inputLineCount = 1;

  /// Смещение экрана вправо при свайпе (следует за пальцем).
  double _slideOffset = 0.0;
  static const _swipeBackThreshold = 80.0;

  AnimationController? _swipeAnimationController;
  Animation<double>? _swipeAnimation;
  VoidCallback? _swipeAnimationListener;
  bool _swipeExiting = false;

  AnimationController? _attachController;
  Animation<double>? _attachT;
  bool _isAttachMenuVisible = false;

  void _ensureAttachAnimation() {
    if (_attachController != null) return;
    _attachController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _attachT = CurvedAnimation(
      parent: _attachController!,
      curve: Curves.easeOutCubic,
    );
    _attachController!.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && _isAttachMenuVisible) {
        setState(() {
          _isAttachMenuVisible = false;
        });
      }
    });
  }

  // #region agent log
  void _agentDebugLog({
    required String message,
    required String location,
    required String hypothesisId,
    required String runId,
    Map<String, dynamic>? data,
  }) {
    try {
      final logEntry = <String, dynamic>{
        'sessionId': 'd13810',
        'id': 'log_${DateTime.now().microsecondsSinceEpoch}',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'location': location,
        'message': message,
        'data': data ?? const <String, dynamic>{},
        'runId': runId,
        'hypothesisId': hypothesisId,
      };
      final file = File('debug-d13810.log');
      file.writeAsStringSync(
        '${jsonEncode(logEntry)}\n',
        mode: FileMode.append,
        flush: true,
      );
    } catch (_) {
      // Ignore logging errors
    }
  }
  // #endregion

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _ensureSwipeAnimationController() {
    if (_swipeAnimationController != null) return;
    _swipeAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  void _runSwipeEndAnimation(bool exit) {
    _ensureSwipeAnimationController();
    final width = MediaQuery.sizeOf(context).width;
    final end = exit ? width : 0.0;
    _swipeExiting = exit;
    _swipeAnimation?.removeListener(_swipeAnimationListener!);
    _swipeAnimation?.removeStatusListener(_swipeAnimationStatusListener);
    _swipeAnimation = Tween<double>(begin: _slideOffset, end: end).animate(
      CurvedAnimation(
        parent: _swipeAnimationController!,
        curve: Curves.easeOutCubic,
      ),
    );
    _swipeAnimationListener = () {
      if (mounted) {
        setState(() => _slideOffset = _swipeAnimation!.value);
        _applyUnderlayOffset(_swipeAnimation!.value);
      }
    };
    _swipeAnimation!.addListener(_swipeAnimationListener!);
    _swipeAnimation!.addStatusListener(_swipeAnimationStatusListener);
    _swipeAnimationController!.forward(from: 0);
  }

  void _swipeAnimationStatusListener(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _swipeAnimation?.removeListener(_swipeAnimationListener!);
    _swipeAnimation?.removeStatusListener(_swipeAnimationStatusListener);
    if (_swipeExiting && mounted) {
      widget.underlayOffsetNotifier?.value = 0;
      _inputFocusNode.unfocus();
      HapticService.instance.selectionClick();
      Navigator.of(context).pop();
    } else if (mounted) {
      setState(() => _slideOffset = 0);
      _applyUnderlayOffset(0);
    }
  }

  void _applyUnderlayOffset(double slideOffset) {
    final notifier = widget.underlayOffsetNotifier;
    if (notifier == null || !mounted) return;
    final width = MediaQuery.sizeOf(context).width;
    notifier.value = -width / 3 + (slideOffset / width) * (width / 3);
  }

  @override
  void dispose() {
    final notifier = widget.underlayOffsetNotifier;
    if (notifier != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifier.value = 0;
      });
    }
    if (_swipeAnimationListener != null) {
      _swipeAnimation?.removeListener(_swipeAnimationListener!);
    }
    _swipeAnimation?.removeStatusListener(_swipeAnimationStatusListener);
    _swipeAnimationController?.dispose();
    _swipeAnimationController = null;
    _attachController?.dispose();
    _attachController = null;
    _attachT = null;
    _inputFocusNode.dispose();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _ensureAttachAnimation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final width = MediaQuery.sizeOf(context).width;
      widget.underlayOffsetNotifier?.value = -width / 3;
    });
  }

  void _openAttachMenu() {
    _ensureAttachAnimation();
    setState(() {
      _showAttachMenu = true;
      _isAttachMenuVisible = true;
    });
    _attachController!.forward(from: 0);
  }

  void _closeAttachMenu() {
    if (!_isAttachMenuVisible) return;
    setState(() {
      _showAttachMenu = false;
    });
    _attachController?.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final padding = MediaQuery.of(context).padding;
    final viewInsets = MediaQuery.of(context).viewInsets;
    final keyboardHeight = viewInsets.bottom;
    final bottomPad = keyboardHeight > 0 ? 8.0 : padding.bottom + 5.h(context);
    final ovalH = 60.0.h(context);
    final blurHeight = ovalH + bottomPad;
    const double headerHeight = 135;
    final fullHeight = MediaQuery.of(context).size.height;
    final mainBlockHeight =
        (fullHeight - headerHeight).clamp(blurHeight, double.infinity);

    // #region agent log
    _agentDebugLog(
      message: 'FriendChatScreen build layout metrics',
      location: 'friend_chat_screen.dart:35',
      hypothesisId: 'H1_H2_H3',
      runId: 'initial',
      data: {
        'keyboardHeight': keyboardHeight,
        'bottomPad': bottomPad,
        'messagesCount': _messages.length,
        'paddingBottom': padding.bottom,
      },
    );
    // #endregion
    return WillPopScope(
      onWillPop: () async {
        widget.underlayOffsetNotifier?.value = 0;
        _inputFocusNode.unfocus();
        return true;
      },
      child: SizedBox.expand(
        child: Material(
          color: Colors.transparent,
          child: _friendChatBody(
            context,
            c,
            viewInsets,
            keyboardHeight,
            bottomPad,
            ovalH,
            mainBlockHeight,
          ),
        ),
      ),
    );
  }

  Widget _friendChatBody(
    BuildContext context,
    AppColors c,
    EdgeInsets viewInsets,
    double keyboardHeight,
    double bottomPad,
    double ovalH,
    double mainBlockHeight,
  ) {
    final screenCornerRadius = _slideOffset > 0 ? AppTokens.radius24 : 0.0;
    return Stack(
      fit: StackFit.expand,
      children: [
        Transform.translate(
          offset: Offset(_slideOffset, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(screenCornerRadius),
            child: SizedBox.expand(
              child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(color: c.background),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  top: !widget.edgeToEdgeBackground,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ListenableBuilder(
                        listenable: UsersData.userProfileUiRevision,
                        builder: (context, _) {
                          final row = _resolvedFriend();
                          final display = (row['name'] as String?)?.trim();
                          final title = (display != null && display.isNotEmpty)
                              ? display
                              : (widget.friendName.isNotEmpty
                                  ? widget.friendName
                                  : 'Friend');
                          final peerPhoto = FriendsData.photoUrlFrom(row);
                          final peerColor = FriendsData.avatarColor(row);
                          return Column(
                            children: [
                              BrianTopBar(
                                centerPeerInTopBar: true,
                                leftWidget: CircleButton(
                                  svgPath: AppIcons.arrowLeftLight,
                                  onTap: (_) {
                                    widget.underlayOffsetNotifier?.value = 0;
                                    _inputFocusNode.unfocus();
                                    HapticService.instance.selectionClick();
                                    Navigator.of(context).pop();
                                  },
                                ),
                                userName: title,
                                peerPhotoUrl: peerPhoto,
                                peerAvatarColor: peerColor,
                                onProfileTap: (btnCtx) =>
                                    _showFriendProfile(btnCtx),
                                onNotificationTap: (btnCtx) {
                                  openExpandPage(btnCtx,
                                      title: 'Notifications',
                                      child: const NotificationsScreenContent());
                                },
                              ),
                              Expanded(
                                child: AnimatedMainBlock(
                                  margin: EdgeInsets.only(
                                    bottom: keyboardHeight + (ovalH / 2),
                                  ),
                                  child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: () {
                                  FocusScope.of(context).unfocus();
                                  if (_showAttachMenu) {
                                    _closeAttachMenu();
                                  }
                                },
                                onHorizontalDragStart: (_) {
                                  _swipeAnimationController?.stop();
                                  if (_swipeAnimationListener != null) {
                                    _swipeAnimation?.removeListener(
                                        _swipeAnimationListener!);
                                  }
                                  _swipeAnimation?.removeStatusListener(
                                      _swipeAnimationStatusListener);
                                },
                                onHorizontalDragUpdate: (details) {
                                  if (!mounted) return;
                                  final width =
                                      MediaQuery.sizeOf(context).width;
                                  setState(() {
                                    _slideOffset =
                                        (_slideOffset + details.delta.dx)
                                            .clamp(0.0, width);
                                  });
                                  _applyUnderlayOffset(_slideOffset);
                                },
                                onHorizontalDragEnd: (_) {
                                  if (_slideOffset > _swipeBackThreshold &&
                                      mounted) {
                                    _runSwipeEndAnimation(true);
                                  } else if (_slideOffset > 0 && mounted) {
                                    _runSwipeEndAnimation(false);
                                  }
                                },
                                child: _messages.isEmpty
                                    ? Center(
                                        child: Text(
                                          'Start a conversation!',
                                          style: TextStyle(
                                            fontFamily: 'Moscow Sans',
                                            color: c.textHint,
                                            fontSize: 16.sp(context),
                                          ),
                                        ),
                                      )
                                    : _buildMessages(c),
                                ),
                              ),
                            ),
                            ],
                          );
                        },
                      ),
                      // Нижняя тень: при открытии меню расширяется вверх
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: viewInsets.bottom,
                        child: IgnorePointer(
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey(_showAttachMenu),
                            tween: Tween<double>(
                              begin: _showAttachMenu ? 0 : mainBlockHeight,
                              end: _showAttachMenu ? mainBlockHeight : 0,
                            ),
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeInOutCubic,
                            builder: (context, shadowHeight, _) {
                              if (shadowHeight <= 0) {
                                return const SizedBox.shrink();
                              }
                              return SizedBox(
                                height: shadowHeight,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: [
                                        c.background,
                                        c.background.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: viewInsets.bottom,
                        child: _buildInputBar(c, bottomPad, ovalH),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
      ],
    );
  }

  /// Длительность голосового в формате m:ss (например 1:23).
  String _formatVoiceDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(1, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _simulateStatusDelivery() {
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        final last = _messages.isNotEmpty ? _messages.last : null;
        if (last != null &&
            last['isUser'] == true &&
            last['status'] == 'sent') {
          last['status'] = 'delivered';
        }
      });
    });
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        final last = _messages.isNotEmpty ? _messages.last : null;
        if (last != null &&
            last['isUser'] == true &&
            last['status'] == 'delivered') {
          last['status'] = 'read';
        }
      });
    });
  }

  String _formatMessageTime(DateTime sentAt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(sentAt.year, sentAt.month, sentAt.day);
    final h = sentAt.hour.toString().padLeft(2, '0');
    final m = sentAt.minute.toString().padLeft(2, '0');
    if (msgDay == today) {
      return '$h:$m';
    }
    final d = sentAt.day.toString().padLeft(2, '0');
    final mon = sentAt.month.toString().padLeft(2, '0');
    return '$d.$mon $h:$m';
  }

  Widget _buildAudioBubble(
      BuildContext context,
      AppColors c,
      bool isUser,
      Duration duration,
      DateTime sentAt,
      String status,
      bool isRead,
      bool isDelivered,
      double maxWidth) {
    final progress = 0.0; // мокап: не воспроизводится
    final playSize = 40.0.w(context);
    const gap = 12.0;
    final minTrack = 80.0.w(context);
    // Ограничиваем ширину трека, чтобы пузырь «обжимал» контент (hug), а не растягивался (expanded).
    final maxTrackContent = 140.0.w(context);
    final maxTrack =
        (maxWidth - playSize - gap).clamp(minTrack, maxTrackContent);
    final seconds = duration.inSeconds.clamp(1, 120);
    final t = seconds / 120.0;
    final trackWidth =
        (minTrack + (maxTrack - minTrack) * t).clamp(minTrack, maxTrack);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment:
              isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  // мокап: воспроизведение не реализовано
                  HapticService.instance.selectionClick();
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  alignment: Alignment.center,
                  child: AppSvgIcon(
                    path: AppIcons.play,
                    size: 28.w(context),
                    color: c.primary,
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w(context)),
            SizedBox(
              width: trackWidth,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4.h(context),
                  backgroundColor: c.borderSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(c.primary),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 6.h(context)),
        SizedBox(
          height: 15.h(context),
          child: Align(
            alignment: Alignment.bottomRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Длительность и время/статус прижаты к нижней границе строки.
                Text(
                  _formatVoiceDuration(duration),
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    color: c.textPrimary.withValues(alpha: 0.7),
                    fontSize: 11.sp(context),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(width: 12.w(context)),
                Text(
                  _formatMessageTime(sentAt),
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    color: isUser
                        ? c.textPrimary.withValues(alpha: 0.3)
                        : c.textPrimary.withValues(alpha: 0.6),
                    fontSize: 11.sp(context),
                  ),
                ),
                if (isUser) ...[
                  SizedBox(width: 6.w(context)),
                  Icon(
                    isDelivered ? Icons.done_all : Icons.done,
                    size: 14,
                    color: isRead
                        ? c.primary.withValues(alpha: 0.3)
                        : c.textPrimary.withValues(alpha: 0.3),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessages(AppColors c) {
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(
          20.w(context), 16.h(context), 20.w(context), 30.h(context)),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final msg = _messages[index];
        final isUser = msg['isUser'] == true;
        final sentAt = msg['sentAt'] as DateTime? ?? DateTime.now();
        final status = msg['status'] as String? ?? 'sent';
        final isRead = status == 'read';
        final isDelivered = status == 'delivered' || isRead;
        final isVoice = msg['type'] == 'voice';
        final duration = isVoice
            ? Duration(
                milliseconds:
                    (msg['durationMs'] as int? ?? 0).clamp(0, 86400000))
            : Duration.zero;

        if (index == _messages.length - 1) {
          _agentDebugLog(
            message: 'Building last message bubble',
            location: 'friend_chat_screen.dart:148',
            hypothesisId: 'H1_H4',
            runId: 'initial',
            data: {
              'index': index,
              'isUser': isUser,
            },
          );
        }
        return Align(
          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.70,
            ),
            decoration: BoxDecoration(
              color: isUser
                  ? Color.alphaBlend(
                      c.primary.withValues(alpha: 0.16),
                      c.surfaceNav90,
                    )
                  : c.surfaceNav90,
              borderRadius: BorderRadius.circular(18),
            ),
            child: isVoice
                ? IntrinsicWidth(
                    child: _buildAudioBubble(
                      context,
                      c,
                      isUser,
                      duration,
                      sentAt,
                      status,
                      isRead,
                      isDelivered,
                      MediaQuery.of(context).size.width * 0.70,
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final text = (msg['text'] ?? '') as String;
                      final textStyle = TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.textPrimary,
                        fontSize: 14.sp(context),
                      );
                      if (isUser) {
                        // Для исходящих сообщений: если одна строка и влезает вместе со временем и статусом — всё в одну строку.
                        final textPainter = TextPainter(
                          text: TextSpan(text: text, style: textStyle),
                          maxLines: 1,
                          textDirection: TextDirection.ltr,
                        )..layout(maxWidth: constraints.maxWidth);

                        final isSingleLine = !textPainter.didExceedMaxLines &&
                            textPainter.width <= constraints.maxWidth;

                        final timeText = _formatMessageTime(sentAt);
                        final timeStyle = TextStyle(
                          fontFamily: 'Moscow Sans',
                          color: c.textPrimary.withValues(alpha: 0.3),
                          fontSize: 11.sp(context),
                        );
                        final timePainter = TextPainter(
                          text: TextSpan(text: timeText, style: timeStyle),
                          maxLines: 1,
                          textDirection: TextDirection.ltr,
                        )..layout(maxWidth: constraints.maxWidth);

                        const iconWidth = 14.0;
                        const gapTextTime = 8.0;
                        const gapTimeIcon = 6.0;

                        final totalWidth = textPainter.width +
                            gapTextTime +
                            timePainter.width +
                            gapTimeIcon +
                            iconWidth;

                        final canInline =
                            isSingleLine && totalWidth <= constraints.maxWidth;

                        if (canInline) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Flexible(
                                child: Text(
                                  text,
                                  style: textStyle,
                                ),
                              ),
                              const SizedBox(width: gapTextTime),
                              Text(
                                timeText,
                                style: timeStyle,
                              ),
                              const SizedBox(width: gapTimeIcon),
                              Icon(
                                isDelivered ? Icons.done_all : Icons.done,
                                size: iconWidth,
                                color: isRead
                                    ? c.primary.withValues(alpha: 0.3)
                                    : c.textPrimary.withValues(alpha: 0.3),
                              ),
                            ],
                          );
                        }

                        // fallback: как было — текст сверху, время + статус снизу
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              text,
                              style: textStyle,
                            ),
                            SizedBox(
                              height: 15.h(context),
                              child: Align(
                                alignment: Alignment.bottomRight,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      timeText,
                                      style: timeStyle,
                                    ),
                                    const SizedBox(width: gapTimeIcon),
                                    Icon(
                                      isDelivered ? Icons.done_all : Icons.done,
                                      size: 14.w(context),
                                      color: isRead
                                          ? c.primary.withValues(alpha: 0.3)
                                          : c.textPrimary
                                              .withValues(alpha: 0.3),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }

                      // Входящие сообщения — как раньше.
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            text,
                            style: textStyle,
                          ),
                          SizedBox(height: 6.h(context)),
                          SizedBox(
                            height: 20.h(context),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                _formatMessageTime(sentAt),
                                style: TextStyle(
                                  fontFamily: 'Moscow Sans',
                                  color: c.textPrimary.withValues(alpha: 0.6),
                                  fontSize: 12.sp(context),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        );
      },
    );
  }

  Widget _buildInputBar(AppColors c, double bottomPad, double ovalH) {
    if (_isAttachMenuVisible) _ensureAttachAnimation();
    return ChatInputDock(
      bottomPad: bottomPad,
      child: ChatInputBar(
        controller: _textController,
        focusNode: _inputFocusNode,
        isAttachMenuOpen: _showAttachMenu,
        attachMenuGap: 8.0,
        attachMenu: _isAttachMenuVisible && _attachT != null
            ? AttachPeekMenu(
                animation: _attachT!,
                ghostLabel: 'type @Brian to ask',
                onClose: _closeAttachMenu,
                inputLineCount: _inputLineCount,
                compactWidth: 48.0.w(context),
                items: [
                  const AttachMenuItem(
                    svgPath: AppIcons.cameraLight,
                    text: 'take a photo',
                  ),
                  const AttachMenuItem(
                    svgPath: AppIcons.imageLight,
                    text: 'add photos & files',
                  ),
                  const AttachMenuItem(
                    svgPath: AppIcons.location,
                    text: 'share location',
                  ),
                  AttachMenuItem(
                    svgPath: AppIcons.challengeLight,
                    text: 'challenge',
                    onTap: _openCreateChallengeForFriend,
                  ),
                ],
              )
            : null,
        onAttachTap: () {
          if (_showAttachMenu) {
            _closeAttachMenu();
          } else {
            _openAttachMenu();
          }
        },
        onDisplayLineCountChanged: (lines) {
          if (lines != _inputLineCount) {
            setState(() => _inputLineCount = lines);
          }
        },
        onSend: (text) {
          if (text.trim().isEmpty) return;
          final sentAt = DateTime.now();
          setState(() {
            _messages.add({
              'text': text.trim(),
              'isUser': true,
              'sentAt': sentAt,
              'status': 'sent',
            });
          });
          _scrollToBottom();
          _simulateStatusDelivery();
        },
        onVoiceRecordComplete: (Duration duration) {
          final sentAt = DateTime.now();
          setState(() {
            _messages.add({
              'type': 'voice',
              'durationMs': duration.inMilliseconds,
              'isUser': true,
              'sentAt': sentAt,
              'status': 'sent',
            });
          });
          _scrollToBottom();
          _simulateStatusDelivery();
        },
        onVoiceRecordCancel: () {},
        hintText: AppLocalizations.of(context).chatHintTypeMessage,
      ),
    );
  }

  void _showFriendProfile([BuildContext? sourceContext]) {
    final c = context.colors;
    final row = _resolvedFriend();
    final title = (row['name'] as String?)?.trim().isNotEmpty == true
        ? row['name'] as String
        : (widget.friendName.isNotEmpty ? widget.friendName : 'Friend');
    final idLine = row['tag'] is String
        ? row['tag'] as String
        : 'ID: #${title.hashCode.abs() % 10000}';
    openExpandPage(
      sourceContext ?? context,
      title: title,
      child: Column(
        children: [
          SizedBox(height: 14.h(context)),
          FriendsData.avatarCircle(
            context,
            row: row,
            diameter: 80.w(context),
          ),
          SizedBox(height: 16.h(context)),
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 24.sp(context),
              fontWeight: FontWeight.bold,
              color: c.textPrimary,
            ),
          ),
          SizedBox(height: 8.h(context)),
          Text(
            idLine,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              color: c.textTertiary,
              fontSize: 14.sp(context),
            ),
          ),
        ],
      ),
    );
  }

  void _openCreateChallengeForFriend() {
    final name = (_resolvedFriend()['name'] as String?)?.trim();
    final label =
        (name != null && name.isNotEmpty) ? name : widget.friendName;
    openExpandPage(
      context,
      title: 'Challenge $label',
      child: const SizedBox.shrink(),
    );
  }
}
