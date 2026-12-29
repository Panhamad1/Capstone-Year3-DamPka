import 'mini_app_link_stub.dart'
    if (dart.library.js_interop) 'mini_app_link_web.dart'
    as platform;

/// Opens only DamPka's fixed public Mini App URL, in response to a user tap.
Future<bool> openDamPkaMiniApp() => platform.openDamPkaMiniApp();

Future<bool> openStagingDamPkaMiniApp() => platform.openStagingDamPkaMiniApp();
