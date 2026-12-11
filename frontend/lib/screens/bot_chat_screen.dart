import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/screens/background_helper.dart';
import 'package:brian_app/screens/chat_screen.dart';
import 'package:brian_app/widgets/chat_input_bar.dart';
import 'package:brian_app/widgets/chat_input_dock.dart';
import 'package:brian_app/models/brain_script_ui.dart';
import 'package:brian_app/widgets/brain_quick_reply_chips.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/theme/app_tokens.dart';

/// Отдельный экран чата с ботом, полностью отделённый от нижней навигации.
/// Использует существующий `ChatScreen` для списка сообщений и топ-бара
/// и собственный `ChatInputBar` снизу, как в чате с друзьями.
/// [underlayOffsetNotifier] — при открытии и свайпе вправо под чатом виден экран, с которого перешли (сдвиг на 1/3 влево и анимация как в чатах с друзьями).
class BotChatScreen extends StatefulWidget {
  const BotChatScreen({
    super.key,
    this.underlayOffsetNotifier,
    this.onScriptChallengeCreated,
    this.onNavigateToHome,
  });

  final ValueNotifier<double>? underlayOffsetNotifier;
  final Future<void> Function(Map<String, dynamic> challenge)?
      onScriptChallengeCreated;
  final VoidCallback? onNavigateToHome;

  @override
  State<BotChatScreen> createState() => _BotChatScreenState();
}

class _BotChatScreenState extends State<BotChatScreen>
    with TickerProviderStateMixin {
  static const double _kQuickChipsStripHeight = 36;
  static const double _kQuickChipsGapAboveInput = 10;

  final GlobalKey<ChatScreenState> _chatScreenKey =
      GlobalKey<ChatScreenState>();

  final TextEditingController _textController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final ScrollController _quickChipsScroll = ScrollController();

  /// Пока палец на доке ввода — блокируем скролл списка сообщений.
  final ValueNotifier<bool> _scrollBlocked = ValueNotifier<bool>(false);

  bool _showAttachMenu = false;
  bool _isAttachMenuVisible = false;
  int _inputLineCount = 1;

  /// Пока поле пустое — показываем чипы над вводом.
  bool _showQuickChips = true;
  AnimationController? _attachController;
  Animation<double>? _attachT;

  /// Свайп вправо для выхода (как в чате с друзьями).
  double _slideOffset = 0.0;
  static const _swipeBackThreshold = 80.0;
  AnimationController? _swipeAnimationController;
  Animation<double>? _swipeAnimation;
  VoidCallback? _swipeAnimationListener;
  void Function(AnimationStatus)? _swipeAnimationStatusListener;
  bool _swipeExiting = false;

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
    _swipeAnimation?.removeStatusListener(_swipeAnimationStatusListener!);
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
    _swipeAnimation!.addStatusListener(_swipeAnimationStatusListener!);
    _swipeAnimationController!.forward(from: 0);
  }

  void _swipeAnimationStatusListenerImpl(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _swipeAnimation?.removeListener(_swipeAnimationListener!);
    _swipeAnimation?.removeStatusListener(_swipeAnimationStatusListener!);
    if (_swipeExiting && mounted) {
      widget.underlayOffsetNotifier?.value = 0;
      _inputFocusNode.unfocus();
      HapticService.instance.selectionClick();
      Navigator.of(context).pop();
    } else if (mounted) {
      setState(() => _slideOffset = 0);
    }
  }

  void _applyUnderlayOffset(double slideOffset) {
    final notifier = widget.underlayOffsetNotifier;
    if (notifier == null || !mounted) return;
    final width = MediaQuery.sizeOf(context).width;
    notifier.value = -width / 3 + (slideOffset / width) * (width / 3);
  }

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

  void _toggleAttachMenu() {
    if (_showAttachMenu) {
      _closeAttachMenu();
    } else {
      _openAttachMenu();
    }
  }

  void _handleBackgroundTap() {
    FocusScope.of(context).unfocus();
    if (_showAttachMenu) {
      _closeAttachMenu();
    }
  }

  void _handleSendText(String text) {
    _chatScreenKey.currentState?.sendMessageFromDock(text);
  }

  void _syncQuickChipsVisibility() {
    final show =
        _textController.text.isEmpty && !_inputFocusNode.hasFocus;
    if (show != _showQuickChips && mounted) {
      setState(() => _showQuickChips = show);
    }
  }

  void _onScriptChipsChanged() {
    if (mounted) setState(() {});
  }

  Widget _buildQuickSuggestionChips(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scriptChips = _chatScreenKey.currentState?.scriptChips;
    if (scriptChips != null && scriptChips.isNotEmpty) {
      final reviewRow =
          scriptChips.every((c) => c.fullWidth) && scriptChips.length == 3;
      return BrainQuickReplyChips(
        chips: scriptChips,
        scrollController: reviewRow ? null : _quickChipsScroll,
        stripHeight: _kQuickChipsStripHeight,
        gapAboveInput: _kQuickChipsGapAboveInput,
        onChipTap: _handleSendText,
      );
    }

    final labels = <String>[
      l10n.botChatQuickCreateChallenge,
      l10n.botChatQuickHowItWorks,
      l10n.botChatQuickChallengeFriend,
      l10n.botChatQuickWallet,
      l10n.botChatQuickAskAnything,
      l10n.botChatQuickJustChat,
    ];
    final chips = labels
        .map((t) => BrainChipOption(label: t, sendValue: t))
        .toList(growable: false);
    return BrainQuickReplyChips(
      chips: chips,
      scrollController: _quickChipsScroll,
      stripHeight: _kQuickChipsStripHeight,
      gapAboveInput: _kQuickChipsGapAboveInput,
      onChipTap: _handleSendText,
    );
  }

  @override
  void initState() {
    super.initState();
    _textController.addListener(_syncQuickChipsVisibility);
    _inputFocusNode.addListener(_syncQuickChipsVisibility);
    _ensureAttachAnimation();
    _swipeAnimationStatusListener = _swipeAnimationStatusListenerImpl;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final width = MediaQuery.sizeOf(context).width;
      widget.underlayOffsetNotifier?.value = -width / 3;
    });
  }

  @override
  void dispose() {
    final notifier = widget.underlayOffsetNotifier;
    if (notifier != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifier.value = 0;
      });
    }
    if (_swipeAnimationStatusListener != null) {
      _swipeAnimation?.removeStatusListener(_swipeAnimationStatusListener!);
    }
    _swipeAnimationController?.dispose();
    _swipeAnimationController = null;
    _attachController?.dispose();
    _attachController = null;
    _attachT = null;
    _scrollBlocked.dispose();
    _quickChipsScroll.dispose();
    _textController.removeListener(_syncQuickChipsVisibility);
    _inputFocusNode.removeListener(_syncQuickChipsVisibility);
    _inputFocusNode.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final padding = MediaQuery.paddingOf(context);
    final viewInsets = MediaQuery.of(context).viewInsets;
    final keyboardHeight = viewInsets.bottom;
    final bottomPad = keyboardHeight > 0 ? 8.0 : padding.bottom + 5.h(context);
    final ovalH = 60.0.h(context);

    /// Отступ под строку быстрых подсказок над полем ввода (см. [_buildQuickSuggestionChips]).
    final quickChipsExtraBottom = _showQuickChips
        ? _kQuickChipsGapAboveInput.h(context) +
            _kQuickChipsStripHeight.h(context)
        : 0.0;
    // Высота основного блока под чат, как во FriendChatScreen (без учёта хедера).
    const double headerHeight = 0;
    final fullHeight = MediaQuery.of(context).size.height;
    final blurHeight = ovalH + bottomPad + quickChipsExtraBottom;
    final mainBlockHeight =
        (fullHeight - headerHeight).clamp(blurHeight, double.infinity);
    final screenCornerRadius = _slideOffset > 0 ? AppTokens.radius24 : 0.0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        widget.underlayOffsetNotifier?.value = 0;
        Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          bottom: false,
          child: Transform.translate(
            offset: Offset(_slideOffset, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(screenCornerRadius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                Positioned.fill(
                  child: Container(
                    decoration: AppBackground.mainGradientThemed(context),
                  ),
                ),
                // Основной блок: опускаем ниже — до середины поля ввода (как в FriendChatScreen)
                Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: keyboardHeight +
                              (ovalH / 2) +
                              quickChipsExtraBottom,
                        ),
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: _handleBackgroundTap,
                          onHorizontalDragStart: (_) {
                            _swipeAnimationController?.stop();
                            if (_swipeAnimationListener != null) {
                              _swipeAnimation
                                  ?.removeListener(_swipeAnimationListener!);
                            }
                            _swipeAnimation?.removeStatusListener(
                                _swipeAnimationStatusListener!);
                          },
                          onHorizontalDragUpdate: (details) {
                            if (!mounted) return;
                            final width = MediaQuery.sizeOf(context).width;
                            setState(() {
                              _slideOffset = (_slideOffset + details.delta.dx)
                                  .clamp(0.0, width);
                            });
                            _applyUnderlayOffset(_slideOffset);
                          },
                          onHorizontalDragEnd: (_) {
                            if (_slideOffset > _swipeBackThreshold && mounted) {
                              _runSwipeEndAnimation(true);
                            } else if (_slideOffset > 0 && mounted) {
                              _runSwipeEndAnimation(false);
                            }
                          },
                          child: ChatScreen(
                            key: _chatScreenKey,
                            scrollBlockedNotifier: _scrollBlocked,
                            registerVoiceSender: null,
                            onBackgroundTap: _handleBackgroundTap,
                            onScriptChipsChanged: _onScriptChipsChanged,
                            onScriptChallengeCreated:
                                widget.onScriptChallengeCreated,
                            onNavigateToHome: widget.onNavigateToHome,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // Нижняя тень: при открытии меню расширяется вверх (как в FriendChatScreen)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: SizedBox(
                      height: 1,
                      child: ColoredBox(color: c.background),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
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
                // Нижняя строка ввода — полностью локальная для экрана бота
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: viewInsets.bottom,
                  child: ChatInputDock(
                    bottomPad: bottomPad,
                    onPointerActiveChanged: (active) {
                      _scrollBlocked.value = active;
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_showQuickChips)
                          _buildQuickSuggestionChips(context),
                        ChatInputBar(
                          controller: _textController,
                          focusNode: _inputFocusNode,
                          isBot: true,
                          isAttachMenuOpen: _showAttachMenu,
                          attachMenuGap: 8.0,
                          attachMenu: _isAttachMenuVisible && _attachT != null
                              ? AttachPeekMenu(
                                  animation: _attachT!,
                                  ghostLabel: l10n.chatAttachWhatCanIDo,
                                  onClose: _closeAttachMenu,
                                  inputLineCount: _inputLineCount,
                                  compactWidth: 48.0.w(context),
                                  items: [
                                    AttachMenuItem(
                                      svgPath: AppIcons.cameraLight,
                                      text: l10n.chatAttachTakePhoto,
                                      onTap: () {
                                        _closeAttachMenu();
                                        // TODO: реализовать открытие камеры
                                      },
                                    ),
                                    AttachMenuItem(
                                      svgPath: AppIcons.imageLight,
                                      text: l10n.chatAttachAddFiles,
                                      onTap: () {
                                        _closeAttachMenu();
                                        // TODO: реализовать выбор файлов/фото
                                      },
                                    ),
                                    AttachMenuItem(
                                      svgPath: AppIcons.location,
                                      text: l10n.chatAttachShareLocation,
                                      onTap: () {
                                        _closeAttachMenu();
                                        // TODO: реализовать шаринг локации
                                      },
                                    ),
                                    AttachMenuItem(
                                      svgPath: AppIcons.infoSquareLight,
                                      text: l10n.chatAttachWhatCanIDo,
                                      onTap: () {
                                        _chatScreenKey.currentState
                                            ?.resetChat();
                                        _closeAttachMenu();
                                      },
                                    ),
                                  ],
                                )
                              : null,
                          onAttachTap: _toggleAttachMenu,
                          onDisplayLineCountChanged: (lines) {
                            if (lines != _inputLineCount) {
                              setState(() => _inputLineCount = lines);
                            }
                          },
                          onSend: _handleSendText,
                          onVoiceRecordComplete: null,
                          onVoiceRecordCancel: null,
                          hintText: l10n.chatHintTypeMessage,
                        ),
                      ],
                    ),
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
