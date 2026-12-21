import 'dart:async';
import 'dart:js_interop';

import 'garden_photo_picker.dart';

@JS('document.createElement')
external _Input _createElement(String tag);

extension type _Input._(JSObject _) implements JSObject {
  external set type(String value);
  external set accept(String value);
  external set onchange(JSFunction callback);
  external set oncancel(JSFunction callback);
  external JSArray<_File>? get files;
  external void click();
}

extension type _File._(JSObject _) implements JSObject {
  external String get type;
  external int get size;
  external JSPromise<JSArrayBuffer> arrayBuffer();
}

Future<PickedGardenPhoto?> pickGardenPhoto() {
  final input = _createElement('input')
    ..type = 'file'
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
          result.complete((
            bytes: buffer.toDart.asUint8List(),
            mimeType: file.type,
          ));
        }
      },
      onError: (Object error, StackTrace stack) {
        if (!result.isCompleted) result.completeError(error, stack);
      },
    );
  }).toJS;
  input.click();
  return result.future;
}
