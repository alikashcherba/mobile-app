import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/services/usage_limit_service.dart';
import 'package:brian_app/utils/aura_currency.dart';

/// Профиль пользователя в `users/{uid}`: аура, приветственный бонус.
class UserProfileService {
  UserProfileService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const int welcomeAuraBonus = 10;
  static final Set<String> _ensuredUidThisLaunch = <String>{};

  final FirebaseFirestore _firestore;

  static String _welcomeKey(String uid) => 'welcome_bonus_$uid';
  static String _auraKey(String uid) => 'aura_balance_local_$uid';

  /// Один раз за запуск: бонус + профиль; при отказе Firestore — локальный кэш.
  Future<void> ensureProfileForSession(User user) async {
    if (_ensuredUidThisLaunch.contains(user.uid)) {
      await _refreshLocalProfile(user.uid);
      return;
    }
    _ensuredUidThisLaunch.add(user.uid);
    await upsertWithWelcomeBonus(user, provider: 'session');
  }

  /// Создаёт/обновляет профиль и выдаёт [welcomeAuraBonus] один раз.
  Future<void> upsertWithWelcomeBonus(
    User user, {
    required String provider,
  }) async {
    try {
      final doc = _firestore.collection('users').doc(user.uid);
      final snap = await doc.get();
      final now = FieldValue.serverTimestamp();

      final baseData = <String, dynamic>{
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
        'photoUrl': user.photoURL,
        'provider': provider,
        'updatedAt': now,
      };

      if (!snap.exists) {
        await doc.set(<String, dynamic>{
          ...baseData,
          'createdAt': now,
          'auraBalance': welcomeAuraBonus,
          'welcomeBonusGranted': true,
          'welcomeBonusAmount': welcomeAuraBonus,
          'planTier': 'free',
        });
      } else {
        final data = snap.data() ?? <String, dynamic>{};
        final updates = Map<String, dynamic>.from(baseData);
        if (data['welcomeBonusGranted'] != true) {
          final current = (data['auraBalance'] as num?)?.toInt() ?? 0;
          updates['auraBalance'] = current + welcomeAuraBonus;
          updates['welcomeBonusGranted'] = true;
          updates['welcomeBonusAmount'] = welcomeAuraBonus;
        }
        await doc.set(updates, SetOptions(merge: true));
      }

      await _refreshLocalProfile(user.uid);
      await UsageLimitService.instance.refreshFromFirestore();
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('UserProfileService Firestore: ${e.code} ${e.message}');
      }
      if (e.code == 'permission-denied') {
        await _applyLocalWelcomeBonusFallback(user.uid);
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('UserProfileService: $e\n$st');
      }
      await _applyLocalWelcomeBonusFallback(user.uid);
    }
  }

  Future<void> _applyLocalWelcomeBonusFallback(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final welcomed = prefs.getBool(_welcomeKey(uid)) ?? false;
    var balance = prefs.getInt(_auraKey(uid));
    if (!welcomed) {
      balance = welcomeAuraBonus;
      await prefs.setBool(_welcomeKey(uid), true);
      await prefs.setInt(_auraKey(uid), balance);
    } else {
      balance ??= welcomeAuraBonus;
    }
    UsersData.patchCurrentUserFields(<String, dynamic>{
      'auraBalance': balance,
      'welcomeBonusGranted': true,
    });
  }

  Future<void> _refreshLocalProfile(String uid) async {
    try {
      final snap = await _firestore.collection('users').doc(uid).get();
      if (!snap.exists) return;
      final data = snap.data();
      if (data == null) return;
      final aura = (data['auraBalance'] as num?)?.toInt() ?? 0;
      final planTier = (data['planTier'] as String?)?.trim() ?? 'free';
      UsersData.patchCurrentUserFields(<String, dynamic>{
        'auraBalance': aura,
        'welcomeBonusGranted': data['welcomeBonusGranted'] == true,
        'planTier': planTier,
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_auraKey(uid), aura);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final prefs = await SharedPreferences.getInstance();
        final balance = prefs.getInt(_auraKey(uid));
        if (balance != null) {
          UsersData.patchCurrentUserFields(<String, dynamic>{
            'auraBalance': balance,
            'welcomeBonusGranted': prefs.getBool(_welcomeKey(uid)) ?? false,
          });
        } else {
          await _applyLocalWelcomeBonusFallback(uid);
        }
      }
    } catch (_) {}
  }

  /// Списывает [amount] ауры с баланса (Firestore + локально + анимация в шапке).
  Future<int> deductAura(int amount) async {
    if (amount <= 0) return UsersData.auraBalance;
    return _adjustAura(
      amount,
      subtract: true,
      direction: AuraBalanceRollDirection.debit,
    );
  }

  /// Возвращает [amount] ауры на баланс (например, отмена челленджа в течение часа).
  Future<int> creditAura(int amount) async {
    if (amount <= 0) return UsersData.auraBalance;
    return _adjustAura(
      amount,
      subtract: false,
      direction: AuraBalanceRollDirection.credit,
    );
  }

  Future<int> _adjustAura(
    int amount, {
    required bool subtract,
    required AuraBalanceRollDirection direction,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final from = UsersData.auraBalance;
    final to = subtract
        ? (from - amount).clamp(0, AuraCurrency.maxStakeAmount)
        : (from + amount).clamp(0, 1 << 30);

    if (uid != null) {
      try {
        final doc = _firestore.collection('users').doc(uid);
        await _firestore.runTransaction((tx) async {
          final snap = await tx.get(doc);
          final current = (snap.data()?['auraBalance'] as num?)?.toInt() ?? from;
          final next = subtract
              ? (current - amount).clamp(0, AuraCurrency.maxStakeAmount)
              : (current + amount).clamp(0, 1 << 30);
          tx.set(doc, <String, dynamic>{
            'auraBalance': next,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        });
        await _refreshLocalProfile(uid);
      } on FirebaseException catch (e) {
        if (kDebugMode) {
          debugPrint('UserProfileService adjustAura: ${e.code}');
        }
        if (e.code == 'permission-denied') {
          await _setAuraLocal(uid, to);
        }
      } catch (_) {
        if (uid.isNotEmpty) await _setAuraLocal(uid, to);
      }
    } else {
      UsersData.patchCurrentUserFields(<String, dynamic>{'auraBalance': to});
    }

    final resolved = UsersData.auraBalance;
    UsersData.playAuraBalanceRoll(from, resolved, direction: direction);
    return resolved;
  }

  Future<void> _setAuraLocal(String uid, int balance) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_auraKey(uid), balance);
    UsersData.patchCurrentUserFields(<String, dynamic>{'auraBalance': balance});
  }

  Future<int?> fetchAuraBalance(String uid) async {
    try {
      final snap = await _firestore.collection('users').doc(uid).get();
      if (!snap.exists) return null;
      return (snap.data()?['auraBalance'] as num?)?.toInt();
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_auraKey(uid));
    }
  }
}
