import 'package:image_picker/image_picker.dart';
import 'package:love_court/presentation/utils/web_image_picker_stub.dart'
    if (dart.library.html)
        'package:love_court/presentation/utils/web_image_picker_web.dart'
    as web_picker;

Future<List<XFile>> pickWebImages() {
  return web_picker.pickWebImages();
}
