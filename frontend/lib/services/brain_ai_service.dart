import 'dart:convert';

import 'package:brian_app/data/challenge_proof_options.dart';
import 'package:brian_app/services/deepseek_client.dart';
import 'package:brian_app/services/proof_ocr_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// BrAIn / приведение-помощник через DeepSeek.
class BrainAiService {
  BrainAiService._({DeepSeekClient? client})
      : _client = client ?? DeepSeekClient();

  static final BrainAiService instance = BrainAiService._();

  final DeepSeekClient _client;

  static String get _proofIdList => kChallengeProofOptionIds.join(', ');

  Future<ChallengeActionAnalysis> analyzeChallengeAction(String action) async {
    final trimmed = action.trim();
    if (trimmed.length < 3) {
      return ChallengeActionAnalysis(
        allowed: true,
        proofIds: List<String>.from(kChallengeProofOptionIds),
      );
    }

    final raw = await _client.chatCompletion(
      jsonObject: true,
      temperature: 0.1,
      messages: <Map<String, String>>[
        <String, String>{
          'role': 'system',
          'content':
              'You analyze habit challenge descriptions for a mobile app. '
              'Return JSON only with keys: '
              '"allowed" (boolean — false for sexual content involving minors, '
              'illegal acts, violence, hate, self-harm encouragement, humiliation, '
              'dangerous dares, or clearly unethical goals), '
              '"reason" (short string in the same language as the user action, empty if allowed), '
              '"proofIds" (array of strings — subset of exactly these ids: $_proofIdList). '
              'Pick proof types that realistically verify the action.',
        },
        <String, String>{
          'role': 'user',
          'content': trimmed,
        },
      ],
    );

    return _parseActionAnalysis(raw);
  }

  ChallengeActionAnalysis _parseActionAnalysis(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final allowed = map['allowed'] != false;
      final reason = (map['reason'] as String?)?.trim() ?? '';
      final idsRaw = map['proofIds'];
      final ids = <String>[];
      if (idsRaw is List) {
        for (final e in idsRaw) {
          final s = e?.toString().trim() ?? '';
          if (kChallengeProofOptionIds.contains(s)) ids.add(s);
        }
      }
      if (ids.isEmpty && allowed) {
        ids.addAll(kChallengeProofOptionIds);
      }
      return ChallengeActionAnalysis(
        allowed: allowed,
        reason: reason,
        proofIds: ids,
      );
    } catch (_) {
      return ChallengeActionAnalysis(
        allowed: true,
        proofIds: List<String>.from(kChallengeProofOptionIds),
      );
    }
  }

  Future<String> chatAsGhost({
    required String ghostName,
    required String userNickname,
    required String userMessage,
    required List<Map<String, String>> history,
    String? languageCode,
  }) async {
    final lang = languageCode?.trim().isNotEmpty == true
        ? languageCode!.trim()
        : 'en';

    final system = StringBuffer()
      ..writeln(
        'You are $ghostName, a friendly ghost assistant in the BrAIn habit-challenge app.',
      )
      ..writeln(
        'Personality: warm, calm, lightly playful ghost — never scary or childish.',
      )
      ..writeln('Do not use emoji. No filler like "let\'s create a challenge".')
      ..writeln(
        'You help $userNickname with challenges, streaks, friends, aura currency, and app questions.',
      )
      ..writeln(
        'Reply in the same language as the user (hint: $lang). Usually 2–4 sentences.',
      )
      ..writeln(
        'Refuse harmful, illegal, sexual, or unethical requests briefly and suggest a safe alternative.',
      )
      ..writeln('Do not mention API keys, models, or that you are an LLM.');

    final messages = <Map<String, String>>[
      <String, String>{'role': 'system', 'content': system.toString()},
    ];
    for (final h in history.takeLast(12)) {
      messages.add(h);
    }
    messages.add(<String, String>{'role': 'user', 'content': userMessage.trim()});

    return _client.chatCompletion(
      messages: messages,
      temperature: 0.75,
    );
  }

  static bool proofTypeUsesVision(String proofType) =>
      proofType == 'take a photo' || proofType == 'take a screenshot';

  /// Проверка, что отправленное доказательство подходит челленджу и типу proof.
  Future<ProofValidationResult> validateProofSubmission({
    required Map<String, dynamic> challenge,
    required String proofType,
    required String payloadSummary,
    String? imagePath,
    String? languageCode,
  }) async {
    final title = (challenge['title'] as String?)?.trim() ?? '';
    final lang = languageCode?.trim().isNotEmpty == true
        ? languageCode!.trim()
        : 'en';

    if (proofType == 'record a video') {
      return ProofValidationResult(
        accepted: false,
        reason: lang.startsWith('ru')
            ? 'Видео пока не анализируется — отправь фото или скриншот.'
            : 'Video is not analyzed yet — submit a photo or screenshot.',
      );
    }

    if (proofTypeUsesVision(proofType)) {
      return _validateProofWithImageOcr(
        title: title,
        proofType: proofType,
        payloadSummary: payloadSummary,
        imagePath: imagePath,
        lang: lang,
      );
    }

    final raw = await _client.chatCompletion(
      jsonObject: true,
      temperature: 0.15,
      messages: <Map<String, String>>[
        <String, String>{
          'role': 'system',
          'content':
              'You verify habit-challenge proof for a mobile app. '
              'Return JSON only: '
              '"accepted" (boolean — true only if the submission plausibly proves '
              'the user did the challenge action AND matches the required proof type), '
              '"reason" (short explanation in language hint: $lang; empty if accepted), '
              '"confidence" (number 0.0 to 1.0). '
              'Required proof type id: $proofType. '
              'Be fair: if proof type is tap to confirm and user confirms completion, accept. '
              'Reject obvious mismatch (e.g. step count proof for a reading challenge without steps).',
        },
        <String, String>{
          'role': 'user',
          'content':
              'Challenge goal: $title\n'
              'Required proof: $proofType\n'
              'User submission:\n$payloadSummary',
        },
      ],
    );

    return _parseProofValidation(raw, strictDefault: false);
  }

  Future<ProofValidationResult> _validateProofWithImageOcr({
    required String title,
    required String proofType,
    required String payloadSummary,
    required String? imagePath,
    required String lang,
  }) async {
    final ru = lang.startsWith('ru');

    if (kIsWeb) {
      return ProofValidationResult(
        accepted: false,
        reason: ru
            ? 'Проверка фото на вебе недоступна.'
            : 'Image verification is not available on web.',
      );
    }

    if (imagePath == null || imagePath.isEmpty) {
      return ProofValidationResult(
        accepted: false,
        reason: ru
            ? 'Сначала прикрепи изображение.'
            : 'Attach an image first.',
      );
    }

    final ocrText = await ProofOcrService.instance.extractText(imagePath);
    if (ocrText.length < 8) {
      return ProofValidationResult(
        accepted: false,
        reason: ru
            ? 'На изображении почти нет текста — пришли скриншот с оценками, статистикой или результатом по цели.'
            : 'Almost no readable text on the image — send a screenshot showing grades, stats, or results for your goal.',
      );
    }

    final proofHint = proofType == 'take a screenshot'
        ? 'Expected: a screenshot whose visible text relates to the challenge.'
        : 'Expected: a photo; visible text or labels should support the challenge.';

    final raw = await _client.chatCompletion(
      jsonObject: true,
      temperature: 0.1,
      messages: <Map<String, String>>[
        <String, String>{
          'role': 'system',
          'content':
              'You verify habit-challenge proof from OCR text extracted from a user image. '
              'You do NOT see the image — only OCR text (may have errors). '
              'Return JSON only: "accepted" (boolean), '
              '"reason" (short explanation in language: $lang; empty if accepted), '
              '"confidence" (0.0 to 1.0). '
              'ACCEPT only if OCR text clearly proves the user completed the stated challenge goal. '
              'REJECT if OCR is unrelated (chat lists, social feed, games, memes, random UI, '
              'other people/apps with no link to the goal). '
              'Example: goal "get 4.0 GPA" requires grades/GPA/portal text — reject friend lists or unrelated screens. '
              'When in doubt, reject.',
        },
        <String, String>{
          'role': 'user',
          'content':
              'Challenge goal: $title\n'
              'Required proof type: $proofType\n'
              '$proofHint\n'
              'Submission metadata:\n$payloadSummary\n\n'
              'OCR text from image:\n---\n$ocrText\n---\n'
              'Does this prove the challenge was completed?',
        },
      ],
    );

    return _parseProofValidation(raw, strictDefault: true);
  }

  ProofValidationResult _parseProofValidation(
    String raw, {
    required bool strictDefault,
  }) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final accepted = map['accepted'] == true;
      final reason = (map['reason'] as String?)?.trim() ?? '';
      final conf = (map['confidence'] as num?)?.toDouble() ?? 0.5;
      return ProofValidationResult(
        accepted: accepted,
        reason: reason,
        confidence: conf.clamp(0.0, 1.0),
      );
    } catch (_) {
      return ProofValidationResult(
        accepted: !strictDefault,
        reason: strictDefault
            ? 'Could not parse verification response.'
            : '',
        confidence: strictDefault ? 0.0 : 0.5,
      );
    }
  }
}

class ProofValidationResult {
  const ProofValidationResult({
    required this.accepted,
    this.reason = '',
    this.confidence = 0.0,
  });

  final bool accepted;
  final String reason;
  final double confidence;
}

class ChallengeActionAnalysis {
  const ChallengeActionAnalysis({
    required this.allowed,
    this.reason = '',
    required this.proofIds,
  });

  final bool allowed;
  final String reason;
  final List<String> proofIds;
}

extension<T> on List<T> {
  List<T> takeLast(int n) {
    if (n <= 0 || isEmpty) return <T>[];
    if (length <= n) return List<T>.from(this);
    return sublist(length - n);
  }
}
