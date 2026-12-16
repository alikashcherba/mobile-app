import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brian_app/config/usage_limits.dart';
import 'package:brian_app/data/users_data.dart';

enum UsageLimitKind {
  chatMessage,
  challengeCreate,
  aiApproval,
}

class UsageLimitResult {
  const UsageLimitResult({
    required this.allowed,
    required this.used,
    required this.limit,
    this.unlimited = false,
  });

  final bool allowed;
  final int used;
  final int limit;
  final bool unlimited;

  int get remaining => unlimited ? limit : (limit - used).clamp(0, limit);

  static const UsageLimitResult unlimitedResult = UsageLimitResult(
    allowed: true,
    used: 0,
    limit: 1 << 30,
    unlimited: true,
  );
}

class UsageLimitExceeded implements Exception {
  UsageLimitExceeded(this.kind, this.result);

  final UsageLimitKind kind;
  final UsageLimitResult result;
}

/// Учёт дневных лимитов в `users/{uid}.usageDaily` (сброс по локальной дате).
class UsageLimitService {
  UsageLimitService._({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static final UsageLimitService instance = UsageLimitService._();

  final FirebaseFirestore _firestore;

  static const String _fieldUsageDaily = 'usageDaily';
  static const String _fieldPlanTier = 'planTier';

  static String _prefsKey(String uid) => 'usage_daily_local_$uid';

  UsageDailySnapshot _cached = const UsageDailySnapshot.empty();
  String? _cachedUid;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  bool get _skipLimits =>
      !UsersData.isLiveSession || _uid == null || UsersData.isGhostPro;

  int limitFor(UsageLimitKind kind) {
    switch (kind) {
      case UsageLimitKind.chatMessage:
        return UsageLimits.freeDailyChatMessages;
      case UsageLimitKind.challengeCreate:
        return UsageLimits.freeDailyChallengeCreates;
      case UsageLimitKind.aiApproval:
        return UsageLimits.freeDailyAiApprovals;
    }
  }

  String _fieldFor(UsageLimitKind kind) {
    switch (kind) {
      case UsageLimitKind.chatMessage:
        return 'chat';
      case UsageLimitKind.challengeCreate:
        return 'challenges';
      case UsageLimitKind.aiApproval:
        return 'aiApprovals';
    }
  }

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> refreshFromFirestore() async {
    final uid = _uid;
    if (uid == null) {
      _cached = const UsageDailySnapshot.empty();
      _cachedUid = null;
      return;
    }

    try {
      final snap = await _firestore.collection('users').doc(uid).get();
      final data = snap.data();
      final planTier = (data?[_fieldPlanTier] as String?)?.trim() ?? 'free';
      final usage = _parseUsageDaily(data?[_fieldUsageDaily]);
      _cached = usage;
      _cachedUid = uid;
      UsersData.patchCurrentUserFields(<String, dynamic>{
        'planTier': planTier,
        'usageDaily': usage.toMap(),
      });
      await _persistLocal(uid, usage);
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('UsageLimitService refresh: ${e.code}');
      }
      await _loadLocal(uid);
    } catch (_) {
      await _loadLocal(uid);
    }
  }

  UsageLimitResult peek(UsageLimitKind kind) {
    if (_skipLimits) return UsageLimitResult.unlimitedResult;
    final limit = limitFor(kind);
    final used = _currentSnapshot().countFor(kind);
    return UsageLimitResult(
      allowed: used < limit,
      used: used,
      limit: limit,
    );
  }

  Future<UsageLimitResult> check(UsageLimitKind kind) async {
    if (_skipLimits) return UsageLimitResult.unlimitedResult;
    await _ensureFreshSnapshot();
    return peek(kind);
  }

  /// Атомарно проверяет лимит и увеличивает счётчик. Бросает [UsageLimitExceeded].
  Future<UsageLimitResult> consume(UsageLimitKind kind) async {
    if (_skipLimits) return UsageLimitResult.unlimitedResult;

    final uid = _uid;
    if (uid == null) return UsageLimitResult.unlimitedResult;

    final limit = limitFor(kind);
    final field = _fieldFor(kind);
    final today = _todayKey();

    try {
      final doc = _firestore.collection('users').doc(uid);
      final result = await _firestore.runTransaction((tx) async {
        final snap = await tx.get(doc);
        final data = snap.data() ?? <String, dynamic>{};
        final planTier = (data[_fieldPlanTier] as String?)?.trim() ?? 'free';
        if (planTier == 'pro') {
          return UsageLimitResult.unlimitedResult;
        }

        final usageMap = Map<String, dynamic>.from(
          data[_fieldUsageDaily] as Map? ?? <String, dynamic>{},
        );
        final storedDate = usageMap['date'] as String? ?? '';
        if (storedDate != today) {
          usageMap
            ..clear()
            ..['date'] = today
            ..['chat'] = 0
            ..['challenges'] = 0
            ..['aiApprovals'] = 0;
        }

        final used = (usageMap[field] as num?)?.toInt() ?? 0;
        if (used >= limit) {
          return UsageLimitResult(allowed: false, used: used, limit: limit);
        }

        usageMap[field] = used + 1;
        usageMap['date'] = today;
        tx.set(
          doc,
          <String, dynamic>{
            _fieldUsageDaily: usageMap,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        return UsageLimitResult(
          allowed: true,
          used: used + 1,
          limit: limit,
        );
      });

      if (!result.allowed) {
        throw UsageLimitExceeded(kind, result);
      }

      final snapshot = _parseUsageDaily(<String, dynamic>{
        'date': today,
        'chat': kind == UsageLimitKind.chatMessage
            ? result.used
            : _cached.chat,
        'challenges': kind == UsageLimitKind.challengeCreate
            ? result.used
            : _cached.challenges,
        'aiApprovals': kind == UsageLimitKind.aiApproval
            ? result.used
            : _cached.aiApprovals,
      });
      _cached = snapshot;
      _cachedUid = uid;
      UsersData.patchCurrentUserFields(<String, dynamic>{
        'usageDaily': snapshot.toMap(),
      });
      await _persistLocal(uid, snapshot);
      return result;
    } on UsageLimitExceeded {
      rethrow;
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('UsageLimitService consume: ${e.code}');
      }
      return _consumeLocal(uid, kind, limit);
    } catch (_) {
      return _consumeLocal(uid, kind, limit);
    }
  }

  Future<UsageLimitResult> _consumeLocal(
    String uid,
    UsageLimitKind kind,
    int limit,
  ) async {
    await _loadLocal(uid);
    final used = _cached.countFor(kind);
    if (used >= limit) {
      final result = UsageLimitResult(allowed: false, used: used, limit: limit);
      throw UsageLimitExceeded(kind, result);
    }
    final next = _cached.increment(kind);
    _cached = next;
    await _persistLocal(uid, next);
    UsersData.patchCurrentUserFields(<String, dynamic>{
      'usageDaily': next.toMap(),
    });
    return UsageLimitResult(
      allowed: true,
      used: next.countFor(kind),
      limit: limit,
    );
  }

  Future<void> _ensureFreshSnapshot() async {
    final uid = _uid;
    if (uid == null) return;
    if (_cachedUid == uid && _cached.date == _todayKey()) return;
    await refreshFromFirestore();
  }

  UsageDailySnapshot _currentSnapshot() {
    final today = _todayKey();
    if (_cached.date != today) {
      return const UsageDailySnapshot.empty().copyWithDate(today);
    }
    return _cached;
  }

  UsageDailySnapshot _parseUsageDaily(dynamic raw) {
    if (raw is! Map) {
      return UsageDailySnapshot.empty().copyWithDate(_todayKey());
    }
    final today = _todayKey();
    final date = raw['date'] as String? ?? '';
    if (date != today) {
      return UsageDailySnapshot.empty().copyWithDate(today);
    }
    return UsageDailySnapshot(
      date: today,
      chat: (raw['chat'] as num?)?.toInt() ?? 0,
      challenges: (raw['challenges'] as num?)?.toInt() ?? 0,
      aiApprovals: (raw['aiApprovals'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> _loadLocal(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey(uid));
    if (raw == null) {
      _cached = UsageDailySnapshot.empty().copyWithDate(_todayKey());
      _cachedUid = uid;
      return;
    }
    final parts = raw.split('|');
    if (parts.length < 4) {
      _cached = UsageDailySnapshot.empty().copyWithDate(_todayKey());
      _cachedUid = uid;
      return;
    }
    _cached = UsageDailySnapshot(
      date: parts[0],
      chat: int.tryParse(parts[1]) ?? 0,
      challenges: int.tryParse(parts[2]) ?? 0,
      aiApprovals: int.tryParse(parts[3]) ?? 0,
    );
    if (_cached.date != _todayKey()) {
      _cached = UsageDailySnapshot.empty().copyWithDate(_todayKey());
    }
    _cachedUid = uid;
  }

  Future<void> _persistLocal(String uid, UsageDailySnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey(uid),
      '${snapshot.date}|${snapshot.chat}|${snapshot.challenges}|${snapshot.aiApprovals}',
    );
  }
}

class UsageDailySnapshot {
  const UsageDailySnapshot({
    required this.date,
    this.chat = 0,
    this.challenges = 0,
    this.aiApprovals = 0,
  });

  const UsageDailySnapshot.empty() : this(date: '');

  final String date;
  final int chat;
  final int challenges;
  final int aiApprovals;

  int countFor(UsageLimitKind kind) {
    switch (kind) {
      case UsageLimitKind.chatMessage:
        return chat;
      case UsageLimitKind.challengeCreate:
        return challenges;
      case UsageLimitKind.aiApproval:
        return aiApprovals;
    }
  }

  UsageDailySnapshot copyWithDate(String newDate) {
    return UsageDailySnapshot(date: newDate);
  }

  UsageDailySnapshot increment(UsageLimitKind kind) {
    switch (kind) {
      case UsageLimitKind.chatMessage:
        return UsageDailySnapshot(
          date: date,
          chat: chat + 1,
          challenges: challenges,
          aiApprovals: aiApprovals,
        );
      case UsageLimitKind.challengeCreate:
        return UsageDailySnapshot(
          date: date,
          chat: chat,
          challenges: challenges + 1,
          aiApprovals: aiApprovals,
        );
      case UsageLimitKind.aiApproval:
        return UsageDailySnapshot(
          date: date,
          chat: chat,
          challenges: challenges,
          aiApprovals: aiApprovals + 1,
        );
    }
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'date': date,
        'chat': chat,
        'challenges': challenges,
        'aiApprovals': aiApprovals,
      };
}
