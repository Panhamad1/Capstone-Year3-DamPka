import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:smart_plant_companion/data/services/session_service.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/platform/plant_library_api.dart';
import 'package:smart_plant_companion/platform/telegram_service.dart';
import 'package:smart_plant_companion/screens/app/capstone_home.dart';

import 'localized_preview.dart';

/// Loopback-only synthetic-account bootstrap; no Telegram sign-in is simulated.
class StagingCapstonePreview extends StatefulWidget {
  const StagingCapstonePreview({super.key});
  @override
  State<StagingCapstonePreview> createState() => _StagingCapstonePreviewState();
}

class _StagingCapstonePreviewState extends State<StagingCapstonePreview> {
  final _client = http.Client();
  late final _session = SessionService(
    api: SessionApi(
      client: http.Client(),
      functionsBaseUrl: Uri.parse('http://127.0.0.1:7357/'),
    ),
  );
  late final _catalogue = PlantLibraryApi(
    client: _client,
    functionsBaseUrl: Uri.parse('http://127.0.0.1:8000/'),
    allowLocalPreview: true,
  );
  late final _ready = _restore();
  Future<void> _restore() async {
    if (Uri.base.scheme != 'http' ||
        Uri.base.host != '127.0.0.1' ||
        Uri.base.port != 7357) {
      return;
    }
    try {
      final r = await _client
          .get(Uri.base.resolve('/__dampka_test_session'))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) await _session.restoreSession(r.body.trim());
    } catch (_) {
      /* The real authentication gate remains responsible for sign-in. */
    }
  }

  @override
  void dispose() {
    _client.close();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _ready,
    builder: (context, s) => s.connectionState != ConnectionState.done
        ? const Center(child: CircularProgressIndicator())
        : CapstoneHome(
            staging: true,
            session: _session,
            telegram: createTelegramService(),
            catalogue: _catalogue,
            onLanguage: (locale) =>
                LocalizedPreview.changeLanguage(context, locale),
          ),
  );
}
