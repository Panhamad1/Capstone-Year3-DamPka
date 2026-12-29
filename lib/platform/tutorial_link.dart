import 'tutorial_link_stub.dart'
    if (dart.library.js_interop) 'tutorial_link_web.dart'
    as platform;

Future<bool> openDamPkaTutorials() => platform.openDamPkaTutorials();
