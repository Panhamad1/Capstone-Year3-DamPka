import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../data/models/garden_photo.dart';
import 'garden_photo_picker.dart';

// Work only on the newly selected file. Saved images are never re-encoded.
Future<PickedGardenPhoto> prepareJournalImage(
  Uint8List bytes,
  String mime,
) async {
  validateGardenPhotoBytes(bytes, mime);
  const target = 500000;
  if (bytes.length <= target) return (bytes: bytes, mimeType: mime);

  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime));
  final url = web.URL.createObjectURL(blob);
  final canvas = web.HTMLCanvasElement();
  try {
    final image = web.HTMLImageElement()..src = url;
    await image.decode().toDart;
    final w = image.naturalWidth, h = image.naturalHeight;
    if (w < 1 || h < 1 || w > 8000 || h > 8000 || w * h > 16000000) {
      throw const FormatException('Invalid image size');
    }
    for (final (edge, quality) in [
      (1920, 0.85),
      (1600, 0.78),
      (1280, 0.72),
      (960, 0.65),
      (640, 0.6),
    ]) {
      final scale = math.min(1.0, edge / math.max(w, h));
      canvas.width = math.max(1, (w * scale).round());
      canvas.height = math.max(1, (h * scale).round());
      final context = canvas.getContext('2d') as web.CanvasRenderingContext2D;
      // Transparent PNGs need a background when exported as JPEG.
      context.fillStyle = '#ffffff'.toJS;
      context.fillRect(0, 0, canvas.width, canvas.height);
      context.drawImage(image, 0, 0, canvas.width, canvas.height);
      final encoded = Completer<web.Blob?>();
      canvas.toBlob(
        ((web.Blob? value) {
          encoded.complete(value);
        }).toJS,
        'image/jpeg',
        quality.toJS,
      );
      final output = await encoded.future;
      if (output == null ||
          output.size > target ||
          output.type != 'image/jpeg') {
        continue;
      }
      final result = (await output.arrayBuffer().toDart).toDart.asUint8List();
      validateGardenPhotoBytes(result, output.type);
      return (bytes: result, mimeType: output.type);
    }
    throw const FormatException('Could not compress photo');
  } finally {
    canvas.width = canvas.height = 0;
    web.URL.revokeObjectURL(url);
  }
}

@JS('document.createElement')
external _Input _createElement(String tag);

@JS('document.body.appendChild')
external void _attach(_Input input);

extension type _Input._(JSObject _) implements JSObject {
  external set type(String value);
  external set accept(String value);
  external set hidden(bool value);
  external set onchange(JSFunction callback);
  external set oncancel(JSFunction callback);
  external JSArray<_File>? get files;
  external void click();
  external void remove();
}

extension type _File._(JSObject _) implements JSObject {
  external String get type;
  external int get size;
  external JSPromise<JSArrayBuffer> arrayBuffer();
}

Future<PickedGardenPhoto?> pickGardenPhoto() async {
  final input = _createElement('input')
    ..type = 'file'
    ..hidden = true
    ..accept = 'image/jpeg,image/png';
  final result = Completer<PickedGardenPhoto?>();
  input.oncancel =
      (() => result.isCompleted ? null : result.complete(null)).toJS;
  input.onchange = (() {
    if (result.isCompleted) return;
    final files = input.files;
    if (files == null || files.length == 0) {
      result.complete(null);
      return;
    }
    final file = files[0];
    if (file.size < 1 ||
        file.size > 5 * 1024 * 1024 ||
        !['image/png', 'image/jpeg'].contains(file.type)) {
      result.completeError(
        const FormatException('Choose a JPEG or PNG up to 5 MB'),
      );
      return;
    }
    file.arrayBuffer().toDart.then(
      (buffer) {
        if (!result.isCompleted) {
          result.complete(
            prepareJournalImage(buffer.toDart.asUint8List(), file.type),
          );
        }
      },
      onError: (Object error, StackTrace stack) {
        if (!result.isCompleted) result.completeError(error, stack);
      },
    );
  }).toJS;
  // Keep a real input in the webview while the system photo sheet is open.
  // Click synchronously in the tap handler so we retain user activation.
  _attach(input);
  try {
    input.click();
    // A dismissed system picker may return neither change nor cancel.
    return await result.future.timeout(const Duration(minutes: 3));
  } finally {
    input.remove();
  }
}
