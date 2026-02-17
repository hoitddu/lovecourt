import 'package:love_court/data/services/ocr/mlkit_ocr_service.dart';
import 'package:love_court/data/services/ocr/ocr_service.dart';

OcrService createPlatformOcrService() {
  return MlkitOcrService();
}
