import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:love_court/data/services/ocr/ocr_service.dart';

class MlkitOcrService extends OcrService {
  @override
  Future<String> extractTextFromImageBytes(Uint8List bytes) {
    // Mobile uses extractTextFromImagePath via file paths.
    throw UnimplementedError(
      'extractTextFromImageBytes is not used on mobile.',
    );
  }

  @override
  Future<String> extractTextFromImagePath(String imagePath) async {
    final recognizer = TextRecognizer();

    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognizedText = await recognizer.processImage(inputImage);

      final lines = <String>[];
      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          final text = line.text.trim();
          if (text.isNotEmpty) {
            lines.add(text);
          }
        }
      }

      return lines.join('\n');
    } finally {
      await recognizer.close();
    }
  }
}
