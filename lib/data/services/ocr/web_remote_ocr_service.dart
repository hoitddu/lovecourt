import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:love_court/data/models/ocr_line.dart';
import 'package:love_court/data/models/ocr_result.dart';
import 'package:love_court/data/services/ocr/ocr_service.dart';

/// Web OCR implementation that delegates to a backend endpoint.
///
/// The backend calls Google Cloud Vision API where secrets are stored securely.
class WebRemoteOcrService extends OcrService {
  WebRemoteOcrService({required this.backendUrl});

  final String backendUrl;

  /// Sends image to backend and returns the full parsed JSON response.
  Future<Map<String, dynamic>> _callBackend(Uint8List bytes) async {
    final base64Image = base64Encode(bytes);

    if (kDebugMode) {
      debugPrint('[WEB_OCR] sending ${bytes.length} bytes to backend');
    }

    final response = await http.post(
      Uri.parse(backendUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'imageBase64': base64Image}),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Backend OCR failed: ${response.statusCode} ${response.reasonPhrase}',
      );
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  @override
  Future<String> extractTextFromImageBytes(Uint8List bytes) async {
    final json = await _callBackend(bytes);
    final text = (json['text'] as String?) ?? '';
    if (kDebugMode) {
      debugPrint('[WEB_OCR] text length=${text.length}');
    }
    return text;
  }

  @override
  Future<OcrResult> extractStructuredFromImageBytes(Uint8List bytes) async {
    final json = await _callBackend(bytes);
    final text = (json['text'] as String?) ?? '';
    final width = (json['width'] as num?)?.toInt() ?? 0;
    final height = (json['height'] as num?)?.toInt() ?? 0;
    final rawLines = json['lines'] as List<dynamic>? ?? const [];

    final lines = rawLines
        .map((e) => OcrLine.fromJson(e as Map<String, dynamic>))
        .toList();

    if (kDebugMode) {
      debugPrint(
        '[WEB_OCR] structured: text=${text.length}, '
        'lines=${lines.length}, image=${width}x$height',
      );
    }

    return OcrResult(text: text, lines: lines, width: width, height: height);
  }

  @override
  Future<String> extractTextFromImagePath(String imagePath) {
    throw UnimplementedError(
      'extractTextFromImagePath is not available on web. '
      'Use extractTextFromImageBytes.',
    );
  }
}
