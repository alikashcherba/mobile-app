from pathlib import Path
import re

extract = Path("lib/widgets/_home_challenge_card_extract.dart").read_text(encoding="utf-8")

header = r'''import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:brian_app/data/friends_data.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/aura_currency.dart';
import 'package:brian_app/utils/challenge_archive_status.dart';
import 'package:brian_app/utils/challenge_emoji.dart';
import 'package:brian_app/utils/challenge_gradient.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/emoji_glyph.dart';

DateTime? _challengeEndDate(Map<String, dynamic> c) {
  final d = c['deadline'];
  if (d is DateTime) return d;
  final t = c['till'];
  if (t is DateTime) return t;
  return null;
}

DateTime? _parseChallengeDate(dynamic value) {
  if (value is DateTime) return value;
  if (value is String) {
    final parts = value.split('.');
    if (parts.length == 3) {
      final parsed = DateTime.tryParse('${parts[2]}-${parts[1]}-${parts[0]}');
      if (parsed != null) return parsed;
    }
  }
  return null;
}

/// Карточка челленджа — тот же вид, что в списке на главной.
class HomeChallengeListCard extends StatefulWidget {
  const HomeChallengeListCard({
    super.key,
    required this.challenge,
    this.archiveMutedBackground = false,
    this.margin = const EdgeInsets.only(bottom: AppTokens.spacing8),
    this.onOpenDetail,
    this.interactive = true,
  });

  final Map<String, dynamic> challenge;
  final bool archiveMutedBackground;
  final EdgeInsetsGeometry margin;
  final void Function(BuildContext context)? onOpenDetail;
  final bool interactive;

  @override
  State<HomeChallengeListCard> createState() => _HomeChallengeListCardState();
}

class _HomeChallengeListCardState extends State<HomeChallengeListCard> {
  bool get _showArchiveList => widget.archiveMutedBackground;

  void _onFavoriteToggle(bool value) {
    setState(() => widget.challenge['isFavorite'] = value);
  }

  @override
  Widget build(BuildContext context) {
    return _buildCard(context);
  }

'''

body = extract
body = body.replace("challengeEndDate(", "_challengeEndDate(")

old_ontap = """          onTap: () {
            HapticService.instance.selectionClick();
            openChallengeDetailExpandPage(
              ctx,
              challenge,
              friendChatUnderlayNotifier: widget.friendChatUnderlayNotifier,
            ).then((_) {
              if (!mounted) return;
              setState(() {});
            });
          },"""

new_ontap = """          onTap: widget.interactive && widget.onOpenDetail != null
              ? () {
                  HapticService.instance.selectionClick();
                  widget.onOpenDetail!(ctx);
                }
              : () {},"""

body = body.replace(old_ontap, new_ontap)

body = re.sub(
    r"onToggle: \(value\) \{\s*setState\(\(\) \{\s*challenge\['isFavorite'\] = value;\s*\}\);\s*\},",
    "onToggle: _onFavoriteToggle,",
    body,
)

body = body.replace(
    "Widget _buildChallengeCard(\n      BuildContext context, Map<String, dynamic> challenge) {",
    "Widget _buildCard(BuildContext context) {\n    final challenge = widget.challenge;",
    1,
)

body = body.replace(
    "return _buildRecurringChallengeCard(context, challenge, created);",
    "return _buildRecurringCard(context, created);",
)

body = body.replace(
    "Widget _buildRecurringChallengeCard(\n      BuildContext context,\n      Map<String, dynamic> challenge,\n      DateTime? created,",
    "Widget _buildRecurringCard(\n      BuildContext context,\n      DateTime? created,",
)

body = body.replace(
    "Widget _buildRecurringCard(\n      BuildContext context,\n      DateTime? created,",
    "Widget _buildRecurringCard(\n      BuildContext context,\n      DateTime? created,\n  ) {\n    final challenge = widget.challenge;",
    1,
)
# Fix duplicate closing paren - the original had ") {" at end of signature
body = body.replace(
    "DateTime? created,\n  ) {\n    final challenge = widget.challenge,\n  ) {",
    "DateTime? created,\n  ) {\n    final challenge = widget.challenge;",
)

body = body.replace(
    "margin: const EdgeInsets.only(bottom: AppTokens.spacing8),",
    "margin: widget.margin,",
)

footer = "\n}\n"

Path("lib/widgets/home_challenge_list_card.dart").write_text(header + body + footer, encoding="utf-8")
print("done")
