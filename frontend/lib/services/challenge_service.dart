import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:brian_app/data/challenge_categories.dart';
import 'package:brian_app/services/user_profile_service.dart';
import 'package:brian_app/utils/aura_currency.dart';
import 'package:brian_app/utils/challenge_emoji.dart';
import 'package:brian_app/utils/challenge_judges.dart';

/// Челленджи в Firestore (`challenges`). Проверка доказательства пока отключена.
class ChallengeService {
  ChallengeService._();

  static final ChallengeService instance = ChallengeService._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  /// Создаёт документ в Firestore; без входа — только нормализация для UI.
  Future<Map<String, dynamic>> createChallenge(
    Map<String, dynamic> raw,
  ) async {
    final prepared = prepareChallengeForUi(raw);
    final uid = _uid;
    if (uid == null) return prepared;

    final ref = _db.collection('challenges').doc();
    final payload = _toFirestore(prepared, creatorUid: uid, docId: ref.id);
    try {
      await ref.set(payload);
      return _fromFirestore(payload, id: ref.id);
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('ChallengeService create: ${e.code} ${e.message}');
      }
      if (e.code == 'permission-denied') {
        return prepared;
      }
      rethrow;
    }
  }

  /// Окно возврата ставки при отмене челленджа после создания.
  static const Duration stakeRefundWindow = Duration(hours: 1);

  /// Удаляет челлендж; если отмена в течение [stakeRefundWindow] — возвращает ставку.
  /// Возвращает сумму возвращённой ауры (0, если ставки не было или срок истёк).
  Future<int> cancelChallengeWithStakeRefund(
    Map<String, dynamic> challenge,
  ) async {
    final refundAmount =
        isEligibleForStakeRefund(challenge) ? stakeAuraAmount(challenge) : 0;
    await deleteChallenge(challenge['id']?.toString());
    if (refundAmount > 0) {
      await UserProfileService().creditAura(refundAmount);
    }
    return refundAmount;
  }

  static int stakeAuraAmount(Map<String, dynamic> challenge) {
    return AuraCurrency.stakeToAura(challenge['bet'] ?? challenge['stake']);
  }

  static bool isEligibleForStakeRefund(Map<String, dynamic> challenge) {
    final created = challengeCreatedAt(challenge);
    if (created == null) return false;
    return DateTime.now().difference(created) <= stakeRefundWindow;
  }

  static DateTime? challengeCreatedAt(Map<String, dynamic> challenge) {
    final ms = challenge['_createdAtMs'];
    if (ms is int && ms > 0) {
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    final client = challenge['createdAtDate'];
    if (client is DateTime) return client;
    final dateStr = challenge['date'];
    if (dateStr is String) {
      final parts = dateStr.split('.');
      if (parts.length == 3) {
        final d = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        var y = int.tryParse(parts[2]);
        if (d != null && m != null && y != null) {
          if (y < 100) y += 2000;
          return DateTime(y, m, d);
        }
      }
    }
    return null;
  }

  /// Удаляет челлендж пользователя из Firestore.
  Future<void> deleteChallenge(String? challengeId) async {
    final id = challengeId?.trim() ?? '';
    if (id.isEmpty) return;
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db.collection('challenges').doc(id).delete();
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('ChallengeService delete: ${e.code} ${e.message}');
      }
      if (e.code != 'permission-denied') rethrow;
    }
  }

  /// Поток активных челленджей текущего пользователя (сортировка на клиенте).
  Stream<List<Map<String, dynamic>>> watchUserChallenges() {
    final uid = _uid;
    if (uid == null) return Stream.value(const []);

    return _db
        .collection('challenges')
        .where('creatorUid', isEqualTo: uid)
        .snapshots()
        .handleError((Object error, StackTrace stack) {
      if (kDebugMode) {
        debugPrint('ChallengeService watch: $error');
      }
    })
        .map((snap) {
      final list = snap.docs
          .map((d) => _fromFirestore(d.data(), id: d.id))
          .toList();
      list.sort((a, b) {
        final ta = a['_createdAtMs'] as int? ?? 0;
        final tb = b['_createdAtMs'] as int? ?? 0;
        return tb.compareTo(ta);
      });
      return list;
    });
  }

  /// Сохраняет доказательство после AI-проверки (или локально без id).
  Future<void> submitProof({
    required String challengeId,
    required String proofType,
    required Map<String, dynamic> payload,
    required bool accepted,
    String? aiReason,
    double? confidence,
  }) async {
    final uid = _uid;
    if (uid == null || challengeId.isEmpty) return;

    await _db.collection('challenges').doc(challengeId).set(
      <String, dynamic>{
        'lastProof': <String, dynamic>{
          'proofType': proofType,
          'payload': payload,
          'submittedAt': FieldValue.serverTimestamp(),
          'submittedBy': uid,
          'status': accepted ? 'accepted' : 'rejected',
          'verificationSkipped': false,
          if (aiReason != null && aiReason.trim().isNotEmpty)
            'aiReason': aiReason.trim(),
          if (confidence != null) 'aiConfidence': confidence,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  void applyProofToChallengeMap(
    Map<String, dynamic> challenge, {
    required String proofType,
    required Map<String, dynamic> payload,
    required bool accepted,
    String? aiReason,
  }) {
    challenge['lastProof'] = <String, dynamic>{
      'proofType': proofType,
      'payload': payload,
      'status': accepted ? 'accepted' : 'rejected',
      'verificationSkipped': false,
      if (aiReason != null && aiReason.isNotEmpty) 'aiReason': aiReason,
      'submittedAt': DateTime.now().toIso8601String(),
    };
  }

  /// Нормализует карту для списка на главной (дедлайн, bet, категория, emoji).
  static Map<String, dynamic> prepareChallengeForUi(Map<String, dynamic> raw) {
    final map = Map<String, dynamic>.from(raw);
    final title = (map['title'] as String?)?.trim() ?? '';

    final till = map['till'];
    if (till is DateTime) {
      map['deadline'] ??= till;
    }

    final created = map['date'] ?? map['createdAtDate'];
    if (created is DateTime) {
      map['createdAtDate'] = created;
      final d = created;
      map['date'] =
          '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    } else if (map['date'] == null) {
      final now = DateTime.now();
      map['date'] =
          '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}';
    }

    final stake = (map['stake'] as String?)?.trim();
    if (stake != null && stake.isNotEmpty) {
      map['bet'] ??= stake;
    }
    map['bet'] ??= '0';

    map['category'] ??= categoryIdFromTitle(title);
    map['emoji'] ??= emojiForChallengeTitle(title);
    map['proofVerificationSkipped'] = true;
    map.putIfAbsent('recurring', () => map['oneTime'] != true);

    final judges = normalizeJudgesToSlots(map['judges']);
    map['judges'] = judges;

    map['_createdAtMs'] ??= DateTime.now().millisecondsSinceEpoch;
    map['createdAtDate'] ??= DateTime.now();

    return map;
  }

  Map<String, dynamic> _toFirestore(
    Map<String, dynamic> ui, {
    required String creatorUid,
    required String docId,
  }) {
    final till = ui['till'] is DateTime
        ? ui['till'] as DateTime
        : (ui['deadline'] is DateTime ? ui['deadline'] as DateTime : null);
    final createdAt = ui['date'] is DateTime ? ui['date'] as DateTime : DateTime.now();

    return <String, dynamic>{
      'id': docId,
      'creatorUid': creatorUid,
      'title': ui['title'],
      'recurring': ui['recurring'] == true,
      'oneTime': ui['oneTime'] == true,
      'challenged': _mapOrNull(ui['challenged']),
      'every': ui['every'],
      'customWeekdays': ui['customWeekdays'],
      'allDay': ui['allDay'] == true,
      'time': ui['time'],
      'till': till != null ? Timestamp.fromDate(till) : null,
      'deadline': till != null ? Timestamp.fromDate(till) : null,
      'proof': ui['proof'],
      'approvedBy': ui['approvedBy'],
      'emoji': ui['emoji'],
      'date': ui['date'],
      'judges': _judgesToFirestore(ui['judges']),
      'stake': ui['stake'],
      'bet': ui['bet'],
      'failMotivation': ui['failMotivation'],
      'sendContentType': ui['sendContentType'],
      'failRecipient': _mapOrNull(ui['failRecipient']),
      'category': ui['category'],
      'proofVerificationSkipped': true,
      'createdAt': FieldValue.serverTimestamp(),
      'clientCreatedAt': Timestamp.fromDate(createdAt),
    };
  }

  Map<String, dynamic> _fromFirestore(
    Map<String, dynamic> data, {
    required String id,
  }) {
    final map = Map<String, dynamic>.from(data);
    map['id'] = id;

    final till = data['till'] ?? data['deadline'];
    if (till is Timestamp) {
      map['till'] = till.toDate();
      map['deadline'] = till.toDate();
    }

    final clientCreated = data['clientCreatedAt'];
    if (clientCreated is Timestamp) {
      map['_createdAtMs'] = clientCreated.millisecondsSinceEpoch;
    } else if (data['createdAt'] is Timestamp) {
      map['_createdAtMs'] = (data['createdAt'] as Timestamp).millisecondsSinceEpoch;
    }

    map['judges'] = normalizeJudgesToSlots(data['judges']);

    return prepareChallengeForUi(map);
  }

  List<Map<String, dynamic>>? _judgesToFirestore(dynamic raw) {
    final slots = normalizeJudgesToSlots(raw);
    final out = <Map<String, dynamic>>[];
    for (final slot in slots) {
      if (slot != null) out.add(Map<String, dynamic>.from(slot));
    }
    return out.isEmpty ? null : out;
  }

  Map<String, dynamic>? _mapOrNull(dynamic value) {
    if (value is! Map) return null;
    return Map<String, dynamic>.from(value);
  }
}
