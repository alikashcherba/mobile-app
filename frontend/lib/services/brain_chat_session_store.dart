import 'dart:convert';

import 'package:brian_app/models/brain_script_ui.dart';
import 'package:brian_app/services/brain_chat_script_service.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Память и диск: история чата BrAIn не теряется при смене вкладки / пересборке UI.
class BrainChatSessionStore {
  BrainChatSessionStore._();

  static final BrainChatSessionStore instance = BrainChatSessionStore._();

  static String _prefsKey(String uid) => 'brain_chat_session_v1_$uid';

  String? _loadedUid;
  BrainChatSessionSnapshot _snapshot = BrainChatSessionSnapshot.empty();

  BrainChatSessionSnapshot get snapshot => _snapshot;

  bool get hasContent => _snapshot.hasMessages && _snapshot.messages.isNotEmpty;

  Future<void> loadForUser(String? uid) async {
    if (uid == null || uid.isEmpty) {
      _loadedUid = null;
      _snapshot = BrainChatSessionSnapshot.empty();
      return;
    }
    if (_loadedUid == uid && hasContent) return;

    _loadedUid = uid;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey(uid));
    if (raw == null || raw.isEmpty) {
      _snapshot = BrainChatSessionSnapshot.empty();
      return;
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _snapshot = BrainChatSessionSnapshot.fromJson(map);
    } catch (_) {
      _snapshot = BrainChatSessionSnapshot.empty();
    }
  }

  void apply(BrainChatSessionSnapshot data) {
    _snapshot = data;
  }

  Future<void> saveForUser(String? uid) async {
    if (uid == null || uid.isEmpty) return;
    _loadedUid = uid;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey(uid), jsonEncode(_snapshot.toJson()));
  }

  Future<void> clearForUser(String? uid) async {
    _snapshot = BrainChatSessionSnapshot.empty();
    if (uid == null || uid.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey(uid));
    _loadedUid = uid;
  }
}

class BrainChatSessionSnapshot {
  const BrainChatSessionSnapshot({
    required this.messages,
    required this.hasMessages,
    this.activeScript,
    this.scriptAnswersBackup = const <String, String>{},
    this.scriptChips,
    this.aiHistory = const <Map<String, String>>[],
  });

  final List<Map<String, dynamic>> messages;
  final bool hasMessages;
  final BrainChatScriptState? activeScript;
  final Map<String, String> scriptAnswersBackup;
  final List<BrainChipOption>? scriptChips;
  final List<Map<String, String>> aiHistory;

  static BrainChatSessionSnapshot empty() => const BrainChatSessionSnapshot(
        messages: <Map<String, dynamic>>[],
        hasMessages: false,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'hasMessages': hasMessages,
        'messages': messages.map(_encodeMessage).toList(),
        if (activeScript != null) 'activeScript': activeScript!.toJson(),
        'scriptAnswersBackup': scriptAnswersBackup,
        if (scriptChips != null)
          'scriptChips': scriptChips!.map(_chipToJson).toList(),
        'aiHistory': aiHistory,
      };

  static BrainChatSessionSnapshot fromJson(Map<String, dynamic> json) {
    final msgsRaw = json['messages'];
    final messages = <Map<String, dynamic>>[];
    if (msgsRaw is List) {
      for (final e in msgsRaw) {
        if (e is Map) {
          messages.add(_decodeMessage(Map<dynamic, dynamic>.from(e)));
        }
      }
    }

    BrainChatScriptState? script;
    final scriptRaw = json['activeScript'];
    if (scriptRaw is Map) {
      script = BrainChatScriptState.fromJson(
        Map<dynamic, dynamic>.from(scriptRaw),
      );
    }

    final backupRaw = json['scriptAnswersBackup'];
    final backup = <String, String>{};
    if (backupRaw is Map) {
      backupRaw.forEach((k, v) => backup['$k'] = v?.toString() ?? '');
    }

    List<BrainChipOption>? chips;
    final chipsRaw = json['scriptChips'];
    if (chipsRaw is List) {
      chips = chipsRaw
          .whereType<Map>()
          .map((m) => _chipFromJson(Map<dynamic, dynamic>.from(m)))
          .toList();
    }

    final histRaw = json['aiHistory'];
    final aiHistory = <Map<String, String>>[];
    if (histRaw is List) {
      for (final e in histRaw) {
        if (e is Map) {
          aiHistory.add(
            e.map((k, v) => MapEntry(k.toString(), v?.toString() ?? '')),
          );
        }
      }
    }

    return BrainChatSessionSnapshot(
      messages: messages,
      hasMessages: json['hasMessages'] == true || messages.isNotEmpty,
      activeScript: script,
      scriptAnswersBackup: backup,
      scriptChips: chips,
      aiHistory: aiHistory,
    );
  }
}

Map<String, dynamic> _encodeMessage(Map<String, dynamic> m) {
  final out = <String, dynamic>{};
  m.forEach((key, value) {
    if (value is DateTime) {
      out[key] = value.toIso8601String();
    } else if (key == 'challengePreview' && value is Map) {
      out[key] = _encodeMap(value);
    } else if (key == 'phraseActions' && value is Map) {
      out[key] = value.map((k, v) => MapEntry('$k', v));
    } else if (key == 'scriptState' && value is Map) {
      out[key] = value;
    } else {
      out[key] = value;
    }
  });
  return out;
}

Map<String, dynamic> _decodeMessage(Map<dynamic, dynamic> m) {
  final out = <String, dynamic>{};
  m.forEach((key, value) {
    final k = key.toString();
    if (k == 'sentAt' && value is String) {
      out[k] = DateTime.tryParse(value) ?? DateTime.now();
    } else if (k == 'challengePreview' && value is Map) {
      out[k] = _decodeMap(Map<dynamic, dynamic>.from(value));
    } else if (k == 'phraseActions' && value is Map) {
      out[k] = value.map((a, b) => MapEntry(a.toString(), b.toString()));
    } else if (k == 'scriptState' && value is Map) {
      out[k] = value.map((a, b) => MapEntry(a.toString(), b));
    } else {
      out[k] = value;
    }
  });
  return out;
}

Map<String, dynamic> _encodeMap(Map<dynamic, dynamic> m) {
  final out = <String, dynamic>{};
  m.forEach((k, v) {
    if (v is DateTime) {
      out['$k'] = v.toIso8601String();
    } else if (v is Map) {
      out['$k'] = _encodeMap(v);
    } else {
      out['$k'] = v;
    }
  });
  return out;
}

Map<String, dynamic> _decodeMap(Map<dynamic, dynamic> m) {
  final out = <String, dynamic>{};
  m.forEach((k, v) {
    final key = k.toString();
    if (v is String &&
        (key == 'till' ||
            key == 'deadline' ||
            key == 'date' ||
            key == 'createdAtDate')) {
      final parsed = DateTime.tryParse(v);
      out[key] = parsed ?? v;
    } else if (v is Map) {
      out[key] = _decodeMap(v);
    } else {
      out[key] = v;
    }
  });
  return out;
}

Map<String, dynamic> _chipToJson(BrainChipOption c) => <String, dynamic>{
      'label': c.label,
      'sendValue': c.sendValue,
      'fullWidth': c.fullWidth,
      if (c.backgroundColor != null) 'backgroundColor': c.backgroundColor!.toARGB32(),
      if (c.labelColor != null) 'labelColor': c.labelColor!.toARGB32(),
    };

BrainChipOption _chipFromJson(Map<dynamic, dynamic> m) {
  Color? bg;
  Color? fg;
  final bgRaw = m['backgroundColor'];
  final fgRaw = m['labelColor'];
  if (bgRaw is int) bg = Color(bgRaw);
  if (fgRaw is int) fg = Color(fgRaw);
  return BrainChipOption(
    label: '${m['label'] ?? ''}',
    sendValue: '${m['sendValue'] ?? ''}',
    fullWidth: m['fullWidth'] == true,
    backgroundColor: bg,
    labelColor: fg,
  );
}
