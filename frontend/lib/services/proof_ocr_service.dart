import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Извлекает текст со скриншота/фото для проверки proof (DeepSeek API без vision).
class ProofOcrService {
  ProofOcrService._();

  static final ProofOcrService instance = ProofOcrService._();

  TextRecognizer? _recognizer;

  TextRecognizer get _textRecognizer {
    return _recognizer ??= TextRecognizer();
  }

  Future<String> extractText(String imagePath) async {
    if (kIsWeb || imagePath.isEmpty) return '';
    try {
      final input = InputImage.fromFilePath(imagePath);
      final result = await _textRecognizer.processImage(input);
      return result.text.trim();
    } catch (_) {
      return '';
    }
  }

  void dispose() {
    _recognizer?.close();
    _recognizer = null;
  }
}
