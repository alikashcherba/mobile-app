import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import 'package:brian_app/app_auth.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/widgets/paywall_style_arrow.dart';
import 'package:brian_app/widgets/judge_friends_picker_sheet.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/services/auth_service.dart';
import 'package:brian_app/widgets/text_bubble.dart';
import 'package:brian_app/screens/background_helper.dart';
import 'package:brian_app/l10n/app_localizations.dart';

part 'onboarding_preauth_login_panel.part.dart';

// --- Ghosttime onboarding (welcome + pre-auth login + post-login steps).

/// Edge-to-edge: иконки статуса/навигации под светлую или тёмную тему.
SystemUiOverlayStyle ghosttimeSystemOverlayStyle(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness:
        isDark ? Brightness.light : Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );
}

/// Optional profile hints after sign-in (e.g. from Apple / Google).
class PostLoginProfileSeed {
  final String? displayName;
  final String? avatarUrl;
  final String? email;

  const PostLoginProfileSeed({
    this.displayName,
    this.avatarUrl,
    this.email,
  });

  String get nicknameHint {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      return displayName!.trim();
    }
    final e = email?.trim();
    if (e != null && e.contains('@')) {
      return e.split('@').first;
    }
    return '';
  }
}

/// Короткие овалы шага; [activeIndex] в 0..total-1.
/// [onDashTap] — нажатие на сегмент (индекс 0..total-1); [dashTappable] решает, активен ли hit.
Widget ghosttimeStepDashes({
  required BuildContext context,
  required int activeIndex,
  int total = 6,
  Color? inactiveSegmentColor,
  bool Function(int dashIndex)? dashTappable,
  ValueChanged<int>? onDashTap,
}) {
  final c = context.colors;
  final gap = 4.w(context);
  final slotWidth = 25.w(context);
  final inactive = inactiveSegmentColor ?? c.textTertiary;
  final thick = 9.h(context);
  final radius = thick / 2;
  return Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (int i = 0; i < total; i++) ...[
        if (i > 0) SizedBox(width: gap),
        _GhosttimeDashSegment(
          active: i == activeIndex,
          slotWidth: slotWidth,
          thick: thick,
          radius: radius,
          activeColor: c.primary,
          inactiveColor: inactive,
          tappable:
              onDashTap != null && dashTappable != null && dashTappable(i),
          onTap: onDashTap == null ? null : () => onDashTap(i),
        ),
      ],
    ],
  );
}

class _GhosttimeDashSegment extends StatelessWidget {
  const _GhosttimeDashSegment({
    required this.active,
    required this.slotWidth,
    required this.thick,
    required this.radius,
    required this.activeColor,
    required this.inactiveColor,
    required this.tappable,
    this.onTap,
  });

  final bool active;
  final double slotWidth;
  final double thick;
  final double radius;
  final Color activeColor;
  final Color inactiveColor;
  final bool tappable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bar = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 28.w(context),
      height: thick,
      decoration: BoxDecoration(
        color: active ? activeColor : inactiveColor,
        borderRadius: BorderRadius.circular(radius.clamp(2.0, 12.0)),
      ),
    );
    final slot = SizedBox(
      width: slotWidth,
      height: 36.h(context),
      child: Center(child: bar),
    );
    if (onTap == null || !tappable) {
      return slot;
    }
    return BouncyInkWell(
      borderRadius: BorderRadius.circular(8),
      minScale: BouncyTapStyle.compactMinScale,
      duration: BouncyTapStyle.duration,
      onTap: onTap!,
      child: slot,
    );
  }
}

/// Ключ градиента: первая графема после trim, в верхнем регистре (латиница/кириллица и т.д.).
int _firstRuneKeyForAvatarGradient(String trimmedNick) {
  final it = trimmedNick.runes.iterator;
  if (!it.moveNext()) {
    return 0;
  }
  final upper = String.fromCharCode(it.current).toUpperCase();
  final it2 = upper.runes.iterator;
  return it2.moveNext() ? it2.current : it.current;
}

/// Первая графема ника (уже [trim]) для плейсхолдер-аватара без фото.
String _nicknamePlaceholderLetter(String trimmedNick) {
  if (trimmedNick.trim().isEmpty) {
    return '?';
  }
  return String.fromCharCode(_firstRuneKeyForAvatarGradient(trimmedNick));
}

/// Градиент плейсхолдера: только от **первой** буквы (после trim, без учёта регистра); остальной ник не влияет.
LinearGradient _nicknameAvatarGradient(String nick) {
  final t = nick.trim();
  final key = _firstRuneKeyForAvatarGradient(t);
  if (key == 0) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        HSLColor.fromAHSL(1, 218.0, 0.38, 0.44).toColor(),
        HSLColor.fromAHSL(1, 228.0, 0.34, 0.36).toColor(),
      ],
    );
  }
  // Одна базовая hue + небольшой сдвиг по кругу (аналоговая пара), вариация по ключу.
  final h1 = (key * 31 + (key >> 2)) % 360.0;
  final deltaHue = 8.0 + (key % 15) * 1.1; // ~8–24°
  final h2 = (h1 + deltaHue) % 360.0;
  final s1 = 0.58 + (key % 5) * 0.02;
  final l1 = 0.50 + (key % 4) * 0.025;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      HSLColor.fromAHSL(1, h1, s1.clamp(0.45, 0.72), l1.clamp(0.42, 0.58))
          .toColor(),
      HSLColor.fromAHSL(
        1,
        h2,
        (s1 - 0.06).clamp(0.40, 0.68),
        (l1 - 0.10).clamp(0.32, 0.52),
      ).toColor(),
    ],
  );
}

/// Скрыть IME на экранах без текстового ввода.
void _dismissSoftKeyboard() {
  FocusManager.instance.primaryFocus?.unfocus();
  unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
}

/// Нижний IME-inset: у потомков [Scaffold] с `resizeToAvoidBottomInset` ambient
/// [MediaQuery.viewInsets] часто обнулён, тогда берём инсеты из [FlutterView].
double _effectiveKeyboardBottomInset(BuildContext context) {
  final view = View.maybeOf(context);
  final fromView =
      view != null ? MediaQueryData.fromView(view).viewInsets.bottom : 0.0;
  final fromMq = MediaQuery.viewInsetsOf(context).bottom;
  return math.max(fromView, fromMq);
}

/// Лёгкое бесконечное покачивание вверх–вниз (синусоида).
class _GhostWelcomeBob extends StatefulWidget {
  const _GhostWelcomeBob({
    required this.amplitude,
    required this.child,
  });

  final double amplitude;
  final Widget child;

  @override
  State<_GhostWelcomeBob> createState() => _GhostWelcomeBobState();
}

class _GhostWelcomeBobState extends State<_GhostWelcomeBob>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final y = widget.amplitude * math.sin(_controller.value * math.pi * 2);
        return Transform.translate(
          offset: Offset(0, y),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Экран 1: приветствие; вход email/соцсети — встроен [_PreAuthLoginPanel].
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _showLogin = false;

  @override
  Widget build(BuildContext context) {
    if (_showLogin) {
      return _PreAuthLoginPanel(
        onBackToWelcome: () => setState(() => _showLogin = false),
      );
    }
    return _GhostWelcomeScreen(
      onOpenLogin: () => setState(() => _showLogin = true),
    );
  }
}

class _GhostWelcomeScreen extends StatelessWidget {
  const _GhostWelcomeScreen({required this.onOpenLogin});

  final VoidCallback onOpenLogin;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ghosttimeSystemOverlayStyle(context),
      child: Scaffold(
        backgroundColor: c.background,
        body: FocusScope(
          canRequestFocus: false,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const Spacer(flex: 4),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w(context)),
                  child: SlideInAnimation(
                    delay: const Duration(milliseconds: 120),
                    child: _GhostWelcomeBob(
                      amplitude: 9.h(context),
                      child: Image.asset(
                        'assets/images/ghost.png',
                        height: Responsive.ghostHeroHeight(context),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 20.h(context)),
                SlideInAnimation(
                  delay: const Duration(milliseconds: 220),
                  child: Text(
                    AppLocalizations.of(context).onboardingDontWasteYourTimeUse,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Caveat',
                      fontSize: 30.sp(context),
                      fontWeight: FontWeight.w600,
                      color: c.primary,
                      height: 1.1,
                    ),
                  ),
                ),
                SizedBox(height: 6.h(context)),
                SlideInAnimation(
                  delay: const Duration(milliseconds: 320),
                  child: Text(
                    AppLocalizations.of(context).onboardingBrandGhosttime,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 38.sp(context),
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                      height: 1.05,
                    ),
                  ),
                ),
                const Spacer(flex: 2),
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                  child: ColoredBox(
                    color: c.surface,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        24.w(context),
                        28.h(context),
                        24.w(context),
                        24.h(context) + bottomInset,
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 56.h(context),
                            child: SlideInAnimation(
                              delay: const Duration(milliseconds: 460),
                              child: BouncyInkWell(
                                materialColor: c.primary,
                                borderRadius: AppTokens.buttonBorderRadius,
                                onTap: onOpenLogin,
                                child: Center(
                                  child: Text(
                                    AppLocalizations.of(context)
                                        .onboardingGetStarted,
                                    style: TextStyle(
                                      fontFamily: 'Moscow Sans',
                                      fontSize: 17.sp(context),
                                      fontWeight: FontWeight.w700,
                                      color: c.onPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 12.h(context)),
                          FadeInAnimation(
                            delay: const Duration(milliseconds: 560),
                            child: BouncyInkWell(
                              splashEnabled: false,
                              onTap: onOpenLogin,
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: 8.h(context),
                                  horizontal: 4.w(context),
                                ),
                                child: Text(
                                  AppLocalizations.of(context)
                                      .onboardingAlreadyHaveAccount,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Moscow Sans',
                                    fontSize: 15.sp(context),
                                    color: c.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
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
}

/// Screens 3–6 after login: profile → ghost name → goals → paywall → (reviews if skipped pro).

class PostLoginOnboardingScreen extends StatefulWidget {
  final PostLoginProfileSeed seed;

  const PostLoginOnboardingScreen({
    super.key,
    required this.seed,
  });

  @override
  State<PostLoginOnboardingScreen> createState() =>
      _PostLoginOnboardingScreenState();
}

class _PostLoginOnboardingScreenState extends State<PostLoginOnboardingScreen>
    with TickerProviderStateMixin {
  int _visiblePage = 0;

  /// Максимальный индекс страницы, куда пользователь уже заходил вперёд по шагам.
  int _maxReachedPage = 0;

  Uint8List? _avatarBytes;
  late final TextEditingController _nickname =
      TextEditingController(text: widget.seed.nicknameHint);
  late final TextEditingController _tag = TextEditingController();

  late final TextEditingController _ghostName = TextEditingController();

  final FocusNode _nicknameFocus = FocusNode();
  final FocusNode _tagFocus = FocusNode();

  /// Однократно подставляем [AppLocalizations.onboardingGhostNameHint] под язык приложения.
  bool _seededGhostDefaultName = false;

  /// Пустое имя приведения после Continue — красная обводка поля.
  bool _hasAttemptedInvalidGhostNameSubmit = false;

  int? _goalIndex;
  String _goalPhrase = '';

  /// Нажали Continue без выбора цели — красные обводки до выбора (без анимации).
  bool _hasAttemptedInvalidGoalSubmit = false;

  /// После нажатия «You can call me…» с пустым ником или тегом — красная обводка (как в Create Challenge).
  bool _hasAttemptedInvalidProfileSubmit = false;
  late final AnimationController _profileErrorPulseController;
  late final Animation<double> _profileErrorPulse;
  late final AnimationController _pageSwapController;
  bool _isPageSwapping = false;
  bool _didSwapAtHalf = false;
  int? _pendingPage;

  void _onProfileFieldsChanged() => setState(() {});

  void _onGhostNameChanged() => setState(() {});

  void _onProfileFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _nickname.addListener(_onProfileFieldsChanged);
    _tag.addListener(_onProfileFieldsChanged);
    _ghostName.addListener(_onGhostNameChanged);
    _nicknameFocus.addListener(_onProfileFocusChanged);
    _tagFocus.addListener(_onProfileFocusChanged);
    _profileErrorPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    _profileErrorPulse = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeInCubic)),
        weight: 50,
      ),
    ]).animate(_profileErrorPulseController);
    _pageSwapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(_onPageSwapTick);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _dismissSoftKeyboard();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seededGhostDefaultName) return;
    _seededGhostDefaultName = true;
    final hint = AppLocalizations.of(context).onboardingGhostNameHint;
    _ghostName.value = TextEditingValue(
      text: hint,
      selection: TextSelection.collapsed(offset: hint.length),
    );
  }

  void _onPageSwapTick() {
    if (!_isPageSwapping || _didSwapAtHalf) return;
    final target = _pendingPage;
    if (target == null) return;
    if (_pageSwapController.value < 0.5) return;
    _didSwapAtHalf = true;
    if (mounted) {
      setState(() => _visiblePage = target);
    }
  }

  @override
  void dispose() {
    _nicknameFocus.removeListener(_onProfileFocusChanged);
    _tagFocus.removeListener(_onProfileFocusChanged);
    _nicknameFocus.dispose();
    _tagFocus.dispose();
    _nickname.removeListener(_onProfileFieldsChanged);
    _tag.removeListener(_onProfileFieldsChanged);
    _ghostName.removeListener(_onGhostNameChanged);
    _profileErrorPulseController.dispose();
    _pageSwapController
      ..removeListener(_onPageSwapTick)
      ..dispose();
    _nickname.dispose();
    _tag.dispose();
    _ghostName.dispose();
    super.dispose();
  }

  Future<void> _goMain() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final name = _nickname.text.trim();
      final tagRaw = _tag.text.trim();
      try {
        if (name.isNotEmpty) {
          await user.updateDisplayName(name);
          await user.reload();
        }
      } catch (_) {}
      if (tagRaw.isNotEmpty) {
        await AppAuthPrefs.setProfileTag(user.uid, tagRaw);
      }
      final ghost = _ghostName.text.trim();
      if (ghost.isNotEmpty) {
        await AppAuthPrefs.setAssistantGhostName(user.uid, ghost);
      }
      await AppAuthPrefs.setPostLoginOnboardingDone(user.uid);
      final fresh = FirebaseAuth.instance.currentUser ?? user;
      UsersData.updateCurrentUserFromAuth(fresh);
      await UsersData.applyStoredProfileTagIfAny(user.uid);
    }
    AppSession.notifyPostLoginOnboardingFinished();
  }

  Future<void> _pickAvatar() async {
    _dismissSoftKeyboard();
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x == null || !mounted) return;
    final bytes = await x.readAsBytes();
    if (!mounted) return;
    setState(() => _avatarBytes = bytes);
  }

  Future<void> _nextPage() async {
    final next = _visiblePage + 1;
    if (next > 4) return;
    await _animateSwapToPage(next);
  }

  /// Индекс страницы 0..4 для сегмента прогресса (4 овала = post-login), или null.
  int? _targetPageForDash(int dash) {
    if (dash < 0 || dash > 3) {
      return null;
    }
    if (dash <= 2) {
      return dash <= _maxReachedPage ? dash : null;
    }
    if (_maxReachedPage < 3) {
      return null;
    }
    return _maxReachedPage >= 4 ? 4 : 3;
  }

  bool _dashTappable(int dash) => _targetPageForDash(dash) != null;

  void _onDashTapped(int dash) {
    final p = _targetPageForDash(dash);
    if (p == null) {
      return;
    }
    unawaited(_goToPage(p));
  }

  Future<void> _goToPage(int page) async {
    if (page < 0 || page > 4) {
      return;
    }
    if (page > _maxReachedPage) {
      return;
    }
    await _animateSwapToPage(page);
  }

  Future<void> _animateSwapToPage(int targetPage) async {
    if (targetPage == _visiblePage) return;
    if (_isPageSwapping) return;
    if (targetPage > _maxReachedPage + 1) return;
    if (targetPage != 0) {
      _dismissSoftKeyboard();
    }
    setState(() {
      _isPageSwapping = true;
      _didSwapAtHalf = false;
      _pendingPage = targetPage;
    });
    await _pageSwapController.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _isPageSwapping = false;
      _pendingPage = null;
      // Только после смены [_visiblePage] на середине анимации — иначе на текущем
      // шаге кратко выполняется _visiblePage < _maxReachedPage и мелькает стрелка вперёд.
      if (_visiblePage > _maxReachedPage) {
        _maxReachedPage = _visiblePage;
      }
    });
    _pageSwapController.value = 0;
  }

  /// Сначала закрыть клавиатуру (ник), затем переход на шаг имени приведения.
  Future<void> _continueFromProfileToGhostName() async {
    final nameOk = _nickname.text.trim().isNotEmpty;
    final tagOk = _tag.text.trim().isNotEmpty;
    if (!nameOk || !tagOk) {
      setState(() => _hasAttemptedInvalidProfileSubmit = true);
      _profileErrorPulseController.forward(from: 0);
      return;
    }
    setState(() => _hasAttemptedInvalidProfileSubmit = false);
    FocusManager.instance.primaryFocus?.unfocus();
    await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    await _nextPage();
  }

  Future<void> _continueFromGhostNameStep() async {
    if (_ghostName.text.trim().isEmpty) {
      setState(() => _hasAttemptedInvalidGhostNameSubmit = true);
      return;
    }
    setState(() => _hasAttemptedInvalidGhostNameSubmit = false);
    FocusManager.instance.primaryFocus?.unfocus();
    await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    await _nextPage();
  }

  /// Четыре овала: 0..2 = страницы профиль→цели, последний = paywall или отзывы.
  int get _dashIndex => _visiblePage.clamp(0, 3);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ghosttimeSystemOverlayStyle(context),
      child: Scaffold(
        backgroundColor: c.background,
        // Страница 0 — профиль с полями ввода; без true клавиатура перекрывает поля.
        resizeToAvoidBottomInset: true,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                if (_visiblePage != 4) ...[
                  SizedBox(height: 28.h(context)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6.w(context)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 44.w(context),
                          height: 44.w(context),
                          child: _visiblePage > 0
                              ? Center(
                                  child: CircleButton(
                                    svgPath: AppIcons.arrowLeftLight,
                                    svgPathPressed: AppIcons.arrowLeft,
                                    size: 44.w(context),
                                    backgroundColor: Colors.transparent,
                                    iconColor: c.iconSecondary,
                                    onTap: (_) {
                                      HapticService.instance.selectionClick();
                                      unawaited(_goToPage(_visiblePage - 1));
                                    },
                                  ),
                                )
                              : null,
                        ),
                        Expanded(
                          child: SizedBox(
                            height: 44.w(context),
                            child: Center(
                              child: ghosttimeStepDashes(
                                context: context,
                                activeIndex: _dashIndex,
                                total: 4,
                                inactiveSegmentColor: c.surfaceVariant,
                                dashTappable: _dashTappable,
                                onDashTap: _onDashTapped,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 44.w(context),
                          height: 44.w(context),
                          child: _visiblePage < _maxReachedPage
                              ? Center(
                                  child: CircleButton(
                                    svgPath: AppIcons.arrowRightLight,
                                    svgPathPressed: AppIcons.arrowRight,
                                    size: 44.w(context),
                                    backgroundColor: Colors.transparent,
                                    iconColor: c.iconSecondary,
                                    onTap: (_) {
                                      HapticService.instance.selectionClick();
                                      unawaited(_goToPage(_visiblePage + 1));
                                    },
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 8.h(context)),
                ] else ...[
                  SizedBox(height: 28.h(context)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6.w(context)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 44.w(context),
                          height: 44.w(context),
                          child: _visiblePage > 0
                              ? Center(
                                  child: CircleButton(
                                    svgPath: AppIcons.arrowLeftLight,
                                    svgPathPressed: AppIcons.arrowLeft,
                                    size: 44.w(context),
                                    backgroundColor: Colors.transparent,
                                    iconColor: c.iconSecondary,
                                    onTap: (_) {
                                      HapticService.instance.selectionClick();
                                      unawaited(_goToPage(_visiblePage - 1));
                                    },
                                  ),
                                )
                              : null,
                        ),
                        Expanded(
                          child: SizedBox(height: 44.w(context)),
                        ),
                        SizedBox(
                          width: 44.w(context),
                          height: 44.w(context),
                          child: Center(
                            child: CircleButton(
                              svgPath: AppIcons.closeSquareLight,
                              svgPathPressed: AppIcons.closeSquare,
                              size: 44.w(context),
                              backgroundColor: Colors.transparent,
                              iconColor: c.iconSecondary,
                              onTap: (_) {
                                HapticService.instance.selectionClick();
                                _goMain();
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 8.h(context)),
                ],
                Expanded(
                  child: IgnorePointer(
                    ignoring: _isPageSwapping,
                    child: AnimatedBuilder(
                      animation: _pageSwapController,
                      builder: (context, child) {
                        var scale = 1.0;
                        var opacity = 1.0;
                        if (_isPageSwapping) {
                          final v = _pageSwapController.value;
                          if (v <= 0.5) {
                            final t = v / 0.5;
                            scale = lerpDouble(1.0, 0.965, t)!;
                            opacity = lerpDouble(1.0, 0.0, t)!;
                          } else {
                            final t = (v - 0.5) / 0.5;
                            scale = lerpDouble(0.955, 1.0, t)!;
                            opacity = lerpDouble(0.0, 1.0, t)!;
                          }
                        }
                        return Opacity(
                          opacity: opacity,
                          child: Transform.scale(
                            scale: scale,
                            alignment: Alignment.center,
                            child: child,
                          ),
                        );
                      },
                      child: IndexedStack(
                        index: _visiblePage,
                        children: [
                          _ProfileStep(
                            seed: widget.seed,
                            avatarBytes: _avatarBytes,
                            nickname: _nickname,
                            tag: _tag,
                            nicknameFocus: _nicknameFocus,
                            tagFocus: _tagFocus,
                            onPickAvatar: _pickAvatar,
                            onContinue: _continueFromProfileToGhostName,
                            profileErrorPulse: _profileErrorPulse,
                            nameShowError: _hasAttemptedInvalidProfileSubmit &&
                                _nickname.text.trim().isEmpty,
                            tagShowError: _hasAttemptedInvalidProfileSubmit &&
                                _tag.text.trim().isEmpty,
                          ),
                          _GhostNameStep(
                            ghostName: _ghostName,
                            showNameError:
                                _hasAttemptedInvalidGhostNameSubmit &&
                                    _ghostName.text.trim().isEmpty,
                            onContinue: _continueFromGhostNameStep,
                          ),
                          FocusScope(
                            canRequestFocus: false,
                            child: _GoalsStep(
                              selected: _goalIndex,
                              showSelectionError:
                                  _hasAttemptedInvalidGoalSubmit,
                              goalPhraseForIndex: [
                                AppLocalizations.of(context)
                                    .onboardingGoalOutcomeWasteLess,
                                AppLocalizations.of(context)
                                    .onboardingGoalOutcomeProductive,
                                AppLocalizations.of(context)
                                    .onboardingGoalOutcomeScreenTime,
                              ],
                              onSelect: (i, phrase) => setState(() {
                                _goalIndex = i;
                                _goalPhrase = phrase;
                                _hasAttemptedInvalidGoalSubmit = false;
                              }),
                              onContinue: () {
                                if (_goalIndex == null) {
                                  setState(() {
                                    _hasAttemptedInvalidGoalSubmit = true;
                                  });
                                  return;
                                }
                                setState(() {
                                  _hasAttemptedInvalidGoalSubmit = false;
                                });
                                _nextPage();
                              },
                            ),
                          ),
                          FocusScope(
                            canRequestFocus: false,
                            child: _PaywallStep(
                              goalPhrase: _goalPhrase,
                              onSubscribe: _goMain,
                              onMaybeLater: _nextPage,
                            ),
                          ),
                          FocusScope(
                            canRequestFocus: false,
                            child: _ReviewsStep(onClose: _goMain),
                          ),
                        ],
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
}

/// Fade-in только при первом показе кнопки; после того как клавиатура хотя бы раз была открыта,
/// при закрытии кнопка без задержки и без fade (новый mount после `if (!keyboardOpen)` сбрасывал бы анимацию).
class _KeyboardAwareFadeIn extends StatefulWidget {
  const _KeyboardAwareFadeIn({
    required this.keyboardOpen,
    required this.child,
  });

  final bool keyboardOpen;
  final Widget child;

  @override
  State<_KeyboardAwareFadeIn> createState() => _KeyboardAwareFadeInState();
}

class _KeyboardAwareFadeInState extends State<_KeyboardAwareFadeIn> {
  bool _keyboardEverOpened = false;

  @override
  void didUpdateWidget(covariant _KeyboardAwareFadeIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.keyboardOpen) {
      _keyboardEverOpened = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final skipFade = _keyboardEverOpened && !widget.keyboardOpen;
    if (skipFade) {
      return widget.child;
    }
    return FadeInAnimation(
      delay: const Duration(milliseconds: 500),
      child: widget.child,
    );
  }
}

class _ProfileStep extends StatelessWidget {
  final PostLoginProfileSeed seed;
  final Uint8List? avatarBytes;
  final TextEditingController nickname;
  final TextEditingController tag;
  final FocusNode nicknameFocus;
  final FocusNode tagFocus;
  final VoidCallback onPickAvatar;
  final VoidCallback onContinue;
  final Animation<double> profileErrorPulse;
  final bool nameShowError;
  final bool tagShowError;

  _ProfileStep({
    required this.seed,
    required this.avatarBytes,
    required this.nickname,
    required this.tag,
    required this.nicknameFocus,
    required this.tagFocus,
    required this.onPickAvatar,
    required this.onContinue,
    required this.profileErrorPulse,
    required this.nameShowError,
    required this.tagShowError,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final kb = _effectiveKeyboardBottomInset(context);
    final keyboardOpen = kb > 0;
    final profileFieldFocused = nicknameFocus.hasFocus || tagFocus.hasFocus;

    /// [Scaffold.resizeToAvoidBottomInset] уже уменьшает высоту тела на высоту IME —
    /// белый блок остаётся снизу без отдельного flex/скролла у полей, просто поднимается вместе с контентом.
    final trimmedNick = nickname.text.trim();
    final hint =
        trimmedNick.isEmpty ? l10n.onboardingYourNameHere : trimmedNick;

    final avatarSize = 168.w(context);
    final placeholderIconSize = 56.0;

    Widget avatarChild;
    if (avatarBytes != null) {
      avatarChild = ClipOval(
        child: Image.memory(
          avatarBytes!,
          width: avatarSize,
          height: avatarSize,
          fit: BoxFit.cover,
        ),
      );
    } else if (seed.avatarUrl != null && seed.avatarUrl!.isNotEmpty) {
      avatarChild = ClipOval(
        child: Image.network(
          seed.avatarUrl!,
          width: avatarSize,
          height: avatarSize,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) {
            if (trimmedNick.isNotEmpty) {
              final gradient = _nicknameAvatarGradient(trimmedNick);
              final letter = _nicknamePlaceholderLetter(trimmedNick);
              final lum = (gradient.colors.first.computeLuminance() +
                      gradient.colors.last.computeLuminance()) /
                  2;
              final letterColor = lum > 0.55 ? c.textPrimary : Colors.white;
              return DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: gradient,
                ),
                child: Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: avatarSize * 0.38,
                      fontWeight: FontWeight.w700,
                      color: letterColor,
                    ),
                  ),
                ),
              );
            }
            return SvgPicture.asset(
              AppIcons.profileLight,
              width: placeholderIconSize * 1.2,
              height: placeholderIconSize * 1.2,
              colorFilter: ColorFilter.mode(
                c.iconSecondary,
                BlendMode.srcIn,
              ),
            );
          },
        ),
      );
    } else if (trimmedNick.isNotEmpty) {
      final gradient = _nicknameAvatarGradient(trimmedNick);
      final letter = _nicknamePlaceholderLetter(trimmedNick);
      final lum = (gradient.colors.first.computeLuminance() +
              gradient.colors.last.computeLuminance()) /
          2;
      final letterColor = lum > 0.55 ? c.textPrimary : Colors.white;
      avatarChild = DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: gradient,
        ),
        child: Center(
          child: Text(
            letter,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: avatarSize * 0.38,
              fontWeight: FontWeight.w700,
              color: letterColor,
            ),
          ),
        ),
      );
    } else {
      avatarChild = DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.fillMedium,
        ),
        child: Center(
          child: SvgPicture.asset(
            AppIcons.cameraLight,
            width: placeholderIconSize,
            height: placeholderIconSize,
            colorFilter: ColorFilter.mode(
              c.iconSecondary,
              BlendMode.srcIn,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.symmetric(horizontal: 24.w(context)),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SlideInAnimation(
                        delay: const Duration(milliseconds: 120),
                        child: Text(
                          l10n.onboardingHowCanICallYou,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Caveat',
                            fontSize: 32.sp(context),
                            fontWeight: FontWeight.w600,
                            color: c.primary,
                          ),
                        ),
                      ),
                      SizedBox(height: 16.h(context)),
                      SlideInAnimation(
                        delay: const Duration(milliseconds: 220),
                        child: Center(
                          child: BouncyInkWell(
                            shape: const CircleBorder(),
                            onTap: onPickAvatar,
                            child: SizedBox(
                              width: avatarSize,
                              height: avatarSize,
                              child: avatarChild,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 8.h(context)),
                      SlideInAnimation(
                        delay: const Duration(milliseconds: 320),
                        child: Text(
                          hint,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Moscow Sans',
                            fontSize: 30.sp(context),
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24.w(context),
              20.h(context),
              24.w(context),
              bottomInset + 20.h(context),
            ),
            child: Builder(
              builder: (context) {
                // У tag — узкий scrollPadding (и сверху тоже): иначе ensureVisible раздувает rect и уводит блок слишком вверх.
                final scrollPadBottomNickname = kb + 48;
                final tagScrollPadding = keyboardOpen
                    ? EdgeInsets.fromLTRB(8, 200, 8, 0)
                    : const EdgeInsets.all(20);
                final gapBeforeButton = 16.h(context);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        0,
                        4.h(context),
                        0,
                        10.h(context),
                      ),
                      child: SlideInAnimation(
                        delay: const Duration(milliseconds: 380),
                        child: AnimatedBuilder(
                          animation: profileErrorPulse,
                          builder: (context, _) {
                            final pulse = profileErrorPulse.value;
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _roundedField(
                                  context: context,
                                  controller: nickname,
                                  focusNode: nicknameFocus,
                                  hint: l10n.onboardingNicknameHint,
                                  showError: nameShowError,
                                  errorPulse: pulse,
                                  fillColor: c.background,
                                  scrollPaddingBottom:
                                      scrollPadBottomNickname,
                                ),
                                SizedBox(height: 12.h(context)),
                                _roundedField(
                                  context: context,
                                  controller: tag,
                                  focusNode: tagFocus,
                                  hint: l10n.onboardingTagHint,
                                  leadingGlyph: '@',
                                  stripLeadingAtFromInput: true,
                                  showError: tagShowError,
                                  errorPulse: pulse,
                                  fillColor: c.background,
                                  scrollPadding: tagScrollPadding,
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    Visibility(
                      visible: !profileFieldFocused,
                      maintainState: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: gapBeforeButton),
                          _KeyboardAwareFadeIn(
                            keyboardOpen: keyboardOpen,
                            child: SizedBox(
                              height: 56.h(context),
                              child: ListenableBuilder(
                                listenable: Listenable.merge([nickname, tag]),
                                builder: (context, _) {
                                  final ready =
                                      nickname.text.trim().isNotEmpty &&
                                          tag.text.trim().isNotEmpty;
                                  return BouncyInkWell(
                                    materialColor:
                                        AppTokens.ovalPrimaryButtonFill(
                                      c.primary,
                                      ready,
                                    ),
                                    borderRadius:
                                        AppTokens.buttonBorderRadius,
                                    onTap: onContinue,
                                    child: Center(
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 12.w(context)),
                                        child: Text(
                                          () {
                                            final name = nickname.text.trim();
                                            return name.isEmpty
                                                ? l10n
                                                    .onboardingCallMeEllipsis
                                                : l10n
                                                    .onboardingCallMeWithName(
                                                        name);
                                          }(),
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: 'Moscow Sans',
                                            fontSize: 16.sp(context),
                                            fontWeight: FontWeight.w700,
                                            color: c.onPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Убирает ведущие «@» из значения: декорация уже показывает @ перед текстом.
class _StripLeadingAtFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    var removed = 0;
    while (text.startsWith('@')) {
      text = text.substring(1);
      removed++;
    }
    if (removed == 0) {
      return newValue;
    }
    final delta = newValue.text.length - text.length;
    final offset =
        (newValue.selection.baseOffset - delta).clamp(0, text.length).toInt();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

Widget _roundedField({
  required BuildContext context,
  required TextEditingController controller,
  FocusNode? focusNode,
  required String hint,
  String? leadingGlyph,
  bool stripLeadingAtFromInput = false,
  bool showError = false,
  double errorPulse = 0,

  /// Фон поля; по умолчанию [AppColors.fillSubtle].
  Color? fillColor,

  /// Нижний отступ для [TextField.scrollPadding] (клавиатура + запас).
  double? scrollPaddingBottom,

  /// Если задан, полностью задаёт [TextField.scrollPadding] (имеет приоритет над [scrollPaddingBottom]).
  EdgeInsets? scrollPadding,
}) {
  final c = context.colors;
  final r = AppTokens.inputFieldBorderRadius;
  const errorRed = Color(0xFFE53935);
  final pulse = showError ? errorPulse.clamp(0.0, 1.0) : 0.0;
  final borderColor = Color.lerp(Colors.transparent, errorRed, pulse)!;
  final glyphStyle = TextStyle(
    fontFamily: 'Moscow Sans',
    fontSize: 16.sp(context),
    fontWeight: FontWeight.w700,
    color: c.textPrimary,
  );
  return Container(
    decoration: BoxDecoration(
      borderRadius: r,
      border: Border.all(color: borderColor, width: 1.4),
      boxShadow: c.cardShadowWithDepth,
    ),
    child: ClipRRect(
      borderRadius: r,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        scrollPadding: scrollPadding ??
            (scrollPaddingBottom != null
                ? EdgeInsets.fromLTRB(20, 20, 20, scrollPaddingBottom)
                : const EdgeInsets.all(20)),
        inputFormatters:
            stripLeadingAtFromInput ? [_StripLeadingAtFormatter()] : null,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        style: TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: 16.sp(context),
          color: c.textPrimary,
        ),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: fillColor ?? c.fillSubtle,
          // [prefix]/[prefixText] Material скрывает без фокуса на пустом поле — [prefixIcon] всегда виден.
          prefixIcon: leadingGlyph != null
              ? Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1,
                  child: Padding(
                    padding: EdgeInsets.only(left: 14.w(context)),
                    child: Text(leadingGlyph, style: glyphStyle),
                  ),
                )
              : null,
          prefixIconConstraints: leadingGlyph != null
              ? BoxConstraints(
                  minWidth: 28.w(context),
                  maxWidth: 40.w(context),
                  minHeight: 40,
                  maxHeight: 52,
                )
              : null,
          hintText: hint,
          hintStyle: TextStyle(
            fontFamily: 'Moscow Sans',
            color: c.textHint,
            fontSize: 16.sp(context),
          ),
          border: OutlineInputBorder(
            borderRadius: r,
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: r,
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: r,
            borderSide: BorderSide(color: c.primary.withValues(alpha: 0.55)),
          ),
          contentPadding: EdgeInsets.fromLTRB(
            18.w(context),
            16.h(context),
            18.w(context),
            16.h(context),
          ),
        ),
      ),
    ),
  );
}

/// Появление призрака на шаге имени: мягкое свечение, выплывание снизу, лёгкий разворот,
/// масштаб с «приземлением», затем бесконечное покачивание.
class _GhostNameHeroAppear extends StatefulWidget {
  const _GhostNameHeroAppear({
    this.initialDelay = const Duration(milliseconds: 180),
  });

  final Duration initialDelay;

  @override
  State<_GhostNameHeroAppear> createState() => _GhostNameHeroAppearState();
}

class _GhostNameHeroAppearState extends State<_GhostNameHeroAppear>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1580),
  );

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.initialDelay, () {
      if (mounted) {
        unawaited(_controller.forward());
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final h = Responsive.ghostHeroHeight(context);
    final rise = 52.h(context);
    final glowColor = c.primary;

    return _GhostWelcomeBob(
      amplitude: 5.5.h(context),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final raw = _controller.value;
          final motionT = Curves.easeOutCubic.transform(raw);
          final opacity = const Interval(0.0, 0.38, curve: Curves.easeOut)
              .transform(raw.clamp(0.0, 1.0));
          final scale = lerpDouble(
                0.68,
                1.0,
                Curves.easeOutBack.transform(raw.clamp(0.0, 1.0)),
              ) ??
              1.0;
          final slideY = lerpDouble(rise, 0, motionT) ?? 0;
          final angle = lerpDouble(0.1, 0, motionT) ?? 0;
          final bell = math.sin(math.pi * raw.clamp(0.0, 1.0));
          final glowOpacity = (0.22 + 0.38 * bell) * opacity;

          Widget mainGhost() {
            return Image.asset(
              'assets/images/ghost.png',
              height: h,
              fit: BoxFit.contain,
            );
          }

          return Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0, slideY * 0.35),
                  child: Transform.scale(
                    scale: scale * 1.08,
                    child: Opacity(
                      opacity: glowOpacity.clamp(0.0, 1.0),
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(
                          sigmaX: 26,
                          sigmaY: 26,
                          tileMode: TileMode.decal,
                        ),
                        child: ColorFiltered(
                          colorFilter: ColorFilter.mode(
                            glowColor.withValues(alpha: 0.92),
                            BlendMode.srcATop,
                          ),
                          child: mainGhost(),
                        ),
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, slideY),
                  child: Transform.rotate(
                    angle: angle,
                    child: Transform.scale(
                      scale: scale,
                      child: mainGhost(),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _GhostNameStep extends StatelessWidget {
  final TextEditingController ghostName;
  final bool showNameError;
  final Future<void> Function() onContinue;

  const _GhostNameStep({
    required this.ghostName,
    required this.showNameError,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    final scrollPadBottom = kb + 120;

    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.symmetric(horizontal: 24.w(context)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SlideInAnimation(
                    delay: const Duration(milliseconds: 140),
                    child: Text(
                      l10n.onboardingGhostAssistantIntro,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Caveat',
                        fontSize: 28.sp(context),
                        fontWeight: FontWeight.w600,
                        color: c.primary,
                        height: 1.15,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h(context)),
                  _GhostNameHeroAppear(
                    initialDelay: const Duration(milliseconds: 220),
                  ),
                ],
              ),
            ),
          ),
        ),
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: ColoredBox(
            color: c.surface,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20.w(context),
                20.h(context),
                20.w(context),
                16.h(context) + bottomInset + kb,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SlideInAnimation(
                    delay: const Duration(milliseconds: 360),
                    child: _roundedField(
                      context: context,
                      controller: ghostName,
                      hint: l10n.onboardingGhostNameHint,
                      showError: showNameError,
                      errorPulse: showNameError ? 1.0 : 0.0,
                      fillColor: c.background,
                      scrollPaddingBottom: scrollPadBottom,
                    ),
                  ),
                  SizedBox(height: 12.h(context)),
                  FadeInAnimation(
                    delay: const Duration(milliseconds: 480),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54.h(context),
                      child: ListenableBuilder(
                        listenable: ghostName,
                        builder: (context, _) {
                          return BouncyInkWell(
                            materialColor: AppTokens.ovalPrimaryButtonFill(
                              c.primary,
                              true,
                            ),
                            borderRadius: AppTokens.buttonBorderRadius,
                            onTap: () {
                              HapticService.instance.selectionClick();
                              unawaited(onContinue());
                            },
                            child: Center(
                              child: Text(
                                l10n.onboardingGhostNameContinue,
                                style: TextStyle(
                                  fontFamily: 'Moscow Sans',
                                  fontSize: 16.sp(context),
                                  fontWeight: FontWeight.w700,
                                  color: c.onPrimary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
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
}

class _GoalsStep extends StatelessWidget {
  final int? selected;
  final bool showSelectionError;
  final List<String> goalPhraseForIndex;
  final void Function(int index, String phrase) onSelect;
  final VoidCallback onContinue;

  const _GoalsStep({
    required this.selected,
    required this.showSelectionError,
    required this.goalPhraseForIndex,
    required this.onSelect,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final goalChoices = <String>[
      l10n.onboardingGoalChoiceWasteLess,
      l10n.onboardingGoalChoiceProductive,
      l10n.onboardingGoalChoiceScreenTime,
    ];

    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 24.w(context)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SlideInAnimation(
                    delay: const Duration(milliseconds: 120),
                    child: Text(
                      l10n.onboardingSetGoalTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Caveat',
                        fontSize: 32.sp(context),
                        fontWeight: FontWeight.w600,
                        color: c.primary,
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h(context)),
                  SlideInAnimation(
                    delay: const Duration(milliseconds: 220),
                    child: Image.asset(
                      'assets/images/ghost.png',
                      height: Responsive.ghostHeroHeight(context),
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: ColoredBox(
            color: c.surface,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                8.w(context),
                16.h(context),
                8.w(context),
                16.h(context) + bottomInset,
              ),
              child: Column(
                children: [
                  for (int i = 0; i < goalChoices.length; i++)
                    SlideInAnimation(
                      delay: Duration(milliseconds: 320 + (i * 90)),
                      child: BouncyInkWell(
                        splashEnabled: false,
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onSelect(
                          i,
                          goalPhraseForIndex[i],
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w(context),
                            vertical: 6.h(context),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  goalChoices[i],
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Moscow Sans',
                                    fontSize: 16.sp(context),
                                    fontWeight: FontWeight.w600,
                                    color: c.textPrimary,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                              SizedBox(width: 12.w(context)),
                              PickerCheckPill(
                                selected: selected == i,
                                slotsOpen: true,
                                errorOutline:
                                    showSelectionError && selected == null,
                                selectedCheckColor: c.surface,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  SizedBox(height: 8.h(context)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12.w(context)),
                    child: FadeInAnimation(
                      delay: const Duration(milliseconds: 620),
                      child: SizedBox(
                        width: double.infinity,
                        height: 54.h(context),
                        child: BouncyInkWell(
                          materialColor: AppTokens.ovalPrimaryButtonFill(
                            c.primary,
                            selected != null,
                          ),
                          borderRadius: AppTokens.buttonBorderRadius,
                          onTap: onContinue,
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 8.w(context)),
                              child: Text(
                                selected == null
                                    ? l10n.onboardingGoalContinuePlaceholder
                                    : l10n.onboardingGoalContinueWithPhrase(
                                        goalPhraseForIndex[selected!]),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Moscow Sans',
                                  fontSize: 16.sp(context),
                                  fontWeight: FontWeight.w700,
                                  color: c.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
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
}

class _PaywallStep extends StatefulWidget {
  final String goalPhrase;
  final VoidCallback onSubscribe;
  final VoidCallback onMaybeLater;

  const _PaywallStep({
    required this.goalPhrase,
    required this.onSubscribe,
    required this.onMaybeLater,
  });

  @override
  State<_PaywallStep> createState() => _PaywallStepState();
}

class _PaywallStepState extends State<_PaywallStep>
    with TickerProviderStateMixin {
  late final AnimationController _checkGlowController;
  late final AnimationController _proBorderRotationController;

  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _titleKey = GlobalKey();
  final GlobalKey _proColumnKey = GlobalKey();

  Offset? _arrowStart;
  Offset? _arrowEnd;

  @override
  void initState() {
    super.initState();
    _checkGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _proBorderRotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _checkGlowController.dispose();
    _proBorderRotationController.dispose();
    super.dispose();
  }

  String _paywallHeadlineText(AppLocalizations l10n) {
    final g = widget.goalPhrase.trim();
    final phrase = g.isEmpty ? l10n.onboardingGoalOutcomeWasteLess : g;
    return l10n.onboardingPaywallHeadlineWithGoal(phrase);
  }

  void _updatePaywallArrow() {
    final c = context.colors;
    final stackCtx = _stackKey.currentContext;
    final titleCtx = _titleKey.currentContext;
    final proCtx = _proColumnKey.currentContext;
    if (stackCtx == null || titleCtx == null || proCtx == null) return;
    final stackBox = stackCtx.findRenderObject() as RenderBox?;
    final titleBox = titleCtx.findRenderObject() as RenderBox?;
    final proBox = proCtx.findRenderObject() as RenderBox?;
    if (stackBox == null || titleBox == null || proBox == null) return;

    final fullText = _paywallHeadlineText(AppLocalizations.of(context));
    final titleStyle = TextStyle(
      fontFamily: 'Caveat',
      fontSize: 30.sp(context),
      fontWeight: FontWeight.w600,
      color: c.primary,
      height: 1.15,
    );
    final painter = TextPainter(
      text: TextSpan(text: fullText, style: titleStyle),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: titleBox.size.width);

    final caret = painter.getOffsetForCaret(
      TextPosition(offset: fullText.length),
      Rect.fromLTWH(0, 0, painter.width, painter.height),
    );
    final startGlobal = titleBox.localToGlobal(caret);
    final startInStack =
        stackBox.globalToLocal(startGlobal) + const Offset(10, 10);

    final proTopCenter = proBox.localToGlobal(Offset(proBox.size.width / 2, 0));
    final endInStack =
        stackBox.globalToLocal(proTopCenter) + const Offset(0, -10);

    const eps = 1.0;
    bool changed = _arrowStart == null ||
        _arrowEnd == null ||
        (startInStack - _arrowStart!).distance > eps ||
        (endInStack - _arrowEnd!).distance > eps;
    if (!changed) return;
    setState(() {
      _arrowStart = startInStack;
      _arrowEnd = endInStack;
    });
  }

  double _checkGlowForIndex(int index, int total) {
    final phase = _checkGlowController.value * total;
    final rawDist = (index - phase).abs();
    final dist = math.min(rawDist, total - rawDist);
    final base = (1.0 - dist).clamp(0.0, 1.0);
    return Curves.easeInOut.transform(base);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updatePaywallArrow();
    });
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final features = [
      (l10n.onboardingPaywallFeatureInfinityChallenges, false, true),
      (l10n.onboardingPaywallFeatureFreeRevivals, false, true),
      (l10n.onboardingPaywallFeatureAiApproval, false, true),
      (l10n.onboardingPaywallFeatureAiChatbot, false, true),
      (l10n.onboardingPaywallFeatureAppIcon, false, true),
    ];

    final iconColW = 90.w(context);
    final featureRowH = 52.h(context);
    final planGap = 12.w(context);
    final colPadH = 14.h(context);
    final avatarSize = 50.h(context);
    final gapAvatarLabel = 8.h(context);
    final gapLabelIcons = 12.h(context);
    final labelLineH = 24.h(context);
    final headerSpacerH =
        colPadH + avatarSize + gapAvatarLabel + labelLineH + gapLabelIcons;
    final featureStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: 18.sp(context),
      fontWeight: FontWeight.w600,
      color: c.textPrimary,
      height: 1.25,
    );

    Widget cellIcon(bool ok, {required double glow}) {
      final iconColor = ok ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
      final pulse = Curves.easeInOut.transform(glow);
      final scale = ok ? (1 + (0.04 * pulse)) : 1.0;
      return Center(
        child: Transform.scale(
          scale: scale,
          child: SvgPicture.asset(
            ok ? AppIcons.tickSquare : AppIcons.closeSquare,
            width: 28,
            height: 28,
            colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
          ),
        ),
      );
    }

    Widget planAvatar(String assetPath, {required bool isProColumn}) {
      final accent = c.primary.withValues(alpha: isProColumn ? 0.22 : 0.1);
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: accent,
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: avatarSize,
            width: avatarSize,
            child: Image.asset(
              assetPath,
              fit: BoxFit.contain,
            ),
          ),
        ),
      );
    }

    Widget planColumnContent(List<bool> checks,
        {required bool animatedChecks}) {
      return AnimatedBuilder(
        animation: _checkGlowController,
        builder: (context, _) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < checks.length; i++)
                SizedBox(
                  height: featureRowH,
                  child: Center(
                    child: cellIcon(
                      checks[i],
                      glow: animatedChecks
                          ? _checkGlowForIndex(i, checks.length)
                          : 0,
                    ),
                  ),
                ),
            ],
          );
        },
      );
    }

    Widget planColumn({
      required String assetPath,
      required String label,
      required bool freeColumn,
      required List<bool> checks,
    }) {
      final borderColor =
          freeColumn ? c.borderSubtle : c.primary.withValues(alpha: 0.5);
      final pad = EdgeInsets.fromLTRB(
        8.w(context),
        colPadH,
        8.w(context),
        colPadH,
      );

      final header = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: planAvatar(assetPath, isProColumn: !freeColumn),
          ),
          SizedBox(height: gapAvatarLabel),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 16.sp(context),
              fontWeight: FontWeight.w800,
              color: freeColumn ? c.textPrimary : const Color(0xFF121212),
            ),
          ),
          SizedBox(height: gapLabelIcons),
        ],
      );

      if (freeColumn) {
        final freeBg = Color.alphaBlend(
          c.surface.withValues(alpha: 0.52),
          c.background,
        );
        return Container(
          width: iconColW,
          padding: pad,
          decoration: BoxDecoration(
            color: freeBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              header,
              planColumnContent(checks, animatedChecks: false),
            ],
          ),
        );
      }

      return AnimatedBuilder(
        animation: _proBorderRotationController,
        builder: (context, _) {
          return Container(
            width: iconColW,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: const [
                  Color(0xFFFF4D4D),
                  Color(0xFFFFA24D),
                  Color(0xFFFFE04D),
                  Color(0xFF57E05A),
                  Color(0xFF4DD5FF),
                  Color(0xFF6F63FF),
                  Color(0xFFC65CFF),
                ],
                transform: GradientRotation(
                  _proBorderRotationController.value * 2 * math.pi,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: c.primary.withValues(alpha: 0.3),
                  blurRadius: 20,
                  spreadRadius: -4,
                  offset: const Offset(0, 9),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
                ...c.cardShadow,
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Container(
              margin: const EdgeInsets.all(1.6),
              padding: pad,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.4),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  header,
                  planColumnContent(checks, animatedChecks: true),
                ],
              ),
            ),
          );
        },
      );
    }

    final freeChecks = features.map((e) => e.$2).toList();
    final proChecks = features.map((e) => e.$3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, viewport) {
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20.w(context),
                  12.h(context),
                  20.w(context),
                  24.h(context),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: viewport.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Stack(
                        key: _stackKey,
                        clipBehavior: Clip.none,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SlideInAnimation(
                                delay: const Duration(milliseconds: 120),
                                child: Text(
                                  key: _titleKey,
                                  _paywallHeadlineText(l10n),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Caveat',
                                    fontSize: 30.sp(context),
                                    fontWeight: FontWeight.w600,
                                    color: c.primary,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                              SizedBox(height: 22.h(context)),
                              SlideInAnimation(
                                delay: const Duration(milliseconds: 260),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      flex: 26,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          SizedBox(height: headerSpacerH),
                                          for (final f in features)
                                            SizedBox(
                                              height: featureRowH,
                                              child: Padding(
                                                padding: EdgeInsets.only(
                                                  right: 10.w(context),
                                                ),
                                                child: Center(
                                                  child: Text(
                                                    f.$1,
                                                    textAlign: TextAlign.center,
                                                    style: featureStyle,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    planColumn(
                                      assetPath: 'assets/images/free.png',
                                      label: l10n.onboardingPlanFree,
                                      freeColumn: true,
                                      checks: freeChecks,
                                    ),
                                    SizedBox(width: planGap),
                                    KeyedSubtree(
                                      key: _proColumnKey,
                                      child: planColumn(
                                        assetPath: 'assets/images/pro.png',
                                        label: l10n.onboardingPlanPro,
                                        freeColumn: false,
                                        checks: proChecks,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (_arrowStart != null && _arrowEnd != null)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: PaywallStyleArrowPainter(
                                    start: _arrowStart!,
                                    end: _arrowEnd!,
                                    color: c.primary,
                                  ),
                                ),
                              ),
                            ),
                          if (_arrowStart != null && _arrowEnd != null)
                            Positioned(
                              left: _arrowEnd!.dx - 10,
                              top: _arrowEnd!.dy - 10,
                              child: IgnorePointer(
                                child: Transform.rotate(
                                  angle: paywallArrowHeadRadians(
                                    _arrowStart!,
                                    _arrowEnd!,
                                  ),
                                  child: SvgPicture.asset(
                                    AppIcons.arrowDown,
                                    width: 20,
                                    height: 20,
                                    colorFilter: ColorFilter.mode(
                                      c.primary,
                                      BlendMode.srcIn,
                                    ),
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
            },
          ),
        ),
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: ColoredBox(
            color: c.surface,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                24.w(context),
                24.h(context),
                24.w(context),
                20.h(context) + bottomInset,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SlideInAnimation(
                    delay: const Duration(milliseconds: 420),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54.h(context),
                      child: BouncyInkWell(
                        materialColor: c.primary,
                        borderRadius: AppTokens.buttonBorderRadius,
                        onTap: widget.onSubscribe,
                        child: Center(
                          child: Text(
                            l10n.onboardingReachGoals,
                            style: TextStyle(
                              fontFamily: 'Moscow Sans',
                              fontSize: 16.sp(context),
                              fontWeight: FontWeight.w700,
                              color: c.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  FadeInAnimation(
                    delay: const Duration(milliseconds: 560),
                    child: BouncyInkWell(
                      onTap: widget.onMaybeLater,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.h(context)),
                        child: Text(
                          l10n.onboardingMaybeLater,
                          style: TextStyle(
                            fontFamily: 'Moscow Sans',
                            fontSize: 15.sp(context),
                            color: c.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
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
}

class _ReviewCardData {
  const _ReviewCardData({
    required this.name,
    required this.text,
    required this.rating,
    this.avatarAssetPath,
  });

  final String name;
  final String text;
  final double rating;
  final String? avatarAssetPath;
}

class _ReviewsStep extends StatefulWidget {
  final VoidCallback onClose;

  const _ReviewsStep({required this.onClose});

  static const List<_ReviewCardData> _items = [
    _ReviewCardData(
      name: 'Ahm@d03',
      text:
          'Downloaded on a whim, stayed for challenges with friends. Calm UI, real chat - not another guilt-trip habit app.',
      rating: 8.9,
      avatarAssetPath: 'assets/images/Ahmad.png',
    ),
    _ReviewCardData(
      name: 'Alex',
      text:
          'Finally shipped a real project instead of doom-scrolling. Light accountability without the lecture vibe keeps me opening it.',
      rating: 8.2,
      avatarAssetPath: 'assets/images/Alex.png',
    ),
    _ReviewCardData(
      name: 'Mira',
      text:
          'Deadlines with friends feel fair, not like homework. Quick check-ins between classes without losing context.',
      rating: 8.5,
    ),
    _ReviewCardData(
      name: 'Jordan',
      text:
          'The ghost reactions after a check-in make wins feel real. Dark mode is easy on the eyes; pings stay useful, not spammy.',
      rating: 8.7,
    ),
    _ReviewCardData(
      name: 'Sam_K',
      text:
          'One tiny challenge turned into a whole weekend plan. Almost no friction from idea to tracked; solid on my old phone.',
      rating: 8.0,
    ),
    _ReviewCardData(
      name: 'Rina',
      text:
          'Reminders feel human, not robotic. Progress in one glance. One week with a friend was enough to hook me.',
      rating: 8.6,
    ),
    _ReviewCardData(
      name: 'Leo_99',
      text:
          '“Ghost points” stay subtle - teamwork beats toxic rivalry. Already replaced three apps I deleted.',
      rating: 8.1,
    ),
    _ReviewCardData(
      name: 'Nour',
      text:
          'Clean type, no screaming colours. Study or gym blocks without feeling like I switched apps. Respects my time.',
      rating: 9.1,
    ),
    _ReviewCardData(
      name: 'Chris',
      text:
          'Friend challenge got me in; a tiny nightly ritual replaced doom-scroll. Helps on tired days without performance theatre.',
      rating: 8.8,
    ),
    _ReviewCardData(
      name: 'Taylor',
      text:
          'Short onboarding, privacy in plain English. Snappy chat, animations that feel purposeful - not flashy noise.',
      rating: 9.4,
      avatarAssetPath: 'assets/images/Teylor.png',
    ),
  ];

  @override
  State<_ReviewsStep> createState() => _ReviewsStepState();
}

class _ReviewsStepState extends State<_ReviewsStep>
    with TickerProviderStateMixin {
  static const _autoAdvance = Duration(seconds: 2);
  static const _flyAnim = Duration(milliseconds: 820);
  static const _frontSettleAnim = Duration(milliseconds: 300);

  Timer? _autoTimer;
  late final AnimationController _flyController;
  late final AnimationController _frontSettleController;

  /// После первого улёта: верхняя карта чуть «подрастает» с масштаба второго слоя до 1 — без рывка.
  bool _hasFlownOnce = false;

  /// Индекс «верхней» карты в [_ReviewsStep._items] (остальные ниже по стопке).
  int _start = 0;

  /// Направление текущего улёта верхней карты.
  bool _exitRight = true;

  /// Для авто-ротации: следующий улёт вправо или влево (чередуется).
  bool _nextAutoExitRight = true;

  /// Пока true — не запускать второй улёт и игнорировать таймер.
  bool _flying = false;

  /// Ручной сдвиг верхней карты (до отпускания).
  double _panDx = 0;

  /// Ширина области колоды из последнего layout (для конечной точки улёта).
  double _deckLayoutWidth = 0;

  /// Горизонталь при старте улёта (в т.ч. уже сдвинутый свайпом палец).
  double _flyStartDx = 0;

  /// Конечная точка улёта по X.
  double _flyEndDx = 0;

  /// Угол поворота верхней карты в момент старта улёта (из свайпа), для плавного продолжения.
  double _flyStartRotZ = 0;

  /// Прогресс «подъёма» задней карты в момент старта улёта (из свайпа), чтобы не сбрасывать при _panDx = 0.
  double _flyStartDeckPromoteT = 0;

  @override
  void initState() {
    super.initState();
    _flyController = AnimationController(vsync: this, duration: _flyAnim);
    _frontSettleController = AnimationController(
      vsync: this,
      duration: _frontSettleAnim,
    )..addListener(() {
        if (mounted) setState(() {});
      });
    _scheduleAutoAdvance();
  }

  void _scheduleAutoAdvance() {
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(_autoAdvance, (_) {
      if (!mounted || _flying) return;
      final n = _ReviewsStep._items.length;
      if (n <= 1) return;
      _kickFly();
    });
  }

  Future<void> _kickFly({bool? exitRight}) async {
    final n = _ReviewsStep._items.length;
    if (!mounted || n <= 1 || _flying) return;
    if (exitRight != null) {
      _exitRight = exitRight;
      _nextAutoExitRight = !exitRight;
    } else {
      _exitRight = _nextAutoExitRight;
      _nextAutoExitRight = !_nextAutoExitRight;
    }

    final w = _deckLayoutWidth > 0
        ? _deckLayoutWidth
        : (MediaQuery.sizeOf(context).width * 0.82).clamp(200.0, 900.0);
    _flyStartDx = _panDx;
    final cardWFly = math.min(w * 0.72, 292.0).clamp(228.0, w);
    // Та же формула, что при onHorizontalDragUpdate — без скачка угла при старте улёта.
    _flyStartRotZ = (_flyStartDx / (cardWFly * 0.42)).clamp(-1.0, 1.0) * 0.078;
    final cardWForPromote = cardWFly;
    _flyStartDeckPromoteT =
        (_flyStartDx.abs() / (cardWForPromote * 0.34)).clamp(0.0, 1.0);
    _panDx = 0;
    _flyEndDx = w * 1.28 * (_exitRight ? 1.0 : -1.0);

    _flying = true;
    setState(() {});
    try {
      await _flyController.forward();
    } finally {
      if (mounted) {
        setState(() {
          _start = (_start + 1) % n;
          _flyController.reset();
          _flying = false;
          _flyStartDx = 0;
          _flyEndDx = 0;
          _flyStartRotZ = 0;
          _flyStartDeckPromoteT = 0;
        });
        _hasFlownOnce = true;
        // Следующая карта уже выходит на полный масштаб во время улёта — без второй «подсадки».
        _frontSettleController.value = 1.0;
        _scheduleAutoAdvance();
      }
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _flyController.dispose();
    _frontSettleController.dispose();
    super.dispose();
  }

  /// Масштаб только что ставшей верхней карты: от «как у второго слоя» до 1.
  double _frontSettleScale(double secondLayerScale) {
    if (!_hasFlownOnce) return 1.0;
    final t = Curves.easeOutCubic.transform(_frontSettleController.value);
    return lerpDouble(secondLayerScale, 1.0, t) ?? 1.0;
  }

  String _ratingLabel(double r) {
    if (r == r.roundToDouble()) return '${r.round()}';
    return r.toStringAsFixed(1);
  }

  /// Квадратный блок на всю ширину карты: градиент, рамка, буква, pro.
  Widget _squareReviewAvatar(
    BuildContext context,
    AppColors c,
    _ReviewCardData d, {
    required double width,
    required double cardCornerR,
  }) {
    final letter =
        d.name.isNotEmpty ? d.name.substring(0, 1).toUpperCase() : '?';
    final side = width;
    final bottomR = 10.0.w(context).clamp(6.0, 14.0);
    final borderRadius = BorderRadius.only(
      topLeft: Radius.circular(cardCornerR),
      topRight: Radius.circular(cardCornerR),
      bottomLeft: Radius.circular(bottomR),
      bottomRight: Radius.circular(bottomR),
    );
    final outerRing = c.primary.withValues(alpha: 0.55);
    return SizedBox(
      width: side,
      height: side,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(color: outerRing, width: 2.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(2.5),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(
                        (cardCornerR - 2.5).clamp(2.0, cardCornerR)),
                    topRight: Radius.circular(
                        (cardCornerR - 2.5).clamp(2.0, cardCornerR)),
                    bottomLeft:
                        Radius.circular((bottomR - 2).clamp(2.0, bottomR)),
                    bottomRight:
                        Radius.circular((bottomR - 2).clamp(2.0, bottomR)),
                  ),
                  border: Border.all(color: c.borderStrong, width: 2.5),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      c.primary.withValues(alpha: 0.45),
                      c.fillHighlight.withValues(alpha: 0.95),
                    ],
                  ),
                ),
                child: d.avatarAssetPath == null
                    ? Center(
                        child: Text(
                          letter,
                          style: TextStyle(
                            fontFamily: 'Moscow Sans',
                            fontSize: (side * 0.22).clamp(28.0, 56.0),
                            fontWeight: FontWeight.w800,
                            color: c.onPrimary.withValues(alpha: 0.92),
                          ),
                        ),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(
                              (cardCornerR - 2.5).clamp(2.0, cardCornerR)),
                          topRight: Radius.circular(
                              (cardCornerR - 2.5).clamp(2.0, cardCornerR)),
                          bottomLeft: Radius.circular(
                              (bottomR - 2).clamp(2.0, bottomR)),
                          bottomRight: Radius.circular(
                              (bottomR - 2).clamp(2.0, bottomR)),
                        ),
                        child: Image.asset(
                          d.avatarAssetPath!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Text(
                              letter,
                              style: TextStyle(
                                fontFamily: 'Moscow Sans',
                                fontSize: (side * 0.22).clamp(28.0, 56.0),
                                fontWeight: FontWeight.w800,
                                color: c.onPrimary.withValues(alpha: 0.92),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            // Половина бейджа ниже нижней границы аватара — визуально по центру на бордере.
            bottom: -(6.h(context) + 7.sp(context)),
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: outerRing, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2.5),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: c.borderStrong,
                        width: 2.5,
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w(context),
                        vertical: 6.h(context),
                      ),
                      child: Text(
                        'pro',
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontSize: 14.sp(context),
                          fontWeight: FontWeight.w800,
                          color: c.onPrimary,
                          letterSpacing: 0.6,
                        ),
                      ),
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

  Widget _reviewQuoteBlock(BuildContext context, AppColors c, String text) {
    final quoteStyle = TextStyle(
      fontFamily: 'Caveat',
      fontSize: 38.sp(context),
      height: 0.9,
      fontWeight: FontWeight.w600,
      color: c.primary.withValues(alpha: 0.4),
    );
    final bodyStyle = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: 13.sp(context),
      height: 1.45,
      color: c.textPrimary,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: 1.h(context), right: 15.w(context)),
              child: Text('“', style: quoteStyle),
            ),
            Expanded(
              child: Text(
                text,
                textAlign: TextAlign.left,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: bodyStyle,
              ),
            ),
          ],
        ),
        Positioned(
          right: 5,
          bottom: -15.h(context),
          child: Text('”', style: quoteStyle),
        ),
      ],
    );
  }

  Widget _cardFace(
    BuildContext context,
    AppColors c,
    _ReviewCardData d, {
    required bool front,
  }) {
    final r = 14.w(context);
    final shadowA = c.isDark ? 0.42 : 0.14;
    final shadowB = c.isDark ? 0.22 : 0.07;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(r),
        boxShadow: [
          BoxShadow(
            color: c.innerShadow.withValues(alpha: shadowA),
            blurRadius: front ? 22 : 18,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: shadowB),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, cons) {
                return _squareReviewAvatar(
                  context,
                  c,
                  d,
                  width: cons.maxWidth,
                  cardCornerR: r,
                );
              },
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                5.w(context),
                14.h(context),
                14.w(context),
                18.h(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          d.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Moscow Sans',
                            fontWeight: FontWeight.w800,
                            fontSize: 15.sp(context),
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _ratingLabel(d.rating),
                            style: TextStyle(
                              fontFamily: 'Moscow Sans',
                              fontWeight: FontWeight.w800,
                              fontSize: 14.sp(context),
                              color: c.primary,
                            ),
                          ),
                          SizedBox(width: 2.w(context)),
                          Icon(Icons.star_rounded, size: 19, color: c.primary),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h(context)),
                  _reviewQuoteBlock(context, c, d.text),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Все отзывы в одной стопке; верхняя уезжает в сторону, затем оказывается снизу колоды.
  Widget _reviewDeckStack(BuildContext context, double maxW) {
    final c = context.colors;
    final n = _ReviewsStep._items.length;
    _deckLayoutWidth = maxW;
    // Узкая «портретная» карточка по центру — вертикальный прямоугольник, не широкая полоса.
    final cardW = math.min(maxW * 0.72, 292.0).clamp(228.0, maxW);
    final rawT = _flyController.value;
    final flyT = Curves.easeOut.transform(rawT);
    final flySmoothT = Curves.easeInOutCubic.transform(rawT);
    final flyDx =
        _flying ? (lerpDouble(_flyStartDx, _flyEndDx, flyT) ?? 0) : _panDx;

    // Доворот в ту же сторону, куда уже завалена карта; при авто (угол ≈ 0) — от направления улёта.
    const rotKick = 0.055;
    final endFlyRot = _flying
        ? (_flyStartRotZ.abs() > 0.00012
            ? (_flyStartRotZ + _flyStartRotZ.sign * rotKick).clamp(-0.22, 0.22)
            : ((_exitRight ? 1.0 : -1.0) * rotKick))
        : 0.0;
    final rotFromFly = _flying
        ? (lerpDouble(_flyStartRotZ, endFlyRot, flySmoothT) ?? 0.0)
        : 0.0;
    final rotFromPan =
        !_flying ? ((_panDx / (cardW * 0.42)).clamp(-1.0, 1.0) * 0.078) : 0.0;
    final rotFront = rotFromFly + rotFromPan;

    /// 0→1: задние карты визуально занимают слой ближе к верхней (во время улёта и при свайпе).
    final deckPromoteT = _flying
        ? (lerpDouble(_flyStartDeckPromoteT, 1.0, flySmoothT) ?? flySmoothT)
        : (_panDx.abs() / (cardW * 0.34)).clamp(0.0, 1.0);

    final secondLayerScale = (1.0 - 0.004).clamp(0.96, 1.0);

    final children = <Widget>[];
    for (var L = n - 1; L >= 0; L--) {
      final d = _ReviewsStep._items[(_start + L) % n];
      final depth = L;
      final isFront = L == 0;

      Widget face = _cardFace(context, c, d, front: isFront);
      if (isFront) {
        face = Transform.translate(
          filterQuality: FilterQuality.medium,
          offset: Offset(flyDx, 0),
          child: Transform.rotate(
            filterQuality: FilterQuality.medium,
            angle: rotFront,
            alignment: Alignment.center,
            child: face,
          ),
        );
        if (!_flying) {
          face = Transform.scale(
            filterQuality: FilterQuality.medium,
            scale: _frontSettleScale(secondLayerScale),
            alignment: Alignment.center,
            child: face,
          );
          face = GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragUpdate: (details) {
              setState(() => _panDx += details.delta.dx);
            },
            onHorizontalDragEnd: (details) {
              final threshold = cardW * 0.22;
              final v = details.primaryVelocity ?? 0;
              if (_panDx > threshold || v > 650) {
                _kickFly(exitRight: true);
              } else if (_panDx < -threshold || v < -650) {
                _kickFly(exitRight: false);
              } else {
                setState(() => _panDx = 0);
              }
            },
            onHorizontalDragCancel: () {
              if (!_flying) setState(() => _panDx = 0);
            },
            child: face,
          );
        }
      } else {
        face = IgnorePointer(child: face);
      }

      final scaleFrom = (1.0 - depth * 0.004).clamp(0.96, 1.0);
      final scaleTo = (1.0 - (depth - 1) * 0.004).clamp(0.96, 1.0);
      final tiltFrom = depth.isOdd ? -0.036 : 0.036;
      final tiltTo = depth == 1 ? 0.0 : ((depth - 1).isOdd ? -0.036 : 0.036);
      final layerScale = depth > 0
          ? (lerpDouble(scaleFrom, scaleTo, deckPromoteT) ?? scaleFrom)
          : 1.0;
      final layerAngle =
          depth > 0 ? (lerpDouble(tiltFrom, tiltTo, deckPromoteT) ?? 0.0) : 0.0;

      Widget layer = SizedBox(
        width: cardW,
        child: depth > 0
            ? Transform.rotate(
                filterQuality: FilterQuality.medium,
                angle: layerAngle,
                alignment: Alignment.center,
                child: Transform.scale(
                  filterQuality: FilterQuality.medium,
                  scale: layerScale,
                  alignment: Alignment.center,
                  child: face,
                ),
              )
            : face,
      );

      children.add(
        Center(
          child: layer,
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        10.w(context),
        14.h(context),
        10.w(context),
        18.h(context),
      ),
      child: Center(
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: children,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w(context)),
          child: SlideInAnimation(
            delay: const Duration(milliseconds: 140),
            child: Text(
              'People like GhostPro \n Try it for free!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Caveat',
                fontSize: 28.sp(context),
                fontWeight: FontWeight.w600,
                height: 1.15,
                color: c.primary,
              ),
            ),
          ),
        ),
        SizedBox(height: 10.h(context)),
        Expanded(
          child: LayoutBuilder(
            builder: (context, cons) {
              return AnimatedBuilder(
                animation: _flyController,
                builder: (context, _) {
                  return SlideInAnimation(
                    delay: const Duration(milliseconds: 260),
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 8.h(context)),
                      child: Center(
                        child: _reviewDeckStack(context, cons.maxWidth),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SizedBox(height: 6.h(context)),
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: ColoredBox(
            color: c.surface,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                24.w(context),
                22.h(context),
                24.w(context),
                16.h(context) + bottomInset,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SlideInAnimation(
                    delay: const Duration(milliseconds: 420),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54.h(context),
                      child: BouncyInkWell(
                        materialColor: c.primary,
                        borderRadius: AppTokens.buttonBorderRadius,
                        onTap: widget.onClose,
                        child: Center(
                          child: Text(
                            'Try 7 days free trial!',
                            style: TextStyle(
                              fontFamily: 'Moscow Sans',
                              fontSize: 16.sp(context),
                              fontWeight: FontWeight.w700,
                              color: c.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  FadeInAnimation(
                    delay: const Duration(milliseconds: 560),
                    child: BouncyInkWell(
                      onTap: widget.onClose,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 10.h(context)),
                        child: Text(
                          'Maybe later',
                          style: TextStyle(
                            fontFamily: 'Moscow Sans',
                            fontSize: 15.sp(context),
                            color: c.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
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
}
