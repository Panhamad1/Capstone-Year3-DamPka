// Development harness: all network responses are fake and labeled as such.
// flutter run -d chrome -t tool/session_preview.dart
import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/services/session_service.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/platform/telegram_service.dart';
import 'package:smart_plant_companion/screens/auth/authentication_gate.dart';

import 'localized_preview.dart';

void main() => runApp(const LocalizedPreview(child: _SessionPreview()));

class _TelegramPreview implements TelegramService {
  _TelegramPreview(this.initData);
  @override
  final String initData;
  @override
  void ready() {}
}

class _SessionPreview extends StatefulWidget {
  const _SessionPreview();
  @override
  State<_SessionPreview> createState() => _SessionPreviewState();
}

class _SessionPreviewState extends State<_SessionPreview> {
  SessionService? _session;
  String _scenario = 'outside';
  int _generation = 0;
  bool _public = false;

  @override
  void initState() {
    super.initState();
    _reset('outside');
  }

  void _reset(String scenario) {
    _session?.dispose();
    _scenario = scenario;
    _public = false;
    _generation++;
    _session = SessionService(
      api: SessionApi(
        client: MockClient((request) async {
          await Future<void>.delayed(const Duration(seconds: 2));
          if (scenario == 'network') throw http.ClientException('synthetic');
          if (scenario == 'timeout') throw TimeoutException('synthetic');
          if (scenario == 'limited') {
            return http.Response('{"error":"session_rate_limited"}', 429);
          }
          if (scenario == 'server') {
            return http.Response('{"error":"server_error"}', 503);
          }
          if (scenario == 'reused') {
            return http.Response('{"error":"launch_already_used"}', 409);
          }
          if (scenario == 'invalid') {
            return http.Response('{"error":"telegram_signature_invalid"}', 401);
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'session_token': List.filled(43, 'a').join(),
              'expires_at': DateTime.now()
                  .toUtc()
                  .add(
                    scenario == 'expired'
                        ? const Duration(seconds: 3)
                        : const Duration(minutes: 5),
                  )
                  .toIso8601String(),
              'user': {'user_id': '12345678-1234-1234-1234-123456789abc'},
            }),
            200,
          );
        }),
      ),
    );
  }

  @override
  void dispose() {
    _session?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('TEST HARNESS — fake responses only')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            spacing: 8,
            children: [
              for (final scenario in [
                'outside',
                'success',
                'network',
                'invalid',
                'reused',
                'timeout',
                'limited',
                'server',
                'expired',
              ])
                OutlinedButton(
                  onPressed: () => setState(() => _reset(scenario)),
                  child: Text(scenario),
                ),
            ],
          ),
        ),
        Expanded(
          child: _public
              ? const Center(
                  child: Text(
                    'Public destination preview. No private records displayed.',
                  ),
                )
              : AuthenticationGate(
                  key: ValueKey(_generation),
                  session: _session!,
                  telegram: _TelegramPreview(
                    _scenario == 'outside' ? '' : 'fake-launch',
                  ),
                  onOpenTelegram: () => ScaffoldMessenger.of(context)
                      .showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Harness only: real app will open https://t.me/dampka_bot/DamPka.',
                          ),
                        ),
                      ),
                  onBrowseLibrary: () => setState(() => _public = true),
                  authenticatedBuilder: (context, info, logout) => const Center(
                    child: Text(
                      'Mock session accepted. This is NOT real Telegram sign-in.',
                    ),
                  ),
                ),
        ),
      ],
    ),
  );
}
