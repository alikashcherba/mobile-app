import 'package:flutter/material.dart';

bool _hasApprovedByLine(Map<String, dynamic> challenge) {
  final v = challenge['approvedBy'];
  return v != null && v.toString().trim().isNotEmpty;
}

String _approvedByDisplay(dynamic raw) {
  final s = raw?.toString().trim().toLowerCase() ?? '';
  if (s == 'brain') return 'BrAIn';
  return 'friends';
}

/// Части текста челленджа (склеиваются через запятую, в конце точка).
List<String> challengeNarrativeSegments(Map<String, dynamic> challenge) {
  final title = (challenge['title'] as String?)?.trim() ?? '';
  final challenged = challenge['challenged'];
  final target = challenged is Map && challenged['name'] is String
      ? challenged['name'] as String
      : 'myself';

  final segments = <String>[];

  final lead = StringBuffer('I challenge $target');
  if (title.isNotEmpty) {
    lead.write(' to ');
    lead.write(title);
  }
  segments.add(lead.toString());

  final oneTime = challenge['oneTime'] == true;
  final recurring = challenge['recurring'] == true;
  final every = (challenge['every'] as String?)?.trim();

  if (!oneTime && (recurring || (every != null && every.isNotEmpty))) {
    final ev = (every != null && every.isNotEmpty) ? every : 'day';
    final schedule = StringBuffer('every $ev');
    final allDay = challenge['allDay'] == true;
    final time = (challenge['time'] as String?)?.trim();
    if (allDay) {
      schedule.write(', all day');
    } else if (time != null && time.isNotEmpty) {
      schedule.write(', at $time');
    }
    segments.add(schedule.toString());
  }

  final tillStr = _formatTill(challenge['till']) ?? _formatTill(challenge['deadline']);
  if (tillStr != null) {
    segments.add('till $tillStr');
  }

  final proof = (challenge['proof'] as String?)?.trim();
  if (proof != null && proof.isNotEmpty) {
    segments.add('to prove it I will $proof');
  }

  if (_hasApprovedByLine(challenge)) {
    segments.add(
      'and it will be approved by ${_approvedByDisplay(challenge['approvedBy'])}',
    );
  }

  final stakeRaw = challenge['stake'] ?? challenge['bet'];
  final stake = stakeRaw?.toString().trim();
  if (stake != null && stake.isNotEmpty) {
    segments.add('if I fail, I will lose $stake min of time');
  }

  return segments;
}

/// Текст челленджа одной фразой через запятую (одна точка в конце).
String formatChallengeNarrative(Map<String, dynamic> challenge) {
  final segments = challengeNarrativeSegments(challenge);
  if (segments.isEmpty) return '';
  return '${segments.join(', ')}.';
}

String? _formatTill(dynamic value) {
  if (value is DateTime) {
    return '${value.day}.${value.month}.${value.year}';
  }
  return null;
}

/// Одна строка нарратива: только настраиваемые значения в кавычках и жиром.
List<TextSpan> _line(
  List<TextSpan> parts, {
  required TextStyle punctStyle,
  required bool endsWithComma,
}) {
  return [
    ...parts,
    TextSpan(text: endsWithComma ? ', ' : '.', style: punctStyle),
  ];
}

void _addTpl(List<TextSpan> o, String s, TextStyle t) {
  if (s.isEmpty) return;
  o.add(TextSpan(text: s, style: t));
}

void _addCfg(List<TextSpan> o, String s, TextStyle val) {
  o.add(TextSpan(text: s, style: val));
}

/// Строки для построчного градиента: каждая строка — логический фрагмент с запятой в конце (кроме последней — точка снаружи).
List<List<TextSpan>> buildChallengeNarrativeLines(
  Map<String, dynamic> challenge, {
  required TextStyle templateStyle,
  required TextStyle valueStyle,
}) {
  final title = (challenge['title'] as String?)?.trim() ?? '';
  final challenged = challenge['challenged'];
  final target = challenged is Map && challenged['name'] is String
      ? challenged['name'] as String
      : 'myself';

  final oneTime = challenge['oneTime'] == true;
  final recurring = challenge['recurring'] == true;
  final every = (challenge['every'] as String?)?.trim();
  final tillStr = _formatTill(challenge['till']) ?? _formatTill(challenge['deadline']);
  final proof = (challenge['proof'] as String?)?.trim();
  final stakeRaw = challenge['stake'] ?? challenge['bet'];
  final stake = stakeRaw?.toString().trim();
  final hasApprovedBy = _hasApprovedByLine(challenge);
  final approvedByLabel =
      hasApprovedBy ? _approvedByDisplay(challenge['approvedBy']) : null;

  final tpl = templateStyle;
  final v = valueStyle;

  final lines = <List<TextSpan>>[];

  final first = <TextSpan>[];
  _addTpl(first, 'I challenge ', tpl);
  _addCfg(first, target, v);
  if (title.isNotEmpty) {
    _addTpl(first, ' to ', tpl);
    _addCfg(first, title, v);
  }
  final hasMore = (!oneTime && (recurring || (every != null && every.isNotEmpty))) ||
      tillStr != null ||
      (proof != null && proof.isNotEmpty) ||
      hasApprovedBy ||
      (stake != null && stake.isNotEmpty);
  lines.add(_line(first, punctStyle: tpl, endsWithComma: hasMore));

  if (!oneTime && (recurring || (every != null && every.isNotEmpty))) {
    final ev = (every != null && every.isNotEmpty) ? every : 'day';
    final allDay = challenge['allDay'] == true;
    final time = (challenge['time'] as String?)?.trim();
    final sched = <TextSpan>[];
    _addTpl(sched, 'every ', tpl);
    _addCfg(sched, ev, v);
    if (allDay) {
      _addTpl(sched, ', ', tpl);
      _addCfg(sched, 'all day', v);
    } else if (time != null && time.isNotEmpty) {
      _addTpl(sched, ', at ', tpl);
      _addCfg(sched, time, v);
    }
    final moreAfter = tillStr != null ||
        (proof != null && proof.isNotEmpty) ||
        hasApprovedBy ||
        (stake != null && stake.isNotEmpty);
    lines.add(_line(sched, punctStyle: tpl, endsWithComma: moreAfter));
  }

  if (tillStr != null) {
    final row = <TextSpan>[];
    _addTpl(row, 'till ', tpl);
    _addCfg(row, tillStr, v);
    final moreAfter = (proof != null && proof.isNotEmpty) ||
        hasApprovedBy ||
        (stake != null && stake.isNotEmpty);
    lines.add(_line(row, punctStyle: tpl, endsWithComma: moreAfter));
  }

  if (proof != null && proof.isNotEmpty) {
    final row = <TextSpan>[];
    _addTpl(row, 'to prove it I will ', tpl);
    _addCfg(row, proof, v);
    final moreAfter = hasApprovedBy || (stake != null && stake.isNotEmpty);
    lines.add(_line(row, punctStyle: tpl, endsWithComma: moreAfter));
  }

  if (hasApprovedBy && approvedByLabel != null) {
    final row = <TextSpan>[];
    _addTpl(row, 'and it will be approved by ', tpl);
    _addCfg(row, approvedByLabel, v);
    final moreAfter = stake != null && stake.isNotEmpty;
    lines.add(_line(row, punctStyle: tpl, endsWithComma: moreAfter));
  }

  if (stake != null && stake.isNotEmpty) {
    final row = <TextSpan>[];
    _addTpl(row, 'if I fail, I will lose ', tpl);
    _addCfg(row, '$stake min of time', v);
    lines.add(_line(row, punctStyle: tpl, endsWithComma: false));
  }

  return lines;
}

/// Тело цитаты без внешних «…»; одна связная фраза (переносы только по ширине).
List<TextSpan> buildChallengeNarrativeBodySpans(
  Map<String, dynamic> challenge, {
  required TextStyle templateStyle,
  required TextStyle valueStyle,
}) {
  final lines = buildChallengeNarrativeLines(
    challenge,
    templateStyle: templateStyle,
    valueStyle: valueStyle,
  );
  return lines.expand((e) => e).toList();
}
