@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';

import 'package:smart_plant_companion/platform/garden_photo_picker_web.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

void main() {
  test('small images keep their bytes and larger non-plant pictures are compressed locally', () async {
    final canvas = web.HTMLCanvasElement()
      ..width = 900
      ..height = 900;
    final small = base64Decode(canvas.toDataURL().split(',').last);
    final untouched = await prepareJournalImage(small, 'image/png');
    expect(untouched.bytes, same(small));
    expect(untouched.mimeType, 'image/png');

    final context = canvas.getContext('2d') as web.CanvasRenderingContext2D;
    final data = context.createImageData(900.toJS, 900);
    final pixels = data.data.toDart;
    final random = Random(12);
    for (var i = 0; i < pixels.length; i++) {
      pixels[i] = i % 4 == 3 ? 255 : random.nextInt(256);
    }
    context.putImageData(data, 0, 0);
    for (final type in ['image/png', 'image/jpeg']) {
      final bytes = base64Decode(
        canvas.toDataURL(type, 0.98.toJS).split(',').last,
      );
      expect(bytes.length, greaterThan(500000));
      final result = await prepareJournalImage(bytes, type);
      expect(result.bytes.length, lessThanOrEqualTo(500000));
      expect(result.mimeType, 'image/jpeg');
      final image = web.HTMLImageElement()
        ..src = 'data:image/jpeg;base64,${base64Encode(result.bytes)}';
      await image.decode().toDart;
      expect(image.naturalWidth, equals(image.naturalHeight));
      expect(image.naturalWidth, greaterThan(0));
    }
  });
}
