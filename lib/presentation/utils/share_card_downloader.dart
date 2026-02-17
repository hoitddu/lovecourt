import 'dart:typed_data';

import 'package:love_court/presentation/utils/share_card_downloader_stub.dart'
    if (dart.library.html) 'package:love_court/presentation/utils/share_card_downloader_web.dart'
    as downloader;

Future<void> downloadShareCardPng(Uint8List pngBytes, {String? fileName}) {
  return downloader.downloadShareCardPng(
    pngBytes,
    fileName: fileName ?? 'love_court_verdict.png',
  );
}
