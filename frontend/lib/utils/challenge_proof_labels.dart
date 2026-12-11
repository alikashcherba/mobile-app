import 'package:brian_app/data/challenge_proof_options.dart';
import 'package:brian_app/l10n/app_localizations.dart';

String normalizeProofId(String? raw) {
  final t = raw?.trim() ?? '';
  if (t.isEmpty) return kChallengeProofOptionIds.first;
  if (kChallengeProofOptionIds.contains(t)) return t;
  return kChallengeProofOptionIds.first;
}

String proofOptionLabel(AppLocalizations l, String proofId) {
  switch (normalizeProofId(proofId)) {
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
      return proofId;
  }
}
