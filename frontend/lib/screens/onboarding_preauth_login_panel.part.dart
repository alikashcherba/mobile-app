part of 'package:brian_app/screens/onboarding_screen.dart';

class _PreAuthLoginPanel extends StatefulWidget {
  const _PreAuthLoginPanel({required this.onBackToWelcome});

  final VoidCallback onBackToWelcome;

  @override
  State<_PreAuthLoginPanel> createState() => _PreAuthLoginPanelState();
}

class _PreAuthLoginPanelState extends State<_PreAuthLoginPanel>
    with TickerProviderStateMixin {
  static const int _kHintMinChars = 3;
  static const Color _fieldErrorRed = Color(0xFFE53935);

  final AuthService _authService = AuthService();
  late AnimationController _controller;
  late AnimationController _fieldErrorPulseController;
  late Animation<double> _fieldErrorPulse;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();
  bool _isSubmitting = false;
  String? _authError;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  Timer? _emailLookupDebounce;
  bool? _emailIsRegistered;
  bool _submitAttempted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _controller.forward();
    _fieldErrorPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    _fieldErrorPulse = TweenSequence<double>([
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
    ]).animate(_fieldErrorPulseController);
    _emailController.addListener(_onFormFieldsChanged);
    _passwordController.addListener(_onFormFieldsChanged);
    _confirmPasswordController.addListener(_onFormFieldsChanged);
  }

  void _onFormFieldsChanged() {
    _scheduleEmailRegistrationLookup();
    if (!mounted) return;
    setState(() {
      if (_authError != null) {
        _authError = null;
      }
    });
  }

  void _scheduleEmailRegistrationLookup() {
    _emailLookupDebounce?.cancel();
    final raw = _emailController.text;
    if (raw.length < _kHintMinChars || !raw.contains('@')) {
      _emailIsRegistered = null;
      return;
    }
    final email = raw.trim();
    if (email.isEmpty) {
      _emailIsRegistered = null;
      return;
    }
    _emailLookupDebounce = Timer(const Duration(milliseconds: 550), () async {
      if (!mounted || _emailController.text.trim() != email) return;
      try {
        final taken = await _authService.isEmailAlreadyRegistered(email);
        if (!mounted || _emailController.text.trim() != email) return;
        setState(() => _emailIsRegistered = taken);
      } catch (_) {
        if (!mounted) return;
        setState(() => _emailIsRegistered = null);
      }
    });
  }

  String? _emailFieldHint() {
    final l10n = AppLocalizations.of(context);
    final t = _emailController.text;
    if (t.length < _kHintMinChars) return null;
    final parts = <String>[];
    if (!t.contains('@')) {
      parts.add(l10n.authNeedAtSymbol);
    }
    if (t.contains('@') && _emailIsRegistered == true) {
      parts.add(l10n.authAlreadyRegistered);
    }
    if (parts.isEmpty) return null;
    return parts.join(' \u00B7 ');
  }

  String? _passwordFieldHint() {
    final l10n = AppLocalizations.of(context);
    final p = _passwordController.text;
    if (p.length < _kHintMinChars) return null;
    final parts = <String>[];
    if (p.length < 6) {
      parts.add(l10n.authPasswordRuleMinLength);
    }
    if (!RegExp('[A-Z]').hasMatch(p)) {
      parts.add(l10n.authPasswordRuleUppercase);
    }
    if (!RegExp('[a-z]').hasMatch(p)) {
      parts.add(l10n.authPasswordRuleLowercase);
    }
    if (!_passwordHasSpecialChar(p)) {
      parts.add(l10n.authPasswordRuleSpecial);
    }
    if (parts.isEmpty) return null;
    return parts.join(' \u00B7 ');
  }

  static bool _passwordHasSpecialChar(String p) {
    return RegExp(r'''[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>/?`~]''').hasMatch(p);
  }

  static bool _passwordMeetsPolicy(String p) {
    return p.length >= 6 &&
        RegExp('[A-Z]').hasMatch(p) &&
        RegExp('[a-z]').hasMatch(p) &&
        _passwordHasSpecialChar(p);
  }

  String? _confirmFieldHint() {
    final c = _confirmPasswordController.text;
    if (c.length < _kHintMinChars) return null;
    if (c == _passwordController.text) return null;
    return AppLocalizations.of(context).authConfirmMustMatch;
  }

  bool _isSigningUp() => _confirmPasswordController.text.trim().isNotEmpty;

  bool _emailInvalidForBorder() {
    final e = _emailController.text.trim();
    if (e.isEmpty) return true;
    if (!e.contains('@')) return true;
    if (_isSigningUp() && _emailIsRegistered == true) return true;
    return false;
  }

  bool _passwordInvalidForBorder() =>
      !_passwordMeetsPolicy(_passwordController.text);

  bool _confirmInvalidForBorder() {
    final c = _confirmPasswordController.text;
    if (c.trim().isEmpty) return false;
    return c != _passwordController.text;
  }

  void _markSubmitValidationFailed(String message) {
    setState(() {
      _submitAttempted = true;
      _authError = message;
    });
    _fieldErrorPulseController.forward(from: 0);
  }

  @override
  void dispose() {
    _emailLookupDebounce?.cancel();
    _emailController.removeListener(_onFormFieldsChanged);
    _passwordController.removeListener(_onFormFieldsChanged);
    _confirmPasswordController.removeListener(_onFormFieldsChanged);
    _controller.dispose();
    _fieldErrorPulseController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _backToWelcome() {
    FocusScope.of(context).unfocus();
    HapticService.instance.selectionClick();
    widget.onBackToWelcome();
  }

  bool get _canRunActions => !_isSubmitting;

  /// Тот же набор проверок, что перед отправкой email (см. [_onEmailPressed]).
  bool get _isEmailAccountFormReady {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;
    if (email.isEmpty || !email.contains('@')) return false;
    if (!_passwordMeetsPolicy(password)) return false;
    if (confirm.trim().isNotEmpty) {
      if (confirm != password) return false;
      if (_emailIsRegistered == true) return false;
    }
    return true;
  }

  Future<void> _runAuthFlow(Future<UserCredential> Function() action) async {
    if (!_canRunActions) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _authError = null;
    });
    try {
      await action();
      if (!mounted) return;
      HapticService.instance.selectionClick();
    } on AuthFlowException catch (e) {
      if (!mounted) return;
      setState(() => _authError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _authError =
            AppLocalizations.of(context).authErrorGeneric,
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _onEmailPressed() async {
    setState(() => _authError = null);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    final l10n = AppLocalizations.of(context);
    if (email.isEmpty || password.isEmpty) {
      _markSubmitValidationFailed(l10n.authErrorFillEmailPassword);
      return;
    }
    if (!email.contains('@')) {
      _markSubmitValidationFailed(l10n.authErrorEmailMustContainAt);
      return;
    }
    if (!_passwordMeetsPolicy(password)) {
      _markSubmitValidationFailed(l10n.authErrorInvalidPassword);
      return;
    }

    if (confirmPassword.trim().isNotEmpty) {
      if (confirmPassword != password) {
        _markSubmitValidationFailed(l10n.authErrorPasswordMismatch);
        return;
      }
      if (_emailIsRegistered == true) {
        _markSubmitValidationFailed(l10n.authErrorEmailTaken);
        return;
      }
      setState(() => _submitAttempted = false);
      await _runAuthFlow(
        () => _authService.signUpWithEmail(
          email: email,
          password: password,
        ),
      );
      return;
    }

    setState(() => _submitAttempted = false);
    await _runAuthFlow(
      () => _authService.signInWithEmail(
        email: email,
        password: password,
      ),
    );
  }

  Future<void> _onGooglePressed() async {
    await _runAuthFlow(_authService.signInWithGoogle);
  }

  Future<void> _onApplePressed() async {
    await _runAuthFlow(_authService.signInWithApple);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final titleSize = 35.sp(context);
    final bodySize = 16.sp(context);
    final smallSize = 14.sp(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ghosttimeSystemOverlayStyle(context),
      child: AppBackground.diagonalGradientThemedWithBlur(
        context,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: false,
          body: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              onHorizontalDragEnd: (details) {
                final v = details.primaryVelocity;
                if (v != null && v > 420) {
                  _backToWelcome();
                }
              },
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding:
                                EdgeInsets.symmetric(horizontal: 24.w(context)),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SlideInAnimation(
                                    delay: const Duration(milliseconds: 200),
                                    child: Text(
                                      l10n.authTitleLoginOrSignUp,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Moscow Sans',
                                        fontSize: titleSize,
                                        fontWeight: FontWeight.w800,
                                        color: c.textPrimary,
                                        height: 1,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 40.h(context)),
                                  SlideInAnimation(
                                    delay: const Duration(milliseconds: 400),
                                    child: _buildFieldWithHints(
                                      context,
                                      _buildTextField(
                                        context,
                                        l10n.authFieldEmail,
                                        _emailController,
                                        focusNode: _emailFocus,
                                        showErrorPulse: _submitAttempted &&
                                            _emailInvalidForBorder(),
                                      ),
                                      _emailFieldHint(),
                                    ),
                                  ),
                                  SizedBox(height: 8.h(context)),
                                  SlideInAnimation(
                                    delay: const Duration(milliseconds: 500),
                                    child: _buildFieldWithHints(
                                      context,
                                      _buildTextField(
                                        context,
                                        l10n.authFieldPassword,
                                        _passwordController,
                                        focusNode: _passwordFocus,
                                        showErrorPulse: _submitAttempted &&
                                            _passwordInvalidForBorder(),
                                        obscureText: _obscurePassword,
                                        onToggleObscure: () {
                                          setState(
                                            () => _obscurePassword =
                                                !_obscurePassword,
                                          );
                                        },
                                      ),
                                      _passwordFieldHint(),
                                    ),
                                  ),
                                  SizedBox(height: 8.h(context)),
                                  SlideInAnimation(
                                    delay: const Duration(milliseconds: 600),
                                    child: _buildFieldWithHints(
                                      context,
                                      _buildTextField(
                                        context,
                                        l10n.authFieldConfirmPassword,
                                        _confirmPasswordController,
                                        focusNode: _confirmFocus,
                                        showErrorPulse: _submitAttempted &&
                                            _confirmInvalidForBorder(),
                                        obscureText: _obscureConfirmPassword,
                                        onToggleObscure: () {
                                          setState(
                                            () => _obscureConfirmPassword =
                                                !_obscureConfirmPassword,
                                          );
                                        },
                                      ),
                                      _confirmFieldHint(),
                                    ),
                                  ),
                                  SizedBox(height: 10.h(context)),
                                  FadeTransition(
                                    opacity:
                                        Tween<double>(begin: 0, end: 1).animate(
                                      CurvedAnimation(
                                        parent: _controller,
                                        curve: const Interval(
                                          0.4,
                                          0.7,
                                          curve: Curves.easeOut,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      l10n.authOrDivider,
                                      style: TextStyle(
                                        fontFamily: 'Moscow Sans',
                                        color: c.textTertiary,
                                        fontSize: bodySize,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 24.h(context)),
                                  FadeTransition(
                                    opacity:
                                        Tween<double>(begin: 0, end: 1).animate(
                                      CurvedAnimation(
                                        parent: _controller,
                                        curve: const Interval(
                                          0.5,
                                          0.8,
                                          curve: Curves.easeOut,
                                        ),
                                      ),
                                    ),
                                    child: _buildSocialButton(
                                      context,
                                      l10n.authLogInWithApple,
                                      Icons.apple,
                                      Colors.black,
                                      Colors.white,
                                      onPressed: _canRunActions
                                          ? _onApplePressed
                                          : null,
                                      borderColor: c.borderStrong,
                                    ),
                                  ),
                                  SizedBox(height: 12.h(context)),
                                  FadeTransition(
                                    opacity:
                                        Tween<double>(begin: 0, end: 1).animate(
                                      CurvedAnimation(
                                        parent: _controller,
                                        curve: const Interval(
                                          0.55,
                                          0.85,
                                          curve: Curves.easeOut,
                                        ),
                                      ),
                                    ),
                                    child: _buildGoogleButton(context),
                                  ),
                                  SizedBox(height: 16.h(context)),
                                  FadeTransition(
                                    opacity:
                                        Tween<double>(begin: 0, end: 1).animate(
                                      CurvedAnimation(
                                        parent: _controller,
                                        curve: const Interval(
                                          0.6,
                                          0.9,
                                          curve: Curves.easeOut,
                                        ),
                                      ),
                                    ),
                                    child: TextButton(
                                      onPressed: () {},
                                      child: Text(
                                        l10n.menuPrivacyPolicy,
                                        style: TextStyle(
                                          fontFamily: 'Moscow Sans',
                                          color: c.textHint,
                                          fontSize: smallSize,
                                          decoration: TextDecoration.underline,
                                          decorationColor: c.textHint,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 24.h(context)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        24.w(context),
                        0,
                        24.w(context),
                        10.h(context),
                      ),
                      child: SizedBox(
                        height: smallSize * 1.25 * 2,
                        width: double.infinity,
                        child: Center(
                          child: Text(
                            _authError ?? '',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Moscow Sans',
                              fontSize: smallSize,
                              fontWeight: FontWeight.w500,
                              height: 1.25,
                              color: _authError != null
                                  ? Theme.of(context).colorScheme.error
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                      ),
                    ),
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
                            24.h(context) +
                                MediaQuery.paddingOf(context).bottom +
                                10,
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            height: 56.h(context),
                            child: FilledButton(
                              onPressed:
                                  _canRunActions ? _onEmailPressed : null,
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    AppTokens.ovalPrimaryButtonFill(
                                  c.primary,
                                  _isEmailAccountFormReady,
                                ),
                                foregroundColor: c.onPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppTokens.buttonBorderRadius,
                                ),
                              ),
                              child: Text(
                                _isSubmitting
                                    ? l10n.authPleaseWait
                                    : l10n.authCreateAccount,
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
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Под каждым полем всегда одинаковая высота под строку подсказки, чтобы при
  /// появлении текста после 3+ символов не менялась вёрстка и не терялся фокус IME.
  Widget _buildFieldWithHints(
    BuildContext context,
    Widget textField,
    String? hint,
  ) {
    final error = Theme.of(context).colorScheme.error;
    final hintSize = 12.sp(context);
    final gap = 2.h(context);
    final lineSlot = hintSize * 1.25;
    final hasHint = hint != null && hint.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        textField,
        SizedBox(height: gap),
        SizedBox(
          height: lineSlot,
          width: double.infinity,
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              hint ?? '',
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: hintSize,
                fontWeight: FontWeight.w500,
                height: 1.2,
                color: hasHint ? error : Colors.transparent,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    BuildContext context,
    String hint,
    TextEditingController controller, {
    required FocusNode focusNode,
    required bool showErrorPulse,
    bool obscureText = false,
    VoidCallback? onToggleObscure,
  }) {
    final c = context.colors;
    final showToggle = onToggleObscure != null;
    final bubble = TextBubble(
      padding: EdgeInsets.zero,
      child: TextField(
        key: ObjectKey(controller),
        focusNode: focusNode,
        controller: controller,
        obscureText: showToggle ? obscureText : false,
        style: TextStyle(
            fontFamily: 'Moscow Sans',
            color: c.textPrimary,
            fontSize: 16.sp(context)),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontFamily: 'Moscow Sans',
            color: c.textHint,
            fontSize: 16.sp(context),
          ),
          border: InputBorder.none,
          suffixIconConstraints: BoxConstraints(
            minWidth: 44.w(context),
            minHeight: 40.h(context),
          ),
          suffixIcon: showToggle
              ? IconButton(
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints.tightFor(
                    width: 44.w(context),
                    height: 40.h(context),
                  ),
                  onPressed: onToggleObscure,
                  style: IconButton.styleFrom(
                    foregroundColor: c.textSecondary,
                  ),
                  icon: Icon(
                    obscureText
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20.w(context),
                  ),
                  tooltip: obscureText
                      ? AppLocalizations.of(context).authTooltipShowPassword
                      : AppLocalizations.of(context).authTooltipHidePassword,
                )
              : null,
          contentPadding: EdgeInsets.only(
            left: 14.w(context),
            right: showToggle ? 2.w(context) : 14.w(context),
            top: 14.h(context),
            bottom: 14.h(context),
          ),
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        bubble,
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _fieldErrorPulse,
            builder: (context, _) {
              final pulse = _fieldErrorPulse.value.clamp(0.0, 1.0);
              final borderColor = showErrorPulse
                  ? Color.lerp(Colors.transparent, _fieldErrorRed, pulse)!
                  : Colors.transparent;
              return IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: AppTokens.inputFieldBorderRadius,
                    border: Border.all(color: borderColor, width: 1.4),
                  ),
                  child: const SizedBox.expand(),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSocialButton(BuildContext context, String text, IconData icon,
      Color bg, Color textColor,
      {VoidCallback? onPressed, Color? borderColor}) {
    final c = context.colors;
    final effectiveBg = onPressed == null ? c.surfaceVariant : bg;
    final effectiveTextColor = onPressed == null ? c.textHint : textColor;
    return SizedBox(
      width: double.infinity,
      height: 56.h(context),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: AppTokens.buttonBorderRadius,
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: effectiveBg,
            foregroundColor: effectiveTextColor,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: AppTokens.buttonBorderRadius,
              side: BorderSide.none,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: effectiveTextColor, size: 24.w(context)),
              SizedBox(width: 12.w(context)),
              Text(
                text,
                style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontSize: 16.sp(context),
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoogleButton(BuildContext context) {
    final c = context.colors;
    return _PreAuthLoginPressableButton(
      normalColor: c.surface.withValues(alpha: 0.92),
      pressedColor: c.surface,
      borderColor: c.borderStrong,
      onPressed: _canRunActions ? _onGooglePressed : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildGoogleIcon(),
          SizedBox(width: 12.w(context)),
          Text(
            _isSubmitting
                ? AppLocalizations.of(context).authPleaseWait
                : AppLocalizations.of(context).authLogInWithGoogle,
            style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 16.sp(context),
                fontWeight: FontWeight.w600,
                color: c.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildGoogleIcon() {
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
      '<path d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92a5.06 5.06 0 0 1-2.2 3.32v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.1z" fill="#4285F4"/>'
      '<path d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z" fill="#34A853"/>'
      '<path d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18A11.96 11.96 0 0 0 1 12c0 1.94.46 3.77 1.18 4.93l3.66-2.84z" fill="#FBBC05"/>'
      '<path d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z" fill="#EA4335"/>'
      '</svg>',
      width: 22,
      height: 22,
    );
  }
}

class _PreAuthLoginPressableButton extends StatefulWidget {
  const _PreAuthLoginPressableButton({
    required this.normalColor,
    required this.pressedColor,
    required this.borderColor,
    required this.onPressed,
    required this.child,
  });

  final Color normalColor;
  final Color pressedColor;
  final Color borderColor;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_PreAuthLoginPressableButton> createState() =>
      _PreAuthLoginPressableButtonState();
}

class _PreAuthLoginPressableButtonState
    extends State<_PreAuthLoginPressableButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final bg = enabled
        ? (_pressed ? widget.pressedColor : widget.normalColor)
        : context.colors.surfaceVariant;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: (_) {
        if (!enabled) return;
        setState(() => _pressed = false);
        widget.onPressed?.call();
      },
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: SizedBox(
        width: double.infinity,
        height: 56.h(context),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppTokens.buttonBorderRadius,
          ),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}
