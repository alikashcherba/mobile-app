import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/screens/background_helper.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

/// One unique notification per category (completed, friend_request, reminder, won, accepted, challenged, failed, message).
List<Map<String, dynamic>> _demoNotifications(AppLocalizations l10n) => [
      {
        'category': 'completed',
        'message': l10n.demoNotifCompleted,
        'sentAt': DateTime.now().subtract(const Duration(hours: 2)),
      },
      {
        'category': 'friend_request',
        'message': l10n.demoNotifFriendRequest,
        'sentAt': DateTime.now().subtract(const Duration(hours: 5)),
      },
      {
        'category': 'reminder',
        'message': l10n.demoNotifReminder,
        'sentAt': DateTime.now().subtract(const Duration(days: 1)),
      },
      {
        'category': 'won',
        'nick': l10n.demoNotifWonNick,
        'challengeName': l10n.demoNotifWonChallenge,
        'sentAt': DateTime.now().subtract(const Duration(days: 1)),
      },
      {
        'category': 'accepted',
        'nick': l10n.demoNotifAcceptedNick,
        'challengeName': l10n.demoNotifAcceptedChallenge,
        'sentAt': DateTime.now().subtract(const Duration(days: 2)),
      },
      {
        'category': 'challenged',
        'nick': l10n.demoNotifChallengedNick,
        'message': l10n.demoNotifChallengedMsg,
        'sentAt': DateTime.now().subtract(const Duration(days: 3)),
      },
      {
        'category': 'failed',
        'message': l10n.demoNotifFailed,
        'sentAt': DateTime.now().subtract(const Duration(days: 4)),
      },
      {
        'category': 'message',
        'nick': l10n.demoNotifMessageNick,
        'message': l10n.demoNotifMessageMsg,
        'sentAt': DateTime.now().subtract(const Duration(days: 4)),
      },
    ];

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height,
      decoration: AppBackground.mainGradientThemed(context),
      child: SafeArea(
        child: Column(
          children: [
            BrianTopBar(
              leftWidget: CircleButton(
                svgPath: AppIcons.arrowLeftLight,
                onTap: (_) => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: AnimatedMainBlock(
                margin: const EdgeInsets.only(bottom: 0),
                padding:
                    EdgeInsets.fromLTRB(16.w(context), 0, 16.w(context), 0),
                child: const NotificationsScreenContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationsScreenContent extends StatelessWidget {
  const NotificationsScreenContent({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notifications = UsersData.isLiveSession
        ? <Map<String, dynamic>>[]
        : _demoNotifications(l10n);

    if (notifications.isEmpty) {
      return Center(
        child: Text(
          l10n.notificationsEmpty,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 16.sp(context),
            color: context.colors.textPrimary,
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: notifications.length,
      itemBuilder: (context, index) {
        final notif = notifications[index];
        return SlideInAnimation(
          delay: Duration(milliseconds: 100 * index),
          child: _buildNotificationItem(context, notif, l10n),
        );
      },
    );
  }

  static String _formatSentAt(BuildContext context, DateTime sentAt) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    return DateFormat.yMd(locale).add_Hm().format(sentAt);
  }

  static const List<String> _validCategories = [
    'completed',
    'friend_request',
    'reminder',
    'won',
    'accepted',
    'challenged',
    'failed',
    'message',
  ];

  /// Нормализация: старые типы (type) заменяем на новую категорию (category).
  static String _resolveCategory(Map<String, dynamic> notif) {
    final cat = notif['category'] as String?;
    if (cat != null && cat.isNotEmpty && _validCategories.contains(cat)) {
      return cat;
    }
    final type = notif['type'] as String?;
    switch (type) {
      case 'success':
        return 'completed';
      case 'friend':
        return 'friend_request';
      case 'reminder':
        return 'reminder';
      default:
        return 'reminder';
    }
  }

  /// Фон карточки строки (полупрозрачный тинт по категории).
  static Color _rowBackgroundForNotification(
      BuildContext context, Map<String, dynamic> notif) {
    final c = context.colors;
    final cat = _resolveCategory(notif);
    switch (cat) {
      case 'completed':
        return Colors.green.withValues(alpha: 0.4);
      case 'won':
        return Colors.teal.withValues(alpha: 0.4);
      case 'friend_request':
        return Colors.blue.withValues(alpha: 0.4);
      case 'reminder':
        return Colors.amber.withValues(alpha: 0.4);
      case 'accepted':
        return Colors.cyan.withValues(alpha: 0.4);
      case 'challenged':
        return Colors.deepOrange.withValues(alpha: 0.4);
      case 'failed':
        return Colors.red.withValues(alpha: 0.4);
      case 'message':
        return Colors.indigo.withValues(alpha: 0.4);
      default:
        return c.fillMedium.withValues(alpha: 0.4);
    }
  }

  static Color _avatarColorForNick(String nick) {
    for (final u in UsersData.list) {
      if (u['name'] == nick) {
        return UsersData.avatarColor(u);
      }
    }
    return const Color(0xFF8B45F5);
  }

  /// Заголовок категории и левый блок (иконка или аватарка).
  static ({String title, Widget leading}) _categoryData(
      BuildContext context,
      AppLocalizations l10n,
      Map<String, dynamic> notif) {
    final cat = _resolveCategory(notif);

    switch (cat) {
      case 'completed':
        return (
          title: l10n.notifTitleCompleted,
          leading: _iconCircle(
            context,
            iconPath: AppIcons.tickSquareLight,
            iconColor: Colors.green,
          ),
        );
      case 'friend_request':
        return (
          title: l10n.notifTitleFriendRequest,
          leading: _iconCircle(
            context,
            iconPath: AppIcons.addUserLight,
            iconColor: Colors.blue,
          ),
        );
      case 'reminder':
        return (
          title: l10n.notifTitleReminder,
          leading: _iconCircle(
            context,
            iconPath: AppIcons.notificationLight,
            iconColor: Colors.orange,
          ),
        );
      case 'won':
        return (
          title: l10n.notifTitleWon,
          leading: _iconCircle(
            context,
            iconPath: AppIcons.challengeLight,
            iconColor: Colors.green,
          ),
        );
      case 'accepted':
        return (
          title: l10n.notifTitleAccepted,
          leading: _iconCircle(
            context,
            iconPath: AppIcons.challengeLight,
            iconColor: Colors.cyan,
          ),
        );
      case 'challenged':
        final nick = notif['nick'] as String? ?? '?';
        return (
          title: l10n.notifTitleChallengedBy(nick),
          leading: _avatarCircle(context, nick),
        );
      case 'failed':
        return (
          title: l10n.notifTitleFailed,
          leading: _iconCircle(
            context,
            iconPath: AppIcons.closeSquareLight,
            iconColor: Colors.red,
          ),
        );
      case 'message':
        final nick = notif['nick'] as String? ?? '?';
        return (
          title: nick,
          leading: _avatarCircle(context, nick),
        );
      default:
        return (
          title: l10n.notifTitleGeneric,
          leading: _iconCircle(
            context,
            iconPath: AppIcons.infoSquareLight,
            iconColor: Colors.white.withValues(alpha: 0.85),
          ),
        );
    }
  }

  static Widget _iconCircle(
    BuildContext context, {
    required String iconPath,
    required Color iconColor,
  }) {
    final dim = 48.w(context);
    return SizedBox(
      width: dim,
      height: dim,
      child: Center(
        child: AppSvgIcon(path: iconPath, size: 28, color: iconColor),
      ),
    );
  }

  static Widget _avatarCircle(BuildContext context, String nick) {
    final c = context.colors;
    final bg = _avatarColorForNick(nick);
    final letter = nick.isNotEmpty ? nick[0].toUpperCase() : '?';
    final textColor =
        bg.computeLuminance() > 0.58 ? c.textPrimary : Colors.white;
    final dim = 48.w(context);
    return SizedBox(
      width: dim,
      height: dim,
      child: Center(
        child: Container(
          width: dim,
          height: dim,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            letter,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 20.sp(context),
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }

  static String _description(
      AppLocalizations l10n, Map<String, dynamic> notif) {
    final cat = _resolveCategory(notif);
    final nick = notif['nick'] as String? ?? '';
    final challengeName = notif['challengeName'] as String? ?? '';
    final message = notif['message'] as String? ?? '';

    switch (cat) {
      case 'won':
        return l10n.notifDescWon(nick, challengeName);
      case 'accepted':
        return l10n.notifDescAccepted(nick, challengeName);
      default:
        return message;
    }
  }

  static Widget _buildNotificationItem(BuildContext context,
      Map<String, dynamic> notif, AppLocalizations l10n) {
    final c = context.colors;
    final sentAt = notif['sentAt'] as DateTime? ?? DateTime.now();
    final dateTimeStr = _formatSentAt(context, sentAt);
    final data = _categoryData(context, l10n, notif);
    final description = _description(l10n, notif);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.spacing12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _rowBackgroundForNotification(context, notif),
        borderRadius: AppTokens.borderRadius24,
        border: c.cardStyleBorder,
        boxShadow: c.cardShadowWithDepth,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          data.leading,
          SizedBox(width: 10.w(context)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        data.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontSize: 13.sp(context),
                          fontWeight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w(context)),
                    Text(
                      dateTimeStr,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        fontSize: 11.sp(context),
                        color: Colors.white.withValues(alpha: 0.52),
                      ),
                    ),
                  ],
                ),
                if (description.isNotEmpty) ...[
                  SizedBox(height: 4.h(context)),
                  Text(
                    description,
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 15.sp(context),
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.96),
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
}
