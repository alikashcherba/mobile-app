import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brian_app/app_auth.dart';
/// Пользователи: демо-данные до входа; после входа Firebase — один реальный профиль в [list].
class UsersData {
  UsersData._();

  static const String currentUserName = 'Erratum';

  static final List<Map<String, dynamic>> _demoList = [
    {
      'name': currentUserName,
      'avatarColor': 0xFF38ADF5,
      'lastMessage': '',
      'unread': 0,
      'score': 1250,
      'challenges': 15,
      'ratingRank': 42,
      'successCompleted': 8,
      'successTotal': 12,
      'isYou': true,
    },
    {
      'name': 'DarkNinja',
      'lastMessage': 'Lets go for another one?',
      'unread': 2,
      'avatarColor': 0xFFFF6B6B,
      'score': 1180,
      'challenges': 12,
      'isYou': false
    },
    {
      'name': 'StudyPro',
      'lastMessage': 'I finished the book challenge!',
      'unread': 0,
      'avatarColor': 0xFF4ECDC4,
      'score': 1100,
      'challenges': 10,
      'isYou': false
    },
    {
      'name': 'GhostHunter',
      'lastMessage': 'Ready for the next bet?',
      'unread': 1,
      'avatarColor': 0xFF95E1D3,
      'score': 980,
      'challenges': 8,
      'isYou': false
    },
    {
      'name': 'ChampX',
      'lastMessage': 'Nice streak bro',
      'unread': 0,
      'avatarColor': 0xFFF38181,
      'score': 920,
      'challenges': 7,
      'isYou': false
    },
    {
      'name': 'NightOwl',
      'lastMessage': 'Can you judge my challenge?',
      'unread': 3,
      'avatarColor': 0xFFAA96DA,
      'score': 870,
      'challenges': 6,
      'isYou': false
    },
    {
      'name': 'BrainStorm',
      'lastMessage': 'lol you lost that one',
      'unread': 0,
      'avatarColor': 0xFFFCBAD3,
      'score': 810,
      'challenges': 6,
      'isYou': false
    },
    {
      'name': 'ZenMaster',
      'lastMessage': '🧘 day 14 done',
      'unread': 0,
      'avatarColor': 0xFFA8D8EA,
      'score': 760,
      'challenges': 5,
      'isYou': false
    },
    {
      'name': 'CodeMonkey',
      'lastMessage': 'pushed 3 commits today',
      'unread': 1,
      'avatarColor': 0xFFFFEAA7,
      'score': 710,
      'challenges': 5,
      'isYou': false
    },
    {
      'name': 'IronWill',
      'lastMessage': 'gym at 6am tomorrow?',
      'unread': 0,
      'avatarColor': 0xFFDDA0DD,
      'score': 650,
      'challenges': 4,
      'isYou': false
    },
    {
      'name': 'SkyWalker',
      'lastMessage': 'how do i create a challenge?',
      'unread': 1,
      'avatarColor': 0xFF98D8C8,
      'score': 600,
      'challenges': 4,
      'isYou': false
    },
    {
      'name': 'PixelDust',
      'lastMessage': 'check my new avatar',
      'unread': 0,
      'avatarColor': 0xFFF7DC6F,
      'score': 540,
      'challenges': 3,
      'isYou': false
    },
    {
      'name': 'FlashByte',
      'lastMessage': 'speed coding challenge?',
      'unread': 0,
      'avatarColor': 0xFFBB8FCE,
      'score': 490,
      'challenges': 3,
      'isYou': false
    },
    {
      'name': 'LunarTick',
      'lastMessage': 'i want a rematch',
      'unread': 2,
      'avatarColor': 0xFF85C1E9,
      'score': 430,
      'challenges': 2,
      'isYou': false
    },
    {
      'name': 'NovaBlaze',
      'lastMessage': '🔥🔥🔥',
      'unread': 0,
      'avatarColor': 0xFFF8B500,
      'score': 380,
      'challenges': 2,
      'isYou': false
    },
    {
      'name': 'EchoVibe',
      'lastMessage': 'sent you a challenge invite',
      'unread': 1,
      'avatarColor': 0xFF00CED1,
      'score': 340,
      'challenges': 2,
      'isYou': false
    },
    {
      'name': 'FrostBite',
      'lastMessage': 'cold shower streak day 5',
      'unread': 0,
      'avatarColor': 0xFFE0BBE4,
      'score': 300,
      'challenges': 1,
      'isYou': false
    },
    {
      'name': 'ThunderClap',
      'lastMessage': 'bro that was close',
      'unread': 0,
      'avatarColor': 0xFF957DAD,
      'score': 260,
      'challenges': 1,
      'isYou': false
    },
    {
      'name': 'CyberPunk',
      'lastMessage': 'new challenge idea: no socials',
      'unread': 1,
      'avatarColor': 0xFFDDA0DD,
      'score': 220,
      'challenges': 1,
      'isYou': false
    },
    {
      'name': 'MoonRise',
      'lastMessage': 'gg on the reading challenge',
      'unread': 0,
      'avatarColor': 0xFFF0E68C,
      'score': 180,
      'challenges': 1,
      'isYou': false
    },
    {
      'name': 'SolarFlare',
      'lastMessage': 'who judges our bet?',
      'unread': 0,
      'avatarColor': 0xFFFF7A5C,
      'score': 140,
      'challenges': 1,
      'isYou': false
    },
  ];

  static final List<Map<String, dynamic>> _liveList = <Map<String, dynamic>>[];
  static bool _isLive = false;
  static String? _lastSyncedUid;

  /// Только этот email видит переключатель «мок-данные» в профиле.
  static const String mockDataToggleAllowedEmail = 'ooo.vsenep@gmail.com';

  static bool _devMockDataEnabled = false;

  static String _devMockPrefKey(String uid) => 'dev_mock_data_$uid';

  static bool _emailAllowsMockToggle(String? email) {
    final e = email?.trim().toLowerCase();
    return e != null && e == mockDataToggleAllowedEmail;
  }

  /// Показывать ли в профиле переключатель мок-данных (вошли в Firebase и почта совпала).
  static bool get canShowMockDataToggle {
    final u = FirebaseAuth.instance.currentUser;
    return _isLive && _emailAllowsMockToggle(u?.email);
  }

  /// Включён ли режим показа демо-данных при живой сессии (только для [mockDataToggleAllowedEmail]).
  static bool get devMockDataPresentationEnabled =>
      _isLive && _devMockDataEnabled && _emailAllowsMockToggle(FirebaseAuth.instance.currentUser?.email);

  static Future<void> setDevMockDataPresentationEnabled(bool enabled) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null || !_emailAllowsMockToggle(u.email)) return;
    _devMockDataEnabled = enabled;
    final p = await SharedPreferences.getInstance();
    await p.setBool(_devMockPrefKey(u.uid), enabled);
    _bumpProfileUi();
  }

  static Future<void> _loadDevMockPref(User user) async {
    if (!_emailAllowsMockToggle(user.email)) {
      _devMockDataEnabled = false;
      _bumpProfileUi();
      return;
    }
    final p = await SharedPreferences.getInstance();
    _devMockDataEnabled = p.getBool(_devMockPrefKey(user.uid)) ?? false;
    _bumpProfileUi();
  }

  /// Сдвиг счётчика пересобирает [MaterialApp.builder] и экраны, завязанные на [UsersData].
  static final ValueNotifier<int> userProfileUiRevision = ValueNotifier<int>(0);

  /// Анимация списания ауры в чипе баланса (from → to).
  static final ValueNotifier<AuraBalanceRollRequest?> auraBalanceRollRequest =
      ValueNotifier<AuraBalanceRollRequest?>(null);

  static void playAuraBalanceRoll(
    int from,
    int to, {
    AuraBalanceRollDirection direction = AuraBalanceRollDirection.debit,
  }) {
    if (from == to) return;
    auraBalanceRollRequest.value = AuraBalanceRollRequest(
      from: from,
      to: to,
      direction: direction,
    );
  }

  static void _bumpProfileUi() {
    userProfileUiRevision.value++;
  }

  /// Один ведущий `#`; если пользователь ввёл `#foo`, не удваиваем.
  static String formatTagForDisplay(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return '#------';
    final body = t.startsWith('#') ? t.substring(1).trim() : t;
    if (body.isEmpty) return '#------';
    return '#$body';
  }

  /// true — вошли через Firebase и не включён режим мок-данных для dev-почты.
  static bool get isLiveSession => _isLive && !devMockDataPresentationEnabled;

  /// Синхронизация с Firebase ([main] StreamBuilder). Не трогает [_liveList], если UID тот же —
  /// иначе сбросили бы добавленных в сессии друзей.
  static void syncWithFirebase(User? user) {
    if (user == null) {
      _lastSyncedUid = null;
      _isLive = false;
      _devMockDataEnabled = false;
      _liveList.clear();
      return;
    }
    if (_lastSyncedUid == user.uid && _isLive) {
      unawaited(applyStoredProfileTagIfAny(user.uid));
      return;
    }
    _lastSyncedUid = user.uid;
    _isLive = true;
    _liveList
      ..clear()
      ..add(_profileMapFromFirebaseUser(user));
    unawaited(applyStoredProfileTagIfAny(user.uid));
    unawaited(_loadDevMockPref(user));
  }

  static const int welcomeAuraBonus = 10;

  /// Обновляет поля текущего пользователя в памяти (после Firestore).
  static void patchCurrentUserFields(Map<String, dynamic> fields) {
    if (!_isLive) return;
    final i = _liveList.indexWhere((u) => u['isYou'] == true);
    if (i < 0) return;
    final m = Map<String, dynamic>.from(_liveList[i])..addAll(fields);
    _liveList[i] = m;
    _bumpProfileUi();
  }

  /// После [User.updateDisplayName] / reload — обновить имя в [\_liveList] без сброса «друзей».
  static void updateCurrentUserFromAuth(User user) {
    if (!_isLive) return;
    final i = _liveList.indexWhere((u) => u['isYou'] == true);
    if (i < 0) return;
    _liveList[i] = _profileMapFromFirebaseUser(user);
    _bumpProfileUi();
  }

  /// Подставить тег из [AppAuthPrefs] после старта или онбординга.
  static Future<void> applyStoredProfileTagIfAny(String uid) async {
    if (!_isLive) return;
    final raw = await AppAuthPrefs.getProfileTag(uid);
    if (raw == null || raw.trim().isEmpty) return;
    final i = _liveList.indexWhere((u) => u['isYou'] == true);
    if (i < 0) return;
    final m = Map<String, dynamic>.from(_liveList[i]);
    m['tag'] = formatTagForDisplay(raw);
    _liveList[i] = m;
    _bumpProfileUi();
  }

  static Map<String, dynamic> _profileMapFromFirebaseUser(User user) {
    final email = user.email?.trim();
    final dn = user.displayName?.trim();
    final name = (dn != null && dn.isNotEmpty)
        ? dn
        : (email != null && email.contains('@'))
            ? email.split('@').first
            : 'Player';

    return {
      'name': name,
      'avatarColor': _colorFromUid(user.uid),
      'photoUrl': user.photoURL,
      'tag': tagFromUid(user.uid),
      'lastMessage': '',
      'unread': 0,
      'score': 0,
      'challenges': 0,
      'ratingRank': 1,
      'successCompleted': 0,
      'successTotal': 0,
      'isYou': true,
      'uid': user.uid,
    };
  }

  static String tagFromUid(String uid) {
    final h = uid.hashCode.abs() % 0x1000000;
    return '#${h.toRadixString(16).padLeft(6, '0')}';
  }

  static int _colorFromUid(String uid) {
    var h = 0;
    for (final code in uid.codeUnits) {
      h = (h * 31 + code) & 0xFFFFFF;
    }
    return 0xFF000000 | h;
  }

  static List<Map<String, dynamic>> get list =>
      isLiveSession ? _liveList : _demoList;

  static Map<String, dynamic> get currentUser =>
      list.firstWhere((u) => u['isYou'] == true, orElse: () => list.first);

  /// Слияние карточки судьи с актуальным профилем «я» (ник, фото, цвет), если слот — текущий пользователь.
  /// Сопоставление по [uid] / [isYou], затем по совпадению [name] с записью из [list].
  static Map<String, dynamic> mergeJudgeWithLiveProfile(
      Map<String, dynamic> judge) {
    final me = currentUser;
    final myUid = me['uid'] as String?;
    final jUid = judge['uid'] as String?;
    if (judge['isYou'] == true ||
        (myUid != null && jUid != null && jUid == myUid)) {
      return {...judge, ...me};
    }
    final name = judge['name'];
    if (name is String) {
      for (final u in list) {
        if (u['name'] == name) {
          return {...u, ...judge};
        }
      }
    }
    return judge;
  }

  /// Имя для верхней панели и профиля.
  static String get currentDisplayName =>
      (currentUser['name'] as String?) ?? currentUserName;

  /// URL аватара: сначала из [User.photoURL] (актуально после Google/Apple), иначе из кэша профиля.
  static String? get currentPhotoUrl {
    final u = FirebaseAuth.instance.currentUser;
    final fromAuth = u?.photoURL?.trim();
    if (fromAuth != null && fromAuth.isNotEmpty) return fromAuth;
    final fromMap = (currentUser['photoUrl'] as String?)?.trim();
    if (fromMap != null && fromMap.isNotEmpty) return fromMap;
    return null;
  }

  /// Игровой баланс ауры (Firestore `users.auraBalance` или демо 145).
  static int get auraBalance {
    if (!isLiveSession) return 145;
    final v = currentUser['auraBalance'];
    if (v is int) return v.clamp(0, 1 << 30);
    if (v is num) return v.toInt().clamp(0, 1 << 30);
    return 0;
  }

  /// GhostPro — без дневных лимитов на чат, челленджи и BrAIn-аппрув.
  static bool get isGhostPro {
    if (!isLiveSession) return true;
    final tier = currentUser['planTier']?.toString().trim().toLowerCase();
    return tier == 'pro';
  }

  static int get currentSouls {
    final s = currentUser['score'];
    if (s is int) return s;
    if (s is num) return s.toInt();
    return 0;
  }

  static List<Map<String, dynamic>> get sortedByScore {
    final copy = List<Map<String, dynamic>>.from(list);
    copy.sort((a, b) {
      final sa = (a['score'] as num?)?.toInt() ?? 0;
      final sb = (b['score'] as num?)?.toInt() ?? 0;
      return sb.compareTo(sa);
    });
    return copy;
  }

  static List<Map<String, dynamic>> get friends {
    return list.where((u) => u['isYou'] != true).toList();
  }

  static Color avatarColor(Map<String, dynamic> user) {
    final c = user['avatarColor'];
    if (c is int) return Color(c);
    return const Color(0xFF8B45F5);
  }
}

/// Направление изменения баланса в анимации чипа ауры.
enum AuraBalanceRollDirection {
  /// Списание ставки — красный на время анимации.
  debit,

  /// Возврат ставки — зелёный на время анимации.
  credit,
}

/// Запрос анимации баланса ауры в шапке.
class AuraBalanceRollRequest {
  const AuraBalanceRollRequest({
    required this.from,
    required this.to,
    this.direction = AuraBalanceRollDirection.debit,
  });

  final int from;
  final int to;
  final AuraBalanceRollDirection direction;
}
