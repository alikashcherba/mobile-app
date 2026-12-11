import 'package:flutter/material.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/theme/app_colors.dart';

/// Список друзей и выбор судей — данные из общего [UsersData].
/// Рейтинг, друзья и судьи используют один и тот же список пользователей.
class FriendsData {
  /// Ссылка на общий список пользователей (для совместимости и выбора судей).
  static List<Map<String, dynamic>> get list => UsersData.list;

  /// Цвет аватарки пользователя.
  static Color avatarColor(Map<String, dynamic> friend) {
    return UsersData.avatarColor(friend);
  }

  /// URL фото из карты друга/пользователя (сеть).
  static String? photoUrlFrom(Map<String, dynamic> user) {
    final s = (user['photoUrl'] as String?)?.trim();
    if (s != null && s.isNotEmpty) return s;
    return null;
  }

  static int _fallbackArgbFromSeed(String seed) {
    var h = 0;
    for (final code in seed.codeUnits) {
      h = (h * 31 + code) & 0xFFFFFF;
    }
    return 0xFF000000 | h;
  }

  /// Актуальная строка друга из [UsersData.list] по [uid] или имени, иначе [snapshot], иначе минимальная карта по имени.
  static Map<String, dynamic> resolvePeerRow({
    required String displayName,
    String? uid,
    Map<String, dynamic>? snapshot,
  }) {
    final dn = displayName.trim();
    final uq = uid?.trim();
    if (uq != null && uq.isNotEmpty) {
      for (final u in UsersData.list) {
        if (u['uid'] == uq) {
          return Map<String, dynamic>.from(
            UsersData.mergeJudgeWithLiveProfile(Map<String, dynamic>.from(u)),
          );
        }
      }
    }
    for (final u in UsersData.list) {
      if ((u['name'] as String?) == dn) {
        return Map<String, dynamic>.from(
          UsersData.mergeJudgeWithLiveProfile(Map<String, dynamic>.from(u)),
        );
      }
    }
    if (snapshot != null && snapshot.isNotEmpty) {
      return Map<String, dynamic>.from(
        UsersData.mergeJudgeWithLiveProfile(Map<String, dynamic>.from(snapshot)),
      );
    }
    final label = dn.isEmpty ? 'Friend' : dn;
    return {
      'name': label,
      'avatarColor': _fallbackArgbFromSeed(label),
    };
  }

  /// Круглый аватар: [photoUrl] из профиля, иначе asset [avatar], иначе буква на [avatarColor].
  static Widget avatarCircle(
    BuildContext context, {
    required Map<String, dynamic> row,
    required double diameter,
    BoxBorder? border,
  }) {
    final c = context.colors;
    final url = photoUrlFrom(row);
    final name = (row['name'] as String?) ?? '';
    final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final bg = avatarColor(row);
    final asset = row['avatar'] as String?;

    if (url != null && url.isNotEmpty) {
      return Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(shape: BoxShape.circle, border: border),
        clipBehavior: Clip.antiAlias,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _letterDisk(context, c, diameter, bg, letter),
        ),
      );
    }
    if (asset != null && asset.isNotEmpty) {
      return Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bg,
          border: border,
          image: DecorationImage(
            image: AssetImage(asset),
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: border,
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: diameter * 0.38,
          fontWeight: FontWeight.w700,
          color: bg.computeLuminance() > 0.58 ? c.textPrimary : Colors.white,
        ),
      ),
    );
  }

  static Widget _letterDisk(
    BuildContext context,
    AppColors c,
    double diameter,
    Color bg,
    String letter,
  ) {
    return Container(
      width: diameter,
      height: diameter,
      color: bg,
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          fontFamily: 'Moscow Sans',
          fontSize: diameter * 0.38,
          fontWeight: FontWeight.w700,
          color: bg.computeLuminance() > 0.58 ? c.textPrimary : Colors.white,
        ),
      ),
    );
  }
}
