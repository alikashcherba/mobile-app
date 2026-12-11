import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/utils/aura_currency.dart';
import 'package:brian_app/utils/responsive.dart';

/// Баланс ауры с анимацией «рулетки» при списании / возврате ставки.
class AuraRollingBalanceLabel extends StatefulWidget {
  const AuraRollingBalanceLabel({
    super.key,
    required this.amount,
    this.textStyle,
    this.iconSize,
    this.gap,
  });

  final int amount;
  final TextStyle? textStyle;
  final double? iconSize;
  final double? gap;

  @override
  State<AuraRollingBalanceLabel> createState() =>
      _AuraRollingBalanceLabelState();
}

class _AuraRollingBalanceLabelState extends State<AuraRollingBalanceLabel>
    with SingleTickerProviderStateMixin {
  static const Color _creditColor = Color(0xFF12B981);
  static const Color _debitColor = Color(0xFFE53935);

  late int _displayAmount;
  late final AnimationController _controller;
  Timer? _spinTimer;
  AuraBalanceRollRequest? _activeRoll;
  AuraBalanceRollDirection? _rollDirection;

  @override
  void initState() {
    super.initState();
    _displayAmount = widget.amount;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addListener(_onTick);
    UsersData.auraBalanceRollRequest.addListener(_onRollRequest);
  }

  @override
  void didUpdateWidget(covariant AuraRollingBalanceLabel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_activeRoll == null && oldWidget.amount != widget.amount) {
      _displayAmount = widget.amount;
    }
  }

  void _onRollRequest() {
    final req = UsersData.auraBalanceRollRequest.value;
    if (req == null || !mounted) return;
    _startRoll(req);
    UsersData.auraBalanceRollRequest.value = null;
  }

  void _startRoll(AuraBalanceRollRequest req) {
    _activeRoll = req;
    _rollDirection = req.direction;
    _spinTimer?.cancel();
    _controller.stop();
    _controller.reset();
    var tick = 0;
    _spinTimer = Timer.periodic(const Duration(milliseconds: 48), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      tick++;
      final span = (req.from - req.to).abs().clamp(1, 9999);
      setState(() {
        _displayAmount = (req.from + math.Random().nextInt(span + 1))
            .clamp(0, 1 << 30);
      });
      if (tick >= 7) {
        t.cancel();
        _controller.forward();
      }
    });
  }

  void _onTick() {
    final req = _activeRoll;
    if (req == null) return;
    final t = Curves.easeOutCubic.transform(_controller.value);
    setState(() {
      _displayAmount =
          (req.from + ((req.to - req.from) * t).round()).clamp(0, 1 << 30);
    });
    if (_controller.isCompleted) {
      _displayAmount = req.to;
      _activeRoll = null;
      _rollDirection = null;
    }
  }

  Color? _rollAccentColor() {
    return switch (_rollDirection) {
      AuraBalanceRollDirection.credit => _creditColor,
      AuraBalanceRollDirection.debit => _debitColor,
      null => null,
    };
  }

  @override
  void dispose() {
    UsersData.auraBalanceRollRequest.removeListener(_onRollRequest);
    _spinTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resolvedIconSize = widget.iconSize ?? 15.sp(context);
    final resolvedGap = widget.gap ?? 4.w(context);
    final baseTextStyle = widget.textStyle ??
        TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: 16.sp(context),
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: -0.3,
        );
    final accent = _rollAccentColor();
    final resolvedTextStyle = accent != null
        ? baseTextStyle.copyWith(color: accent)
        : baseTextStyle;
    final resolvedIconColor = accent ?? baseTextStyle.color;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSvgIcon(
          path: AppIcons.flame,
          size: resolvedIconSize,
          color: resolvedIconColor,
        ),
        SizedBox(width: resolvedGap),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 120),
          transitionBuilder: (child, anim) => SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.35),
              end: Offset.zero,
            ).animate(anim),
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: Text(
            AuraCurrency.formatAmount(_displayAmount),
            key: ValueKey<int>(_displayAmount),
            style: resolvedTextStyle,
          ),
        ),
      ],
    );
  }
}
