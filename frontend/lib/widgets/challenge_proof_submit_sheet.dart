import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:brian_app/config/api_config.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/services/brain_ai_service.dart';
import 'package:brian_app/services/challenge_service.dart';
import 'package:brian_app/services/usage_limit_service.dart';
import 'package:brian_app/utils/usage_limit_messages.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/challenge_proof_labels.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/widgets/expand_page_route.dart';

/// Открывает попап загрузки proof в зависимости от [challenge]['proof'].
Future<bool?> openChallengeProofSubmitPage(
  BuildContext context,
  Map<String, dynamic> challenge,
) {
  final l10n = AppLocalizations.of(context);
  final proofId = normalizeProofId(challenge['proof'] as String?);
  final title = proofOptionLabel(l10n, proofId);

  return openExpandPage<bool>(
    context,
    title: title,
    scrollable: true,
    child: ChallengeProofSubmitContent(
      challenge: challenge,
      proofId: proofId,
    ),
  );
}

class ChallengeProofSubmitContent extends StatefulWidget {
  const ChallengeProofSubmitContent({
    super.key,
    required this.challenge,
    required this.proofId,
  });

  final Map<String, dynamic> challenge;
  final String proofId;

  @override
  State<ChallengeProofSubmitContent> createState() =>
      _ChallengeProofSubmitContentState();
}

class _ChallengeProofSubmitContentState extends State<ChallengeProofSubmitContent> {
  final _noteController = TextEditingController();
  final _numberController = TextEditingController();
  final _picker = ImagePicker();

  String? _mediaPath;
  bool _isVideo = false;
  bool _submitting = false;
  String? _resultMessage;
  bool? _accepted;

  bool get _isRu =>
      Localizations.localeOf(context).languageCode.startsWith('ru');

  @override
  void dispose() {
    _noteController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  bool get _usesVisionImage =>
      BrainAiService.proofTypeUsesVision(widget.proofId) && !_isVideo;

  bool get _canSubmit {
    if (_submitting) return false;
    switch (widget.proofId) {
      case 'take a photo':
      case 'take a screenshot':
        return _mediaPath != null;
      case 'record a video':
        return _mediaPath != null;
      case 'check in at location':
        return _noteController.text.trim().isNotEmpty;
      case 'share screen time':
      case 'step count':
        final n = int.tryParse(_numberController.text.trim());
        return n != null && n > 0;
      case 'tap to confirm':
        return true;
      case 'voice note':
        return _noteController.text.trim().isNotEmpty;
      default:
        return _noteController.text.trim().isNotEmpty;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final x = await _picker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1280,
      maxHeight: 1280,
    );
    if (x == null || !mounted) return;
    setState(() {
      _mediaPath = x.path;
      _isVideo = false;
      _resultMessage = null;
      _accepted = null;
    });
  }

  Future<void> _pickVideo() async {
    final x = await _picker.pickVideo(source: ImageSource.camera);
    if (x == null || !mounted) return;
    setState(() {
      _mediaPath = x.path;
      _isVideo = true;
      _resultMessage = null;
      _accepted = null;
    });
  }

  String? get _visionImagePath =>
      _usesVisionImage && _mediaPath != null ? _mediaPath : null;

  String _buildPayloadSummary() {
    final buf = StringBuffer();
    buf.writeln('Proof type: ${widget.proofId}');
    switch (widget.proofId) {
      case 'take a photo':
      case 'take a screenshot':
        buf.writeln('Attachment: image for visual verification');
        break;
      case 'record a video':
        buf.writeln('Attachment: video (not visually analyzed yet)');
        break;
      case 'check in at location':
        buf.writeln('Location: ${_noteController.text.trim()}');
        break;
      case 'share screen time':
        buf.writeln('Screen time minutes: ${_numberController.text.trim()}');
        break;
      case 'step count':
        buf.writeln('Steps: ${_numberController.text.trim()}');
        break;
      case 'tap to confirm':
        buf.writeln('User tapped to confirm completion.');
        break;
      case 'voice note':
        buf.writeln('Voice note text: ${_noteController.text.trim()}');
        break;
    }
    final note = _noteController.text.trim();
    if (note.isNotEmpty &&
        widget.proofId != 'voice note' &&
        widget.proofId != 'check in at location') {
      buf.writeln('Note: $note');
    }
    return buf.toString();
  }

  Map<String, dynamic> _buildPayload() {
    return <String, dynamic>{
      'proofType': widget.proofId,
      if (_mediaPath != null) 'mediaPath': _mediaPath,
      if (_mediaPath != null) 'isVideo': _isVideo,
      if (_noteController.text.trim().isNotEmpty)
        'note': _noteController.text.trim(),
      if (_numberController.text.trim().isNotEmpty)
        'value': _numberController.text.trim(),
    };
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    HapticService.instance.selectionClick();
    setState(() {
      _submitting = true;
      _resultMessage = null;
      _accepted = null;
    });

    ProofValidationResult validation;
    final approvedBy = (widget.challenge['approvedBy'] as String?)?.trim() ?? '';
    final usesBrainApproval = approvedBy == 'brain';

    if (usesBrainApproval) {
      try {
        await UsageLimitService.instance.consume(UsageLimitKind.aiApproval);
      } on UsageLimitExceeded catch (e) {
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _accepted = false;
          _resultMessage = usageLimitExceededMessage(
            AppLocalizations.of(context),
            e.kind,
            e.result,
          );
        });
        return;
      }
    }

    if (!ApiConfig.hasDeepSeekKey) {
      validation = ProofValidationResult(
        accepted: false,
        reason: _isRu
            ? 'Нет ключа DeepSeek — проверка недоступна.'
            : 'DeepSeek API key missing.',
      );
    } else {
      try {
        validation = await BrainAiService.instance.validateProofSubmission(
          challenge: widget.challenge,
          proofType: widget.proofId,
          payloadSummary: _buildPayloadSummary(),
          imagePath: _visionImagePath,
          languageCode: Localizations.localeOf(context).languageCode,
        );
      } catch (e, st) {
        debugPrint('Proof validation failed: $e\n$st');
        validation = ProofValidationResult(
          accepted: false,
          reason: _isRu
              ? 'BrAIn не смог проверить. Проверь интернет и ключ API.'
              : 'BrAIn could not verify. Check network and API key.',
        );
      }
    }

    final payload = _buildPayload();
    final challengeId = widget.challenge['id'] as String?;

    if (validation.accepted) {
      if (challengeId != null && challengeId.isNotEmpty) {
        try {
          await ChallengeService.instance.submitProof(
            challengeId: challengeId,
            proofType: widget.proofId,
            payload: payload,
            accepted: true,
            aiReason: validation.reason,
            confidence: validation.confidence,
          );
        } catch (_) {}
      }
      ChallengeService.instance.applyProofToChallengeMap(
        widget.challenge,
        proofType: widget.proofId,
        payload: payload,
        accepted: true,
        aiReason: validation.reason,
      );
    }

    if (!mounted) return;
    setState(() {
      _submitting = false;
      _accepted = validation.accepted;
      _resultMessage = validation.accepted
          ? (_isRu ? 'Доказательство принято.' : 'Proof accepted.')
          : (validation.reason.isNotEmpty
              ? validation.reason
              : (_isRu
                  ? 'Доказательство не подходит.'
                  : 'Proof does not match.'));
    });

    if (validation.accepted) {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _challengeGoalCard(c),
        SizedBox(height: 14.h(context)),
        _buildProofBody(c),
        if (_usesVisionImage) ...[
          SizedBox(height: 10.h(context)),
          _visionHint(c),
        ],
        if (_resultMessage != null) ...[
          SizedBox(height: 14.h(context)),
          _resultBanner(c),
        ],
        SizedBox(height: 16.h(context)),
        _submitButton(c),
        SizedBox(height: bottomInset + 8),
      ],
    );
  }

  Widget _challengeGoalCard(AppColors c) {
    final title = (widget.challenge['title'] as String?)?.trim() ?? '';
    final l10n = AppLocalizations.of(context);
    final proofLabel = proofOptionLabel(l10n, widget.proofId);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.fillSubtle,
        borderRadius: AppTokens.borderRadius16,
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isRu ? 'Цель' : 'Goal',
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 12.sp(context),
              fontWeight: FontWeight.w600,
              color: c.textHint,
            ),
          ),
          SizedBox(height: 4.h(context)),
          Text(
            title.isEmpty ? (_isRu ? 'Челлендж' : 'Challenge') : title,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 16.sp(context),
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          SizedBox(height: 10.h(context)),
          Text(
            _isRu ? 'Тип proof' : 'Proof type',
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 12.sp(context),
              fontWeight: FontWeight.w600,
              color: c.textHint,
            ),
          ),
          SizedBox(height: 2.h(context)),
          Text(
            proofLabel,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 14.sp(context),
              fontWeight: FontWeight.w600,
              color: c.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _visionHint(AppColors c) {
    return Text(
      _isRu
          ? 'BrAIn прочитает текст на скриншоте и сверит его с целью челленджа.'
          : 'BrAIn reads text on your screenshot and checks it against the challenge goal.',
      style: TextStyle(
        fontFamily: 'Moscow Sans',
        fontSize: 13.sp(context),
        color: c.textSecondary,
      ),
    );
  }

  Widget _resultBanner(AppColors c) {
    final ok = _accepted == true;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (ok ? Colors.green : Colors.red).withValues(alpha: 0.12),
        borderRadius: AppTokens.borderRadius12,
        border: Border.all(
          color: (ok ? Colors.green : Colors.red).withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.check_circle_outline : Icons.cancel_outlined,
            size: 20,
            color: ok ? Colors.green.shade700 : Colors.red.shade700,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _resultMessage!,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 14.sp(context),
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _submitButton(AppColors c) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: BouncyInkWell(
        borderRadius: AppTokens.buttonBorderRadius,
        materialColor:
            _canSubmit ? c.primary : c.primary.withValues(alpha: 0.4),
        onTap: () {
          if (!_canSubmit) return;
          unawaited(_submit());
        },
        child: Center(
          child: _submitting
              ? SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.onPrimary,
                  ),
                )
              : Text(
                  _isRu ? 'Отправить на проверку' : 'Submit for review',
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontSize: 16.sp(context),
                    fontWeight: FontWeight.w700,
                    color: c.onPrimary,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildProofBody(AppColors c) {
    switch (widget.proofId) {
      case 'take a photo':
        return _mediaProofBody(
          c,
          pickLabel: _isRu ? 'Сделать фото' : 'Take photo',
          onPick: () => _pickImage(ImageSource.camera),
        );
      case 'take a screenshot':
        return _mediaProofBody(
          c,
          pickLabel: _isRu ? 'Выбрать скриншот' : 'Pick screenshot',
          onPick: () => _pickImage(ImageSource.gallery),
        );
      case 'record a video':
        return _mediaProofBody(
          c,
          pickLabel: _isRu ? 'Записать видео' : 'Record video',
          onPick: _pickVideo,
          isVideo: true,
        );
      case 'check in at location':
        return _textProofBody(
          c,
          hint: _isRu
              ? 'Где ты сейчас? (адрес или место)'
              : 'Where are you? (place)',
          controller: _noteController,
          maxLines: 3,
        );
      case 'share screen time':
        return _numberProofBody(
          c,
          hint: _isRu ? 'Минут в телефоне сегодня' : 'Screen time (minutes)',
        );
      case 'step count':
        return _numberProofBody(
          c,
          hint: _isRu ? 'Количество шагов' : 'Step count',
        );
      case 'tap to confirm':
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.fillSubtle,
            borderRadius: AppTokens.borderRadius16,
          ),
          child: Text(
            _isRu
                ? 'Нажми «Отправить», если выполнил задание сегодня.'
                : 'Tap Submit if you completed the task today.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 15.sp(context),
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
        );
      case 'voice note':
        return _textProofBody(
          c,
          hint: _isRu
              ? 'Кратко опиши голосом / текстом, что сделал'
              : 'Describe what you did (voice transcript)',
          controller: _noteController,
          maxLines: 5,
        );
      default:
        return _textProofBody(
          c,
          hint: _isRu ? 'Комментарий к proof' : 'Proof comment',
          controller: _noteController,
        );
    }
  }

  Widget _mediaProofBody(
    AppColors c, {
    required String pickLabel,
    required VoidCallback onPick,
    bool isVideo = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _mediaPreview(c, isVideo: isVideo),
        SizedBox(height: 12.h(context)),
        _outlineButton(
          c,
          label: pickLabel,
          onTap: onPick,
          filled: _mediaPath == null,
        ),
        if (_mediaPath != null) ...[
          SizedBox(height: 8.h(context)),
          Center(
            child: TextButton(
              onPressed: () {
                HapticService.instance.selectionClick();
                setState(() {
                  _mediaPath = null;
                  _isVideo = false;
                  _resultMessage = null;
                  _accepted = null;
                });
              },
              child: Text(
                _isRu ? 'Убрать файл' : 'Remove file',
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontSize: 14.sp(context),
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
            ),
          ),
        ],
        if (!isVideo &&
            widget.proofId != 'take a photo' &&
            widget.proofId != 'take a screenshot') ...[
          SizedBox(height: 12.h(context)),
          _optionalNoteField(c),
        ],
      ],
    );
  }

  Widget _mediaPreview(AppColors c, {required bool isVideo}) {
    const maxPreviewHeight = 200.0;

    if (!kIsWeb &&
        _mediaPath != null &&
        !isVideo &&
        File(_mediaPath!).existsSync()) {
      return ClipRRect(
        borderRadius: AppTokens.borderRadius16,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: maxPreviewHeight),
          child: Image.file(
            File(_mediaPath!),
            fit: BoxFit.cover,
            width: double.infinity,
          ),
        ),
      );
    }

    if (_mediaPath != null && isVideo) {
      return Container(
        height: 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.fillSubtle,
          borderRadius: AppTokens.borderRadius16,
          border: Border.all(color: c.borderSubtle),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.videocam_outlined, color: c.primary),
            const SizedBox(width: 8),
            Text(
              _isRu ? 'Видео выбрано' : 'Video selected',
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 140,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.fillSubtle,
        borderRadius: AppTokens.borderRadius16,
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isVideo ? Icons.videocam_outlined : Icons.add_photo_alternate_outlined,
            size: 40,
            color: c.textHint,
          ),
          const SizedBox(height: 8),
          Text(
            _isRu ? 'Прикрепи файл' : 'Attach file',
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 14.sp(context),
              color: c.textHint,
            ),
          ),
        ],
      ),
    );
  }

  Widget _textProofBody(
    AppColors c, {
    required String hint,
    required TextEditingController controller,
    int maxLines = 2,
  }) {
    return _styledField(
      c,
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        onChanged: (_) => setState(() {}),
        style: TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: 15.sp(context),
          color: c.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: hint,
          border: InputBorder.none,
          hintStyle: TextStyle(color: c.textHint),
        ),
      ),
    );
  }

  Widget _numberProofBody(AppColors c, {required String hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _styledField(
          c,
          child: TextField(
            controller: _numberController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 18.sp(context),
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: hint,
              border: InputBorder.none,
              hintStyle: TextStyle(color: c.textHint),
            ),
          ),
        ),
        SizedBox(height: 12.h(context)),
        _optionalNoteField(c),
      ],
    );
  }

  Widget _optionalNoteField(AppColors c) {
    if (widget.proofId == 'voice note' ||
        widget.proofId == 'check in at location' ||
        widget.proofId == 'tap to confirm') {
      return const SizedBox.shrink();
    }
    return _styledField(
      c,
      child: TextField(
        controller: _noteController,
        maxLines: 2,
        decoration: InputDecoration(
          hintText: _isRu ? 'Комментарий (необязательно)' : 'Note (optional)',
          border: InputBorder.none,
          hintStyle: TextStyle(color: context.colors.textHint),
        ),
      ),
    );
  }

  Widget _styledField(AppColors c, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: c.fillSubtle,
        borderRadius: AppTokens.inputFieldBorderRadius,
        boxShadow: c.cardShadowWithDepth,
      ),
      child: child,
    );
  }

  Widget _outlineButton(
    AppColors c, {
    required String label,
    required VoidCallback onTap,
    required bool filled,
  }) {
    return SizedBox(
      height: 44,
      width: double.infinity,
      child: BouncyInkWell(
        borderRadius: AppTokens.buttonBorderRadius,
        materialColor: filled ? c.primary : c.fillSubtle,
        onTap: () {
          HapticService.instance.selectionClick();
          onTap();
        },
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 14.sp(context),
              fontWeight: FontWeight.w700,
              color: filled ? c.onPrimary : c.primary,
            ),
          ),
        ),
      ),
    );
  }
}
