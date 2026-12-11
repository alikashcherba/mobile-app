import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/data/friends_data.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/utils/challenge_judges.dart';
import 'package:brian_app/widgets/judges_block.dart';
import 'package:brian_app/widgets/judge_friends_picker_sheet.dart';
import 'package:brian_app/widgets/challenge_search_oval_field.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/utils/challenge_emoji.dart';
import 'package:brian_app/utils/aura_currency.dart';
import 'package:brian_app/widgets/emoji_icon_picker_sheet.dart';
import 'package:brian_app/widgets/emoji_glyph.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/widgets/expand_page_route.dart';
import 'package:brian_app/screens/wallet_screen.dart';
import 'package:brian_app/data/challenge_proof_options.dart';
import 'package:brian_app/services/brain_ai_service.dart';
import 'package:brian_app/config/api_config.dart';

class CreateChallengeScreen extends StatefulWidget {
  final Future<void> Function(Map<String, dynamic>)? onChallengeCreated;
  final bool showInternalHeader;

  /// Передаётся из [openExpandPage]: при открытом поиске друга скрывает шапку попапа (заголовок + круглая закрыть).
  final ValueNotifier<bool>? expandPageHeaderHiddenNotifier;

  const CreateChallengeScreen({
    super.key,
    this.onChallengeCreated,
    this.showInternalHeader = true,
    this.expandPageHeaderHiddenNotifier,
  });

  @override
  State<CreateChallengeScreen> createState() => _CreateChallengeScreenState();
}

/// Варианты для «every»: дни недели, неделя, месяц, год, каждый день.
const List<String> _everyOptions = [
  'day',
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
  'week',
  'month',
  'year',
  'custom',
];

/// Кто подтверждает доказательство: друзья или BrAIn.
const List<String> _approverOptionIds = ['friends', 'brain'];
const List<String> _failMotivationOptions = [
  'lose',
  'send',
  'restart streak',
];
const List<String> _sendContentOptions = [
  'text',
  'photo',
  'audio',
  'video',
];

class _CreateChallengeScreenState extends State<CreateChallengeScreen>
    with TickerProviderStateMixin {
  static const Color _errorRed = Color(0xFFE53935);
  static const List<String> _customWeekdayIds = [
    'sunday',
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
  ];
  AppLocalizations get _l10n => AppLocalizations.of(context);

  String _localizedEveryOption(String id) {
    final l = _l10n;
    switch (id) {
      case 'day':
        return l.createEveryOptionDay;
      case 'monday':
        return l.createEveryOptionMonday;
      case 'tuesday':
        return l.createEveryOptionTuesday;
      case 'wednesday':
        return l.createEveryOptionWednesday;
      case 'thursday':
        return l.createEveryOptionThursday;
      case 'friday':
        return l.createEveryOptionFriday;
      case 'saturday':
        return l.createEveryOptionSaturday;
      case 'sunday':
        return l.createEveryOptionSunday;
      case 'week':
        return l.createEveryOptionWeek;
      case 'month':
        return l.createEveryOptionMonth;
      case 'year':
        return l.createEveryOptionYear;
      case 'custom':
        return 'custom';
      default:
        return id;
    }
  }

  String _localizedProofOption(String id) {
    final l = _l10n;
    switch (id) {
      case 'take a photo':
        return l.proofOptionTakePhoto;
      case 'take a screenshot':
        return l.proofOptionTakeScreenshot;
      case 'record a video':
        return l.proofOptionRecordVideo;
      case 'check in at location':
        return l.proofOptionCheckInLocation;
      case 'share screen time':
        return l.proofOptionShareScreenTime;
      case 'step count':
        return l.proofOptionStepCount;
      case 'tap to confirm':
        return l.proofOptionTapToConfirm;
      case 'voice note':
        return l.proofOptionVoiceNote;
      default:
        return id;
    }
  }

  String _approverOptionLabel(String id) {
    switch (id) {
      case 'brain':
        return 'BrAIn';
      default:
        return _l10n.createApproverFriends;
    }
  }

  Map<String, dynamic>? _challenged; // null = Myself
  final _actionController = TextEditingController();
  final _timeController = TextEditingController();
  final FocusNode _actionFocusNode = FocusNode();
  final FocusNode _timeFocusNode = FocusNode();
  bool _allDay = false;
  bool _oneTime = false;
  bool _everyMenuOpen = false;
  String? _everyValue;
  final Set<int> _customWeekdaySelection = <int>{};
  DateTime? _tillDate;
  final _tillController = TextEditingController();
  final _stakeController = TextEditingController();
  final FocusNode _stakeFocusNode = FocusNode();
  final _failRecipientSearchController = TextEditingController();
  final FocusNode _failRecipientSearchFocusNode = FocusNode();
  final List<Map<String, dynamic>?> _judgeSlots =
      List<Map<String, dynamic>?>.filled(kMaxJudgeSlots, null);

  /// Краткий пульс красной обводки по невалидным полям при нажатии Create.
  late final AnimationController _errorPulseController;
  late final Animation<double> _errorPulse;

  /// Выбранный в модалке эмодзи; иначе при создании — из текста action.
  String? _selectedEmoji;
  OverlayEntry? _everyMenuOverlay;
  final GlobalKey _everyFieldKey = GlobalKey();

  bool _proofMenuOpen = false;
  String? _proofValue;
  OverlayEntry? _proofMenuOverlay;
  final GlobalKey _proofFieldKey = GlobalKey();
  List<String> _availableProofOptions =
      List<String>.from(kChallengeProofOptionIds);
  bool _proofOptionsLoading = false;
  bool _actionEthicsBlocked = false;
  String? _actionEthicsReason;
  String? _lastAnalyzedAction;
  int _actionAnalysisToken = 0;
  bool _failMotivationMenuOpen = false;
  String? _failMotivationValue;
  OverlayEntry? _failMotivationMenuOverlay;
  final GlobalKey _failMotivationFieldKey = GlobalKey();
  bool _sendContentMenuOpen = false;
  String? _sendContentValue;
  OverlayEntry? _sendContentMenuOverlay;
  final GlobalKey _sendContentFieldKey = GlobalKey();
  Map<String, dynamic>? _failRecipient;

  bool _approverMenuOpen = false;
  String? _approverValue;
  OverlayEntry? _approverMenuOverlay;
  final GlobalKey _approverFieldKey = GlobalKey();

  // First row: search + Myself checkbox; expand = oval search + close + friends list
  bool _challengeSearchBarVisible = true;
  bool _challengeSearchExpanded = false;
  bool _isAllFieldsFilled = false;

  /// True when user checked "Myself" (search bar hidden). Default on — challenge yourself.
  bool _myselfChosen = true;
  final _challengeSearchController = TextEditingController();
  final FocusNode _challengeSearchFocusNode = FocusNode();
  static const _challengeSearchDuration = Duration(milliseconds: 380);
  AnimationController? _challengeExpandController;
  Animation<double>? _challengeExpandT;

  final GlobalKey _challengeRowKey = GlobalKey();
  final GlobalKey _challengeSearchStackKey = GlobalKey();

  /// Координаты строки «I challenge» относительно [Stack] с ключом [_challengeSearchStackKey].
  Rect? _challengeRowRectInStack;

  static const double _fieldHeight = 48;

  /// Как подписи строки (myself, icon, to): 16 sp w600, цвет только textHint.
  TextStyle _fieldPlaceholderStyle(BuildContext context, AppColors c) =>
      TextStyle(
        fontFamily: 'Moscow Sans',
        fontSize: 16.sp(context),
        fontWeight: FontWeight.w600,
        height: 1.0,
        color: c.textHint,
      );

  /// [InputDecoration.contentPadding] для одной строки по центру в [_fieldHeight].
  EdgeInsets _singleLineFieldContentPadding(BuildContext context, AppColors c) {
    final boxH = _fieldHeight.h(context);
    final hintStyle = _fieldPlaceholderStyle(context, c);
    final tp = TextPainter(
      text: TextSpan(text: 'Hg', style: hintStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: double.infinity);
    final lineH = tp.height;
    final inset = ((boxH - lineH) / 2).clamp(0.0, boxH / 2);
    return EdgeInsets.fromLTRB(0, inset, 0, inset);
  }

  /// Для поля action: ввод 14 sp, подсказка 16 sp — отступы от большей метрики.
  EdgeInsets _actionFieldContentPadding(BuildContext context, AppColors c) {
    final boxH = _fieldHeight.h(context);
    final style14 = TextStyle(
      fontFamily: 'Moscow Sans',
      fontSize: 14.sp(context),
      fontWeight: FontWeight.w600,
      height: 1.0,
      color: c.textPrimary,
    );
    final style16 = _fieldPlaceholderStyle(context, c);
    final tp14 = TextPainter(
      text: TextSpan(text: 'Hg', style: style14),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: double.infinity);
    final tp16 = TextPainter(
      text: TextSpan(text: 'Hg', style: style16),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: double.infinity);
    final hLine = tp14.height > tp16.height ? tp14.height : tp16.height;
    final inset = ((boxH - hLine) / 2).clamp(0.0, boxH / 2);
    return EdgeInsets.fromLTRB(0, inset, 0, inset);
  }

  Widget _styledField(
    AppColors c, {
    required Widget child,
    EdgeInsets? padding,
    Key? key,

    /// При открытом меню фон как у выпадающего списка ([surface]).
    bool matchMenuOpenStyle = false,

    /// Растянуть на всю ширину родителя (например, в [Row] + [Expanded]).
    double? width,
    bool showError = false,

    /// Интенсивность красной обводки (0–1), синхронно с [_errorPulse].
    double errorPulse = 0,
  }) {
    final pulse = showError ? errorPulse.clamp(0.0, 1.0) : 0.0;
    final borderColor = Color.lerp(Colors.transparent, _errorRed, pulse)!;
    return Container(
      key: key,
      width: width,
      height: _fieldHeight.h(context),
      padding: padding ??
          EdgeInsets.symmetric(
            horizontal: 16.w(context),
            vertical: 12.h(context),
          ),
      decoration: BoxDecoration(
        color: matchMenuOpenStyle ? c.surface : c.fillSubtle,
        border: Border.all(color: borderColor, width: 1.4),
        boxShadow: c.cardShadowWithDepth,
        borderRadius: AppTokens.inputFieldBorderRadius,
      ),
      child: child,
    );
  }

  Widget _buildStyledCheckbox({
    required AppColors c,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool showError = false,
    double errorPulse = 0,
  }) {
    final size = _fieldHeight.h(context);
    final radius = AppTokens.inputFieldRadius;
    final pulse = showError ? errorPulse.clamp(0.0, 1.0) : 0.0;
    final borderColor = value
        ? Colors.transparent
        : Color.lerp(Colors.transparent, _errorRed, pulse)!;
    return SizedBox(
      width: size,
      height: size,
      child: ScaleOnTap(
        onTap: () => onChanged(!value),
        child: Container(
          decoration: BoxDecoration(
            color: value ? c.primary : c.fillSubtle,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor,
              width: 1.4,
            ),
            boxShadow: c.cardShadowWithDepth,
          ),
          child: Center(
            child: Icon(
              Icons.check,
              size: 22,
              color: value ? c.surface : Colors.transparent,
            ),
          ),
        ),
      ),
    );
  }

  void _closeEveryMenu() {
    _everyMenuOverlay?.remove();
    _everyMenuOverlay = null;
    if (_everyMenuOpen) {
      setState(() {
        _everyMenuOpen = false;
      });
    }
  }

  void _closeProofMenu() {
    _proofMenuOverlay?.remove();
    _proofMenuOverlay = null;
    if (_proofMenuOpen) {
      setState(() => _proofMenuOpen = false);
    }
  }

  void _closeFailMotivationMenu() {
    _failMotivationMenuOverlay?.remove();
    _failMotivationMenuOverlay = null;
    if (_failMotivationMenuOpen) {
      setState(() => _failMotivationMenuOpen = false);
    }
  }

  void _closeSendContentMenu() {
    _sendContentMenuOverlay?.remove();
    _sendContentMenuOverlay = null;
    if (_sendContentMenuOpen) {
      setState(() => _sendContentMenuOpen = false);
    }
  }

  void _closeApproverMenu() {
    _approverMenuOverlay?.remove();
    _approverMenuOverlay = null;
    if (_approverMenuOpen) {
      setState(() => _approverMenuOpen = false);
    }
  }

  void _openProofMenu() {
    _closeProofMenu();
    _closeEveryMenu();
    _closeApproverMenu();
    _closeFailMotivationMenu();
    _closeSendContentMenu();
    final overlay = Overlay.of(context, rootOverlay: false);
    setState(() => _proofMenuOpen = true);
    _proofMenuOverlay = OverlayEntry(
      builder: (ctx) {
        final c = ctx.colors;
        final boxContext = _proofFieldKey.currentContext;
        final renderBox = boxContext?.findRenderObject() as RenderBox?;
        final offset = renderBox?.localToGlobal(Offset.zero) ?? Offset.zero;
        final size = renderBox?.size ??
            Size(MediaQuery.of(context).size.width, _fieldHeight.h(context));
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeProofMenu,
              ),
            ),
            Positioned(
              left: offset.dx,
              top: offset.dy + size.height,
              width: size.width,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: BoxConstraints(maxHeight: 280.h(context)),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: AppTokens.inputFieldBorderRadius,
                    boxShadow: c.cardShadowWithDepth,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: ListView(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    children: List.generate(_availableProofOptions.length, (index) {
                      final option = _availableProofOptions[index];
                      final isSelected =
                          (_proofValue ?? _availableProofOptions.first) ==
                              option;
                      return _buildMenuItem(
                        ctx,
                        title: _localizedProofOption(option),
                        isSelected: isSelected,
                        onTap: () {
                          setState(() => _proofValue = option);
                          _closeProofMenu();
                        },
                        compact: true,
                      );
                    }),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_proofMenuOverlay!);
  }

  void _openFailMotivationMenu() {
    _closeFailMotivationMenu();
    _closeEveryMenu();
    _closeApproverMenu();
    _closeProofMenu();
    _closeSendContentMenu();
    final overlay = Overlay.of(context, rootOverlay: false);
    setState(() => _failMotivationMenuOpen = true);
    _failMotivationMenuOverlay = OverlayEntry(
      builder: (ctx) {
        final c = ctx.colors;
        final boxContext = _failMotivationFieldKey.currentContext;
        final renderBox = boxContext?.findRenderObject() as RenderBox?;
        final offset = renderBox?.localToGlobal(Offset.zero) ?? Offset.zero;
        final size = renderBox?.size ??
            Size(MediaQuery.of(context).size.width, _fieldHeight.h(context));
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeFailMotivationMenu,
              ),
            ),
            Positioned(
              left: offset.dx,
              top: offset.dy + size.height,
              width: size.width,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: BoxConstraints(maxHeight: 200.h(context)),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: AppTokens.inputFieldBorderRadius,
                    boxShadow: c.cardShadowWithDepth,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: ListView(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    children: List.generate(_failMotivationOptions.length, (index) {
                      final option = _failMotivationOptions[index];
                      final selected = (_failMotivationValue ??
                              _failMotivationOptions.first) ==
                          option;
                      return _buildMenuItem(
                        ctx,
                        title: option,
                        isSelected: selected,
                        onTap: () {
                          setState(() {
                            _failMotivationValue = option;
                            if (option == 'lose') {
                              _failRecipient = null;
                              _failRecipientSearchController.clear();
                              _sendContentValue = _sendContentOptions.first;
                            } else if (option == 'restart streak') {
                              _stakeController.clear();
                              _failRecipient = null;
                              _failRecipientSearchController.clear();
                            } else {
                              _stakeController.clear();
                            }
                          });
                          _closeFailMotivationMenu();
                        },
                      );
                    }),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_failMotivationMenuOverlay!);
  }

  void _openSendContentMenu() {
    _closeSendContentMenu();
    _closeEveryMenu();
    _closeApproverMenu();
    _closeProofMenu();
    _closeFailMotivationMenu();
    final overlay = Overlay.of(context, rootOverlay: false);
    setState(() => _sendContentMenuOpen = true);
    _sendContentMenuOverlay = OverlayEntry(
      builder: (ctx) {
        final c = ctx.colors;
        final boxContext = _sendContentFieldKey.currentContext;
        final renderBox = boxContext?.findRenderObject() as RenderBox?;
        final offset = renderBox?.localToGlobal(Offset.zero) ?? Offset.zero;
        final size = renderBox?.size ??
            Size(MediaQuery.of(context).size.width, _fieldHeight.h(context));
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeSendContentMenu,
              ),
            ),
            Positioned(
              left: offset.dx,
              top: offset.dy + size.height,
              width: size.width,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: BoxConstraints(maxHeight: 200.h(context)),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: AppTokens.inputFieldBorderRadius,
                    boxShadow: c.cardShadowWithDepth,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: ListView(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    children: List.generate(_sendContentOptions.length, (index) {
                      final option = _sendContentOptions[index];
                      final selected =
                          (_sendContentValue ?? _sendContentOptions.first) ==
                              option;
                      return _buildMenuItem(
                        ctx,
                        title: option,
                        isSelected: selected,
                        onTap: () {
                          setState(() => _sendContentValue = option);
                          _closeSendContentMenu();
                        },
                      );
                    }),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_sendContentMenuOverlay!);
  }

  void _openApproverMenu() {
    _closeApproverMenu();
    _closeProofMenu();
    _closeEveryMenu();
    final overlay = Overlay.of(context, rootOverlay: false);
    setState(() => _approverMenuOpen = true);
    _approverMenuOverlay = OverlayEntry(
      builder: (ctx) {
        final c = ctx.colors;
        final boxContext = _approverFieldKey.currentContext;
        final renderBox = boxContext?.findRenderObject() as RenderBox?;
        final offset = renderBox?.localToGlobal(Offset.zero) ?? Offset.zero;
        final size = renderBox?.size ??
            Size(MediaQuery.of(context).size.width, _fieldHeight.h(context));
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeApproverMenu,
              ),
            ),
            Positioned(
              left: offset.dx,
              top: offset.dy + size.height,
              width: size.width,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: BoxConstraints(maxHeight: 200.h(context)),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: AppTokens.inputFieldBorderRadius,
                    boxShadow: c.cardShadowWithDepth,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: ListView(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    children: List.generate(_approverOptionIds.length, (index) {
                      final id = _approverOptionIds[index];
                      final label = _approverOptionLabel(id);
                      final isSelected =
                          (_approverValue ?? _approverOptionIds.first) == id;
                      return _buildMenuItem(
                        ctx,
                        title: label,
                        isSelected: isSelected,
                        onTap: () {
                          setState(() => _approverValue = id);
                          _closeApproverMenu();
                        },
                        compact: true,
                      );
                    }),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_approverMenuOverlay!);
  }

  @override
  void initState() {
    super.initState();
    _challengeExpandController = AnimationController(
      vsync: this,
      duration: _challengeSearchDuration,
    );
    _challengeExpandT = CurvedAnimation(
      parent: _challengeExpandController!,
      curve: Curves.easeInOut,
      reverseCurve: Curves.easeInOut,
    );
    _challengeSearchFocusNode.addListener(() {
      if (_challengeSearchExpanded &&
          !_challengeSearchFocusNode.hasFocus &&
          mounted &&
          _challengeExpandController?.isAnimating != true) {
        _challengeExpandController?.reverse().then((_) {
          if (mounted) {
            setState(() => _challengeSearchExpanded = false);
            _syncExpandPageHeaderHidden();
          }
        });
      }
    });
    _errorPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    _errorPulse = TweenSequence<double>([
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
    ]).animate(_errorPulseController);
    _actionController.addListener(_onFormFieldChanged);
    _actionFocusNode.addListener(_onActionFocusChanged);
    _timeController.addListener(_onFormFieldChanged);
    _stakeController.addListener(_onFormFieldChanged);
  }

  void _onActionFocusChanged() {
    if (!_actionFocusNode.hasFocus) {
      unawaited(_analyzeActionOnBlur());
    }
  }

  Future<void> _analyzeActionOnBlur() async {
    final action = _actionController.text.trim();
    if (action.length < 3) {
      if (!mounted) return;
      setState(() {
        _availableProofOptions = List<String>.from(kChallengeProofOptionIds);
        _actionEthicsBlocked = false;
        _actionEthicsReason = null;
        _lastAnalyzedAction = null;
      });
      return;
    }
    if (action == _lastAnalyzedAction) return;
    if (!ApiConfig.hasDeepSeekKey) return;

    final token = ++_actionAnalysisToken;
    if (mounted) {
      setState(() => _proofOptionsLoading = true);
    }

    try {
      final result =
          await BrainAiService.instance.analyzeChallengeAction(action);
      if (!mounted || token != _actionAnalysisToken) return;

      final proofs = result.proofIds.isNotEmpty
          ? result.proofIds
          : List<String>.from(kChallengeProofOptionIds);

      setState(() {
        _lastAnalyzedAction = action;
        _actionEthicsBlocked = !result.allowed;
        _actionEthicsReason =
            result.allowed ? null : (result.reason.isNotEmpty
                ? result.reason
                : 'This challenge is not allowed.');
        _availableProofOptions = proofs;
        _proofOptionsLoading = false;
        if (_proofValue != null && !proofs.contains(_proofValue)) {
          _proofValue = proofs.first;
        }
      });
    } catch (_) {
      if (!mounted || token != _actionAnalysisToken) return;
      setState(() {
        _proofOptionsLoading = false;
        _availableProofOptions = List<String>.from(kChallengeProofOptionIds);
      });
    }
  }

  void _onFormFieldChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _openEveryMenu() {
    _closeEveryMenu();
    _closeApproverMenu();
    final overlay = Overlay.of(context, rootOverlay: false);
    setState(() {
      _everyMenuOpen = true;
    });
    _everyMenuOverlay = OverlayEntry(
      builder: (ctx) {
        final c = ctx.colors;
        final boxContext = _everyFieldKey.currentContext;
        final renderBox = boxContext?.findRenderObject() as RenderBox?;
        final offset = renderBox?.localToGlobal(Offset.zero) ?? Offset.zero;
        final size = renderBox?.size ??
            Size(MediaQuery.of(context).size.width, _fieldHeight.h(context));
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeEveryMenu,
              ),
            ),
            Positioned(
              left: offset.dx,
              top: offset.dy + size.height,
              width: size.width,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: AppTokens.inputFieldBorderRadius,
                    boxShadow: c.cardShadowWithDepth,
                  ),
                  padding: EdgeInsets.only(
                    top: AppTokens.spacing4,
                    bottom: AppTokens.spacing8,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(_everyOptions.length, (index) {
                      final option = _everyOptions[index];
                      final isSelected =
                          (_everyValue ?? _everyOptions.first) == option;
                      return _buildMenuItem(
                        ctx,
                        title: _localizedEveryOption(option),
                        isSelected: isSelected,
                        onTap: () {
                          setState(() {
                            _everyValue = option;
                          });
                          _closeEveryMenu();
                        },
                      );
                    }),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_everyMenuOverlay!);
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
    bool compact = false,
  }) {
    final c = context.colors;
    final outerVertical = 4.0;
    final innerVertical = 8.0;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppTokens.spacing8,
          vertical: outerVertical,
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppTokens.spacing12,
            vertical: innerVertical,
          ),
          decoration: BoxDecoration(
            color: isSelected ? c.fillSubtle : Colors.transparent,
            borderRadius: AppTokens.borderRadius12,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              title,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 16.sp(context),
                color: c.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    widget.expandPageHeaderHiddenNotifier?.value = false;
    _closeEveryMenu();
    _closeProofMenu();
    _closeApproverMenu();
    _closeFailMotivationMenu();
    _closeSendContentMenu();
    _challengeSearchController.dispose();
    _challengeSearchFocusNode.dispose();
    _challengeExpandController?.dispose();
    _errorPulseController.dispose();
    _actionFocusNode.removeListener(_onActionFocusChanged);
    _actionFocusNode.dispose();
    _timeFocusNode.dispose();
    _actionController.dispose();
    _timeController.dispose();
    _tillController.dispose();
    _stakeController.dispose();
    _stakeFocusNode.dispose();
    _failRecipientSearchController.dispose();
    _failRecipientSearchFocusNode.dispose();
    super.dispose();
  }

  void _syncExpandPageHeaderHidden() {
    widget.expandPageHeaderHiddenNotifier?.value = _challengeSearchExpanded;
  }

  void _measureChallengeRowForOverlay() {
    final rowCtx = _challengeRowKey.currentContext;
    final stackCtx = _challengeSearchStackKey.currentContext;
    if (rowCtx == null || stackCtx == null) return;
    final rowBox = rowCtx.findRenderObject() as RenderBox?;
    final stackBox = stackCtx.findRenderObject() as RenderBox?;
    if (rowBox == null || stackBox == null || !rowBox.hasSize) return;
    final rowTopLeft = rowBox.localToGlobal(Offset.zero);
    final stackTopLeft = stackBox.localToGlobal(Offset.zero);
    _challengeRowRectInStack = Rect.fromLTWH(
      rowTopLeft.dx - stackTopLeft.dx,
      rowTopLeft.dy - stackTopLeft.dy,
      rowBox.size.width,
      rowBox.size.height,
    );
  }

  void _openChallengeSearch() {
    _challengeSearchController.clear();
    setState(() => _challengeSearchExpanded = true);
    _syncExpandPageHeaderHidden();
    _challengeExpandController?.reset();
    _challengeExpandController?.forward();
    // После скрытия шапки expand-страницы строка «I challenge» смещается вверх — измеряем на следующем кадре.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureChallengeRowForOverlay();
      if (mounted) setState(() {});
      _challengeSearchFocusNode.requestFocus();
    });
  }

  void _closeChallengeSearch() {
    if (!_challengeSearchExpanded) return;
    _challengeExpandController?.reverse().then((_) {
      if (mounted) {
        _challengeSearchFocusNode.unfocus();
        setState(() => _challengeSearchExpanded = false);
        final name = (_challenged?['name'] as String?)?.trim() ?? '';
        if (name.isNotEmpty) {
          _challengeSearchController.value = TextEditingValue(
            text: name,
            selection: TextSelection.collapsed(offset: name.length),
          );
        } else {
          _challengeSearchController.clear();
        }
        _syncExpandPageHeaderHidden();
      }
    });
  }

  Future<void> _selectTill() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        final c = context.colors;
        return Theme(
          data: (c.isDark ? ThemeData.dark() : ThemeData.light()).copyWith(
            colorScheme: ColorScheme(
              brightness: c.brightness,
              primary: c.primary,
              onPrimary: Colors.white,
              surface: c.surface,
              onSurface: c.textPrimary,
              secondary: c.primary,
              onSecondary: Colors.white,
              error: Colors.red,
              onError: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _tillDate = picked;
        _tillController.text = '${picked.day}.${picked.month}.${picked.year}';
      });
    }
  }

  Future<void> _createChallenge() async {
    final everyValue = _oneTime ? null : (_everyValue ?? _everyOptions.first);
    final title = _actionController.text.trim();
    final challenge = {
      'title': title,
      'recurring': !_oneTime,
      'oneTime': _oneTime,
      'challenged': _challenged,
      'every': everyValue,
      'customWeekdays': everyValue == 'custom'
          ? _customWeekdaySelection
              .map((index) => _customWeekdayIds[index])
              .toList(growable: false)
          : null,
      'allDay': _allDay,
      'time': (_allDay || _oneTime)
          ? null
          : (_timeController.text.trim().isEmpty
              ? null
              : _timeController.text.trim()),
      'till': _tillDate,
      'proof': _proofValue ??
          (_availableProofOptions.isNotEmpty
              ? _availableProofOptions.first
              : kChallengeProofOptionIds.first),
      'approvedBy': _approverValue ?? _approverOptionIds.first,
      'emoji': (_selectedEmoji?.trim().isNotEmpty == true)
          ? _selectedEmoji!.trim()
          : emojiForChallengeTitle(title),
      'date': DateTime.now(),
      'judges': List<Map<String, dynamic>?>.from(_judgeSlots),
      'stake': _stakeController.text.trim(),
      'failMotivation': _failMotivationValue ?? _failMotivationOptions.first,
      'sendContentType': _sendContentValue ?? _sendContentOptions.first,
      'failRecipient': _failRecipient,
    };
    try {
      await widget.onChallengeCreated?.call(challenge);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create challenge. Try again.')),
      );
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  bool get _isTargetValid => _myselfChosen || _challenged != null;
  bool get _isActionValid =>
      _actionController.text.trim().isNotEmpty && !_actionEthicsBlocked;
  bool get _isTimeValid =>
      _allDay || _oneTime || _timeController.text.trim().isNotEmpty;
  bool get _isTillValid => _tillDate != null;
  bool get _isLoseSpiritsMode =>
      (_failMotivationValue ?? _failMotivationOptions.first) == 'lose';
  bool get _isSendMode =>
      (_failMotivationValue ?? _failMotivationOptions.first) == 'send';
  bool get _isStakeValid =>
      !_isLoseSpiritsMode ||
      AuraCurrency.isValidStakeInput(
        _stakeController.text,
        balance: UsersData.auraBalance,
      );
  bool get _isSendRecipientValid =>
      _isSendMode ? _failRecipient != null : true;
  bool get _isEmojiValid => _actionController.text.trim().isNotEmpty;

  /// Подтверждение друзьями — нужны судьи; BrAIn — блок друзей скрыт.
  bool get _approverIsFriends =>
      (_approverValue ?? _approverOptionIds.first) == 'friends';

  bool get _isJudgesValid =>
      !_approverIsFriends || countValidJudgeSlots(_judgeSlots) >= 2;
  bool get _isFormValid =>
      _isTargetValid &&
      _isActionValid &&
      _isTimeValid &&
      _isTillValid &&
      _isStakeValid &&
      _isSendRecipientValid &&
      _isEmojiValid &&
      _isJudgesValid;

  void _onCreatePressed() {
    FocusScope.of(context).unfocus();
    if (_isFormValid) {
      unawaited(_createChallenge());
      return;
    }
    _errorPulseController.forward(from: 0);
  }

  void _openWallet(BuildContext btnCtx) {
    HapticService.instance.selectionClick();
    openExpandPage(
      btnCtx,
      title: _l10n.walletTitle,
      scrollable: false,
      child: const WalletScreenPopupContent(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final friends = UsersData.friends;

    // Тап по экрану снимает фокус и закрывает клавиатуру.
    // Овальная Create Challenge закреплена снизу (вне скролла), если высоты хватает; иначе один скролл
    // (узкий слот в Stack / клавиатура — иначе Column с Expanded даёт overflow).
    final media = MediaQuery.of(context);
    final bottomSafe = media.padding.bottom;
    final keyboard = media.viewInsets.bottom;
    final rect = _challengeRowRectInStack;
    final bottomPad = keyboard + bottomSafe + 8.h(context);
    final buttonBarMinHeight = 8.h(context) + 56.h(context) + bottomPad;

    /// Нижний отступ скролла при закреплённой кнопке: поля доходят над кнопкой,
    /// а зона скролла визуально продолжается под кнопкой до низа экрана.
    final pinnedScrollBottomPad =
        12.h(context) + 8.h(context) + 56.h(context) + bottomPad;

    /// Нижняя половина кнопки «Создать» без заливки скролла — только до середины кнопки.
    final pinnedContentBottomInset = bottomPad + 56.h(context) / 2;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Stack(
        key: _challengeSearchStackKey,
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                const minFormSlot = 80.0;
                final usePinnedFooter =
                    constraints.maxHeight >= buttonBarMinHeight + minFormSlot;

                return AnimatedBuilder(
                  animation: _errorPulseController,
                  builder: (context, _) {
                    final pulse = _errorPulse.value;
                    final formColumn = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.showInternalHeader) ...[
                          _buildHeader(c),
                          SizedBox(height: 8.h(context)),
                        ],
                        _buildContent(context, errorPulse: pulse),
                      ],
                    );

                    if (!usePinnedFooter) {
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding:
                            EdgeInsets.only(bottom: 12.h(context) + bottomPad),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            formColumn,
                            SizedBox(height: 8.h(context)),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 24.w(context)),
                              child: _buildCreateButton(c),
                            ),
                          ],
                        ),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                top: 0,
                                bottom: pinnedContentBottomInset,
                                child: ColoredBox(
                                  color: c.background,
                                  child: SingleChildScrollView(
                                    physics: const ClampingScrollPhysics(),
                                    padding: EdgeInsets.only(
                                      bottom: pinnedScrollBottomPad,
                                    ),
                                    child: formColumn,
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    24.w(context),
                                    8.h(context),
                                    24.w(context),
                                    bottomPad,
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        width: double.infinity,
                                        height: 56.h(context),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: c.background,
                                            borderRadius:
                                                AppTokens.buttonBorderRadius,
                                          ),
                                        ),
                                      ),
                                      _buildCreateButton(c),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          if (_challengeSearchExpanded)
            Positioned.fill(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: () => FocusScope.of(context).unfocus(),
                      behavior: HitTestBehavior.translucent,
                      child: ColoredBox(color: c.background),
                    ),
                  ),
                  if (rect != null) ...[
                    Positioned(
                      left: 0,
                      right: 0,
                      top: rect.bottom,
                      bottom: 0,
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: keyboard + bottomSafe,
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 24.w(context),
                          ),
                          child: _buildFriendsList(c, friends, expanded: true),
                        ),
                      ),
                    ),
                    Positioned(
                      left: rect.left,
                      top: rect.top,
                      width: rect.width,
                      height: rect.height,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            fit: FlexFit.loose,
                            child: Text(
                              _l10n.createIChallenge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Moscow Sans',
                                fontSize: 16.sp(context),
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w(context)),
                          Expanded(child: _buildOvalChallengeSearch(c)),
                          SizedBox(width: 8.w(context)),
                          ChallengeSearchBarCloseButton(
                            onTap: _closeChallengeSearch,
                            flat: true,
                            rectangular: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(AppColors c) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24.w(context),
        8.h(context),
        24.w(context),
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _l10n.createChallengeTitle,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 20.sp(context),
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          BrianAuraBalanceChip(onTap: _openWallet),
          SizedBox(width: 12.w(context)),
          CircleButton(
            svgPath: AppIcons.closeSquareLight,
            svgPathPressed: AppIcons.closeSquare,
            onTap: (_) => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required double errorPulse,
  }) {
    final c = context.colors;
    final friends = UsersData.friends;
    return Padding(
      padding: EdgeInsets.only(
        top: 8.h(context),
        left: 24.w(context),
        right: 24.w(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildChallengeRow(c, friends, errorPulse: errorPulse),
          if (!_challengeSearchExpanded) ...[
            SizedBox(height: 10.h(context)),
            _buildToActionRow(c, errorPulse: errorPulse),
            SizedBox(height: 20.h(context)),
            _everyAndAtBlock(c, errorPulse: errorPulse),
            SizedBox(height: 20.h(context)),
            _tillRow(c, errorPulse: errorPulse),
            SizedBox(height: 20.h(context)),
            _stakeRow(c, errorPulse: errorPulse),
            SizedBox(height: 20.h(context)),
            _proofRow(c),
            SizedBox(height: 20.h(context)),
            _approverRow(c),
            SizedBox(height: 16.h(context)),
            if (_approverIsFriends) ...[
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 6),
                child: Text(
                  _l10n.createChooseFriendsApprove,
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
                challenge: {'judges': _judgeSlots},
                onJudgesChanged: () => setState(() {}),
                onAddJudge: (_) => _showJudgePickerSheet(),
                showError: !_isJudgesValid,
                errorPulse: errorPulse,
              ),
              SizedBox(height: 4.h(context)),
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Text(
                  _l10n.createVerdictDisclaimer,
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontSize: 12.sp(context),
                    fontWeight: FontWeight.w600,
                    color: c.textTertiary,
                    letterSpacing: 0.5,
                    height: 1.35,
                  ),
                ),
              ),
            ] else ...[
              _BrainApproverTypewriterNote(
                key: ValueKey(Localizations.localeOf(context).toString()),
                colors: c,
                text: _l10n.createBrainApproverTypewriter,
              ),
            ],
            SizedBox(height: 16.h(context)),
          ],
        ],
      ),
    );
  }

  Widget _buildCreateButton(AppColors c) {
    final canCreate = _isFormValid;
    return SizedBox(
      width: double.infinity,
      height: 56.h(context),
      child: BouncyInkWell(
        materialColor: AppTokens.ovalPrimaryButtonFill(c.primary, canCreate),
        borderRadius: AppTokens.buttonBorderRadius,
        // Как wallet Top up: всегда Material + ripple; неактив — 50 % primary ([ovalPrimaryMutedAlpha]).
        splashEnabled: true,
        onTap: () {
          if (canCreate) {
            HapticService.instance.selectionClick();
          }
          _onCreatePressed();
        },
        child: Center(
          child: Text(
            _l10n.navCreateChallenge,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 18.sp(context),
              fontWeight: FontWeight.w700,
              color: canCreate
                  ? c.onPrimary
                  : c.onPrimary.withValues(
                      alpha: AppTokens.ovalPrimaryMutedAlpha,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  static const double _ovalSearchBtnW = 45.0;

  Widget _buildChallengeRow(
    AppColors c,
    List<Map<String, dynamic>> friends, {
    required double errorPulse,
  }) {
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          _l10n.createIChallenge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 16.sp(context),
            fontWeight: FontWeight.w600,
            color: c.textPrimary,
          ),
        ),
        SizedBox(width: 10.w(context)),
        if (_challengeSearchBarVisible) ...[
          Expanded(
            child: _challengeSearchExpanded
                ? SizedBox(height: _fieldHeight.h(context))
                : GestureDetector(
                    onTap: _openChallengeSearch,
                    behavior: HitTestBehavior.opaque,
                    child: _styledField(
                      c,
                      width: double.infinity,
                      showError: !_isTargetValid,
                      errorPulse: errorPulse,
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w(context),
                        vertical: 0,
                      ),
                      child: Row(
                        children: [
                          AppSvgIcon(
                            path: AppIcons.search,
                            size: 18,
                            color: c.iconSecondary,
                          ),
                          SizedBox(width: 10.w(context)),
                          Expanded(
                            child: Text(
                              _challenged == null
                                  ? _l10n.friendFallbackLower
                                  : (_challenged!['name'] as String? ?? ''),
                              style: _challenged == null
                                  ? _fieldPlaceholderStyle(context, c)
                                  : TextStyle(
                                      fontFamily: 'Moscow Sans',
                                      fontSize: 16.sp(context),
                                      fontWeight: FontWeight.w600,
                                      color: c.textPrimary,
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          SizedBox(width: 10.w(context)),
        ],
        _buildStyledCheckbox(
          c: c,
          value: _challengeSearchExpanded ? false : _myselfChosen,
          showError: !_isTargetValid,
          errorPulse: errorPulse,
          onChanged: (v) {
            setState(() {
              if (v) {
                _myselfChosen = true;
                _challenged = null;
                _challengeSearchBarVisible = false;
                _challengeSearchController.clear();
              } else {
                _myselfChosen = false;
                _challengeSearchBarVisible = true;
              }
            });
          },
        ),
        const SizedBox(width: 8),
        Text(
          _l10n.createMyself,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 16.sp(context),
            fontWeight: FontWeight.w600,
            color: c.textPrimary,
          ),
        ),
      ],
    );
    return Opacity(
      opacity: _challengeSearchExpanded ? 0 : 1,
      child: IgnorePointer(
        ignoring: _challengeSearchExpanded,
        child: KeyedSubtree(
          key: _challengeRowKey,
          // [Column] с crossAxisAlignment.start даёт дочерним виджетам «узкую» ширину;
          // без растягивания [Row] не занимает всю строку и [Expanded] у поиска не работает.
          child: SizedBox(
            width: double.infinity,
            child: row,
          ),
        ),
      ),
    );
  }

  Widget _buildOvalChallengeSearch(AppColors c) {
    final expandT =
        _challengeExpandT ?? const AlwaysStoppedAnimation<double>(1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 300.0;
        final maxOvalW = maxW.clamp(_ovalSearchBtnW, double.infinity);
        return AnimatedBuilder(
          animation: expandT,
          builder: (context, _) {
            final progress = expandT.value.clamp(0.0, 1.0);
            final ovalW =
                (_ovalSearchBtnW + (maxOvalW - _ovalSearchBtnW) * progress)
                    .clamp(_ovalSearchBtnW, double.infinity);
            return SizedBox(
              width: ovalW,
              child: ChallengeSearchOvalField(
                controller: _challengeSearchController,
                focusNode: _challengeSearchFocusNode,
                hintText: _l10n.searchHint,
                onChanged: (_) => setState(() {}),
                flat: true,
                rectangular: true,
              ),
            );
          },
        );
      },
    );
  }

  static const double _listTopShadowHeight = 28.0;

  Widget _buildFriendsList(
    AppColors c,
    List<Map<String, dynamic>> friends, {
    bool expanded = false,
  }) {
    final query = _challengeSearchController.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? friends
        : friends.where((f) {
            final name = (f['name'] as String? ?? '').toLowerCase();
            return name.contains(query);
          }).toList();

    final emptyText = Padding(
      padding: EdgeInsets.symmetric(vertical: 16.h(context)),
      child: Text(
        query.isEmpty ? _l10n.noFriends : _l10n.noMatches,
        style: TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: 14.sp(context),
          color: c.textHint,
        ),
      ),
    );

    if (filtered.isEmpty) {
      if (expanded) {
        return Stack(
          children: [
            Center(child: emptyText),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _listTopShadowHeight,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        c.background,
                        c.background.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }
      return Center(child: emptyText);
    }

    final listView = ListView.builder(
      shrinkWrap: !expanded,
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final friend = filtered[index];
        final name = friend['name'] as String? ?? '';
        final avatarColor = FriendsData.avatarColor(friend);
        return Material(
          color: Colors.transparent,
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16.w(context),
              vertical: 4.h(context),
            ),
            leading: CircleAvatar(
              radius: 20,
              backgroundColor: avatarColor,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontWeight: FontWeight.w700,
                  color: avatarColor.computeLuminance() > 0.58
                      ? c.textPrimary
                      : Colors.white,
                ),
              ),
            ),
            title: Text(
              name,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontWeight: FontWeight.w600,
                fontSize: 16.sp(context),
                color: c.textPrimary,
              ),
            ),
            onTap: () {
              setState(() {
                _challenged = friend;
                _myselfChosen = false;
              });
              _closeChallengeSearch();
            },
          ),
        );
      },
    );

    if (expanded) {
      return Stack(
        children: [
          listView,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _listTopShadowHeight,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      c.background,
                      c.background.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: 220.h(context)),
      child: listView,
    );
  }

  Widget _buildToActionRow(AppColors c, {required double errorPulse}) {
    final ethicsRow = _actionEthicsBlocked &&
            (_actionEthicsReason?.isNotEmpty == true)
        ? Padding(
            padding: EdgeInsets.only(top: 6.h(context), left: 4.w(context)),
            child: Text(
              _actionEthicsReason!,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 12.sp(context),
                fontWeight: FontWeight.w600,
                color: _errorRed,
              ),
            ),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          _l10n.createTo,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 16.sp(context),
            fontWeight: FontWeight.w600,
            color: c.textPrimary,
          ),
        ),
        SizedBox(width: 10.w(context)),
        Expanded(
          child: _styledField(
            c,
            width: double.infinity,
            showError: !_isActionValid,
            errorPulse: errorPulse,
            padding: EdgeInsets.symmetric(
              horizontal: 16.w(context),
              vertical: 0,
            ),
            child: TextField(
              controller: _actionController,
              focusNode: _actionFocusNode,
              maxLines: 1,
              textAlignVertical: TextAlignVertical.center,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                color: c.textPrimary,
                fontSize: 14.sp(context),
                fontWeight: FontWeight.w600,
                height: 1.0,
              ),
              decoration: InputDecoration(
                hintText: _l10n.createHintAction,
                hintStyle: _fieldPlaceholderStyle(context, c),
                border: InputBorder.none,
                contentPadding: _actionFieldContentPadding(context, c),
                isDense: true,
              ),
            ),
          ),
        ),
        SizedBox(width: 10.w(context)),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: _fieldHeight.h(context),
              height: _fieldHeight.h(context),
              child: ScaleOnTap(
                onTap: () {
                  HapticService.instance.selectionClick();
                  showEmojiIconPickerSheet(
                    context,
                    onEmojiSelected: (picked) {
                      if (!mounted || picked.isEmpty) return;
                      setState(() => _selectedEmoji = picked);
                    },
                  );
                },
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.fillSubtle,
                    borderRadius: AppTokens.inputFieldBorderRadius,
                    border: Border.all(
                      color: Color.lerp(
                        Colors.transparent,
                        _errorRed,
                        _isEmojiValid ? 0.0 : errorPulse.clamp(0.0, 1.0),
                      )!,
                      width: 1.4,
                    ),
                    boxShadow: c.cardShadowWithDepth,
                  ),
                  child: Center(
                    child: _selectedEmoji != null && _selectedEmoji!.isNotEmpty
                        ? EmojiGlyph(
                            _selectedEmoji!,
                            fontSize: 26.sp(context),
                          )
                        : AppSvgIcon(
                            path: AppIcons.plusLight,
                            size: 22,
                            color: c.textHint,
                          ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 8.w(context)),
            Text(
              _l10n.createIconLabel,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 16.sp(context),
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
          ],
        ),
      ],
        ),
        if (ethicsRow != null) ethicsRow,
      ],
    );
  }

  TextStyle _everyAtLabelStyle(AppColors c) => TextStyle(
        fontFamily: 'Moscow Sans',
        fontSize: 16.sp(context),
        fontWeight: FontWeight.w600,
        color: c.textPrimary,
      );

  /// Строки «every / at / one time / all day»: [Column] + [Row] с [Expanded] для полей на всю ширину.
  Widget _everyAndAtBlock(AppColors c, {required double errorPulse}) {
    final value = _everyValue ?? _everyOptions.first;
    final isCustomEvery = value == 'custom';
    final gap = 10.w(context);
    final runSpacing = 16.h(context);

    Widget oneTimeRow() => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStyledCheckbox(
              c: c,
              value: _oneTime,
              onChanged: (v) => setState(() {
                _oneTime = v;
                if (v) {
                  _timeController.clear();
                  _everyMenuOverlay?.remove();
                  _everyMenuOverlay = null;
                  _everyMenuOpen = false;
                }
              }),
            ),
            const SizedBox(width: 8),
            Text(_l10n.createOneTimeShort, style: _everyAtLabelStyle(c)),
          ],
        );

    Widget allDayRow() => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStyledCheckbox(
              c: c,
              value: _allDay,
              onChanged: (v) => setState(() => _allDay = v),
            ),
            const SizedBox(width: 8),
            Text(_l10n.createAllDayShort, style: _everyAtLabelStyle(c)),
          ],
        );

    if (_oneTime) {
      return SizedBox(
        height: _fieldHeight.h(context),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            oneTimeRow(),
          ],
        ),
      );
    }

    Widget everyDropdown() => SizedBox(
          height: _fieldHeight.h(context),
          child: GestureDetector(
            onTap: _openEveryMenu,
            behavior: HitTestBehavior.opaque,
            child: _styledField(
              c,
              width: double.infinity,
              key: _everyFieldKey,
              matchMenuOpenStyle: _everyMenuOpen,
              padding: EdgeInsets.symmetric(
                horizontal: 16.w(context),
                vertical: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _localizedEveryOption(value),
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        fontSize: 16.sp(context),
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: 8.w(context)),
                  RotatedBox(
                    quarterTurns: _everyMenuOpen ? 2 : 0,
                    child: AppSvgIcon(
                      path: AppIcons.arrowDownLight,
                      size: 18,
                      color: c.iconSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    Widget timeField() => SizedBox(
          height: _fieldHeight.h(context),
          child: _styledField(
            c,
            width: double.infinity,
            showError: !_isTimeValid,
            errorPulse: errorPulse,
            padding: EdgeInsets.symmetric(
              horizontal: 16.w(context),
              vertical: 0,
            ),
            child: TextField(
              controller: _timeController,
              focusNode: _timeFocusNode,
              maxLines: 1,
              textAlignVertical: TextAlignVertical.center,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                color: c.textPrimary,
                fontSize: 16.sp(context),
                fontWeight: FontWeight.w600,
                height: 1.0,
              ),
              decoration: InputDecoration(
                hintText: _l10n.createHintTime,
                hintStyle: _fieldPlaceholderStyle(context, c),
                border: InputBorder.none,
                contentPadding: _singleLineFieldContentPadding(context, c),
                isDense: true,
              ),
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.now(),
                );
                if (t != null) {
                  setState(() {
                    _timeController.text =
                        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                  });
                }
              },
            ),
          ),
        );

    Widget customWeekdaysRow() {
      const labels = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
      final buttonSize = _fieldHeight.h(context);
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(labels.length, (index) {
            final selected = _customWeekdaySelection.contains(index);
            return Padding(
              padding: EdgeInsets.only(
                right: index == labels.length - 1 ? 0 : 3.w(context),
              ),
              child: SizedBox(
                width: buttonSize,
                height: buttonSize,
                child: ScaleOnTap(
                  onTap: () {
                    setState(() {
                      if (selected) {
                        _customWeekdaySelection.remove(index);
                      } else {
                        _customWeekdaySelection.add(index);
                      }
                    });
                  },
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: selected ? c.primary : c.fillSubtle,
                      borderRadius: AppTokens.inputFieldBorderRadius,
                      boxShadow: c.cardShadowWithDepth,
                    ),
                    child: Center(
                      child: Text(
                        labels[index],
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontSize: 14.sp(context),
                          fontWeight: FontWeight.w700,
                          color: selected ? c.onPrimary : c.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(_l10n.createEveryLabel, style: _everyAtLabelStyle(c)),
            SizedBox(width: gap),
            Expanded(child: everyDropdown()),
            SizedBox(width: gap),
            oneTimeRow(),
          ],
        ),
        if (isCustomEvery) ...[
          SizedBox(height: 8.h(context)),
          customWeekdaysRow(),
        ],
        SizedBox(height: runSpacing),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (!_allDay) ...[
              Text(_l10n.createAtLabel, style: _everyAtLabelStyle(c)),
              SizedBox(width: gap),
              Expanded(child: timeField()),
              SizedBox(width: 12.w(context)),
            ],
            allDayRow(),
          ],
        ),
      ],
    );
  }

  Widget _tillRow(AppColors c, {required double errorPulse}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          _l10n.createTillLabel,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 16.sp(context),
            fontWeight: FontWeight.w600,
            color: c.textPrimary,
          ),
        ),
        SizedBox(width: 10.w(context)),
        Expanded(
          child: GestureDetector(
            onTap: _selectTill,
            child: _styledField(
              c,
              width: double.infinity,
              showError: !_isTillValid,
              errorPulse: errorPulse,
              padding: EdgeInsets.symmetric(
                horizontal: 16.w(context),
                vertical: 0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _tillController,
                      enabled: false,
                      maxLines: 1,
                      textAlignVertical: TextAlignVertical.center,
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        color: c.textPrimary,
                        fontSize: 16.sp(context),
                        fontWeight: FontWeight.w600,
                        height: 1.0,
                      ),
                      decoration: InputDecoration(
                        hintText: _l10n.createHintEndDate,
                        hintStyle: _fieldPlaceholderStyle(context, c),
                        border: InputBorder.none,
                        contentPadding:
                            _singleLineFieldContentPadding(context, c),
                        isDense: true,
                      ),
                    ),
                  ),
                  AppSvgIcon(
                    path: AppIcons.calendarLight,
                    size: 20,
                    color: c.iconSecondary,
                  ),
                  SizedBox(width: 8.w(context)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stakeRow(AppColors c, {required double errorPulse}) {
    final motivationValue =
        _failMotivationValue ?? _failMotivationOptions.first;
    final sendContentValue = _sendContentValue ?? _sendContentOptions.first;
    final friends = UsersData.friends;
    final recipientQuery =
        _failRecipientSearchController.text.trim().toLowerCase();
    final recipientSuggestions = recipientQuery.isEmpty
        ? friends
        : friends.where((f) {
            final name = (f['name'] as String? ?? '').toLowerCase();
            return name.contains(recipientQuery);
          }).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'If i fail i will',
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 16.sp(context),
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
            SizedBox(width: 10.w(context)),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48.h(context),
                      child: GestureDetector(
                        onTap: _openFailMotivationMenu,
                        behavior: HitTestBehavior.opaque,
                        child: _styledField(
                          c,
                          width: double.infinity,
                          key: _failMotivationFieldKey,
                          matchMenuOpenStyle: _failMotivationMenuOpen,
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w(context),
                            vertical: 0,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  motivationValue,
                                  style: TextStyle(
                                    fontFamily: 'Moscow Sans',
                                    fontSize: 16.sp(context),
                                    fontWeight: FontWeight.w600,
                                    color: c.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(width: 8.w(context)),
                              RotatedBox(
                                quarterTurns: _failMotivationMenuOpen ? 2 : 0,
                                child: AppSvgIcon(
                                  path: AppIcons.arrowDownLight,
                                  size: 18,
                                  color: c.iconSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_isLoseSpiritsMode) ...[
                    SizedBox(width: 10.w(context)),
                    Expanded(
                      child: SizedBox(
                        height: 48.h(context),
                        child: _styledField(
                          c,
                          showError: !_isStakeValid,
                          errorPulse: errorPulse,
                          width: double.infinity,
                          padding: EdgeInsets.only(
                            left: 16.w(context),
                            right: 10.w(context),
                            top: 0,
                            bottom: 0,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _stakeController,
                                  focusNode: _stakeFocusNode,
                                  maxLines: 1,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: false,
                                  ),
                                  inputFormatters: [
                                    AuraStakeInputFormatter(
                                      maxBalance: UsersData.auraBalance,
                                    ),
                                  ],
                                  textAlignVertical: TextAlignVertical.center,
                                  style: TextStyle(
                                    fontFamily: 'Moscow Sans',
                                    color: c.textPrimary,
                                    fontSize: 16.sp(context),
                                    fontWeight: FontWeight.w600,
                                    height: 1.0,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: _l10n.createHintStakeAmount,
                                    hintStyle:
                                        _fieldPlaceholderStyle(context, c),
                                    border: InputBorder.none,
                                    contentPadding:
                                        _singleLineFieldContentPadding(
                                      context,
                                      c,
                                    ),
                                    isDense: true,
                                  ),
                                ),
                              ),
                              AppSvgIcon(
                                path: AppIcons.flame,
                                size: 20,
                                color: c.textPrimary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ] else if (_isSendMode) ...[
                    SizedBox(width: 10.w(context)),
                    Expanded(
                      child: SizedBox(
                        height: 48.h(context),
                        child: GestureDetector(
                          onTap: _openSendContentMenu,
                          behavior: HitTestBehavior.opaque,
                          child: _styledField(
                            c,
                            width: double.infinity,
                            key: _sendContentFieldKey,
                            matchMenuOpenStyle: _sendContentMenuOpen,
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.w(context),
                              vertical: 0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    sendContentValue,
                                    style: TextStyle(
                                      fontFamily: 'Moscow Sans',
                                      fontSize: 16.sp(context),
                                      fontWeight: FontWeight.w600,
                                      color: c.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: 8.w(context)),
                                RotatedBox(
                                  quarterTurns: _sendContentMenuOpen ? 2 : 0,
                                  child: AppSvgIcon(
                                    path: AppIcons.arrowDownLight,
                                    size: 18,
                                    color: c.iconSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (_isSendMode) ...[
          SizedBox(height: 10.h(context)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: EdgeInsets.only(left: 2.w(context)),
                child: Text(
                  'to',
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontSize: 16.sp(context),
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
              SizedBox(width: 10.w(context)),
              Expanded(
                child: _styledField(
                  c,
                  width: double.infinity,
                  showError: !_isSendRecipientValid,
                  errorPulse: errorPulse,
                  padding: EdgeInsets.zero,
                  child: ChallengeSearchOvalField(
                    controller: _failRecipientSearchController,
                    focusNode: _failRecipientSearchFocusNode,
                    hintText: 'friend',
                    flat: true,
                    rectangular: true,
                    onChanged: (value) {
                      final q = value.trim().toLowerCase();
                      final exact = friends.where((f) {
                        final name =
                            (f['name'] as String? ?? '').trim().toLowerCase();
                        return name == q;
                      });
                      setState(() {
                        if (exact.isNotEmpty) {
                          _failRecipient = exact.first;
                        } else if (recipientSuggestions.length == 1) {
                          _failRecipient = recipientSuggestions.first;
                        } else {
                          _failRecipient = null;
                        }
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _proofRow(AppColors c) {
    final fallbackProof = _availableProofOptions.isNotEmpty
        ? _availableProofOptions.first
        : kChallengeProofOptionIds.first;
    final value = _proofValue ?? fallbackProof;
    return SizedBox(
      height: 48.h(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            _l10n.createProofIntro,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 16.sp(context),
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
          SizedBox(width: 10.w(context)),
          Expanded(
            child: GestureDetector(
              onTap: _openProofMenu,
              behavior: HitTestBehavior.opaque,
              child: _styledField(
                c,
                width: double.infinity,
                key: _proofFieldKey,
                matchMenuOpenStyle: _proofMenuOpen,
                padding: EdgeInsets.symmetric(
                  horizontal: 16.w(context),
                  vertical: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _proofOptionsLoading
                            ? 'BrAIn…'
                            : _localizedProofOption(value),
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontSize: 16.sp(context),
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8.w(context)),
                    RotatedBox(
                      quarterTurns: _proofMenuOpen ? 2 : 0,
                      child: AppSvgIcon(
                        path: AppIcons.arrowDownLight,
                        size: 18,
                        color: c.iconSecondary,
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
  }

  Widget _approverRow(AppColors c) {
    final id = _approverValue ?? _approverOptionIds.first;
    final label = _approverOptionLabel(id);
    return SizedBox(
      height: 48.h(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            _l10n.createVerificationBy,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 16.sp(context),
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
          SizedBox(width: 10.w(context)),
          Expanded(
            child: GestureDetector(
              onTap: _openApproverMenu,
              behavior: HitTestBehavior.opaque,
              child: _styledField(
                c,
                width: double.infinity,
                key: _approverFieldKey,
                matchMenuOpenStyle: _approverMenuOpen,
                padding: EdgeInsets.symmetric(
                  horizontal: 16.w(context),
                  vertical: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontSize: 16.sp(context),
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8.w(context)),
                    RotatedBox(
                      quarterTurns: _approverMenuOpen ? 2 : 0,
                      child: AppSvgIcon(
                        path: AppIcons.arrowDownLight,
                        size: 18,
                        color: c.iconSecondary,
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
  }

  void _showJudgePickerSheet() {
    final c = context.colors;
    final shell = <String, dynamic>{
      'judges': List<Map<String, dynamic>?>.from(_judgeSlots),
    };
    final screenH = MediaQuery.sizeOf(context).height;
    final preferredH = screenH * 0.75;
    var previewSlots = normalizeJudgesToSlots(shell['judges']);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.background,
      isScrollControlled: true,
      enableDrag: false,
      barrierColor: Colors.transparent,
      useSafeArea: false,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 280),
        reverseDuration: const Duration(milliseconds: 220),
        curve: Curves.easeOutQuart,
        reverseCurve: Curves.easeInCubic,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: AppTokens.popupBorderRadius,
      ),
      builder: (ctx) {
        return SafeArea(
          top: true,
          bottom: false,
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return ClipRRect(
                borderRadius: AppTokens.popupBorderRadius,
                child: SizedBox(
                  height: preferredH,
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
                              if (_approverIsFriends) ...[
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: 2,
                                    bottom: 10,
                                  ),
                                  child: Text(
                                    AppLocalizations.of(context)
                                        .createChooseFriendsApprove,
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
                                  challenge: {'judges': previewSlots},
                                  onJudgesChanged: () {},
                                  onAddJudge: (_) {},
                                ),
                                SizedBox(height: 10.h(context)),
                                Padding(
                                  padding: const EdgeInsets.only(left: 2),
                                  child: Text(
                                    AppLocalizations.of(context)
                                        .createVerdictDisclaimer,
                                    style: TextStyle(
                                      fontFamily: 'Moscow Sans',
                                      fontSize: 12.sp(context),
                                      fontWeight: FontWeight.w600,
                                      color: c.textTertiary,
                                      letterSpacing: 0.5,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ] else
                                _BrainApproverTypewriterNote(
                                  key: ValueKey(
                                    Localizations.localeOf(context).toString(),
                                  ),
                                  colors: c,
                                  text: AppLocalizations.of(context)
                                      .createBrainApproverTypewriter,
                                ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: JudgeFriendsPickerPanel(
                          challenge: shell,
                          noOuterRounding: true,
                          onPreviewJudgesChanged: (slots) {
                            previewSlots =
                                List<Map<String, dynamic>?>.from(slots);
                            if (mounted) {
                              setState(() {
                                for (var i = 0; i < kMaxJudgeSlots; i++) {
                                  _judgeSlots[i] = previewSlots[i];
                                }
                              });
                            }
                            setSheetState(() {});
                          },
                          onJudgesChanged: () {
                            if (!mounted) return;
                            setState(() {
                              final slots =
                                  normalizeJudgesToSlots(shell['judges']);
                              for (var i = 0; i < kMaxJudgeSlots; i++) {
                                _judgeSlots[i] = slots[i];
                              }
                            });
                          },
                          onCloseRequest: () => Navigator.of(ctx).pop(),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Призрак BrAIn + фиолетовый Caveat с анимацией «печати».
class _BrainApproverTypewriterNote extends StatefulWidget {
  const _BrainApproverTypewriterNote({
    super.key,
    required this.colors,
    required this.text,
  });

  final AppColors colors;
  final String text;

  @override
  State<_BrainApproverTypewriterNote> createState() =>
      _BrainApproverTypewriterNoteState();
}

class _BrainApproverTypewriterNoteState
    extends State<_BrainApproverTypewriterNote>
    with SingleTickerProviderStateMixin {
  late final AnimationController _typeController;

  @override
  void initState() {
    super.initState();
    final n = widget.text.length;
    final ms = (n * 18).clamp(300, 1000).round();
    _typeController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: ms),
    );
    _typeController.forward();
  }

  @override
  void dispose() {
    _typeController.dispose();
    super.dispose();
  }

  TextStyle _textStyle(BuildContext context) => TextStyle(
        fontFamily: 'Caveat',
        fontSize: 20.sp(context),
        fontWeight: FontWeight.w600,
        color: widget.colors.primary,
        height: 1.25,
      );

  @override
  Widget build(BuildContext context) {
    final style = _textStyle(context);
    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Transform.flip(
            flipX: true,
            child: Image.asset(
              'assets/images/ghost.png',
              width: 40.w(context),
              height: 40.w(context),
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => SizedBox(
                width: 40.w(context),
                height: 40.w(context),
              ),
            ),
          ),
          SizedBox(width: 10.w(context)),
          Expanded(
            child: AnimatedBuilder(
              animation: _typeController,
              builder: (context, _) {
                final full = widget.text;
                final len = (_typeController.value * full.length)
                    .floor()
                    .clamp(0, full.length);
                final shown = len == 0 ? '' : full.substring(0, len);
                return Stack(
                  alignment: Alignment.topLeft,
                  children: [
                    Opacity(
                      opacity: 0,
                      child: Text(full, style: style),
                    ),
                    Text(shown, style: style),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
