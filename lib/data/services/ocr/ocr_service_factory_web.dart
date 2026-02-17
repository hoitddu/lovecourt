import 'package:love_court/core/constants/ocr_backend.dart';
import 'package:love_court/data/services/ocr/ocr_service.dart';
import 'package:love_court/data/services/ocr/web_remote_ocr_service.dart';

OcrService createPlatformOcrService() {
  return WebRemoteOcrService(backendUrl: kOcrBackendUrl);
}
