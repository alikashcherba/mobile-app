import 'package:flutter/material.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/widgets/aura_rolling_balance.dart';

class BrianTopBar extends StatelessWidget {
  final Widget? leftWidget;
  final String? userName;
  final int? auraBalance;
  /// При непустом [userName] (режим «собеседник»): URL фото из его профиля.
  final String? peerPhotoUrl;
  /// Цвет круга с буквой, если у собеседника нет [peerPhotoUrl].
  final Color? peerAvatarColor;
  final void Function(BuildContext)? onNotificationTap;
  final void Function(BuildContext)? onProfileTap;
  final void Function(BuildContext)? onBalanceTap;

  /// Режим шапки чата с другом: без баланса, ник и аватар по центру строки между слотами слева/справа.
  final bool centerPeerInTopBar;

  BrianTopBar({
    super.key,
    this.leftWidget,
    this.userName,
    this.auraBalance,
    this.peerPhotoUrl,
    this.peerAvatarColor,
    this.onNotificationTap,
    this.onProfileTap,
    this.onBalanceTap,
    this.centerPeerInTopBar = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: UsersData.userProfileUiRevision,
      builder: (context, _) {
        final resolvedName = userName ?? UsersData.currentDisplayName;
        final resolvedAuraBalance = auraBalance ?? UsersData.auraBalance;
        final profileButton = Builder(
          builder: (btnCtx) => _ProfileButton(
            userName: resolvedName,
            useCurrentUserAvatar: userName == null,
            peerPhotoUrl: userName == null ? null : peerPhotoUrl,
            peerAvatarColor: userName == null ? null : peerAvatarColor,
            onTap: () {
              onProfileTap?.call(btnCtx);
            },
          ),
        );

        if (centerPeerInTopBar) {
          final sideSlot = 48.w(context);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              AppTokens.spacing20.w(context),
              AppTokens.spacing8.h(context),
              AppTokens.spacing20.w(context),
              AppTokens.spacing8.h(context),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: sideSlot,
                  child: leftWidget != null
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: leftWidget!,
                        )
                      : const SizedBox.shrink(),
                ),
                Expanded(
                  child: Center(child: profileButton),
                ),
                SizedBox(
                  width: sideSlot,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: CircleButton(
                      size: 35.w(context),
                      svgPath: AppIcons.notificationLight,
                      svgPathPressed: AppIcons.notification,
                      onTap: (ctx) {
                        (onNotificationTap ?? (_) {})(ctx);
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppTokens.spacing20.w(context),
            AppTokens.spacing8.h(context),
            AppTokens.spacing20.w(context),
            AppTokens.spacing8.h(context),
          ),
          child: Row(
            children: [
              if (leftWidget != null) ...[
                Padding(
                  padding: EdgeInsets.only(top: AppTokens.spacing4.h(context)),
                  child: leftWidget!,
                ),
                SizedBox(width: 10.w(context)),
              ],
              profileButton,
              const Spacer(),
              BrianAuraBalanceChip(
                auraBalance: resolvedAuraBalance,
                onTap: onBalanceTap ?? (_) {},
              ),
              SizedBox(width: 10.w(context)),
              CircleButton(
                size: 35.w(context),
                svgPath: AppIcons.notificationLight,
                svgPathPressed: AppIcons.notification,
                onTap: (ctx) {
                  (onNotificationTap ?? (_) {})(ctx);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Овал баланса ауры (иконка огня + число), как в [BrianTopBar].
class BrianAuraBalanceChip extends StatelessWidget {
  const BrianAuraBalanceChip({
    super.key,
    this.auraBalance,
    required this.onTap,
  });

  final int? auraBalance;
  final void Function(BuildContext context) onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: UsersData.userProfileUiRevision,
      builder: (context, _) {
        final amount = auraBalance ?? UsersData.auraBalance;
        return Builder(
          builder: (btnCtx) => ScaleOnTap(
            callOnTapAfterAnimation: true,
            onTap: () => onTap(btnCtx),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 12.w(context),
                vertical: 8.h(context),
              ),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: AppTokens.borderRadius20,
              ),
              child: AuraRollingBalanceLabel(
                amount: amount,
                iconSize: 14.sp(context),
                gap: 5.w(context),
                textStyle: TextStyle(
                  fontFamily: 'Moscow Sans',
                  color: c.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp(context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProfileButton extends StatefulWidget {
  final String userName;
  final bool useCurrentUserAvatar;
  final String? peerPhotoUrl;
  final Color? peerAvatarColor;
  final VoidCallback onTap;

  const _ProfileButton({
    required this.userName,
    this.useCurrentUserAvatar = true,
    this.peerPhotoUrl,
    this.peerAvatarColor,
    required this.onTap,
  });

  @override
  State<_ProfileButton> createState() => _ProfileButtonState();
}

class _ProfileButtonState extends State<_ProfileButton> {
  bool _pressed = false;
  static const _profileTapDuration = Duration(milliseconds: 280);
  Future<void> _runTapAnimation() async {
    setState(() {
      _pressed = true;
    });

    await Future.delayed(_profileTapDuration);

    if (!mounted) return;
    setState(() {
      _pressed = false;
    });
  }

  Widget _avatarCircle() {
    final w = 35.w(context);
    final h = 35.w(context);
    final letter =
        (widget.userName.isNotEmpty ? widget.userName[0] : '?').toUpperCase();
    final peerUrl = widget.peerPhotoUrl?.trim();
    final bg = widget.useCurrentUserAvatar
        ? UsersData.avatarColor(UsersData.currentUser)
        : (widget.peerAvatarColor ?? context.colors.primary);
    final url = widget.useCurrentUserAvatar
        ? UsersData.currentPhotoUrl
        : (peerUrl != null && peerUrl.isNotEmpty ? peerUrl : null);
    if (url != null && url.isNotEmpty) {
      return ClipOval(
        child: SizedBox(
          width: w,
          height: h,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _letterAvatar(w, h, bg, letter),
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                width: w,
                height: h,
                alignment: Alignment.center,
                color: bg,
                child: SizedBox(
                  width: w * 0.45,
                  height: w * 0.45,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }
    return _letterAvatar(w, h, bg, letter);
  }

  Widget _letterAvatar(double w, double h, Color bg, String letter) {
    final c = context.colors;
    final fg =
        bg.computeLuminance() > 0.58 ? c.textPrimary : Colors.white;
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w600,
          fontSize: 13.sp(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final maxOvalW =
        (MediaQuery.sizeOf(context).width * 0.46).clamp(140.0, 228.w(context));

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        widget.onTap();
        _runTapAnimation();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: _profileTapDuration,
        curve: Curves.easeInOutQuart,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxOvalW),
          padding: EdgeInsets.fromLTRB(
            3.w(context),
            3.h(context),
            10.w(context),
            3.h(context),
          ),
          decoration: BoxDecoration(
            borderRadius: AppTokens.borderRadius20,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _avatarCircle(),
              SizedBox(width: 8.w(context)),
              Flexible(
                child: AnimatedDefaultTextStyle(
                  duration: _profileTapDuration,
                  curve: Curves.easeInOutQuart,
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontWeight: FontWeight.w400,
                    fontSize: 18.sp(context),
                    color: c.textSecondary,
                  ),
                  child: Text(
                    widget.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              // Явный зазор справа от ника (padding контейнера + этот gap),
              // иначе при Flexible+ellipsis визуально кажется, что воздуха мало.
              SizedBox(width: 6.w(context)),
            ],
          ),
        ),
      ),
    );
  }
}
