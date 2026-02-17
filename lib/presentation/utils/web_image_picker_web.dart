import 'dart:async';
import 'dart:typed_data';
import 'dart:html' as html;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

Future<List<XFile>> pickWebImages() async {
  final input = html.FileUploadInputElement()
    ..accept = 'image/*'
    ..multiple = true
    ..style.display = 'none';
  html.document.body?.append(input);

  final completer = Completer<List<XFile>>();
  StreamSubscription<html.Event>? changeSub;

  void finish(List<XFile> files) {
    if (completer.isCompleted) return;
    changeSub?.cancel();
    input.remove();
    completer.complete(files);
  }

  changeSub = input.onChange.listen((_) async {
    final files = input.files;
    if (files == null || files.isEmpty) {
      if (kDebugMode) {
        debugPrint('[WEB_PICKER] onChange: empty selection');
      }
      finish(const <XFile>[]);
      return;
    }

    if (kDebugMode) {
      debugPrint('[WEB_PICKER] onChange: selected=${files.length}');
    }

    final picked = <XFile>[];
    for (final file in files) {
      final bytes = await _readBytes(file);
      if (bytes.isEmpty) continue;

      picked.add(
        XFile.fromData(
          bytes,
          name: file.name,
          mimeType: file.type.isEmpty ? 'image/png' : file.type,
        ),
      );
    }
    finish(picked);
  });

  input.click();
  return completer.future.timeout(
    const Duration(minutes: 2),
    onTimeout: () {
      if (kDebugMode) {
        debugPrint('[WEB_PICKER] timeout: treated as cancel');
      }
      finish(const <XFile>[]);
      return const <XFile>[];
    },
  );
}

Future<Uint8List> _readBytes(html.File file) {
  final completer = Completer<Uint8List>();
  final reader = html.FileReader();

  late StreamSubscription<html.ProgressEvent> loadSub;
  late StreamSubscription<html.ProgressEvent> errorSub;

  loadSub = reader.onLoad.listen((_) {
    loadSub.cancel();
    errorSub.cancel();
    final result = reader.result;
    if (kDebugMode) {
      debugPrint(
        '[WEB_PICKER] readBytes: resultType=${result.runtimeType}',
      );
    }
    if (result is ByteBuffer) {
      completer.complete(Uint8List.view(result));
      return;
    }
    if (result is Uint8List) {
      completer.complete(result);
      return;
    }
    if (result is List<int>) {
      completer.complete(Uint8List.fromList(result));
      return;
    }
    // Fallback: try to interpret as a typed data view.
    try {
      final bytes = (result as dynamic).asUint8List() as Uint8List;
      completer.complete(bytes);
      return;
    } catch (_) {
      // ignore
    }
    if (kDebugMode) {
      debugPrint('[WEB_PICKER] readBytes: unsupported type, returning empty');
    }
    completer.complete(Uint8List(0));
  });

  errorSub = reader.onError.listen((_) {
    loadSub.cancel();
    errorSub.cancel();
    if (kDebugMode) {
      debugPrint('[WEB_PICKER] readBytes: FileReader error');
    }
    completer.complete(Uint8List(0));
  });

  reader.readAsArrayBuffer(file);
  return completer.future;
}
