import 'source_link_stub.dart'
    if (dart.library.js_interop) 'source_link_web.dart'
    as platform;

Future<bool> openPlantSource(Uri uri) {
  if (uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
    return Future.value(false);
  }
  return platform.openPlantSource(uri.toString());
}
