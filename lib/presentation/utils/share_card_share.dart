import 'dart:typed_data';

import 'package:love_court/presentation/utils/share_card_share_stub.dart'
    if (dart.library.io) 'package:love_court/presentation/utils/share_card_share_io.dart'
    as mobile_share;

Future<void> shareShareCardPng(Uint8List pngBytes, {String? fileName}) {
  return mobile_share.shareShareCardPng(
    pngBytes,
    fileName: fileName ?? 'love_court_verdict.png',
  );
}
