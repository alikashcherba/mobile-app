import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:brian_app/config/api_config.dart';

class DeepSeekClient {
  DeepSeekClient({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final http.Client _http;

  Future<String> chatCompletion({
    required List<Map<String, String>> messages,
    double temperature = 0.4,
    bool jsonObject = false,
    String? model,
  }) async {
    final key = ApiConfig.deepSeekApiKey;
    if (key.isEmpty) {
      throw StateError('DEEPSEEK_API_KEY is not configured');
    }

    final body = <String, dynamic>{
      'model': model ?? ApiConfig.deepSeekChatModel,
      'messages': messages,
      'temperature': temperature,
      if (jsonObject) 'response_format': <String, String>{'type': 'json_object'},
    };

    return _postAndParse(body, key);
  }

  /// Сообщения с `content` как String или List (text + image_url).
  Future<String> chatCompletionMultimodal({
    required List<Map<String, dynamic>> messages,
    double temperature = 0.15,
    bool jsonObject = false,
    String? model,
  }) async {
    final key = ApiConfig.deepSeekApiKey;
    if (key.isEmpty) {
      throw StateError('DEEPSEEK_API_KEY is not configured');
    }

    final body = <String, dynamic>{
      'model': model ?? ApiConfig.deepSeekVisionModel,
      'messages': messages,
      'temperature': temperature,
      if (jsonObject) 'response_format': <String, String>{'type': 'json_object'},
    };

    return _postAndParse(body, key);
  }

  Future<String> _postAndParse(Map<String, dynamic> body, String key) async {
    final response = await _http.post(
      Uri.parse('${ApiConfig.deepSeekBaseUrl}/chat/completions'),
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $key',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'DeepSeek HTTP ${response.statusCode}: ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw const FormatException('DeepSeek: empty choices');
    }
    final message = (choices.first as Map<String, dynamic>)['message']
        as Map<String, dynamic>?;
    final content = message?['content'];
    if (content is String && content.trim().isNotEmpty) {
      return content.trim();
    }
    throw const FormatException('DeepSeek: empty content');
  }

  void dispose() => _http.close();
}
