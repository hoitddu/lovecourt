import 'package:love_court/data/models/ocr_line.dart';

/// Structured OCR result containing both raw text and line-level data.
class OcrResult {
  const OcrResult({
    required this.text,
    required this.lines,
    required this.width,
    required this.height,
  });

  /// Full concatenated OCR text (fallback).
  final String text;

  /// Individual text lines with bounding boxes.
  final List<OcrLine> lines;

  /// Image width in pixels.
  final int width;

  /// Image height in pixels.
  final int height;

  /// Whether structured line data is available.
  bool get hasStructuredData => lines.isNotEmpty && width > 0 && height > 0;
}
