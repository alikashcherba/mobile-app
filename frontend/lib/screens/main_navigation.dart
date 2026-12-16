import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:ui' show ImageFilter, lerpDouble;
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/screens/home_screen.dart';
import 'package:brian_app/screens/chat_screen.dart';
import 'package:brian_app/screens/friends_screen.dart';
import 'package:brian_app/screens/rating_screen.dart'
    show RatingScreen, RatingScreenHeader;
import 'package:brian_app/screens/background_helper.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/screens/create_challenge_screen.dart';
import 'package:brian_app/widgets/expand_page_route.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/widgets/chat_input_bar.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/widgets/edge_faded_horizontal_strip.dart';
import 'package:brian_app/widgets/ghost_button_icon.dart';
import 'package:brian_app/screens/wallet_screen.dart';
import 'package:brian_app/data/challenge_categories.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/services/challenge_service.dart';
import 'package:brian_app/services/usage_limit_service.dart';
import 'package:brian_app/services/user_profile_service.dart';
import 'package:brian_app/utils/aura_currency.dart';
import 'package:brian_app/utils/usage_limit_messages.dart';
import 'package:brian_app/models/brain_script_ui.dart';
import 'package:brian_app/widgets/brain_quick_reply_chips.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with TickerProviderStateMixin {
  int _selectedIndex = 0;

  /// Индекс страницы до перехода (для корректного направления анимации в _onPageChanged после тапа).
  int _previousPageIndex = 0;

  /// Пока true, _onPageChanged не обновляет подсветку навбара для промежуточных страниц (только для целевой).
  bool _isProgrammaticPageChange = false;
  int _targetPageIndex = 0;

  /// Направление анимации заголовка (задаётся в момент перехода, чтобы не перезаписывалось onPageChanged).
  bool _headerAnimateFromLeftValue = true;
  final PageController _pageController = PageController(initialPage: 0);
  final TextEditingController _chatInputController = TextEditingController();
  final FocusNode _chatInputFocusNode = FocusNode();
  final GlobalKey<ChatScreenState> _chatScreenKey =
      GlobalKey<ChatScreenState>();
  final GlobalKey<HomeScreenState> _homeScreenKey = GlobalKey<HomeScreenState>();

  /// Колбэк отправки голоса в чат бота (регистрируется ChatScreen при монтировании).
  void Function(Duration)? _botSendVoice;

  late final AnimationController _bottomDockController;
  late final Animation<double> _bottomDockT;
  late final AnimationController _attachController;
  late final Animation<double> _attachT;
  bool _showChatAttachMenu = false;
  bool _isChatAttachMenuVisible = false;
  bool _sortMenuOpenFromTab = false;
  int _chatInputLines = 1;

  /// Быстрые чипы: только при пустом поле и без фокуса (как в чате с другом — при вводе строка ввода одна).
  bool get _botQuickChipsVisible =>
      _chatInputController.text.isEmpty && !_chatInputFocusNode.hasFocus;

  /// Быстрые подсказки над полем ввода на вкладке чата с ботом (горизонтальный скролл).
  static const double _kBotQuickChipsStripHeight = 36;
  static const double _kBotQuickChipsGapAboveInput = 10;
  final ScrollController _botQuickChipsScroll = ScrollController();

  /// true, пока палец на доке ввода — чтобы скроллился текст в овале, а не список сообщений.
  final ValueNotifier<bool> _pointerOnDock = ValueNotifier<bool>(false);
  bool _homeIsEmpty = false;
  bool _friendsIsEmpty = false;

  bool get _homeEmptyForGhost {
    if (_homeShowCategoryGrid) return false;
    if (_homeShowArchiveList) return _homeArchivedNotifier.value.isEmpty;
    return _homeChallengesNotifier.value.isEmpty;
  }

  bool get _friendsEmptyForGhost => UsersData.friends.isEmpty;

  /// Предыдущий кадр [PageController.page] на отрезке Home↔Friends (0…1) для знака наклона.
  double? _ghostSwipePrevPage;

  /// +1 — свайп в сторону Friends (page растёт), −1 — в сторону Home (убывает).
  double _ghostSwipeTiltSign = 1.0;

  /// Счётчик для перерисовки привидения при смене пустоты/вкладки (AnimatedBuilder слушает только [Listenable]).
  final ValueNotifier<int> _ghostEmptyRebuildTick = ValueNotifier(0);

  /// Прогресс «вылета» крупного привидения 0…1 (из круглой кнопки вверх и обратно).
  static const Duration _kGhostContentFlyDuration = Duration(milliseconds: 700);
  late final AnimationController _ghostContentFlyController;

  final ValueNotifier<List<Map<String, dynamic>>> _homeChallengesNotifier =
      ValueNotifier<List<Map<String, dynamic>>>([]);
  final ValueNotifier<List<Map<String, dynamic>>> _homeArchivedNotifier =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  /// Смещение контента влево, когда сверху открыт чат с ботом (0 = норма, -width/3 при открытом чате).
  final ValueNotifier<double> _botChatUnderlayOffset = ValueNotifier<double>(0);

  /// Смещение контента влево, когда открыт чат с другом (0 = норма, -width/3 при открытом чате).
  final ValueNotifier<double> _friendChatUnderlayOffset =
      ValueNotifier<double>(0);

  /// Поиск на главных страницах (активен при 2+ символах).
  String _homeSearchQuery = '';
  String _friendsSearchQuery = '';
  String _ratingSearchQuery = '';

  /// Индексы сортировки: Home 0=по дате создания, 1=по дедлайну, 2=по стоимости; Friends 0=непрочитанные, 1=по рейтингу, 2=по алфавиту; Rating 0=убывание, 1=возрастание, 2=моё место.
  int _homeSortIndex = 0;
  int _friendsSortIndex = 0;
  int _ratingSortIndex = 0;

  bool _homeShowCategoryGrid = true;
  String? _homeCategoryFilterId;
  bool _homeShowArchiveList = false;

  void _setHomeCategoryGrid(bool v) {
    setState(() {
      _homeShowCategoryGrid = v;
      if (v) {
        _homeCategoryFilterId = null;
        _homeShowArchiveList = false;
      }
    });
    _animateGhostFlyToTarget();
  }

  void _setHomeCategoryFilter(String? id) {
    setState(() {
      _homeCategoryFilterId = id;
      _homeShowArchiveList = false;
    });
    _animateGhostFlyToTarget();
  }

  void _openHomeArchiveList() {
    setState(() {
      _homeShowArchiveList = true;
      _homeCategoryFilterId = null;
      _homeShowCategoryGrid = false;
    });
    _animateGhostFlyToTarget();
  }

  void _openChatAttachMenu() {
    // Откладываем открытие меню на следующий кадр, чтобы не терять фокус
    // с поля ввода и не вызывать мигание клавиатуры при тапе по кнопке.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _showChatAttachMenu = true;
        _isChatAttachMenuVisible = true;
      });
      _attachController.forward(from: 0);
    });
  }

  void _closeChatAttachMenu() {
    if (!_isChatAttachMenuVisible) return;
    setState(() {
      _showChatAttachMenu = false;
    });
    _attachController.reverse();
  }

  bool get _anyMenuOpen => _showChatAttachMenu || _sortMenuOpenFromTab;

  /// Расстояние от верхнего края овала ввода до нижнего края меню вложений в чате.
  static const _chatAttachMenuGapAboveDock = 20.0;

  /// Масштаб дока / кнопки-привидения (1.0 = базовый размер).
  static const _centerButtonScale = 1.15;

  /// Доля ширины привидения, которой оно наезжает на glass-док справа.
  static const _ghostNavOverlapFactor = 0.42;

  /// Индекс страницы PageView (0=Home, 1=Friends, 2=Rating) -> индекс навбара (0, 2, 3).
  int _pageToNavIndex(int pageIndex) {
    if (pageIndex == 0) return 0;
    if (pageIndex == 1) return 2;
    return 3;
  }

  /// Индекс навбара (0, 2, 3) -> индекс страницы PageView.
  int _navToPageIndex(int navIndex) {
    if (navIndex == 0) return 0;
    if (navIndex == 2) return 1;
    return 2;
  }

  void _onPageChanged(int pageIndex) {
    if (_isProgrammaticPageChange && pageIndex != _targetPageIndex) {
      return;
    }
    if (_isProgrammaticPageChange) {
      _isProgrammaticPageChange = false;
    }
    final index = _pageToNavIndex(pageIndex);
    final oldPage = _previousPageIndex;
    final newPage = pageIndex;
    final fromLeft =
        (newPage == 0 && oldPage != 0) ? false : (newPage >= oldPage);
    setState(() {
      _headerAnimateFromLeftValue = fromLeft;
      _selectedIndex = index;
      _showChatAttachMenu = false;
      _isChatAttachMenuVisible = false;
      _sortMenuOpenFromTab = false;
      _previousPageIndex = newPage;
    });
    _ghostEmptyRebuildTick.value++;
    _animateGhostFlyToTarget();
    _attachController.reset();
    _bottomDockController.reverse();
  }

  void _applyNavIndex(int index) {
    final oldPage = _pageIndex;
    final newPage = _navToPageIndex(index);
    final fromLeft =
        (newPage == 0 && oldPage != 0) ? false : (newPage >= oldPage);
    setState(() {
      _previousPageIndex = oldPage;
      _headerAnimateFromLeftValue = fromLeft;
      _selectedIndex = index;
      _showChatAttachMenu = false;
      _isChatAttachMenuVisible = false;
      _sortMenuOpenFromTab = false;
    });
    _ghostEmptyRebuildTick.value++;
    _animateGhostFlyToTarget();
    _attachController.reset();
    if (index == 1) {
      _bottomDockController.forward();
    } else {
      _bottomDockController.reverse();
    }
  }

  /// Иконка первой вкладки: сетка категорий → Category, список → List (Bold/Light).
  String _homeNavIconPath() {
    if (_homeShowCategoryGrid) {
      return _selectedIndex == 0 ? AppIcons.category : AppIcons.categoryLight;
    }
    return _selectedIndex == 0 ? AppIcons.list : AppIcons.listLight;
  }

  void _onHomeTabTapped() {
    if (_selectedIndex == 0) {
      _setHomeCategoryGrid(!_homeShowCategoryGrid);
    } else {
      _onItemTapped(0);
    }
  }

  void _onItemTapped(int index) {
    final wasOnChat = _selectedIndex == 1;
    // Если выходим из центрального чата — явно снимаем фокус только с поля чата,
    // не трогая возможный фокус на других экранах (например, поиск).
    if (wasOnChat && index != 1) {
      _chatInputFocusNode.unfocus();
    }
    if (index == 1) {
      _applyNavIndex(1);
    } else {
      _applyNavIndex(index);
      final pageIndex = _navToPageIndex(index);
      _targetPageIndex = pageIndex;
      _isProgrammaticPageChange = true;
      void doAnimate() {
        if (!_pageController.hasClients) {
          _isProgrammaticPageChange = false;
          return;
        }
        _pageController
            .animateToPage(
          pageIndex,
          duration: AppTokens.duration280,
          curve: Curves.easeInOutCubic,
        )
            .then((_) {
          if (mounted) setState(() => _isProgrammaticPageChange = false);
        });
      }

      if (wasOnChat) {
        WidgetsBinding.instance.addPostFrameCallback((_) => doAnimate());
      } else {
        doAnimate();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _bottomDockController = AnimationController(
      vsync: this,
      duration: AppTokens.dockForward,
      reverseDuration: AppTokens.dockReverse,
    );
    _bottomDockT = CurvedAnimation(
      parent: _bottomDockController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    _attachController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      reverseDuration: const Duration(milliseconds: 260),
    );
    _attachT = CurvedAnimation(
      parent: _attachController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInOutCubic,
    );
    _attachController.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && _isChatAttachMenuVisible) {
        if (!mounted) return;
        setState(() {
          _isChatAttachMenuVisible = false;
        });
      }
    });

    _chatInputController.addListener(_handleChatTextChanged);

    _ghostContentFlyController = AnimationController(
      vsync: this,
      duration: _kGhostContentFlyDuration,
      reverseDuration: const Duration(milliseconds: 520),
    );
    _pageController.addListener(_onPageControllerForGhost);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ghostContentFlyController.value = _ghostTargetProgress();
      if (_pageController.hasClients) {
        _pageController.position.isScrollingNotifier.addListener(
          _onPageScrollIdleForGhost,
        );
      }
    });
  }

  double _ghostTargetProgress() {
    // Крупное привидение только на пустых Home/Friends; в чате бота — всегда скрыто.
    if (_selectedIndex == 1) return 0.0;
    final p = _pageController.hasClients
        ? (_pageController.page ?? 0.0).clamp(0.0, 2.0)
        : 0.0;
    return _ghostProgressFromPageOffset(p);
  }

  bool get _showLargeGhostOverlay =>
      _selectedIndex != 1 && _ghostFlyProgressForPaint() > 1e-3;

  void _onPageControllerForGhost() {
    if (!_pageController.hasClients) return;
    if (_pageController.position.isScrollingNotifier.value) {
      _ghostContentFlyController.value = _ghostTargetProgress();
    }
  }

  void _onPageScrollIdleForGhost() {
    if (!_pageController.hasClients) return;
    if (_pageController.position.isScrollingNotifier.value) return;
    final target = _ghostTargetProgress();
    if ((_ghostContentFlyController.value - target).abs() > 1e-3) {
      _ghostContentFlyController.value = target;
    }
  }

  void _animateGhostFlyToTarget() {
    if (_pageController.hasClients &&
        _pageController.position.isScrollingNotifier.value) {
      _ghostContentFlyController.value = _ghostTargetProgress();
      return;
    }
    if (_ghostContentFlyController.isAnimating) {
      _ghostContentFlyController.stop();
    }
    _ghostContentFlyController.animateTo(
      _ghostTargetProgress(),
      duration: _kGhostContentFlyDuration,
      curve: Curves.easeOutCubic,
    );
  }

  /// Прогресс «вылета» привидения 0…1 по позиции PageView (0=Home, 1=Friends, 2=Rating).
  /// Коридор 0…1 — Home↔Friends; 1…2 — пустой Friends↔заполненный Rating (при пустых друзьях).
  double _ghostProgressFromPageOffset(double p) {
    final homeEmpty = _homeEmptyForGhost;
    final friendsEmpty = _friendsEmptyForGhost;
    if (p <= 1.0) {
      if (homeEmpty && friendsEmpty) return 1.0;
      if (homeEmpty && !friendsEmpty) {
        return (1.0 - p).clamp(0.0, 1.0);
      }
      if (!homeEmpty && friendsEmpty) {
        return p.clamp(0.0, 1.0);
      }
      return 0.0;
    }
    if (p <= 2.0 && friendsEmpty) {
      return (2.0 - p).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  double _ghostFlyProgressForPaint() => _ghostContentFlyController.value;

  /// Макс. угол наклона (рад) при свайпе пустой Home ↔ пустой Friends; 0 на границах, плавно в середине.
  static const double _kGhostSwipeTiltMaxRad = 0.2;

  /// Наклон от доли [0,1] между страницами 0 и 1; [sign] ±1 — вправо/влево по направлению свайпа.
  double _ghostTiltFromHomeFriendsPageFraction(
      double pageFraction, double sign) {
    if (!_homeEmptyForGhost || !_friendsEmptyForGhost) return 0.0;
    final t = pageFraction.clamp(0.0, 1.0);
    final s = math.sin(math.pi * t);
    return sign * _kGhostSwipeTiltMaxRad * s * s;
  }

  double _botQuickChipsExtraHeight(BuildContext context) =>
      _kBotQuickChipsGapAboveInput.h(context) +
      _kBotQuickChipsStripHeight.h(context);

  /// Как в [ChatInputBar]: `_ovalHeight` + (строки−1)×18 — в логических px, без `.h()`.
  static double _botChatInputBarHeightPx(int lineCount) {
    const oval = 48.0;
    const step = 18.0;
    final n = lineCount.clamp(1, 12);
    return oval + (n - 1) * step;
  }

  /// Запас под scaled padding в [ChatInputBar], чипы и дробный layout (иначе Column переполняет док).
  static const double _kBotChatDockLayoutFudge = 28.0;

  /// Отступ снизу у контента чата под док с чипами + строкой ввода.
  double _botChatContentBottomInset(BuildContext context) {
    final chipsH =
        _botQuickChipsVisible ? _botQuickChipsExtraHeight(context) : 0.0;
    return chipsH +
        _botChatInputBarHeightPx(_chatInputLines) +
        _kBotChatDockLayoutFudge +
        8.h(context);
  }

  Widget _buildBotQuickSuggestionChips(BuildContext context) {
    final scriptChips = _chatScreenKey.currentState?.scriptChips;
    if (scriptChips != null && scriptChips.isNotEmpty) {
      final reviewRow =
          scriptChips.every((c) => c.fullWidth) && scriptChips.length == 3;
      return BrainQuickReplyChips(
        chips: scriptChips,
        scrollController: reviewRow ? null : _botQuickChipsScroll,
        stripHeight: _kBotQuickChipsStripHeight,
        gapAboveInput: _kBotQuickChipsGapAboveInput,
        onChipTap: (value) {
          _chatScreenKey.currentState?.sendMessageFromDock(value);
        },
      );
    }

    final labels = <String>[
      _l10n.botChatQuickCreateChallenge,
      _l10n.botChatQuickHowItWorks,
      _l10n.botChatQuickChallengeFriend,
      _l10n.botChatQuickWallet,
      _l10n.botChatQuickAskAnything,
      _l10n.botChatQuickJustChat,
    ];
    final chips = labels
        .map((t) => BrainChipOption(label: t, sendValue: t))
        .toList(growable: false);
    return BrainQuickReplyChips(
      chips: chips,
      scrollController: _botQuickChipsScroll,
      stripHeight: _kBotQuickChipsStripHeight,
      gapAboveInput: _kBotQuickChipsGapAboveInput,
      onChipTap: (value) {
        _chatScreenKey.currentState?.sendMessageFromDock(value);
      },
    );
  }

  @override
  void dispose() {
    _botChatUnderlayOffset.dispose();
    _friendChatUnderlayOffset.dispose();
    _homeChallengesNotifier.dispose();
    _homeArchivedNotifier.dispose();
    _chatInputController.removeListener(_handleChatTextChanged);
    _chatInputController.dispose();
    _chatInputFocusNode.dispose();
    _ghostEmptyRebuildTick.dispose();
    _pageController.removeListener(_onPageControllerForGhost);
    if (_pageController.hasClients) {
      _pageController.position.isScrollingNotifier
          .removeListener(_onPageScrollIdleForGhost);
    }
    _ghostContentFlyController.dispose();
    _pageController.dispose();
    _bottomDockController.dispose();
    _attachController.dispose();
    _botQuickChipsScroll.dispose();
    super.dispose();
  }

  void _handleHomeEmptyChanged(bool isEmpty) {
    if (_homeIsEmpty != isEmpty) {
      setState(() {
        _homeIsEmpty = isEmpty;
      });
      _ghostEmptyRebuildTick.value++;
      _animateGhostFlyToTarget();
    }
  }

  void _handleFriendsEmptyChanged(bool isEmpty) {
    if (_friendsIsEmpty != isEmpty) {
      setState(() {
        _friendsIsEmpty = isEmpty;
      });
      _ghostEmptyRebuildTick.value++;
      _animateGhostFlyToTarget();
    }
  }

  /// Индекс страницы свайпа: 0=Home, 1=Friends, 2=Rating (без чата).
  int get _pageIndex {
    if (_selectedIndex == 0) return 0;
    if (_selectedIndex == 2) return 1;
    return 2;
  }

  /// Направление анимации заголовка (задаётся в _applyNavIndex и _onPageChanged).
  bool get _headerAnimateFromLeft => _headerAnimateFromLeftValue;
  AppLocalizations get _l10n => AppLocalizations.of(context);

  Future<void> _handleChallengeCreated(Map<String, dynamic> challenge) async {
    try {
      await UsageLimitService.instance.consume(UsageLimitKind.challengeCreate);
    } on UsageLimitExceeded catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(usageLimitExceededMessage(l10n, e.kind, e.result)),
        ),
      );
      return;
    }

    Map<String, dynamic> saved;
    try {
      saved = await ChallengeService.instance.createChallenge(challenge);
    } catch (_) {
      saved = ChallengeService.prepareChallengeForUi(challenge);
    }
    final stake = AuraCurrency.stakeToAura(saved['bet'] ?? saved['stake']);
    if (stake > 0) {
      await UserProfileService().deductAura(stake);
    }
    _homeScreenKey.currentState?.addChallenge(saved);
    if (!mounted) return;
    setState(() {
      _homeShowCategoryGrid = false;
      _homeCategoryFilterId = null;
    });
    _animateGhostFlyToTarget();
  }

  @override
  Widget build(BuildContext context) {
    void onSortMenuOpen(bool open) {
      if (_sortMenuOpenFromTab != open) {
        setState(() => _sortMenuOpenFromTab = open);
      }
    }

    final dataPresentationSuffix =
        '${FirebaseAuth.instance.currentUser?.uid ?? ''}_'
        '${UsersData.isLiveSession}_${UsersData.devMockDataPresentationEnabled}';

    final List<Widget> swipeableContent = [
      KeyedSubtree(
        key: ValueKey<String>('home_$dataPresentationSuffix'),
        child: HomeScreen(
          key: _homeScreenKey,
          onChallengeCreated: _handleChallengeCreated,
          onEmptyStateChanged: _handleHomeEmptyChanged,
          contentOnly: true,
          challengesNotifier: _homeChallengesNotifier,
          archivedChallengesNotifier: _homeArchivedNotifier,
          onSortMenuOpen: onSortMenuOpen,
          searchQuery: _homeSearchQuery,
          sortIndex: _homeSortIndex,
          onSortIndexSelected: (i) => setState(() => _homeSortIndex = i),
          showCategoryGrid: _homeShowCategoryGrid,
          onShowCategoryGridChanged: _setHomeCategoryGrid,
          categoryFilterId: _homeCategoryFilterId,
          onCategoryFilterChanged: _setHomeCategoryFilter,
          showArchiveList: _homeShowArchiveList,
          onSelectArchiveList: _openHomeArchiveList,
          friendChatUnderlayNotifier: _friendChatUnderlayOffset,
        ),
      ),
      FriendsScreen(
        key: ValueKey<String>('friends_$dataPresentationSuffix'),
        onEmptyStateChanged: _handleFriendsEmptyChanged,
        contentOnly: true,
        friendChatUnderlayNotifier: _friendChatUnderlayOffset,
        searchQuery: _friendsSearchQuery,
        sortIndex: _friendsSortIndex,
        onSortIndexSelected: (i) => setState(() => _friendsSortIndex = i),
      ),
      RatingScreen(
        key: ValueKey<String>('rating_$dataPresentationSuffix'),
        contentOnly: true,
        searchQuery: _ratingSearchQuery,
        sortIndex: _ratingSortIndex,
        onSortIndexSelected: (i) => setState(() => _ratingSortIndex = i),
      ),
    ];
    final chatScreen = ListenableBuilder(
      listenable: _chatInputController,
      builder: (context, _) {
        return ChatScreen(
          key: _chatScreenKey,
          onBack: () {
            HapticService.instance.selectionClick();
            _onItemTapped(0);
          },
          onScriptChipsChanged: () {
            if (mounted) setState(() {});
          },
          onScriptChallengeCreated: _handleChallengeCreated,
          onNavigateToHome: () => _onItemTapped(0),
          scrollBlockedNotifier: _pointerOnDock,
          contentBottomInset: _botChatContentBottomInset(context),
          registerVoiceSender: (void Function(Duration)? send) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if (_botSendVoice != send) {
                setState(() => _botSendVoice = send);
              }
            });
          },
        );
      },
    );

    final padding = MediaQuery.paddingOf(context);
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final systemBottomInset = math.max(padding.bottom, viewPadding.bottom);
    // Только для Home / Friends / Rating клавиатура поверх контента без изменения высоты экрана; для чата — ресайз.
    final resizeToAvoidKeyboard = _selectedIndex == 1;
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: resizeToAvoidKeyboard,
      body: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              // В обычных вкладках (Home/Friends/Rating) тап по фону
              // снимает фокус с полей ввода. В центральном чате
              // оставляем фокус, чтобы при тапах по доку/привидению
              // клавиатура не пряталась.
              if (_selectedIndex != 1) {
                FocusScope.of(context).unfocus();
              }
              if (_showChatAttachMenu) {
                _closeChatAttachMenu();
              }
            },
            child: LayoutBuilder(
              builder: (context, constraints) {
                /// Высота заголовка (обе строки: топ-бар + название/кнопки); блюр в активном режиме = высота основного блока.
                const double headerHeight = 135;
                final fullHeight = constraints.maxHeight;

                // Базовая высота блюра, когда чат-бот закрыт (для обычных вкладок).
                final double baseClosedHeight = 95.h(context);

                // Для экрана чат-бота: высота блюра должна уменьшаться до высоты блока ввода
                // (его нижний padding + собственная высота овала).
                double closedHeight;
                if (_selectedIndex == 1) {
                  final bottomPad = systemBottomInset + 5.h(context);
                  final extraLines = (_chatInputLines - 1).clamp(0, 11);
                  final extraHeight =
                      18.0.h(context) * extraLines * _bottomDockT.value;
                  final double baseCenterSize =
                      64.0.h(context) * _centerButtonScale;
                  final double dockHeight =
                      (64.h(context) + extraHeight) > baseCenterSize
                          ? 64.h(context) + extraHeight
                          : baseCenterSize;
                  final quickChips = _botQuickChipsVisible
                      ? _kBotQuickChipsGapAboveInput.h(context) +
                          _kBotQuickChipsStripHeight.h(context)
                      : 0.0;
                  closedHeight = dockHeight + bottomPad + quickChips;
                } else {
                  closedHeight = baseClosedHeight;
                }

                final mainBlockHeight = (fullHeight - headerHeight)
                    .clamp(closedHeight, double.infinity);

                return ValueListenableBuilder<double>(
                  valueListenable: _botChatUnderlayOffset,
                  builder: (_, botOffset, __) {
                    return ValueListenableBuilder<double>(
                      valueListenable: _friendChatUnderlayOffset,
                      builder: (_, friendOffset, __) {
                        return Transform.translate(
                          offset: Offset(botOffset + friendOffset, 0),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Вместе с вкладками (иначе при свайпе чата виден только статичный градиент).
                              // Важно тянуть до самого низа экрана, чтобы за системной
                              // gesture-полоской не просвечивал чёрный фон ОС.
                              Positioned(
                                top: -padding.top,
                                left: -padding.left,
                                right: -padding.right,
                                bottom: -viewPadding.bottom,
                                child: IgnorePointer(
                                  child: Container(
                                    decoration:
                                        AppBackground.mainGradientThemed(
                                            context),
                                  ),
                                ),
                              ),
                              // Чат всегда в дереве — история и скролл не сбрасываются при уходе на другую вкладку.
                              Positioned.fill(
                                child: IgnorePointer(
                                  ignoring: _selectedIndex != 1,
                                  child: AnimatedBuilder(
                                    animation: _bottomDockT,
                                    builder: (context, _) {
                                      final onChat = _selectedIndex == 1;
                                      final t = onChat
                                          ? _bottomDockT.value.clamp(0.0, 1.0)
                                          : 1.0;
                                      const expandEnd = 0.62;
                                      final expandT =
                                          (t / expandEnd).clamp(0.0, 1.0);
                                      final expandCurve = onChat
                                          ? Curves.easeOutCubic
                                              .transform(expandT)
                                          : 1.0;
                                      final scale = 0.35 + 0.65 * expandCurve;
                                      final floatY =
                                          onChat ? 18.0 * (1.0 - expandCurve) : 0.0;
                                      final opacity = onChat
                                          ? Curves.easeOut.transform(
                                              (t / 0.35).clamp(0.0, 1.0),
                                            )
                                          : 0.0;
                                      return Transform.translate(
                                        offset: Offset(0, floatY),
                                        child: Transform.scale(
                                          alignment: Alignment.center,
                                          scale: scale,
                                          child: Opacity(
                                            opacity: opacity,
                                            child: chatScreen,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              if (_selectedIndex != 1)
                                Positioned.fill(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      bottom:
                                          (systemBottomInset + 5.h(context)) +
                                              (64.0.h(context) / 2),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SafeArea(
                                          bottom: false,
                                          child: IndexedStack(
                                            index: _pageIndex,
                                            children: [
                                              HomeScreenHeader(
                                                key: ValueKey(
                                                    'home_$_headerAnimateFromLeft'),
                                                isActive: _pageIndex == 0,
                                                animateLeftToRight:
                                                    _headerAnimateFromLeft,
                                                onSortMenuOpen: onSortMenuOpen,
                                                challengesNotifier:
                                                    _homeChallengesNotifier,
                                                onSearchQueryChanged: (q) =>
                                                    setState(() =>
                                                        _homeSearchQuery = q),
                                                sortIndex: _homeSortIndex,
                                                onSortIndexSelected: (i) =>
                                                    setState(() =>
                                                        _homeSortIndex = i),
                                                showCategoryGrid:
                                                    _homeShowCategoryGrid,
                                                onShowCategoryGridChanged:
                                                    _setHomeCategoryGrid,
                                                headlineTitle:
                                                    homeChallengesLineTitle(
                                                  AppLocalizations.of(context),
                                                  showCategoryGrid:
                                                      _homeShowCategoryGrid,
                                                  categoryFilterId:
                                                      _homeCategoryFilterId,
                                                  showArchiveList:
                                                      _homeShowArchiveList,
                                                ),
                                              ),
                                              FriendsScreenHeader(
                                                key: ValueKey(
                                                    'friends_$_headerAnimateFromLeft'),
                                                isActive: _pageIndex == 1,
                                                animateLeftToRight:
                                                    _headerAnimateFromLeft,
                                                onSortMenuOpen: onSortMenuOpen,
                                                onSearchQueryChanged: (q) =>
                                                    setState(() =>
                                                        _friendsSearchQuery =
                                                            q),
                                                sortIndex: _friendsSortIndex,
                                                onSortIndexSelected: (i) =>
                                                    setState(() =>
                                                        _friendsSortIndex = i),
                                              ),
                                              RatingScreenHeader(
                                                key: ValueKey(
                                                    'rating_$_headerAnimateFromLeft'),
                                                isActive: _pageIndex == 2,
                                                animateLeftToRight:
                                                    _headerAnimateFromLeft,
                                                onSortMenuOpen: onSortMenuOpen,
                                                onSearchQueryChanged: (q) =>
                                                    setState(() =>
                                                        _ratingSearchQuery = q),
                                                sortIndex: _ratingSortIndex,
                                                onSortIndexSelected: (i) =>
                                                    setState(() =>
                                                        _ratingSortIndex = i),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Expanded(
                                          child: Listener(
                                            onPointerDown: (_) {},
                                            child: PageView(
                                              controller: _pageController,
                                              onPageChanged: _onPageChanged,
                                              physics:
                                                  const PageScrollPhysics(),
                                              children: swipeableContent,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                              // Bottom dock: nav bar или chat input (отступ с учетом system/navbar)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: systemBottomInset,
                                child: Listener(
                                  onPointerDown: (_) =>
                                      _pointerOnDock.value = true,
                                  onPointerUp: (_) =>
                                      _pointerOnDock.value = false,
                                  onPointerCancel: (_) =>
                                      _pointerOnDock.value = false,
                                  child: RepaintBoundary(
                                    child: _buildAnimatedBottomDock(),
                                  ),
                                ),
                              ),

                              // Крупное привидение: только пустые Home/Friends, не в чате бота.
                              AnimatedBuilder(
                                animation: Listenable.merge([
                                  _pageController,
                                  _ghostContentFlyController,
                                  _ghostEmptyRebuildTick,
                                ]),
                                builder: (context, child) {
                                  if (!_showLargeGhostOverlay) {
                                    return const SizedBox.shrink();
                                  }
                                  final progress = _ghostFlyProgressForPaint();
                                  return Positioned.fill(
                                    child: IgnorePointer(
                                      child: Align(
                                        alignment: Alignment.lerp(
                                          // У дока: справа поверх навбара (как на референсах).
                                          const Alignment(0.78, 0.97),
                                          const Alignment(0.0, 0.08),
                                          progress,
                                        )!,
                                        child: Opacity(
                                          opacity: progress.clamp(0.0, 1.0),
                                          child: Builder(
                                            builder: (context) {
                                              double tilt = 0.0;
                                              if (_homeEmptyForGhost &&
                                                  _friendsEmptyForGhost &&
                                                  _pageController.hasClients) {
                                                final p = _pageController.page;
                                                if (p != null &&
                                                    p >= 0.0 &&
                                                    p <= 1.0) {
                                                  final prev =
                                                      _ghostSwipePrevPage;
                                                  if (prev != null) {
                                                    final d = p - prev;
                                                    if (d.abs() > 1e-8) {
                                                      _ghostSwipeTiltSign =
                                                          d > 0 ? 1.0 : -1.0;
                                                    }
                                                  }
                                                  _ghostSwipePrevPage = p;
                                                  tilt =
                                                      _ghostTiltFromHomeFriendsPageFraction(
                                                          p,
                                                          _ghostSwipeTiltSign);
                                                } else {
                                                  _ghostSwipePrevPage = null;
                                                }
                                              } else {
                                                _ghostSwipePrevPage = null;
                                              }
                                              return Transform.rotate(
                                                angle: tilt,
                                                alignment: Alignment.center,
                                                child: Transform.scale(
                                                  scale: 0.15 + 0.85 * progress,
                                                  child: child,
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                                child: FloatingAnimation(
                                  child: Image.asset(
                                    'assets/images/dead_ghost.png',
                                    height: Responsive.ghostHeroHeight(context),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBottomDock() {
    // Симметричные отступы — иначе весь док (навбар на главных вкладках) визуально уезжает вправо.
    final h = AppTokens.spacing20.w(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: h),
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _bottomDockT,
          _attachT,
          _ghostContentFlyController,
          _chatInputController,
          _chatInputFocusNode,
        ]),
        builder: (context, child) {
          final t = _bottomDockT.value;
          final chatOpacity = t.clamp(0.0, 1.0);

          return LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final double baseCenterSize =
                  64.0.h(context) * _centerButtonScale;
              // На вкладке чата высота дока = высота чат-бара + (опционально) высота меню вложений.
              final double dockHeight;
              if (_selectedIndex == 1) {
                final baseInputHeight =
                    _botChatInputBarHeightPx(_chatInputLines) +
                        _kBotChatDockLayoutFudge;
                final quickChips = _botQuickChipsVisible
                    ? _botQuickChipsExtraHeight(context)
                    : 0.0;
                // Примерная высота меню "peek" (призрак + тёмный блочок).
                // Держим заметный запас по высоте, чтобы меню + бар гарантированно влезали.
                final double menuExtraHeight = 270.0.h(context);
                dockHeight = baseInputHeight +
                    quickChips +
                    (_isChatAttachMenuVisible ? menuExtraHeight : 0.0);
              } else {
                // Вне чата: фиксированная высота (без строк чата / t), чтобы овалы не прыгали.
                dockHeight = baseCenterSize;
              }

              /// --- Фазы с перекрытием: чат → привидение справа → ввод ---
              const centerButtonStart = 0.18;
              const centerButtonEnd = 0.82;
              final centerButtonT = ((t - centerButtonStart) /
                      (centerButtonEnd - centerButtonStart))
                  .clamp(0.0, 1.0);
              final centerButtonCurve =
                  Curves.easeInOutCubic.transform(centerButtonT);

              /// Привидение справа поверх дока → при входе в чат уменьшается и уезжает влево.
              final double ghostStartSize = baseCenterSize;
              final double ghostEndSize = 44.w(context);
              final ghostSize = lerpDouble(
                      ghostStartSize, ghostEndSize, centerButtonCurve) ??
                  ghostStartSize;

              final ghostStartLeft = width - ghostStartSize;
              const ghostEndLeft = 0.0;
              final ghostLeft = lerpDouble(
                      ghostStartLeft, ghostEndLeft, centerButtonCurve) ??
                  ghostStartLeft;

              // Чуть выше центра дока — «сидит» сверху справа на навбаре.
              final ghostTop = (dockHeight - ghostSize) / 2 - 10.h(context);

              final hitSize = lerpDouble(
                      baseCenterSize, 40.w(context), centerButtonCurve) ??
                  baseCenterSize;

              // Запас справа у glass-дока, чтобы привидение наезжало на край.
              final navRightInset =
                  ghostStartSize * (1.0 - _ghostNavOverlapFactor);

              final homeEmpty = _homeEmptyForGhost;
              final friendsEmpty = _friendsEmptyForGhost;

              // Маленькое привидение: перекрёст с крупным при «вылете» (1 − progress).
              final flyP = _ghostContentFlyController.value;
              double navGhostOpacity = 0.0;
              if (!_showChatAttachMenu) {
                if (_selectedIndex == 3) {
                  navGhostOpacity = friendsEmpty
                      ? (flyP > 1e-3 ? (1.0 - flyP) : 1.0)
                      : 1.0;
                } else if (_selectedIndex == 0) {
                  navGhostOpacity = homeEmpty
                      ? (1.0 - flyP).clamp(0.0, 1.0)
                      : (flyP > 1e-3 ? (1.0 - flyP) : 1.0);
                } else if (_selectedIndex == 2) {
                  navGhostOpacity = friendsEmpty
                      ? (1.0 - flyP).clamp(0.0, 1.0)
                      : (flyP > 1e-3 ? (1.0 - flyP) : 1.0);
                } else if (_selectedIndex == 1) {
                  navGhostOpacity = 1.0;
                }
              }

              return SizedBox(
                height: dockHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    /// Glass dock: плавное затухание при переходе в чат
                    IgnorePointer(
                      ignoring: t > 0.25,
                      child: Opacity(
                        opacity: Curves.easeInCubic
                            .transform((1.0 - t).clamp(0.0, 1.0)),
                        child: Padding(
                          padding: EdgeInsets.only(right: navRightInset),
                          child: _buildGlassNavBar(context),
                        ),
                      ),
                    ),

                    /// Привидение — картинка справа поверх навбара (без круглой подложки)
                    Positioned(
                      left: ghostLeft - (hitSize - ghostSize) / 2,
                      top: ghostTop - (hitSize - ghostSize) / 2,
                      child: IgnorePointer(
                        ignoring: _selectedIndex == 1 && t >= 0.92,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          opacity: _selectedIndex == 1 && t >= 0.88
                              ? 0.0
                              : navGhostOpacity,
                          child: SizedBox(
                            width: hitSize,
                            height: hitSize,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _onItemTapped(1),
                              child: Center(
                                child: SizedBox(
                                  width: ghostSize,
                                  height: ghostSize,
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: GhostButtonIcon(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    /// CHAT INPUT: из центральной кнопки вправо появляются овал ввода и кнопка отправить (как круглые кнопки в меню настроек)
                    if (_selectedIndex == 1)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        top: 0,
                        child: IgnorePointer(
                          ignoring: chatOpacity < 0.5,
                          child: AnimatedBuilder(
                            animation: _bottomDockT,
                            builder: (context, _) {
                              final t = _bottomDockT.value.clamp(0.0, 1.0);
                              const inputBarStart = 0.48;
                              const inputBarEnd = 1.0;
                              final inputBarT = ((t - inputBarStart) /
                                      (inputBarEnd - inputBarStart))
                                  .clamp(0.0, 1.0);
                              // Очень мягко: медленное появление и мягкое «приземление»
                              final slideCurve =
                                  Curves.easeOut.transform(inputBarT);
                              final opacityCurve =
                                  Curves.easeOut.transform(inputBarT);
                              final scaleCurve =
                                  Curves.easeOut.transform(inputBarT);
                              final slideFromLeft =
                                  width * 0.04 * (1.0 - slideCurve);
                              final inputScale = 0.98 + 0.02 * scaleCurve;
                              return Opacity(
                                opacity: chatOpacity * opacityCurve,
                                child: Transform.translate(
                                  offset: Offset(-slideFromLeft, 0),
                                  child: Transform.scale(
                                    alignment: Alignment.centerLeft,
                                    scale: inputScale,
                                    child: Stack(
                                      clipBehavior: Clip.hardEdge,
                                      fit: StackFit.expand,
                                      alignment: Alignment.bottomCenter,
                                      children: [
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: 0,
                                          child: ChatInputBar(
                                            controller: _chatInputController,
                                            focusNode: _chatInputFocusNode,
                                            isBot: true,
                                            attachMenuGap: 8.0,
                                            attachMenu: _isChatAttachMenuVisible
                                                ? AttachPeekMenu(
                                                    animation: _attachT,
                                                    ghostLabel: _l10n
                                                        .chatAttachGhostLabel,
                                                    onClose:
                                                        _closeChatAttachMenu,
                                                    inputLineCount:
                                                        _chatInputLines,
                                                    items: [
                                                      AttachMenuItem(
                                                        svgPath: AppIcons
                                                            .cameraLight,
                                                        text: _l10n
                                                            .chatAttachTakePhoto,
                                                      ),
                                                      AttachMenuItem(
                                                        svgPath:
                                                            AppIcons.imageLight,
                                                        text: _l10n
                                                            .chatAttachAddFiles,
                                                      ),
                                                      AttachMenuItem(
                                                        svgPath:
                                                            AppIcons.location,
                                                        text: _l10n
                                                            .chatAttachShareLocation,
                                                      ),
                                                      AttachMenuItem(
                                                        svgPath: AppIcons
                                                            .infoSquareLight,
                                                        text: _l10n
                                                            .chatAttachWhatCanIDo,
                                                        onTap: () {
                                                          _chatScreenKey
                                                              .currentState
                                                              ?.resetChat();
                                                        },
                                                      ),
                                                    ],
                                                  )
                                                : null,
                                            isAttachMenuOpen:
                                                _showChatAttachMenu,
                                            onAttachTap: () {
                                              if (_showChatAttachMenu) {
                                                _closeChatAttachMenu();
                                              } else {
                                                _openChatAttachMenu();
                                              }
                                            },
                                            onSend: (text) {
                                              _chatScreenKey.currentState
                                                  ?.sendMessageFromDock(text);
                                            },
                                            onVoiceRecordComplete: (duration) {
                                              // Голос всегда отправляем через зарегистрированный колбэк,
                                              // а если по какой-то причине он ещё не установлен — напрямую в экран чата.
                                              if (_botSendVoice != null) {
                                                _botSendVoice!(duration);
                                              } else {
                                                _chatScreenKey.currentState
                                                    ?.sendVoiceFromDock(
                                                        duration);
                                              }
                                            },
                                            onVoiceRecordCancel: () {},
                                            onDisplayLineCountChanged: (lines) {
                                              if (lines != _chatInputLines) {
                                                setState(() =>
                                                    _chatInputLines = lines);
                                              }
                                            },
                                            hintText: _l10n.chatHintTypeMessage,
                                          ),
                                        ),
                                        if (_botQuickChipsVisible)
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            bottom: _botChatInputBarHeightPx(
                                                _chatInputLines),
                                            child:
                                                _buildBotQuickSuggestionChips(
                                                    context),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),

                    // Полупрозрачный слой для закрытия меню по тапу в любую область
                    if (_selectedIndex == 1 && _showChatAttachMenu)
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () {
                            _closeChatAttachMenu();
                          },
                          child: const SizedBox.shrink(),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _openCreateChallenge() {
    final hidePageHeader = ValueNotifier<bool>(false);
    openExpandPage(
      context,
      title: _l10n.navCreateChallenge,
      scrollable: false,
      hidePageHeader: hidePageHeader,
      headerTrailing: BrianAuraBalanceChip(
        onTap: (btnCtx) {
          HapticService.instance.selectionClick();
          openExpandPage(
            btnCtx,
            title: _l10n.walletTitle,
            scrollable: false,
            child: const WalletScreenPopupContent(),
          );
        },
      ),
      child: CreateChallengeScreen(
        showInternalHeader: false,
        expandPageHeaderHiddenNotifier: hidePageHeader,
        onChallengeCreated: _handleChallengeCreated,
      ),
    );
  }

  /// Единый floating glass-док (как на референсах Self-Care / wellness).
  Widget _buildGlassNavBar(BuildContext context) {
    final c = context.colors;
    final br = BorderRadius.circular(40.w(context));
    final pillHeight = 64.h(context);

    final buttons = <Widget>[
      _buildNavButton(
        context: context,
        tabIndex: null,
        svgPath: AppIcons.plusLight,
        isActive: false,
        onTap: _openCreateChallenge,
      ),
      _buildNavButton(
        context: context,
        tabIndex: 0,
        svgPath: _homeNavIconPath(),
        isActive: _selectedIndex == 0,
        onTap: _onHomeTabTapped,
      ),
      _buildNavButton(
        context: context,
        tabIndex: 2,
        svgPath:
            _selectedIndex == 2 ? AppIcons.twoUser : AppIcons.twoUserLight,
        isActive: _selectedIndex == 2,
        onTap: () => _onItemTapped(2),
      ),
      _buildNavButton(
        context: context,
        tabIndex: 3,
        svgPath:
            _selectedIndex == 3 ? AppIcons.Raiting : AppIcons.RaitingLight,
        isActive: _selectedIndex == 3,
        onTap: () => _onItemTapped(3),
      ),
    ];

    final glassFill = c.isDark
        ? c.surface.withValues(alpha: 0.55)
        : Colors.white.withValues(alpha: 0.72);
    final glassBorder = c.isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.white.withValues(alpha: 0.85);

    return Container(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: c.innerShadow.withValues(alpha: c.isDark ? 0.35 : 0.10),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: c.innerShadow.withValues(alpha: c.isDark ? 0.12 : 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            height: pillHeight,
            decoration: BoxDecoration(
              color: glassFill,
              borderRadius: br,
              border: Border.all(color: glassBorder, width: 1.2),
            ),
            child: Row(
              children: buttons.map((b) => Expanded(child: b)).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavButton({
    required BuildContext context,
    required int? tabIndex,
    IconData? icon,
    String? svgPath,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    assert(icon != null || svgPath != null);
    final c = context.colors;
    const jumpDuration = Duration(milliseconds: 520);
    const jumpCurve = Curves.easeOutCubic;
    final color = isActive ? c.textPrimary : c.iconInactive;
    final highlight = c.isDark
        ? const Color(0xFFFF5A6A).withValues(alpha: 0.28)
        : const Color(0xFFFF5A6A).withValues(alpha: 0.16);

    return BouncyInkWell(
      onTap: onTap,
      shape: const CircleBorder(),
      splashEnabled: false,
      child: SizedBox(
        height: 64.h(context),
        child: Center(
          child: TweenAnimationBuilder<double>(
            key: ValueKey('nav_jump_${tabIndex}_$_selectedIndex'),
            tween: Tween(begin: 0.0, end: 1.0),
            duration: jumpDuration,
            curve: jumpCurve,
            builder: (context, t, _) {
              final isSelectedTab =
                  (tabIndex != null && tabIndex == _selectedIndex) ||
                      tabIndex == null;
              final bounce = isSelectedTab ? 4 * t * (1 - t) : 0.0;
              final scale = 1.0 + 0.12 * bounce;
              return Transform.scale(
                scale: scale,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  width: 46.w(context),
                  height: 46.w(context),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive ? highlight : Colors.transparent,
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: const Color(0xFFFF5A6A)
                                  .withValues(alpha: 0.22),
                              blurRadius: 14,
                              spreadRadius: 0,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        return ScaleTransition(
                          scale: animation,
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        );
                      },
                      child: svgPath != null
                          ? AppSvgIcon(
                              path: svgPath,
                              size: 28.w(context),
                              color: color,
                              key: ValueKey(svgPath),
                            )
                          : Icon(
                              icon!,
                              key: ValueKey(icon),
                              color: color,
                              size: 24.w(context),
                            ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _handleChatTextChanged() {
    if (_chatInputController.text.isEmpty && _chatInputLines != 1) {
      setState(() => _chatInputLines = 1);
    }
  }
}
