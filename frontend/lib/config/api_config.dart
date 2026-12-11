import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Ключ DeepSeek: `brian_app/.env` или `--dart-define=DEEPSEEK_API_KEY=...`.
/// Не храните ключ в репозитории.
class ApiConfig {
  ApiConfig._();

  static const String deepSeekBaseUrl = 'https://api.deepseek.com/v1';
  static const String deepSeekChatModel = 'deepseek-chat';

  /// Зарезервировано: официальный DeepSeek API пока без image_url.
  static const String deepSeekVisionModel = 'deepseek-chat';

  static String get deepSeekApiKey {
    final fromDotenv = dotenv.env['DEEPSEEK_API_KEY']?.trim();
    if (fromDotenv != null && fromDotenv.isNotEmpty) return fromDotenv;
    return const String.fromEnvironment(
      'DEEPSEEK_API_KEY',
      defaultValue: '',
    ).trim();
  }

  static bool get hasDeepSeekKey => deepSeekApiKey.isNotEmpty;
}
