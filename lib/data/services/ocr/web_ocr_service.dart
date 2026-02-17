import 'dart:async';
import 'dart:html' as html;
import 'dart:js_util' as js_util;

import 'package:flutter/foundation.dart';
import 'package:love_court/data/services/ocr/ocr_service.dart';

/// Browser OCR via Shape Detection API TextDetector.
///
/// Works on supported Chromium-based browsers.
class WebOcrService implements OcrService {
  static Future<void>? _tesseractLoadFuture;

  @override
  Future<String> extractTextFromImagePath(String imagePath) async {
    // Preferred: browser-native Shape Detection API.
    try {
      final textDetectorResult = await _extractWithTextDetector(imagePath);
      if (textDetectorResult.trim().isNotEmpty) {
        return textDetectorResult;
      }
    } catch (_) {
      // Fall through to Tesseract.js fallback.
    }

    // Fallback: Tesseract.js (loaded lazily when needed).
    final tesseractResult = await _extractWithTesseract(imagePath);
    return tesseractResult.trim();
  }

  Future<String> _extractWithTextDetector(String imagePath) async {
    final detector = _createTextDetector();
    final image = await _loadImage(imagePath);
    final textItems = await _detectText(detector, image);

    final lines = <String>[];
    for (final item in textItems) {
      final rawValue = js_util.getProperty<Object?>(item, 'rawValue');
      if (rawValue == null) continue;
      final text = rawValue.toString().trim();
      if (text.isNotEmpty) lines.add(text);
    }
    return lines.join('\n');
  }

  Future<String> _extractWithTesseract(String imagePath) async {
    await _ensureTesseractLoaded();

    final tesseract = js_util.getProperty<Object?>(html.window, 'Tesseract');
    if (tesseract == null) {
      throw UnsupportedError(
        'No web OCR engine available (TextDetector/Tesseract unavailable).',
      );
    }

    final promise = js_util.callMethod<Object?>(
      tesseract,
      'recognize',
      [
        imagePath,
        'kor+eng',
      ],
    );
    final result = await js_util.promiseToFuture<Object?>(promise as Object);
    if (result == null) return '';

    final data = js_util.getProperty<Object?>(result, 'data');
    if (data == null) return '';

    final text = js_util.getProperty<Object?>(data, 'text');
    if (text == null) return '';
    return text.toString();
  }

  Future<void> _ensureTesseractLoaded() async {
    final existing = js_util.getProperty<Object?>(html.window, 'Tesseract');
    if (existing != null) {
      return;
    }

    _tesseractLoadFuture ??= _loadTesseractScript();
    try {
      await _tesseractLoadFuture;
    } catch (_) {
      _tesseractLoadFuture = null;
      rethrow;
    }
  }

  Future<void> _loadTesseractScript() {
    final completer = Completer<void>();
    final script = html.ScriptElement()
      ..src = 'https://cdn.jsdelivr.net/npm/tesseract.js@5/dist/tesseract.min.js'
      ..type = 'text/javascript'
      ..defer = true;

    late StreamSubscription<html.Event> loadSub;
    late StreamSubscription<html.Event> errorSub;

    loadSub = script.onLoad.listen((_) {
      loadSub.cancel();
      errorSub.cancel();
      if (kDebugMode) {
        debugPrint('[WEB_OCR] Tesseract script loaded');
      }
      completer.complete();
    });

    errorSub = script.onError.listen((_) {
      loadSub.cancel();
      errorSub.cancel();
      completer.completeError(
        UnsupportedError('Failed to load Tesseract.js for web OCR.'),
      );
    });

    html.document.head?.append(script);
    return completer.future;
  }

  Object _createTextDetector() {
    final constructor = js_util.getProperty<Object?>(
      html.window,
      'TextDetector',
    );
    if (constructor == null) {
      throw UnsupportedError(
        'TextDetector API is not available in this browser.',
      );
    }

    return js_util.callConstructor<Object>(constructor, const []);
  }

  Future<List<Object>> _detectText(
    Object detector,
    html.ImageElement image,
  ) async {
    final detectionPromise = js_util.callMethod<Object?>(detector, 'detect', [
      image,
    ]);
    final detectionResult = await js_util.promiseToFuture<Object?>(
      detectionPromise as Object,
    );

    if (detectionResult == null) return const [];

    final length = js_util.getProperty<int?>(detectionResult, 'length') ?? 0;
    final items = <Object>[];
    for (var i = 0; i < length; i++) {
      final item = js_util.getProperty<Object?>(detectionResult, i);
      if (item != null) {
        items.add(item);
      }
    }
    return items;
  }

  Future<html.ImageElement> _loadImage(String src) {
    final completer = Completer<html.ImageElement>();
    final image = html.ImageElement();

    late StreamSubscription<html.Event> loadSub;
    late StreamSubscription<html.Event> errorSub;

    loadSub = image.onLoad.listen((_) {
      loadSub.cancel();
      errorSub.cancel();
      completer.complete(image);
    });

    errorSub = image.onError.listen((_) {
      loadSub.cancel();
      errorSub.cancel();
      completer.completeError(
        UnsupportedError('Failed to load image for web OCR.'),
      );
    });

    image.src = src;
    return completer.future;
  }
}
