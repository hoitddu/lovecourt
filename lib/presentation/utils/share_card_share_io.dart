import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> shareShareCardPng(Uint8List pngBytes, {String? fileName}) async {
  final tempDir = await getTemporaryDirectory();
  final resolvedFileName = fileName ?? 'love_court_verdict.png';
  final file = File(
    '${tempDir.path}${Platform.pathSeparator}$resolvedFileName',
  );

  await file.writeAsBytes(pngBytes, flush: true);
  await Share.shareXFiles(<XFile>[
    XFile(file.path, mimeType: 'image/png', name: resolvedFileName),
  ], subject: 'LOVE Court Share Card');
}
