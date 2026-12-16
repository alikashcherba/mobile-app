import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:brian_app/app_auth.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/expand_page_route.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/screens/profile_screen.dart';
import 'package:brian_app/screens/wallet_screen.dart';
import 'package:brian_app/screens/notifications_screen.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/config/api_config.dart';
import 'package:brian_app/services/brain_ai_service.dart';
import 'package:brian_app/services/usage_limit_service.dart';
import 'package:brian_app/utils/usage_limit_messages.dart';
import 'package:brian_app/models/brain_script_ui.dart';
import 'package:brian_app/services/brain_chat_script_service.dart';
import 'package:brian_app/services/brain_chat_session_store.dart';
import 'package:brian_app/widgets/emoji_icon_picker_sheet.dart';
import 'package:brian_app/widgets/brain_challenge_preview_card.dart';
import 'package:brian_app/widgets/brain_chat_message_text.dart';
import 'package:brian_app/widgets/brain_typing_dots.dart';
import 'package:brian_app/widgets/brain_chat_typing_reveal.dart';

class ChatScreen extends StatefulWidget {
  final VoidCallback? onBack;

  /// После «Создать» в сценарии челленджа — сохранить и перейти на главную.
  final Future<void> Function(Map<String, dynamic> challenge)?
      onScriptChallengeCreated;

  /// Переключить вкладку на главную (все челленджи).
  final VoidCallback? onNavigateToHome;

  /// Вызывается при смене быстрых чипов сценария.
  final VoidCallback? onScriptChipsChanged;

  /// Когда true — список сообщений не скроллится (скролл идёт в поле ввода в овале).
  final ValueNotifier<bool>? scrollBlockedNotifier;

  /// Регистрация колбэка отправки голоса (вызывается при монтировании/размонтировании).
  final void Function(void Function(Duration)?)? registerVoiceSender;

  /// Необязательный колбэк для тапов по пустому фону/области сообщений.
  /// Используется, например, в BotChatScreen, чтобы закрывать меню вложений.
  final VoidCallback? onBackgroundTap;

  /// Доп. отступ снизу у списка/пустого состояния, когда поверх чата рисуется док (чипы + ввод в MainNavigation).
  final double contentBottomInset;

  const ChatScreen({
    super.key,
    this.onBack,
    this.onScriptChallengeCreated,
    this.onNavigateToHome,
    this.onScriptChipsChanged,
    this.scrollBlockedNotifier,
    this.registerVoiceSender,
    this.onBackgroundTap,
    this.contentBottomInset = 0,
  });

  @override
  State<ChatScreen> createState() => ChatScreenState();
}

class ChatScreenState extends State<ChatScreen> {
  final List<Map<String, dynamic>> _messages = [];
  final ScrollController _messagesScrollController = ScrollController();
  bool _hasMessages = false;

  BrainChatScriptState? _activeScript;
  Map<String, String> _scriptAnswersBackup = <String, String>{};
  List<BrainChipOption>? _scriptChips;
  final List<Map<String, String>> _aiHistory = <Map<String, String>>[];

  /// Быстрые ответы сценария; `null` — стандартные чипы BrAIn.
  List<BrainChipOption>? get scriptChips => _scriptChips;

  /// Имя приведения из prefs онбординга; null пока не загрузили или нет в prefs.
  String? _assistantGhostFromPrefs;

  void _onProfileUiRevision() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.registerVoiceSender?.call(sendVoiceFromDock);
    UsersData.userProfileUiRevision.addListener(_onProfileUiRevision);
    unawaited(_loadAssistantGhostFromPrefs());
    unawaited(_restoreSession());
  }

  Future<void> _restoreSession() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    await BrainChatSessionStore.instance.loadForUser(uid);
    if (!mounted) return;
    final snap = BrainChatSessionStore.instance.snapshot;
    if (snap.messages.isEmpty) return;
    setState(() {
      _messages
        ..clear()
        ..addAll(
          snap.messages.map((m) {
            final copy = Map<String, dynamic>.from(m);
            copy.remove('typingReveal');
            copy.remove('isTyping');
            return copy;
          }),
        );
      _hasMessages = snap.hasMessages;
      _activeScript = snap.activeScript;
      _scriptAnswersBackup = Map<String, String>.from(snap.scriptAnswersBackup);
      _scriptChips = _maybeAppendCancelChips(snap.scriptChips);
      _aiHistory
        ..clear()
        ..addAll(
          snap.aiHistory.map(
            (e) => Map<String, String>.from(e),
          ),
        );
    });
    widget.onScriptChipsChanged?.call();
    _scrollToBottom(animated: false);
  }

  void _persistSession() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    BrainChatSessionStore.instance.apply(
      BrainChatSessionSnapshot(
        messages: _messages
            .map((m) {
              final copy = Map<String, dynamic>.from(m);
              copy.remove('typingReveal');
              copy.remove('isTyping');
              return copy;
            })
            .toList(growable: false),
        hasMessages: _hasMessages,
        activeScript: _activeScript,
        scriptAnswersBackup: Map<String, String>.from(_scriptAnswersBackup),
        scriptChips: _scriptChips,
        aiHistory: List<Map<String, String>>.from(_aiHistory),
      ),
    );
    unawaited(BrainChatSessionStore.instance.saveForUser(uid));
  }

  Future<void> _loadAssistantGhostFromPrefs() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    final g = await AppAuthPrefs.getAssistantGhostName(u.uid);
    if (!mounted) return;
    setState(() => _assistantGhostFromPrefs = g);
  }

  String _ghostDisplayName(BuildContext context) {
    final t = _assistantGhostFromPrefs?.trim();
    if (t != null && t.isNotEmpty) return t;
    return AppLocalizations.of(context).onboardingGhostNameHint;
  }

  String _userNickname() {
    final n = UsersData.currentDisplayName.trim();
    if (n.isEmpty) return UsersData.currentUserName;
    return n;
  }

  void _scrollToBottom({bool animated = true}) {
    void jump() {
      if (!mounted || !_messagesScrollController.hasClients) return;
      final pos = _messagesScrollController.position;
      final target = pos.maxScrollExtent;
      if (animated) {
        _messagesScrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      } else {
        _messagesScrollController.jumpTo(target);
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      jump();
      // Превью-карточка и многострочный текст меняют высоту после первого кадра.
      WidgetsBinding.instance.addPostFrameCallback((_) => jump());
    });
  }

  @override
  void dispose() {
    _messagesScrollController.dispose();
    UsersData.userProfileUiRevision.removeListener(_onProfileUiRevision);
    final clearSender = widget.registerVoiceSender;
    if (clearSender != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => clearSender(null));
    }
    super.dispose();
  }

  /// Статус исходящего сообщения: отправлено, доставлено, прочитано.
  static const String _statusSent = 'sent';
  static const String _statusDelivered = 'delivered';
  static const String _statusRead = 'read';

  /// Длительность голосового в формате m:ss.
  String _formatVoiceDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(1, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void sendMessageFromDock(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    if (trimmed == BrainChatScriptService.kEmojiPickerToken) {
      unawaited(_openScriptEmojiPicker());
      return;
    }

    final sentAt = DateTime.now();
    setState(() {
      _hasMessages = true;
      _messages.add({
        'text': trimmed,
        'isUser': true,
        'sentAt': sentAt,
        'status': _statusSent,
      });
    });
    _aiHistory.add(<String, String>{'role': 'user', 'content': trimmed});

    _simulateDeliveryTicks();
    _scrollToBottom();
    _persistSession();

    unawaited(_replyAsBrain(trimmed));
  }

  Future<void> _openScriptEmojiPicker() async {
    if (!mounted) return;
    await showEmojiIconPickerSheet(
      context,
      onEmojiSelected: (emoji) {
        final picked = emoji.trim();
        if (picked.isEmpty || !mounted) return;
        Navigator.of(context).pop();
        sendMessageFromDock(picked);
      },
    );
  }

  void _simulateDeliveryTicks() {
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        final last = _messages.last;
        if (last['isUser'] == true && last['status'] == _statusSent) {
          last['status'] = _statusDelivered;
        }
      });
    });
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        final last = _messages.last;
        if (last['isUser'] == true && last['status'] == _statusDelivered) {
          last['status'] = _statusRead;
        }
      });
    });
  }

  String _languageCode(BuildContext context) {
    return Localizations.localeOf(context).languageCode;
  }

  BrainChatScriptState? _resolveScriptState() {
    for (var i = _messages.length - 1; i >= 0; i--) {
      final raw = _messages[i]['scriptState'];
      if (raw is Map) {
        final restored = BrainChatScriptState.fromJson(
          Map<dynamic, dynamic>.from(raw),
        );
        if (restored != null) return restored;
      }
    }
    if (_scriptAnswersBackup.isNotEmpty) {
      final step = BrainChatScriptService.hasReviewReadyAnswers(
            _scriptAnswersBackup,
          )
          ? 8
          : (_activeScript?.step ?? 0);
      return BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: step,
        answers: Map<String, String>.from(_scriptAnswersBackup),
      );
    }
    return _activeScript;
  }

  Future<void> _replyAsBrain(String userText) async {
    final l10n = AppLocalizations.of(context);
    final lang = _languageCode(context);
    final scripts = BrainChatScriptService.instance;

    BrainScriptTurn? turn;

    var scriptState = _resolveScriptState();
    scriptState ??= BrainChatScriptService.stateForReviewCommand(
      userText,
      lang,
      _scriptAnswersBackup,
    );
    if (scriptState != null) {
      _activeScript = scriptState;
      try {
        turn = await scripts.continueScriptAsync(
          state: scriptState,
          userMessage: userText,
          languageCode: lang,
          auraBalance: UsersData.auraBalance,
        );
      } catch (_) {
        if (!mounted) return;
        _addAssistantMessage(
          lang.startsWith('ru')
              ? 'Не вышло обработать ответ. Попробуй **ещё раз**.'
              : 'Could not process that. Try **again**.',
          scriptBold: true,
        );
        return;
      }
    } else {
      final scriptId = scripts.detectScriptId(userText, l10n);
      if (scriptId != null) {
        if (scriptId == BrainChatScriptId.createChallenge) {
          _clearChallengeDraftFromChatHistory();
        }
        turn = scripts.startScript(scriptId, languageCode: lang);
        final started = turn.nextState;
        if (started != null) {
          _activeScript = started;
          _scriptAnswersBackup = Map<String, String>.from(started.answers);
        }
      }
    }

    final isScriptReply = turn != null;

    if (turn == null &&
        BrainChatScriptService.instance.isReviewOrEditMenuToken(userText)) {
      _addAssistantMessage(
        lang.startsWith('ru')
            ? 'Нажми **Создать**, **Редактировать** или **Удалить** внизу.'
            : 'Tap **Create**, **Edit**, or **Delete** below.',
        scriptBold: true,
      );
      _scrollToBottom();
      _persistSession();
      return;
    }

    if (turn != null) {
      _activeScript = turn.finished ? null : turn.nextState;
      if (turn.nextState != null) {
        _scriptAnswersBackup =
            Map<String, String>.from(turn.nextState!.answers);
      } else if (turn.finished) {
        _scriptAnswersBackup = <String, String>{};
      }
      if (turn.clearChallengeDraft) {
        _clearChallengeDraftFromChatHistory();
      }
      if (turn.nextState != null || turn.finished) {
        _aiHistory.clear();
      }
      _setScriptChips(
        turn.finished ? null : turn.quickReplies,
        languageCode: lang,
      );
      _addAssistantMessage(
        turn.reply,
        phraseActions: turn.phraseActions,
        challengePreview: turn.showChallengePreviewInMessage
            ? turn.challengePreview
            : null,
        scriptBold: true,
        scriptState: turn.finished ? null : turn.nextState,
      );

      if (turn.triggerCreate && turn.challengePreview != null) {
        await widget.onScriptChallengeCreated?.call(turn.challengePreview!);
      }
      _scrollToBottom();
      _persistSession();
      return;
    }

    if (!scripts.shouldUseLiveAi(userText, l10n) &&
        _activeScript == null &&
        !isScriptReply) {
      _addAssistantMessage(
        AppLocalizations.of(context).chatBrianAutoReply(
          _ghostDisplayName(context),
        ),
        scriptBold: true,
      );
      return;
    }

    if (!ApiConfig.hasDeepSeekKey) {
      _addAssistantMessage(
        l10n.localeName.startsWith('ru')
            ? 'Нет ключа API. Добавь **DEEPSEEK_API_KEY** в `.env` или `--dart-define`.'
            : 'No API key. Add **DEEPSEEK_API_KEY** to `.env` or `--dart-define`.',
      );
      return;
    }

    final chatLimit = await UsageLimitService.instance.check(
      UsageLimitKind.chatMessage,
    );
    if (!chatLimit.allowed) {
      _addAssistantMessage(
        usageLimitExceededMessage(l10n, UsageLimitKind.chatMessage, chatLimit),
        scriptBold: true,
      );
      _scrollToBottom();
      return;
    }

    _setTypingVisible(true);
    try {
      final reply = await BrainAiService.instance.chatAsGhost(
        ghostName: _ghostDisplayName(context),
        userNickname: _userNickname(),
        userMessage: userText,
        history: _aiHistory,
        languageCode: lang,
      );
      await UsageLimitService.instance.consume(UsageLimitKind.chatMessage);
      _aiHistory.add(<String, String>{'role': 'assistant', 'content': reply});
      _setTypingVisible(false);
      _addAssistantMessage(reply, animateTyping: true);
      _scrollToBottom();
    } catch (_) {
      _setTypingVisible(false);
      _addAssistantMessage(
        l10n.localeName.startsWith('ru')
            ? 'Не вышло связаться с BrAIn. Попробуй **ещё раз** чуть позже.'
            : 'Could not reach BrAIn. Try **again** in a moment.',
      );
      _scrollToBottom();
    }
  }

  void _setTypingVisible(bool visible) {
    if (!mounted) return;
    setState(() {
      _messages.removeWhere((m) => m['isTyping'] == true);
      if (visible) {
        _messages.add(<String, dynamic>{
          'isUser': false,
          'isTyping': true,
          'sentAt': DateTime.now(),
        });
      }
    });
    if (visible) _scrollToBottom();
    _persistSession();
  }

  List<BrainChipOption>? _maybeAppendCancelChips(
    List<BrainChipOption>? chips, {
    String? languageCode,
  }) {
    if (chips == null || chips.isEmpty) return chips;
    if (!BrainChatScriptService.shouldAppendCancelChip(_activeScript)) {
      return chips;
    }
    final lang = languageCode ?? _languageCode(context);
    return BrainChatScriptService.withCancelChip(
      chips,
      lang,
      scriptState: _activeScript,
    );
  }

  void _setScriptChips(
    List<BrainChipOption>? chips, {
    String? languageCode,
  }) {
    final withCancel = _maybeAppendCancelChips(chips, languageCode: languageCode);
    if (_scriptChips == withCancel) return;
    _scriptChips = withCancel;
    widget.onScriptChipsChanged?.call();
    _scrollToBottom(animated: false);
    _persistSession();
  }

  void _addAssistantMessage(
    String text, {
    Map<String, String> phraseActions = const <String, String>{},
    Map<String, dynamic>? challengePreview,
    bool scriptBold = false,
    BrainChatScriptState? scriptState,
    bool animateTyping = false,
  }) {
    if (!mounted) return;
    setState(() {
      _messages.removeWhere((m) => m['isTyping'] == true);
      _messages.add({
        'text': text,
        'isUser': false,
        'sentAt': DateTime.now(),
        if (phraseActions.isNotEmpty) 'phraseActions': phraseActions,
        if (challengePreview != null) 'challengePreview': challengePreview,
        if (scriptBold) 'scriptBold': true,
        if (scriptState != null) 'scriptState': scriptState.toJson(),
        if (animateTyping) 'typingReveal': true,
      });
    });
    _scrollToBottom();
    _persistSession();
  }

  /// После Delete: убрать превью и состояние сценария из старых сообщений.
  void _clearChallengeDraftFromChatHistory() {
    for (final m in _messages) {
      m.remove('challengePreview');
      m.remove('scriptState');
    }
    _activeScript = null;
    _scriptAnswersBackup = <String, String>{};
  }

  void _finishTypingReveal(int messageIndex) {
    if (!mounted || messageIndex < 0 || messageIndex >= _messages.length) {
      return;
    }
    final msg = _messages[messageIndex];
    if (msg['typingReveal'] != true) return;
    setState(() {
      msg.remove('typingReveal');
    });
    _persistSession();
  }

  void sendVoiceFromDock(Duration duration) {
    final sentAt = DateTime.now();
    setState(() {
      _hasMessages = true;
      _messages.add({
        'type': 'voice',
        'durationMs': duration.inMilliseconds,
        'isUser': true,
        'sentAt': sentAt,
        'status': _statusSent,
      });
    });

    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        final last = _messages.last;
        if (last['isUser'] == true && last['status'] == _statusSent) {
          last['status'] = _statusDelivered;
        }
      });
    });
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        final last = _messages.last;
        if (last['isUser'] == true && last['status'] == _statusDelivered) {
          last['status'] = _statusRead;
        }
      });
    });
  }

  void resetChat() {
    setState(() {
      _hasMessages = false;
      _messages.clear();
      _activeScript = null;
      _scriptAnswersBackup = <String, String>{};
      _aiHistory.clear();
    });
    _setScriptChips(null);
    unawaited(
      BrainChatSessionStore.instance.clearForUser(
        FirebaseAuth.instance.currentUser?.uid,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          BrianTopBar(
            leftWidget: CircleButton(
              svgPath: AppIcons.arrowLeftLight,
              onTap: (_) {
                final keyboardOpen =
                    MediaQuery.of(context).viewInsets.bottom > 0;
                if (keyboardOpen) {
                  FocusScope.of(context).unfocus();
                  return;
                }
                if (widget.onBack != null) {
                  widget.onBack!();
                } else {
                  Navigator.of(context).pop();
                }
              },
            ),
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
          Expanded(
            child: AnimatedMainBlock(
              margin: const EdgeInsets.only(
                bottom: 0,
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.deferToChild,
                onTap: () {
                  if (widget.onBackgroundTap != null) {
                    widget.onBackgroundTap!();
                  } else {
                    FocusScope.of(context).unfocus();
                  }
                },
                child: widget.scrollBlockedNotifier != null
                    ? ValueListenableBuilder<bool>(
                        valueListenable: widget.scrollBlockedNotifier!,
                        builder: (_, scrollBlocked, __) => _hasMessages
                            ? _buildMessagesList(scrollBlocked: scrollBlocked)
                            : _buildEmptyChat(),
                      )
                    : (_hasMessages
                        ? _buildMessagesList(scrollBlocked: false)
                        : _buildEmptyChat()),
              ),
            ),
          ),
          SizedBox(height: 10.h(context)),
        ],
      ),
    );
  }

  Widget _buildEmptyChat() {
    final c = context.colors;
    final schoolbellAccent = TextStyle(
      fontFamily: 'Caveat',
      color: c.primary,
      fontWeight: FontWeight.w600,
    );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + widget.contentBottomInset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HandwrittenRevealText(
            text: AppLocalizations.of(context).chatGreetingTitle(
                  _ghostDisplayName(context),
                ),
            delay: Duration.zero,
            duration: const Duration(milliseconds: 900),
            style: schoolbellAccent.copyWith(
              fontSize: 28.sp(context),
              fontWeight: FontWeight.w700,
            ),
            alignment: Alignment.centerLeft,
          ),
          SizedBox(height: 8.h(context)),
          HandwrittenRevealText(
            text: AppLocalizations.of(context).chatGreetingSubtitle(
                  _userNickname(),
                ),
            delay: const Duration(milliseconds: 400),
            duration: const Duration(milliseconds: 800),
            style: schoolbellAccent.copyWith(
              fontSize: 24.sp(context),
              fontWeight: FontWeight.w600,
            ),
            alignment: Alignment.centerLeft,
          ),
          SizedBox(height: 12.h(context)),
          _buildBulletPointHandwritten(
              AppLocalizations.of(context).chatBulletCreateChallenge, 600),
          _buildBulletPointHandwritten(
              AppLocalizations.of(context).chatBulletChallengeFriend, 800),
          _buildBulletPointHandwritten(
              AppLocalizations.of(context).chatBulletAskAnything, 1000),
          _buildBulletPointHandwritten(
              AppLocalizations.of(context).chatBulletJustChat, 1200),
          SizedBox(height: 24.h(context)),
          HandwrittenRevealText(
            text: AppLocalizations.of(context).chatFaqTitle,
            delay: const Duration(milliseconds: 1400),
            duration: const Duration(milliseconds: 700),
            style: schoolbellAccent.copyWith(
              fontSize: 24.sp(context),
              fontWeight: FontWeight.w600,
            ),
            alignment: Alignment.centerLeft,
          ),
          SizedBox(height: 12.h(context)),
          _buildBulletPointHandwritten(
            AppLocalizations.of(context).chatFaqWithdrawQuestion,
            1600,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: HandwrittenRevealText(
              text: AppLocalizations.of(context).chatFaqNoAnswer,
              delay: const Duration(milliseconds: 2000),
              duration: const Duration(milliseconds: 300),
              style: schoolbellAccent.copyWith(
                fontSize: 22.sp(context),
                fontWeight: FontWeight.w700,
              ),
              alignment: Alignment.centerRight,
            ),
          ),
          _buildBulletPointHandwritten(
              AppLocalizations.of(context).chatFaqRealDeadQuestion, 2200),
          Align(
            alignment: Alignment.centerRight,
            child: HandwrittenRevealText(
              text: AppLocalizations.of(context).chatFaqNoAnswer,
              delay: const Duration(milliseconds: 2600),
              duration: const Duration(milliseconds: 300),
              style: schoolbellAccent.copyWith(
                fontSize: 22.sp(context),
                fontWeight: FontWeight.w700,
              ),
              alignment: Alignment.centerRight,
            ),
          ),

          HandwrittenRevealText(
            text: AppLocalizations.of(context).chatHowToUseTitle,
            delay: const Duration(milliseconds: 3000),
            duration: const Duration(milliseconds: 600),
            style: schoolbellAccent.copyWith(
              fontSize: 24.sp(context),
              fontWeight: FontWeight.w600,
            ),
            alignment: Alignment.centerLeft,
          ),
          SizedBox(height: 15.h(context)),
          // Текст по центру, три стрелки от начала/середины/конца текста вниз к кнопкам
          Padding(
            padding: const EdgeInsets.only(right: 48),
            child: HandwrittenSectionWithArrows(
              delay: const Duration(milliseconds: 3800),
              text: AppLocalizations.of(context).chatHowToUseAction,
              textStyle: TextStyle(
                fontFamily: 'Caveat',
                fontSize: 22.sp(context),
                fontWeight: FontWeight.w600,
                color: c.primary,
              ),
              buildArrows: (progress, textWidth) => LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  return SizedBox(
                    width: w,
                    height: 100.h(context),
                    child: CustomPaint(
                      painter: _ChatArrowPainter(
                        lineColor: c.primary,
                        leftEndX: 25,
                        rightEndX: w + 10,
                        drawProgress: progress,
                        textWidth: textWidth,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletPointHandwritten(String text, int delayMs) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(left: 16.w(context), bottom: 4.h(context)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '•  ',
            style: TextStyle(
              fontFamily: 'Caveat',
              fontSize: 20.sp(context),
              color: c.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(
            child: HandwrittenRevealText(
              text: text,
              delay: Duration(milliseconds: delayMs),
              duration: const Duration(milliseconds: 600),
              style: TextStyle(
                fontFamily: 'Caveat',
                color: c.primary,
                fontSize: 20.sp(context),
                fontWeight: FontWeight.w600,
              ),
              alignment: Alignment.centerLeft,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserMessageBubble(Map<String, dynamic> msg, AppColors c) {
    final isVoice = msg['type'] == 'voice';
    final sentAt = msg['sentAt'] as DateTime? ?? DateTime.now();
    final status = msg['status'] as String? ?? _statusSent;
    final isRead = status == _statusRead;
    final isDelivered = status == _statusDelivered || isRead;

    if (isVoice) {
      final duration = Duration(
        milliseconds: (msg['durationMs'] as int? ?? 0).clamp(0, 86400000),
      );
      // В чате с ботом отображаем только само голосовое сообщение,
      // без индикатора доставки и времени отправки.
      return _buildUserVoiceBubble(c, duration, sentAt, isRead, isDelivered);
    }

    final text = (msg['text'] ?? '') as String;
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Moscow Sans',
        color: c.textPrimary,
        fontSize: 14.sp(context),
      ),
    );
  }

  Widget _buildAssistantMessageBubble(
    Map<String, dynamic> msg,
    AppColors c, {
    required int messageIndex,
  }) {
    if (msg['isTyping'] == true) {
      return const BrainTypingDotsIndicator();
    }
    final text = msg['text'] ?? '';
    final baseStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      color: c.primary,
      fontSize: 15.sp(context),
      fontWeight: FontWeight.w600,
      height: 1.35,
    );
    final rawPhrases = msg['phraseActions'];
    final phraseActions = rawPhrases is Map
        ? Map<String, String>.from(
            rawPhrases.map(
              (k, v) => MapEntry(k.toString(), v.toString()),
            ),
          )
        : const <String, String>{};

    if (msg['typingReveal'] == true) {
      return BrainChatTypingReveal(
        text: text,
        style: baseStyle,
        phraseActions: phraseActions,
        onPhraseTap: phraseActions.isEmpty
            ? null
            : (value) => sendMessageFromDock(value),
        onTick: () => _scrollToBottom(animated: false),
        onComplete: () => _finishTypingReveal(messageIndex),
      );
    }

    if (text.contains('**')) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          BrainChatMessageText(
            text: text,
            style: baseStyle,
            phraseActions: phraseActions,
            onPhraseTap: phraseActions.isEmpty
                ? null
                : (value) => sendMessageFromDock(value),
          ),
          if (msg['challengePreview'] is Map<String, dynamic>)
            BrainChallengePreviewCard(
              challenge: Map<String, dynamic>.from(
                msg['challengePreview'] as Map<String, dynamic>,
              ),
            ),
        ],
      );
    }
    if (msg['challengePreview'] is Map<String, dynamic>) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: baseStyle),
          BrainChallengePreviewCard(
            challenge: Map<String, dynamic>.from(
              msg['challengePreview'] as Map<String, dynamic>,
            ),
          ),
        ],
      );
    }
    if (msg['scriptBold'] == true) {
      return Text(text, style: baseStyle);
    }

    return HandwrittenRevealText(
      text: text,
      delay: Duration.zero,
      duration: const Duration(milliseconds: 1200),
      style: TextStyle(
        fontFamily: 'Schoolbell',
        color: c.primary,
        fontSize: 20.sp(context),
      ),
      alignment: Alignment.centerLeft,
    );
  }

  /// Мокап пузыря голосового сообщения пользователя в чате с ботом.
  Widget _buildUserVoiceBubble(AppColors c, Duration duration, DateTime sentAt,
      bool isRead, bool isDelivered) {
    final progress = 0.0; // проигрывание не реализовано
    const playSize = 40.0;
    const gap = 12.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final minTrack = 80.0.w(context);
        final maxTrackContent = 140.0.w(context);
        final maxTrack = (constraints.maxWidth - playSize - gap)
            .clamp(minTrack, maxTrackContent);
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
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      HapticService.instance.selectionClick();
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: playSize,
                      height: playSize,
                      decoration: BoxDecoration(
                        color: c.primary.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: AppSvgIcon(
                        path: AppIcons.stop,
                        size: 28,
                        color: c.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: gap),
                SizedBox(
                  width: trackWidth,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 4,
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
                alignment: Alignment.centerLeft,
                child: Text(
                  _formatVoiceDuration(duration),
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    color: c.textPrimary.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMessagesList({bool scrollBlocked = false}) {
    final c = context.colors;

    return ListView.builder(
      primary: false,
      controller: _messagesScrollController,
      physics: scrollBlocked
          ? const NeverScrollableScrollPhysics()
          : const ClampingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        10,
        16,
        20,
        30 + widget.contentBottomInset,
      ),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final msg = _messages[index];
        final isUser = msg['isUser'] == true;
        final bubble = isUser
            ? _buildUserMessageBubble(msg, c)
            : _buildAssistantMessageBubble(msg, c, messageIndex: index);

        return SlideInAnimation(
          duration: const Duration(milliseconds: 400),
          begin: Offset(isUser ? 30 : -30, 0),
          child: Align(
            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.70,
              ),
              decoration: BoxDecoration(
                color: isUser ? c.fillMedium : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: bubble,
            ),
          ),
        );
      },
    );
  }

  // Input moved to main bottom dock (MainNavigation) to allow nav->input morph animation.
}

class _ChatArrowPainter extends CustomPainter {
  _ChatArrowPainter({
    required this.lineColor,
    required this.leftEndX,
    required this.rightEndX,
    this.drawProgress = 1.0,
    required this.textWidth,
  });

  final Color lineColor;
  final double leftEndX;
  final double rightEndX;
  final double drawProgress;
  final double textWidth;

  static const double _arrowHeadHalfWidth = 6.0;
  static const double _arrowHeadHeight = 14.0;

  Path _arrowPath(double startX, double endX, double endY, double controlX) {
    final tipY = endY - _arrowHeadHeight;
    return Path()
      ..moveTo(startX, 0)
      ..quadraticBezierTo(controlX, endY * 0.55, endX, tipY)
      ..moveTo(endX, endY)
      ..lineTo(endX - _arrowHeadHalfWidth, endY - _arrowHeadHeight)
      ..moveTo(endX, endY)
      ..lineTo(endX + _arrowHeadHalfWidth, endY - _arrowHeadHeight);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = lineColor.withValues(alpha: 0.6)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    // Три стрелки: от начала текста, от середины, от конца (текст по центру блока)
    final leftStartX = (w - textWidth) / 2;
    final centerStartX = w / 2;
    final rightStartX = (w + textWidth) / 2;
    final paths = [
      _arrowPath(leftStartX, leftEndX, h, w * 0.02),
      _arrowPath(centerStartX, w / 2, h, w / 2),
      _arrowPath(rightStartX, rightEndX, h, w * 0.98),
    ];

    if (drawProgress >= 1.0) {
      for (final p in paths) {
        canvas.drawPath(p, linePaint);
      }
      return;
    }

    final pathLengths = paths
        .map((p) => p.computeMetrics().fold<double>(0, (s, m) => s + m.length))
        .toList();
    final totalLen = pathLengths.fold<double>(0, (s, l) => s + l);
    double drawn = 0;
    final toDraw = (drawProgress * totalLen).clamp(0.0, totalLen);
    for (var i = 0; i < paths.length; i++) {
      final path = paths[i];
      final pathLen = pathLengths[i];
      final remaining = toDraw - drawn;
      if (remaining <= 0) break;
      double consumed = 0;
      for (final metric in path.computeMetrics()) {
        final len = metric.length;
        final take = (remaining - consumed).clamp(0.0, len);
        if (take > 0) canvas.drawPath(metric.extractPath(0, take), linePaint);
        consumed += len;
      }
      drawn += pathLen;
    }
  }

  @override
  bool shouldRepaint(covariant _ChatArrowPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor ||
      oldDelegate.leftEndX != leftEndX ||
      oldDelegate.rightEndX != rightEndX ||
      oldDelegate.drawProgress != drawProgress ||
      oldDelegate.textWidth != textWidth;
}
