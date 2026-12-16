import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/services/usage_limit_service.dart';

String usageLimitExceededMessage(
  AppLocalizations l10n,
  UsageLimitKind kind,
  UsageLimitResult result,
) {
  switch (kind) {
    case UsageLimitKind.chatMessage:
      return l10n.usageLimitChatExceeded(result.used, result.limit);
    case UsageLimitKind.challengeCreate:
      return l10n.usageLimitChallengeExceeded(result.used, result.limit);
    case UsageLimitKind.aiApproval:
      return l10n.usageLimitAiApprovalExceeded(result.used, result.limit);
  }
}
