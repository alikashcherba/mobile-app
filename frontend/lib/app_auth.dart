import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists whether the user finished [PostLoginOnboardingScreen] steps.
class AppAuthPrefs {
  AppAuthPrefs._();

  static String _postLoginKey(String uid) => 'post_login_onboarding_done_$uid';

  static String _profileTagKey(String uid) => 'profile_tag_$uid';

  static String _assistantGhostNameKey(String uid) =>
      'assistant_ghost_name_$uid';

  /// Имя приведения-помощника с шага онбординга (для текста в чате).
  static Future<void> setAssistantGhostName(String uid, String name) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_assistantGhostNameKey(uid), name);
  }

  static Future<String?> getAssistantGhostName(String uid) async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_assistantGhostNameKey(uid));
  }

  /// Тег с экрана онбординга (сырое значение); отображение — через [UsersData.formatTagForDisplay].
  static Future<void> setProfileTag(String uid, String tag) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_profileTagKey(uid), tag);
  }

  static Future<String?> getProfileTag(String uid) async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_profileTagKey(uid));
  }

  static Future<bool> isPostLoginOnboardingDone(String uid) async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_postLoginKey(uid)) ?? false;
  }

  static Future<void> setPostLoginOnboardingDone(String uid) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_postLoginKey(uid), true);
  }
}

/// Bump this after post-login onboarding completes so [HomeResolver] reloads prefs.
class AppSession {
  AppSession._();

  static final ValueNotifier<int> postLoginRevision = ValueNotifier<int>(0);

  static void notifyPostLoginOnboardingFinished() {
    postLoginRevision.value++;
  }
}
