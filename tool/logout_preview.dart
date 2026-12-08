// Local-only harness. Every request and credential is synthetic.
// flutter run -d chrome -t tool/logout_preview.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/services/session_service.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/main.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/platform/telegram_service.dart';

import 'localized_preview.dart';

void main() => runApp(const LocalizedPreview(child: _LogoutPreview()));

class _Telegram implements TelegramService {
  @override
  String get initData => 'synthetic-launch';
  @override
  void ready() {}
}

class _LogoutPreview extends StatefulWidget {
  const _LogoutPreview();
  @override
  State<_LogoutPreview> createState() => _LogoutPreviewState();
}

class _LogoutPreviewState extends State<_LogoutPreview> {
  late SessionService _session;
  String _scenario = 'success';
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    if (_generation > 0) _session.dispose();
    _generation++;
    final scenario = _scenario;
    final expiry = DateTime.now().toUtc().add(
      scenario == 'expired'
          ? const Duration(seconds: 5)
          : const Duration(minutes: 30),
    );
    _session = SessionService(
      api: SessionApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('telegram-auth')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'session_token': List.filled(43, 'a').join(),
                'expires_at': expiry.toIso8601String(),
                'user': {'user_id': '12345678-1234-1234-1234-123456789abc'},
              }),
              200,
            );
          }
          final action = (jsonDecode(request.body) as Map)['action'];
          if (action == 'session.status') {
            if (scenario == 'revoked-on-resume') {
              return http.Response('{"error":"invalid_session"}', 401);
            }
            return http.Response(
              jsonEncode({
                'user_id': '12345678-1234-1234-1234-123456789abc',
                'expires_at': expiry.toIso8601String(),
              }),
              200,
            );
          }
          await Future<void>.delayed(const Duration(seconds: 2));
          if (scenario == 'offline') throw http.ClientException('synthetic');
          if (scenario == 'timeout') throw TimeoutException('synthetic');
          if (scenario == 'server-error') {
            return http.Response('{"error":"operation_failed"}', 503);
          }
          if (scenario == 'already-revoked') {
            return http.Response('{"error":"invalid_session"}', 401);
          }
          return http.Response('{"success":true}', 200);
        }),
      ),
    );
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(8),
        child: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('LOGOUT PREVIEW — fake responses only'),
            DropdownButton<String>(
              value: _scenario,
              items: [
                for (final scenario in [
                  'success',
                  'offline',
                  'timeout',
                  'server-error',
                  'already-revoked',
                  'revoked-on-resume',
                  'expired',
                ])
                  DropdownMenuItem(value: scenario, child: Text(scenario)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _scenario = value;
                    _reset();
                  });
                }
              },
            ),
            OutlinedButton(
              onPressed: () => setState(_reset),
              child: const Text('Reset mock session'),
            ),
          ],
        ),
      ),
      Expanded(
        child: MyApp(
          key: ValueKey(_generation),
          session: _session,
          telegram: _Telegram(),
          locale: Locale(AppLocalizations.of(context).localeName),
          openTelegram: () async => false,
        ),
      ),
    ],
  );
}
