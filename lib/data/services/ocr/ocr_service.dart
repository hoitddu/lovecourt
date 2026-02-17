import 'dart:typed_data';

import 'package:love_court/data/models/ocr_result.dart';

abstract class OcrService {
  /// Extracts plain text from an image at [imagePath].
  Future<String> extractTextFromImagePath(String imagePath);

  /// Extracts plain text from raw image bytes.
  ///
  /// Used on web where file paths are not available.
  Future<String> extractTextFromImageBytes(Uint8List bytes);

  /// Extracts structured OCR data (lines + bounding boxes) from image bytes.
  ///
  /// Returns [OcrResult] with line-level data when available.
  /// Default implementation falls back to plain text extraction.
  Future<OcrResult> extractStructuredFromImageBytes(Uint8List bytes) async {
    final text = await extractTextFromImageBytes(bytes);
    return OcrResult(text: text, lines: const [], width: 0, height: 0);
  }
}
