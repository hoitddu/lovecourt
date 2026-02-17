import 'package:love_court/data/services/ocr/ocr_service.dart';
import 'package:love_court/data/services/ocr/ocr_service_factory_mobile.dart'
    if (dart.library.html) 'package:love_court/data/services/ocr/ocr_service_factory_web.dart'
    as platform_factory;

OcrService createPlatformOcrService() {
  return platform_factory.createPlatformOcrService();
}
