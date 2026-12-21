import 'dart:typed_data';

import 'garden_photo_picker_stub.dart'
    if (dart.library.js_interop) 'garden_photo_picker_web.dart'
    as platform;

typedef PickedGardenPhoto = ({Uint8List bytes, String mimeType});
Future<PickedGardenPhoto?> pickGardenPhoto() => platform.pickGardenPhoto();
