import 'package:brian_app/config/api_config.dart';
import 'package:brian_app/data/challenge_proof_options.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/models/brain_script_ui.dart';
import 'package:brian_app/services/brain_ai_service.dart';
import 'package:brian_app/services/challenge_service.dart';
import 'package:brian_app/utils/aura_currency.dart';
import 'package:brian_app/utils/challenge_emoji.dart';
import 'package:flutter/material.dart';

/// Сценарии чата BrAIn без вызова API.
/// Варианты ответа в `**слово**` + [phraseActions] (см. [BrainChatMessageText]).
enum BrainChatScriptId {
  createChallenge,
  howItWorks,
  challengeFriend,
  wallet,
}

class BrainChatScriptState {
  const BrainChatScriptState({
    required this.id,
    required this.step,
    this.answers = const <String, String>{},
  });

  final BrainChatScriptId id;
  final int step;
  final Map<String, String> answers;

  BrainChatScriptState next({
    int? step,
    Map<String, String>? answers,
  }) {
    return BrainChatScriptState(
      id: id,
      step: step ?? this.step,
      answers: answers ?? this.answers,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id.name,
        'step': step,
        'answers': Map<String, String>.from(answers),
      };

  static BrainChatScriptState? fromJson(Map<dynamic, dynamic>? raw) {
    if (raw == null) return null;
    final idName = raw['id'] as String?;
    final stepRaw = raw['step'];
    final answersRaw = raw['answers'];
    if (idName == null || stepRaw is! int) return null;
    final id = BrainChatScriptId.values.asNameMap()[idName];
    if (id == null) return null;
    final answers = <String, String>{};
    if (answersRaw is Map) {
      answersRaw.forEach((k, v) {
        answers['$k'] = v?.toString() ?? '';
      });
    }
    return BrainChatScriptState(id: id, step: stepRaw, answers: answers);
  }
}

class BrainScriptTurn {
  const BrainScriptTurn({
    required this.reply,
    this.nextState,
    this.finished = false,
    this.quickReplies = const <BrainChipOption>[],
    this.phraseActions = const <String, String>{},
    this.challengePreview,
    this.triggerCreate = false,
    this.showChallengePreviewInMessage = true,
    this.clearChallengeDraft = false,
  });

  final String reply;
  final BrainChatScriptState? nextState;
  final bool finished;
  final List<BrainChipOption> quickReplies;
  final Map<String, String> phraseActions;
  final Map<String, dynamic>? challengePreview;

  /// Сохранить челлендж ([triggerCreate]), но не рисовать карточку в сообщении.
  final bool triggerCreate;
  final bool showChallengePreviewInMessage;

  /// Убрать из истории чата карточки превью и [scriptState] (кнопка Delete).
  final bool clearChallengeDraft;
}

class BrainChatScriptService {
  BrainChatScriptService._();

  static final BrainChatScriptService instance = BrainChatScriptService._();

  /// Открыть лист выбора эмодзи (чип «Другой» на шаге эмодзи).
  static const String kEmojiPickerToken = '__emoji_picker__';

  static String _cancelChipLabel(String languageCode) =>
      languageCode.startsWith('ru') ? 'Отмена' : 'Cancel';

  static bool _isCancelAnswer(String answer) {
    final a = answer.trim().toLowerCase();
    return a == 'cancel' || a == 'отмена';
  }

  /// На шаге превью (Создать / Редактировать / Удалить) Cancel не показываем.
  static bool shouldAppendCancelChip(BrainChatScriptState? state) {
    if (state == null || state.id != BrainChatScriptId.createChallenge) {
      return false;
    }
    return state.step != _stepReview;
  }

  /// Красный чип Cancel/Отмена в конце полосы быстрых ответов сценария создания.
  static List<BrainChipOption> withCancelChip(
    List<BrainChipOption> chips,
    String languageCode, {
    BrainChatScriptState? scriptState,
  }) {
    if (!shouldAppendCancelChip(scriptState)) {
      return chips;
    }
    final cancelLabel = _cancelChipLabel(languageCode);
    if (chips.any((c) => _isCancelAnswer(c.sendValue))) {
      return chips;
    }
    return <BrainChipOption>[
      ...chips,
      BrainChipOption(
        label: cancelLabel,
        sendValue: cancelLabel,
        backgroundColor: const Color(0xFFE53935),
        labelColor: Colors.white,
      ),
    ];
  }

  static const String _editPrefix = '__edit__:';
  static const String _editDoneToken = '__edit_done__';
  static const String _keyReturnReview = '_returnReview';
  static const String _keyProofIds = 'proofIds';

  static const int _stepTarget = 0;
  static const int _stepGoal = 1;
  static const int _stepSchedule = 2;
  static const int _stepTill = 3;
  static const int _stepProof = 4;
  static const int _stepApprover = 5;
  static const int _stepEmoji = 6;
  static const int _stepStake = 7;
  static const int _stepReview = 8;
  static const int _stepEditMenu = 9;

  BrainChatScriptId? detectScriptId(String message, AppLocalizations l10n) {
    final t = message.trim();
    if (t.isEmpty) return null;
    if (t == l10n.botChatQuickCreateChallenge) {
      return BrainChatScriptId.createChallenge;
    }
    if (t == l10n.botChatQuickHowItWorks) {
      return BrainChatScriptId.howItWorks;
    }
    if (t == l10n.botChatQuickChallengeFriend) {
      return BrainChatScriptId.challengeFriend;
    }
    if (t == l10n.botChatQuickWallet) {
      return BrainChatScriptId.wallet;
    }
    return null;
  }

  bool shouldUseLiveAi(String message, AppLocalizations l10n) {
    if (isReviewOrEditMenuToken(message)) return false;
    final t = message.trim();
    if (t == l10n.botChatQuickAskAnything) return true;
    if (t == l10n.botChatQuickJustChat) return true;
    return detectScriptId(message, l10n) == null;
  }

  /// Create / Edit / Delete и пункты меню редактирования — не в live AI.
  bool isReviewOrEditMenuToken(String message) {
    final t = message.trim();
    if (t.startsWith(_editPrefix) || t == _editDoneToken) return true;
    return _matchesReviewAction(t, 'Create') ||
        _matchesReviewAction(t, 'Создать') ||
        _matchesReviewAction(t, 'Edit') ||
        _matchesReviewAction(t, 'Редактировать') ||
        _matchesReviewAction(t, 'Delete') ||
        _matchesReviewAction(t, 'Удалить') ||
        _isCancelAnswer(t);
  }

  BrainScriptTurn startScript(
    BrainChatScriptId id, {
    required String languageCode,
  }) {
    switch (id) {
      case BrainChatScriptId.createChallenge:
        return _createStep0(languageCode);
      case BrainChatScriptId.howItWorks:
        return BrainScriptTurn(
          reply: _howItWorksText(languageCode),
          finished: true,
        );
      case BrainChatScriptId.challengeFriend:
        return BrainScriptTurn(
          reply: _t(
            languageCode,
            ru:
                'Нажми **+** внизу, открой создание челленджа, в строке **I challenge** '
                'выбери друга (сними **Myself**, если нужно). '
                'Если proof подтверждают друзья — добавь **судей**. В конце — **Create**.',
            en:
                'Tap **+**, open challenge creation, in **I challenge** pick a friend '
                '(uncheck **Myself** if needed). '
                'If friends approve proof — add **judges**. Then tap **Create**.',
          ),
          finished: true,
        );
      case BrainChatScriptId.wallet:
        return BrainScriptTurn(
          reply: _t(
            languageCode,
            ru:
                '**Аура** — внутренняя валюта: зарабатываешь в челленджах, '
                'тратишь на **ставки** и косметику. Баланс — в шапке при создании '
                'челленджа и в **Wallet**.',
            en:
                '**Aura** is in-app currency: earn in challenges, spend on **stakes** '
                'and cosmetics. Balance shows when creating a challenge and in **Wallet**.',
          ),
          finished: true,
        );
    }
  }

  BrainScriptTurn _createStep0(
    String languageCode, [
    Map<String, String> answers = const <String, String>{},
  ]) {
    final ru = languageCode.startsWith('ru');
    final self = ru ? 'Себе' : 'Myself';
    final friend = ru ? 'Другу' : 'A friend';
    return BrainScriptTurn(
      reply: ru
          ? 'Для кого челлендж — **$self** или **$friend**?'
          : 'Who is the challenge for — **$self** or **$friend**?',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: _stepTarget,
        answers: Map<String, String>.from(answers),
      ),
      quickReplies: <BrainChipOption>[
        BrainChipOption(label: self, sendValue: self),
        BrainChipOption(label: friend, sendValue: friend),
      ],
      phraseActions: <String, String>{
        self: self,
        friend: friend,
      },
    );
  }

  Future<BrainScriptTurn?> continueScriptAsync({
    required BrainChatScriptState state,
    required String userMessage,
    required String languageCode,
    required int auraBalance,
  }) async {
    final answer = userMessage.trim();
    if (state.id == BrainChatScriptId.createChallenge &&
        state.step == _stepGoal &&
        answer.isNotEmpty) {
      if (ApiConfig.hasDeepSeekKey) {
        final analysis =
            await BrainAiService.instance.analyzeChallengeAction(answer);
        if (!analysis.allowed) {
          final ru = languageCode.startsWith('ru');
          return BrainScriptTurn(
            reply: analysis.reason.isNotEmpty
                ? analysis.reason
                : (ru
                    ? 'Такую цель нельзя использовать. Выбери другую.'
                    : 'This goal is not allowed. Pick another one.'),
            nextState: state,
            quickReplies: _createStep1(languageCode, state.answers).quickReplies,
            phraseActions:
                _createStep1(languageCode, state.answers).phraseActions,
          );
        }
        final answers = Map<String, String>.from(state.answers);
        answers[_keyProofIds] = analysis.proofIds.join('|');
        return continueScript(
          state: state.next(answers: answers),
          userMessage: userMessage,
          languageCode: languageCode,
          auraBalance: auraBalance,
        );
      }
    }
    return continueScript(
      state: state,
      userMessage: userMessage,
      languageCode: languageCode,
      auraBalance: auraBalance,
    );
  }

  BrainScriptTurn? continueScript({
    required BrainChatScriptState state,
    required String userMessage,
    required String languageCode,
    int auraBalance = 0,
  }) {
    final answer = userMessage.trim();
    if (answer.isEmpty) {
      return BrainScriptTurn(
        reply: _t(
          languageCode,
          ru: 'Выбери ответ в чипах или нажми подчёркнутый вариант.',
          en: 'Pick an answer from chips or tap an underlined option.',
        ),
        nextState: state,
        quickReplies: _chipsForStep(
          state.step,
          languageCode,
          state.answers,
          auraBalance: auraBalance,
        ),
        phraseActions: _phrasesForStep(
          state.step,
          languageCode,
          state.answers,
        ),
      );
    }

    if (answer == kEmojiPickerToken) {
      return null;
    }

    if (state.id == BrainChatScriptId.createChallenge && _isCancelAnswer(answer)) {
      return _cancelCreateTurn(languageCode);
    }

    if (state.id != BrainChatScriptId.createChallenge) {
      return null;
    }

    final reviewReady = _hasReviewReadyAnswers(state.answers);
    if (reviewReady && _isReviewPhaseCommand(answer, languageCode)) {
      return _handleReviewStep(
        BrainChatScriptState(
          id: BrainChatScriptId.createChallenge,
          step: _stepReview,
          answers: state.answers,
        ),
        answer,
        languageCode,
        auraBalance,
      );
    }

    if (state.step == _stepReview) {
      return _handleReviewStep(state, answer, languageCode, auraBalance);
    }

    if (state.step == _stepEditMenu) {
      return _handleEditMenuStep(state, answer, languageCode, auraBalance);
    }

    final answers = Map<String, String>.from(state.answers);
    switch (state.step) {
      case _stepTarget:
        answers['target'] = answer;
        return _advanceAfter(answers, _stepGoal, languageCode, auraBalance);
      case _stepGoal:
        answers['action'] = answer;
        if (!answers.containsKey(_keyProofIds)) {
          answers[_keyProofIds] =
              _localProofIdsForAction(answer).join('|');
        }
        return _advanceAfter(answers, _stepSchedule, languageCode, auraBalance);
      case _stepSchedule:
        answers['schedule'] = answer;
        return _advanceAfter(answers, _stepTill, languageCode, auraBalance);
      case _stepTill:
        answers['till'] = answer;
        return _advanceAfter(answers, _stepProof, languageCode, auraBalance);
      case _stepProof:
        answers['proofHint'] = answer;
        return _advanceAfter(answers, _stepApprover, languageCode, auraBalance);
      case _stepApprover:
        answers['approver'] = answer;
        return _advanceAfter(answers, _stepEmoji, languageCode, auraBalance);
      case _stepEmoji:
        answers['emoji'] = answer;
        return _advanceAfter(answers, _stepStake, languageCode, auraBalance);
      case _stepStake:
        if (!_isValidStake(answer, auraBalance)) {
          return _stakeInvalidTurn(languageCode, answers, auraBalance);
        }
        answers['stake'] = answer;
        if (_shouldReturnToReview(answers)) {
          answers.remove(_keyReturnReview);
          return _createReviewStep(languageCode, answers);
        }
        return _createReviewStep(languageCode, answers);
      default:
        return null;
    }
  }

  bool _shouldReturnToReview(Map<String, String> answers) =>
      answers[_keyReturnReview] == '1';

  BrainScriptTurn? _advanceAfter(
    Map<String, String> answers,
    int nextStep,
    String languageCode,
    int auraBalance,
  ) {
    if (_shouldReturnToReview(answers)) {
      answers.remove(_keyReturnReview);
      return _createReviewStep(languageCode, answers);
    }
    return _turnForStep(nextStep, languageCode, answers, auraBalance);
  }

  BrainScriptTurn? _turnForStep(
    int step,
    String languageCode,
    Map<String, String> answers,
    int auraBalance,
  ) {
    switch (step) {
      case _stepTarget:
        return _createStep0(languageCode, answers);
      case _stepGoal:
        return _createStep1(languageCode, answers);
      case _stepSchedule:
        return _createStep2(languageCode, answers);
      case _stepTill:
        return _createStep3(languageCode, answers);
      case _stepProof:
        return _createStep4(languageCode, answers);
      case _stepApprover:
        return _createStepApprover(languageCode, answers);
      case _stepEmoji:
        return _createStepEmoji(languageCode, answers);
      case _stepStake:
        return _createStepStake(languageCode, answers, auraBalance);
      case _stepReview:
        return _createReviewStep(languageCode, answers);
      default:
        return null;
    }
  }

  List<({String label, String value})> _goalPresets(String languageCode) {
    final ru = languageCode.startsWith('ru');
    if (ru) {
      return <({String label, String value})>[
        (label: 'GPA 4.0', value: 'получить GPA 4.0'),
        (label: 'Бег 5 км', value: 'бегать 5 км'),
        (label: 'Читать 30 мин', value: 'читать 30 минут в день'),
        (label: 'Экран < 2 ч', value: 'меньше 2 часов в телефоне'),
        (label: '2 л воды', value: 'пить 2 литра воды в день'),
        (label: 'Зал 3×/нед', value: 'ходить в зал 3 раза в неделю'),
      ];
    }
    return <({String label, String value})>[
      (label: 'GPA 4.0', value: 'get a 4.0 GPA'),
      (label: 'Run 5 km', value: 'run 5 km'),
      (label: 'Read 30 min', value: 'read 30 minutes daily'),
      (label: 'Screen < 2h', value: 'under 2 hours screen time'),
      (label: '2L water', value: 'drink 2 liters of water daily'),
      (label: 'Gym 3×/week', value: 'go to the gym 3 times a week'),
    ];
  }

  Map<String, String> _phraseMapFromPresets(
    List<({String label, String value})> presets,
  ) {
    return Map<String, String>.fromEntries(
      presets.map((p) => MapEntry(p.label, p.value)),
    );
  }

  BrainScriptTurn _createStep1(
    String languageCode,
    Map<String, String> answers,
  ) {
    final ru = languageCode.startsWith('ru');
    final goals = _goalPresets(languageCode);
    return BrainScriptTurn(
      reply: ru
          ? 'Какая цель? Выбери вариант ниже или напиши свою.'
          : 'What is the goal? Pick an option below or type your own.',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: 1,
        answers: answers,
      ),
      quickReplies: goals
          .map((g) => BrainChipOption(label: g.label, sendValue: g.value))
          .toList(growable: false),
      phraseActions: _phraseMapFromPresets(goals),
    );
  }

  BrainScriptTurn _createStep2(
    String languageCode,
    Map<String, String> answers,
  ) {
    final ru = languageCode.startsWith('ru');
    final day = ru ? 'Каждый день' : 'Every day';
    final week = ru ? 'Раз в неделю' : 'Every week';
    final weekdays = ru ? 'По будням' : 'Weekdays';
    final once = ru ? 'Один раз' : 'One time';
    return BrainScriptTurn(
      reply: ru
          ? 'Как часто? **$day**, **$week**, **$weekdays** или **$once**?'
          : 'How often? **$day**, **$week**, **$weekdays**, or **$once**?',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: 2,
        answers: answers,
      ),
      quickReplies: <BrainChipOption>[
        BrainChipOption(label: day, sendValue: day),
        BrainChipOption(label: week, sendValue: week),
        BrainChipOption(label: weekdays, sendValue: weekdays),
        BrainChipOption(label: once, sendValue: once),
      ],
      phraseActions: <String, String>{
        day: day,
        week: week,
        weekdays: weekdays,
        once: once,
      },
    );
  }

  BrainScriptTurn _createStep3(
    String languageCode,
    Map<String, String> answers,
  ) {
    final ru = languageCode.startsWith('ru');
    final w1 = ru ? 'Через 1 неделю' : 'In 1 week';
    final m1 = ru ? 'Через 1 месяц' : 'In 1 month';
    final m3 = ru ? 'Через 3 месяца' : 'In 3 months';
    return BrainScriptTurn(
      reply: ru
          ? 'До какой даты длится челлендж? **$w1**, **$m1**, **$m3** или своя дата.'
          : 'Until when does it run? **$w1**, **$m1**, **$m3**, or type a date.',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: 3,
        answers: answers,
      ),
      quickReplies: <BrainChipOption>[
        BrainChipOption(label: w1, sendValue: w1),
        BrainChipOption(label: m1, sendValue: m1),
        BrainChipOption(label: m3, sendValue: m3),
      ],
      phraseActions: <String, String>{
        w1: w1,
        m1: m1,
        m3: m3,
      },
    );
  }

  List<String> _allowedProofIds(Map<String, String> answers) {
    final raw = answers[_keyProofIds];
    if (raw == null || raw.trim().isEmpty) {
      return List<String>.from(kChallengeProofOptionIds);
    }
    final ids = raw
        .split('|')
        .map((s) => s.trim())
        .where(kChallengeProofOptionIds.contains)
        .toList();
    return ids.isEmpty
        ? List<String>.from(kChallengeProofOptionIds)
        : ids;
  }

  String _proofShortLabel(String proofId, bool ru) {
    switch (proofId) {
      case 'take a photo':
        return ru ? 'Фото' : 'Photo';
      case 'take a screenshot':
        return ru ? 'Скриншот' : 'Screenshot';
      case 'record a video':
        return ru ? 'Видео' : 'Video';
      case 'check in at location':
        return ru ? 'Геолокация' : 'Location';
      case 'share screen time':
        return ru ? 'Экран' : 'Screen time';
      case 'step count':
        return ru ? 'Шаги' : 'Steps';
      case 'tap to confirm':
        return ru ? 'Тап' : 'Tap';
      case 'voice note':
        return ru ? 'Голос' : 'Voice';
      default:
        return proofId;
    }
  }

  BrainScriptTurn _createStep4(
    String languageCode,
    Map<String, String> answers,
  ) {
    final ru = languageCode.startsWith('ru');
    final ids = _allowedProofIds(answers);
    final chips = ids
        .map(
          (id) => BrainChipOption(
            label: _proofShortLabel(id, ru),
            sendValue: id,
          ),
        )
        .toList(growable: false);
    final phrases = Map<String, String>.fromEntries(
      chips.map((c) => MapEntry(c.label, c.sendValue)),
    );
    final names = chips.map((c) => '**${c.label}**').join(', ');
    return BrainScriptTurn(
      reply: ru
          ? 'Как подтвердить выполнение? Подходящие варианты: $names.'
          : 'How will you prove it? Options for this goal: $names.',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: _stepProof,
        answers: answers,
      ),
      quickReplies: chips,
      phraseActions: phrases,
    );
  }

  BrainScriptTurn _createStepApprover(
    String languageCode,
    Map<String, String> answers,
  ) {
    final ru = languageCode.startsWith('ru');
    final brain = 'BrAIn';
    final friends = ru ? 'Друзья' : 'Friends';
    return BrainScriptTurn(
      reply: ru
          ? 'Кто проверяет proof? **$brain** (ИИ) или **$friends**?'
          : 'Who approves proof? **$brain** (AI) or **$friends**?',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: _stepApprover,
        answers: answers,
      ),
      quickReplies: <BrainChipOption>[
        BrainChipOption(label: brain, sendValue: brain),
        BrainChipOption(label: friends, sendValue: friends),
      ],
      phraseActions: <String, String>{
        brain: brain,
        friends: friends,
      },
    );
  }

  BrainScriptTurn _createStepEmoji(
    String languageCode,
    Map<String, String> answers,
  ) {
    final ru = languageCode.startsWith('ru');
    final title = (answers['action'] ?? '').trim();
    final suggested = emojiForChallengeTitle(title);
    final other = ru ? 'Другой' : 'Other';
    final picks = <String>[
      suggested,
      '🏃',
      '💪',
      '📚',
      '💧',
      '🎯',
    ];
    final unique = <String>[];
    for (final e in picks) {
      if (!unique.contains(e)) unique.add(e);
    }
    final chips = <BrainChipOption>[
      ...unique.map(
        (e) => BrainChipOption(label: e, sendValue: e),
      ),
      BrainChipOption(label: other, sendValue: kEmojiPickerToken),
    ];
    final phrases = Map<String, String>.fromEntries(
      chips
          .where((c) => c.sendValue != kEmojiPickerToken)
          .map((c) => MapEntry(c.label, c.sendValue)),
    );
    if (ru) {
      phrases[other] = kEmojiPickerToken;
    } else {
      phrases[other] = kEmojiPickerToken;
    }
    return BrainScriptTurn(
      reply: ru
          ? 'Эмодзи на карточке? Рекомендую **$suggested** или выбери ниже / **$other**.'
          : 'Card emoji? Suggested **$suggested** — pick below or **$other**.',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: _stepEmoji,
        answers: answers,
      ),
      quickReplies: chips,
      phraseActions: phrases,
    );
  }

  BrainScriptTurn _createStepStake(
    String languageCode,
    Map<String, String> answers,
    int auraBalance,
  ) {
    final ru = languageCode.startsWith('ru');
    final balance = AuraCurrency.formatAmount(auraBalance);
    final s10 = '10';
    final s20 = '20';
    final s50 = '50';
    final none = ru ? 'Без ставки' : 'No stake';
    final chips = <BrainChipOption>[
      if (auraBalance >= 10)
        BrainChipOption(label: s10, sendValue: s10),
      if (auraBalance >= 20)
        BrainChipOption(label: s20, sendValue: s20),
      if (auraBalance >= 50)
        BrainChipOption(label: s50, sendValue: s50),
      BrainChipOption(label: none, sendValue: none),
    ];
    final phraseList = chips.map((c) => '**${c.label}**').join(', ');
    return BrainScriptTurn(
      reply: ru
          ? 'Ставка аурой при проигрыше? Баланс: **$balance**. $phraseList или своя сумма до $balance.'
          : 'Aura stake if you fail? Balance: **$balance**. $phraseList or type an amount up to $balance.',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: _stepStake,
        answers: answers,
      ),
      quickReplies: chips,
      phraseActions: Map<String, String>.fromEntries(
        chips.map((c) => MapEntry(c.label, c.sendValue)),
      ),
    );
  }

  bool _isValidStake(String raw, int auraBalance) {
    final t = raw.trim().toLowerCase();
    if (t.contains('без') || t.contains('no stake')) return true;
    return AuraCurrency.isValidStakeInput(raw, balance: auraBalance);
  }

  BrainScriptTurn _stakeInvalidTurn(
    String languageCode,
    Map<String, String> answers,
    int auraBalance,
  ) {
    final ru = languageCode.startsWith('ru');
    final balance = AuraCurrency.formatAmount(auraBalance);
    return BrainScriptTurn(
      reply: ru
          ? 'Недостаточно ауры или неверная сумма. Баланс: **$balance**. Выбери чип или число от 1 до $balance, либо **Без ставки**.'
          : 'Not enough aura or invalid amount. Balance: **$balance**. Pick a chip, type 1–$balance, or **No stake**.',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: _stepStake,
        answers: answers,
      ),
      quickReplies:
          _createStepStake(languageCode, answers, auraBalance).quickReplies,
      phraseActions:
          _createStepStake(languageCode, answers, auraBalance).phraseActions,
    );
  }

  BrainScriptTurn _createReviewStep(
    String languageCode,
    Map<String, String> answers,
  ) {
    final preview = buildChallengeFromAnswers(answers);
    final ru = languageCode.startsWith('ru');
    final create = ru ? 'Создать' : 'Create';
    final edit = ru ? 'Редактировать' : 'Edit';
    final delete = ru ? 'Удалить' : 'Delete';
    return BrainScriptTurn(
      reply: ru
          ? 'Проверь — так челлендж будет на главной:'
          : 'Check how it will look on Home:',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: _stepReview,
        answers: answers,
      ),
      quickReplies: _reviewChips(languageCode),
      phraseActions: <String, String>{
        create: create,
        edit: edit,
        delete: delete,
      },
      challengePreview: preview,
    );
  }

  BrainScriptTurn _createEditMenu(
    String languageCode,
    Map<String, String> answers,
  ) {
    final ru = languageCode.startsWith('ru');
    final fields = <({int step, String ru, String en})>[
      (step: _stepTarget, ru: 'Для кого', en: 'Who'),
      (step: _stepGoal, ru: 'Цель', en: 'Goal'),
      (step: _stepSchedule, ru: 'Расписание', en: 'Schedule'),
      (step: _stepTill, ru: 'Срок', en: 'Deadline'),
      (step: _stepProof, ru: 'Proof', en: 'Proof'),
      (step: _stepApprover, ru: 'Проверяющий', en: 'Verifier'),
      (step: _stepEmoji, ru: 'Эмодзи', en: 'Emoji'),
      (step: _stepStake, ru: 'Ставка', en: 'Stake'),
    ];
    final chips = fields
        .map(
          (f) => BrainChipOption(
            label: ru ? f.ru : f.en,
            sendValue: '$_editPrefix${f.step}',
          ),
        )
        .toList(growable: false);
    final done = ru ? 'К просмотру' : 'Back to preview';
    chips.add(BrainChipOption(label: done, sendValue: _editDoneToken));
    final names = fields.map((f) => '**${ru ? f.ru : f.en}**').join(', ');
    return BrainScriptTurn(
      reply: ru
          ? 'Что хочешь отредактировать? $names — или **$done**.'
          : 'What do you want to edit? $names — or **$done**.',
      nextState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: _stepEditMenu,
        answers: answers,
      ),
      quickReplies: chips,
      phraseActions: Map<String, String>.fromEntries(
        chips.map((c) => MapEntry(c.label, c.sendValue)),
      ),
      challengePreview: buildChallengeFromAnswers(answers),
    );
  }

  BrainScriptTurn _handleEditMenuStep(
    BrainChatScriptState state,
    String answer,
    String languageCode,
    int auraBalance,
  ) {
    final ru = languageCode.startsWith('ru');
    if (answer == _editDoneToken ||
        answer == (ru ? 'К просмотру' : 'Back to preview')) {
      return _createReviewStep(
        languageCode,
        Map<String, String>.from(state.answers),
      );
    }
    if (answer.startsWith(_editPrefix)) {
      final stepStr = answer.substring(_editPrefix.length);
      final stepNum = int.tryParse(stepStr);
      if (stepNum == null) {
        return _createEditMenu(languageCode, state.answers);
      }
      final answers = Map<String, String>.from(state.answers);
      answers[_keyReturnReview] = '1';
      final turn = _turnForStep(stepNum, languageCode, answers, auraBalance);
      if (turn != null) return turn;
    }
    return _createEditMenu(languageCode, state.answers);
  }

  static bool hasReviewReadyAnswers(Map<String, String> answers) {
    return (answers['action'] ?? '').trim().isNotEmpty &&
        (answers['schedule'] ?? '').trim().isNotEmpty &&
        (answers['till'] ?? '').trim().isNotEmpty;
  }

  bool _hasReviewReadyAnswers(Map<String, String> answers) =>
      hasReviewReadyAnswers(answers);

  /// Превью: Create / Edit / Delete, когда в сообщениях нет [scriptState].
  static BrainChatScriptState? stateForReviewCommand(
    String message,
    String languageCode,
    Map<String, String> answers,
  ) {
    if (!hasReviewReadyAnswers(answers)) return null;
    final ru = languageCode.startsWith('ru');
    final svc = BrainChatScriptService.instance;
    final isReviewCmd = svc._matchesReviewAction(
          message,
          ru ? 'Создать' : 'Create',
        ) ||
        svc._matchesReviewAction(
          message,
          ru ? 'Редактировать' : 'Edit',
        ) ||
        svc._matchesReviewAction(
          message,
          ru ? 'Удалить' : 'Delete',
        );
    if (!isReviewCmd) return null;
    return BrainChatScriptState(
      id: BrainChatScriptId.createChallenge,
      step: _stepReview,
      answers: Map<String, String>.from(answers),
    );
  }

  bool _isReviewPhaseCommand(String answer, String languageCode) {
    final ru = languageCode.startsWith('ru');
    return _matchesReviewAction(answer, ru ? 'Создать' : 'Create') ||
        _matchesReviewAction(answer, ru ? 'Редактировать' : 'Edit') ||
        _matchesReviewAction(answer, ru ? 'Удалить' : 'Delete');
  }

  bool _matchesReviewAction(String answer, String label) {
    final a = answer.trim().toLowerCase();
    final l = label.toLowerCase();
    if (a == l) return true;
    if (label == 'Редактировать' || label == 'Edit') {
      return a == 'edit' ||
          a == 'редактировать' ||
          a == 'редакт' ||
          a == 'change';
    }
    if (label == 'Создать' || label == 'Create') {
      return a == 'create' || a == 'создать' || a == 'ok' || a == 'yes';
    }
    if (label == 'Удалить' || label == 'Delete') {
      return a == 'delete' ||
          a == 'удалить' ||
          a == 'cancel' ||
          a == 'отмена' ||
          a == 'отменить';
    }
    return false;
  }

  BrainScriptTurn _handleReviewStep(
    BrainChatScriptState state,
    String answer,
    String languageCode,
    int auraBalance,
  ) {
    final ru = languageCode.startsWith('ru');
    final createLabel = ru ? 'Создать' : 'Create';
    final editLabel = ru ? 'Редактировать' : 'Edit';
    final deleteLabel = ru ? 'Удалить' : 'Delete';

    if (_matchesReviewAction(answer, deleteLabel) || _isCancelAnswer(answer)) {
      return _cancelCreateTurn(languageCode);
    }

    if (_matchesReviewAction(answer, editLabel)) {
      return _createEditMenu(
        languageCode,
        Map<String, String>.from(state.answers),
      );
    }

    if (_matchesReviewAction(answer, createLabel)) {
      final preview = buildChallengeFromAnswers(state.answers);
      return BrainScriptTurn(
        reply: ru ? 'Челлендж создан.' : 'Challenge created.',
        finished: true,
        triggerCreate: true,
        challengePreview: preview,
        showChallengePreviewInMessage: false,
      );
    }

    return BrainScriptTurn(
      reply: ru
          ? 'Нажми **Создать**, **Редактировать** или **Удалить** внизу.'
          : 'Tap **Create**, **Edit**, or **Delete** below.',
      nextState: state,
      quickReplies: _reviewChips(languageCode),
      challengePreview: buildChallengeFromAnswers(state.answers),
    );
  }

  List<BrainChipOption> _reviewChips(String languageCode) {
    final ru = languageCode.startsWith('ru');
    final create = ru ? 'Создать' : 'Create';
    final edit = ru ? 'Редактировать' : 'Edit';
    final delete = ru ? 'Удалить' : 'Delete';
    return <BrainChipOption>[
      BrainChipOption(
        label: create,
        sendValue: create,
        backgroundColor: const Color(0xFF12B981),
        labelColor: Colors.white,
        fullWidth: true,
      ),
      BrainChipOption(
        label: edit,
        sendValue: edit,
        backgroundColor: const Color(0xFFF59E0B),
        labelColor: Colors.white,
        fullWidth: true,
      ),
      BrainChipOption(
        label: delete,
        sendValue: delete,
        backgroundColor: const Color(0xFFE53935),
        labelColor: Colors.white,
        fullWidth: true,
      ),
    ];
  }

  BrainScriptTurn _cancelCreateTurn(String languageCode) {
    final ru = languageCode.startsWith('ru');
    return BrainScriptTurn(
      reply: ru
          ? 'Создание **отменено**. Начни заново — **Создать челлендж**.'
          : 'Creation **cancelled**. Start again with **Create challenge**.',
      finished: true,
      clearChallengeDraft: true,
    );
  }

  List<BrainChipOption> _chipsForStep(
    int step,
    String languageCode,
    Map<String, String> answers, {
    int auraBalance = 0,
  }) {
    final List<BrainChipOption> base;
    switch (step) {
      case _stepTarget:
        base = _createStep0(languageCode).quickReplies;
        break;
      case _stepGoal:
        base = _createStep1(languageCode, answers).quickReplies;
        break;
      case _stepSchedule:
        base = _createStep2(languageCode, answers).quickReplies;
        break;
      case _stepTill:
        base = _createStep3(languageCode, answers).quickReplies;
        break;
      case _stepProof:
        base = _createStep4(languageCode, answers).quickReplies;
        break;
      case _stepApprover:
        base = _createStepApprover(languageCode, answers).quickReplies;
        break;
      case _stepEmoji:
        base = _createStepEmoji(languageCode, answers).quickReplies;
        break;
      case _stepStake:
        base = _createStepStake(languageCode, answers, auraBalance).quickReplies;
        break;
      case _stepReview:
        return _reviewChips(languageCode);
      case _stepEditMenu:
        base = _createEditMenu(languageCode, answers).quickReplies;
        break;
      default:
        base = const <BrainChipOption>[];
    }
    return withCancelChip(
      base,
      languageCode,
      scriptState: BrainChatScriptState(
        id: BrainChatScriptId.createChallenge,
        step: step,
        answers: answers,
      ),
    );
  }

  Map<String, String> _phrasesForStep(
    int step,
    String languageCode,
    Map<String, String> answers, {
    int auraBalance = 0,
  }) {
    switch (step) {
      case _stepTarget:
        return _createStep0(languageCode).phraseActions;
      case _stepGoal:
        return _createStep1(languageCode, const {}).phraseActions;
      case _stepSchedule:
        return _createStep2(languageCode, const {}).phraseActions;
      case _stepTill:
        return _createStep3(languageCode, const {}).phraseActions;
      case _stepProof:
        return _createStep4(languageCode, answers).phraseActions;
      case _stepApprover:
        return _createStepApprover(languageCode, answers).phraseActions;
      case _stepEmoji:
        return _createStepEmoji(languageCode, answers).phraseActions;
      case _stepStake:
        return _createStepStake(languageCode, answers, auraBalance)
            .phraseActions;
      case _stepEditMenu:
        return _createEditMenu(languageCode, answers).phraseActions;
      default:
        return const <String, String>{};
    }
  }

  /// Собирает карту челленджа для главного экрана из ответов сценария.
  Map<String, dynamic> buildChallengeFromAnswers(Map<String, String> a) {
    final title = (a['action'] ?? '').trim();
    final schedule = (a['schedule'] ?? '').toLowerCase();
    final oneTime = schedule.contains('one time') ||
        schedule.contains('once') ||
        schedule.contains('один');
    final recurring = !oneTime;

    String every = 'day';
    if (schedule.contains('week') ||
        schedule.contains('недел') ||
        schedule.contains('будн')) {
      every = schedule.contains('будн') || schedule.contains('weekday')
          ? 'weekdays'
          : 'week';
    }

    final till = _parseTillDate(a['till'] ?? '');
    final proof = _mapProofId(a['proofHint'] ?? '');
    final stake = _parseStake(a['stake'] ?? '');
    final target = (a['target'] ?? '').toLowerCase();
    final forFriend = target.contains('friend') || target.contains('друг');
    final approvedBy = _mapApprover(a['approver'] ?? '');
    final emoji = (a['emoji'] ?? '').trim();

    final createdAt = DateTime.now();

    final map = <String, dynamic>{
      'title': title.isEmpty ? 'Challenge' : title,
      'createdAtDate': createdAt,
      'recurring': recurring,
      'oneTime': oneTime,
      'every': every,
      'allDay': true,
      'till': till,
      'deadline': till,
      'date': createdAt,
      'proof': proof,
      'approvedBy': approvedBy,
      'stake': stake,
      'bet': stake,
      'failMotivation': 'lose',
      'sendContentType': 'text',
      'judges': <Map<String, dynamic>?>[],
      if (!forFriend) 'challenged': null,
    };

    map['emoji'] =
        emoji.isNotEmpty ? emoji : emojiForChallengeTitle(title);
    return ChallengeService.prepareChallengeForUi(map);
  }

  DateTime _parseTillDate(String raw) {
    final t = raw.trim().toLowerCase();
    final now = DateTime.now();
    if (t.contains('1 week') || t.contains('1 недел')) {
      return now.add(const Duration(days: 7));
    }
    if (t.contains('3 month') || t.contains('3 месяц')) {
      return now.add(const Duration(days: 90));
    }
    if (t.contains('1 month') || t.contains('1 месяц')) {
      return now.add(const Duration(days: 30));
    }
    final dotted = RegExp(r'(\d{1,2})[./](\d{1,2})[./](\d{2,4})');
    final m = dotted.firstMatch(t);
    if (m != null) {
      var year = int.parse(m.group(3)!);
      if (year < 100) year += 2000;
      return DateTime(year, int.parse(m.group(2)!), int.parse(m.group(1)!));
    }
    return now.add(const Duration(days: 30));
  }

  String _mapProofId(String hint) {
    final t = hint.trim();
    if (kChallengeProofOptionIds.contains(t)) return t;
    final h = t.toLowerCase();
    if (h.contains('скрин') || h.contains('screenshot')) {
      return 'take a screenshot';
    }
    if (h.contains('шаг') || h.contains('step count') || h == 'steps') {
      return 'step count';
    }
    if (h.contains('гео') || h.contains('location') || h.contains('loc')) {
      return 'check in at location';
    }
    if (h.contains('видео') || h.contains('video')) {
      return 'record a video';
    }
    if (h.contains('экран') || h.contains('screen time')) {
      return 'share screen time';
    }
    if (h.contains('голос') || h.contains('voice')) {
      return 'voice note';
    }
    if (h.contains('тап') || h.contains('tap')) {
      return 'tap to confirm';
    }
    if (h.contains('фото') || h.contains('photo')) {
      return 'take a photo';
    }
    return kChallengeProofOptionIds.first;
  }

  /// Локальный подбор proof без API (как запасной вариант).
  List<String> _localProofIdsForAction(String action) {
    final t = action.toLowerCase();
    final ids = <String>[];
    void add(String id) {
      if (!ids.contains(id)) ids.add(id);
    }

    if (t.contains('бег') ||
        t.contains('run') ||
        t.contains('км') ||
        t.contains('km') ||
        t.contains('зал') ||
        t.contains('gym') ||
        t.contains('ход') ||
        t.contains('walk')) {
      add('step count');
      add('take a photo');
    }
    if (t.contains('gpa') ||
        t.contains('учёб') ||
        t.contains('study') ||
        t.contains('чит') ||
        t.contains('read') ||
        t.contains('курс')) {
      add('take a screenshot');
      add('take a photo');
    }
    if (t.contains('экран') ||
        t.contains('screen') ||
        t.contains('телефон') ||
        t.contains('phone')) {
      add('share screen time');
      add('take a screenshot');
    }
    if (t.contains('вод') || t.contains('water')) {
      add('take a photo');
      add('tap to confirm');
    }
    if (ids.isEmpty) {
      return List<String>.from(kChallengeProofOptionIds);
    }
    for (final id in kChallengeProofOptionIds) {
      if (ids.contains(id)) continue;
    }
    return ids;
  }

  String _mapApprover(String hint) {
    final h = hint.trim().toLowerCase();
    if (h.contains('friend') ||
        h.contains('друг') ||
        h.contains('friends')) {
      return 'friends';
    }
    return 'brain';
  }

  String _parseStake(String raw) {
    final t = raw.trim().toLowerCase();
    if (t.contains('без') || t.contains('no stake') || t == '0') {
      return '0';
    }
    final digits = RegExp(r'\d+').firstMatch(t);
    return digits?.group(0) ?? '0';
  }

  String _howItWorksText(String languageCode) {
    return _t(
      languageCode,
      ru:
          '**BrAIn** — челленджи с друзьями.\n\n'
          '**+** — создание челленджа (цель, срок, proof, судьи).\n'
          '**Главная** — активные челленджи.\n'
          '**Add proof** — отправить доказательство.\n'
          '**Аура** — ставки и награды в Wallet.\n'
          'Сценарии в чате — без API; свободный диалог — с нейросетью.\n\n'
          'Пошаговое создание — кнопка **Создать челлендж**.',
      en:
          '**BrAIn** — challenges with friends.\n\n'
          '**+** — create a challenge (goal, deadline, proof, judges).\n'
          '**Home** — active challenges.\n'
          '**Add proof** — submit evidence.\n'
          '**Aura** — stakes and rewards in Wallet.\n'
          'Chat scripts use no API; free chat uses the model.\n\n'
          'Step-by-step setup — **Create challenge** chip.',
    );
  }

  String _t(
    String languageCode, {
    required String ru,
    required String en,
  }) {
    if (languageCode.startsWith('ru')) return ru;
    return en;
  }
}
