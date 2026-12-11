import 'package:flutter/material.dart';
import 'package:brian_app/widgets/home_challenge_list_card.dart';

/// Превью челленджа в чате BrAIn — та же карточка, что на главной.
class BrainChallengePreviewCard extends StatelessWidget {
  const BrainChallengePreviewCard({
    super.key,
    required this.challenge,
  });

  final Map<String, dynamic> challenge;

  @override
  Widget build(BuildContext context) {
    return HomeChallengeListCard(
      challenge: challenge,
      margin: const EdgeInsets.only(top: 8),
      interactive: false,
    );
  }
}
