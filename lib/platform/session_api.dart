import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/models/app_session.dart';
import '../data/models/garden_entry_summary.dart';
import '../data/models/session_exception.dart';

/// Calls DamPka's Edge Functions using opaque application sessions.
class SessionApi {
  SessionApi({
    required this._client,
    Uri? functionsBaseUrl,
    this._timeout = const Duration(seconds: 15),
  }) : _baseUrl =
           functionsBaseUrl ??
           Uri.parse('https://kugffyrzcegwykinenjs.supabase.co/functions/v1/');

  final http.Client _client;
  final Uri _baseUrl;
  final Duration _timeout;

  static const _safeErrorCodes = {
    'invalid_request',
    'request_too_large',
    'json_required',
    'origin_not_allowed',
    'server_configuration_error',
    'duplicate_fields',
    'invalid_or_expired_telegram_data',
    'telegram_signature_invalid',
    'invalid_telegram_user',
    'launch_already_used',
    'session_rate_limited',
    'session_creation_failed',
    'database_unavailable',
    'invalid_session',
    'not_found',
    'unsupported_action',
    'operation_failed',
    'server_error',
  };

  Future<AppSession> signIn(String initData) async {
    final json = await _post('telegram-auth', {'initData': initData});
    try {
      return AppSession.fromJson(json);
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  Future<SessionInfo> checkSession(String token) async {
    final json = await _post('dampka-api', {
      'action': 'session.status',
    }, token: token);
    try {
      return SessionInfo.fromJson(json);
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  Future<List<GardenEntrySummary>> listGardens(String token) async {
    final json = await _post('dampka-api', {
      'action': 'gardens.list',
    }, token: token);
    final entries = json['entries'];
    if (entries is! List) throw const SessionException('invalid_response');
    try {
      return entries
          .map((entry) {
            if (entry is! Map<String, dynamic>) {
              throw const FormatException('Invalid garden entry');
            }
            return GardenEntrySummary.fromJson(entry);
          })
          .toList(growable: false);
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  Future<void> logout(String token, {bool allSessions = false}) async {
    final result = await _post('dampka-api', {
      'action': allSessions ? 'session.logout_all' : 'session.logout',
    }, token: token);
    if (result['success'] != true) {
      throw const SessionException('invalid_response');
    }
  }

  Future<Map<String, dynamic>> _post(
    String endpoint,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    try {
      final result = await _client
          .post(
            _baseUrl.resolve(endpoint),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      if (result.statusCode == 401 && endpoint == 'dampka-api') {
        // A proxy can return non-JSON 401 responses. Still discard that session.
        throw const SessionException('invalid_session', statusCode: 401);
      }
      if (result.bodyBytes.length > 1024 * 1024) {
        throw const SessionException('invalid_response');
      }
      final decoded = jsonDecode(utf8.decode(result.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const SessionException('invalid_response');
      }
      if (result.statusCode != 200) {
        final code = decoded['error'];
        throw SessionException(
          _safeErrorCodes.contains(code) ? code as String : 'server_error',
          statusCode: result.statusCode,
        );
      }
      return decoded;
    } on TimeoutException {
      // A lost sign-in response must not automatically reuse launch data.
      throw const SessionException('network_timeout');
    } on http.ClientException {
      throw const SessionException('network_error');
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  void close() => _client.close();
}
