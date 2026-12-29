import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../data/models/app_session.dart';
import '../data/models/garden_care_snapshot.dart';
import '../data/models/garden_care_edit.dart';
import '../data/models/garden_care_change.dart';
import '../data/models/saved_garden_reminder.dart';
import '../data/models/garden_photo.dart';
import '../data/models/garden_entry_summary.dart';
import '../data/models/garden_setup_draft.dart';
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
    'staging_tester_required',
    'invalid_telegram_user',
    'launch_already_used',
    'session_rate_limited',
    'session_creation_failed',
    'database_unavailable',
    'invalid_session',
    'not_found',
    'unsupported_action',
    'operation_failed',
    'operation_conflict',
    'plan_conflict',
    'plant_not_found',
    'invalid_stage',
    'server_error',
    'invalid_photo',
    'photo_unavailable',
    'photo_entry_full',
    'photo_account_full',
    'photo_storage_full',
    'photo_day_limit',
    'photo_minute_limit',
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

  Future<GardenCareSnapshot> getGardenCare(String token, String entryId) async {
    final json = await _post('dampka-api', {
      'action': 'gardens.get',
      'garden_entry_id': entryId,
    }, token: token);
    try {
      return GardenCareSnapshot.fromJson(json, entryId);
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  Future<({List<GardenEntrySummary> entries,List<SavedGardenReminder> reminders})> getGardenDashboard(String token)async{
    final json=await _post('dampka-api',{'action':'gardens.list'},token:token);
    try{
      final rawEntries=json['entries'],rawReminders=json['reminders'];
      if(rawEntries is! List||rawEntries.length>1000||rawReminders is! List||rawReminders.length>1000)throw const FormatException('Invalid garden dashboard');
      final entries=rawEntries.map((e){if(e is! Map<String,dynamic>)throw const FormatException('Invalid entry');return GardenEntrySummary.fromJson(e);}).toList(growable:false);
      final reminders=rawReminders.map(SavedGardenReminder.fromJson).toList(growable:false);
      if(entries.map((e)=>e.id).toSet().length!=entries.length||reminders.any((r)=>!entries.any((e)=>e.id==r.entry.id&&e.plantId==r.entry.plantId))){
        throw const FormatException('Mismatched reminders');
      }
      return (entries:entries,reminders:reminders);
    }on FormatException{throw const SessionException('invalid_response');}
  }

  Future<void> saveGardenCare(String token, GardenCareEdit edit) async {
    final result = await _post('dampka-api', edit.toRequest(), token: token);
    if (result['success'] != true ||
        result['garden_entry_id'] != edit.entryId) {
      throw const SessionException('invalid_response');
    }
  }

  Future<GardenCareSnapshot> getGardenWorkspace(
    String token,
    String entryId,
  ) async {
    final json = await _post('dampka-api', {
      'action': 'gardens.care.get',
      'garden_entry_id': entryId,
    }, token: token);
    try {
      return GardenCareSnapshot.fromJson(json, entryId);
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  Future<List<SavedGardenReminder>> listReminders(String token) async {
    final result = await _post('dampka-api', {
      'action': 'reminders.list',
    }, token: token);
    try {
      final rows = result['reminders'];
      if (rows is! List || rows.length > 1000) {
        throw const FormatException('Invalid reminders');
      }
      return rows.map(SavedGardenReminder.fromJson).toList(growable: false);
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  Future<void> changeGardenCare(String token, GardenCareChange change) async {
    final result = await _post('dampka-api', change.toRequest(), token: token);
    if (result['success'] != true ||
        result['garden_entry_id'] != change.entryId) {
      throw const SessionException('invalid_response');
    }
  }

  Future<GardenHistoryPage> getGardenHistory(
    String token,
    String entryId, {
    int offset = 0,
  }) async {
    final json = await _post('dampka-api', {
      'action': 'gardens.history',
      'garden_entry_id': entryId,
      'offset': offset,
    }, token: token);
    try {
      return GardenHistoryPage.fromJson(json, offset);
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  Future<GardenPhotoPage> listGardenPhotos(
    String token,
    String entryId, {
    int offset = 0,
  }) async {
    final json = await _post('garden-photos', {
      'action': 'list',
      'garden_entry_id': entryId,
      'offset': offset,
    }, token: token);
    try {
      final page = GardenPhotoPage.fromJson(json);
      if (page.nextOffset != null &&
          (page.nextOffset != offset + 50 || page.photos.length != 50)) {
        throw const FormatException('Invalid journal pagination');
      }
      return page;
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  Future<void> uploadGardenPhoto(String token, GardenPhotoUpload upload) async {
    final json = await _post('garden-photos', upload.toRequest(), token: token);
    try {
      final photo = GardenPhoto.fromJson(json['photo']);
      if (photo.caption != upload.caption ||
          photo.mimeType != upload.mimeType ||
          photo.takenAt != upload.takenAt?.toUtc()) {
        throw const FormatException('Unexpected saved photo');
      }
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  Future<GardenPhotoImage> getGardenPhoto(
    String token,
    String entryId,
    String photoId,
  ) async {
    final json = await _post(
      'garden-photos',
      {'action': 'get', 'garden_entry_id': entryId, 'photo_id': photoId},
      token: token,
      maxResponseBytes: 8 * 1024 * 1024,
    );
    try {
      final photo = GardenPhoto.fromJson(json['photo']),
          encoded = json['bytes'];
      if (photo.id != photoId ||
          encoded is! String ||
          encoded.length > 6990508) {
        throw const FormatException('Invalid private image');
      }
      final bytes = base64Decode(encoded);
      if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
        throw const FormatException('Invalid private image');
      }
      validateGardenPhotoBytes(bytes, photo.mimeType);
      return (photo: photo, bytes: Uint8List.fromList(bytes));
    } on FormatException {
      throw const SessionException('invalid_response');
    }
  }

  Future<void> deleteGardenPhoto(
    String token,
    String entryId,
    String photoId,
    String operationId,
  ) async {
    final json = await _post('garden-photos', {
      'action': 'delete',
      'garden_entry_id': entryId,
      'photo_id': photoId,
      'operation_id': operationId,
    }, token: token);
    if (json['success'] != true || json['photo_id'] != photoId) {
      throw const SessionException('invalid_response');
    }
  }

  Future<GardenSetupReceipt> createGarden(
    String token,
    GardenSetupOperation operation,
  ) async {
    final draft = operation.draft;
    final result = await _post('dampka-api', {
      'action': 'gardens.create',
      'operation_id': operation.id,
      'plant_id': draft.details.plant.plantId,
      'start_date': draft.startDate.toIso8601String().split('T').first,
      'nickname': draft.nickname,
      'stage_id': draft.stage?.id,
      'check_days': draft.checkIntervalDays,
      'conditions': {
        for (final entry in draft.conditions.entries)
          switch (entry.key) {
            GrowingCondition.climate => 'climate_option',
            GrowingCondition.place => 'growing_place',
            GrowingCondition.sunlight => 'sunlight_option',
            GrowingCondition.potSize => 'pot_size',
            GrowingCondition.medium => 'potting_mix',
            GrowingCondition.rain => 'rain_exposure',
          }: entry.value,
      },
    }, token: token);
    final id = result['garden_entry_id'];
    if (id is! String ||
        id.length != 36 ||
        !RegExp(
          r'^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
          caseSensitive: false,
        ).hasMatch(id)) {
      throw const SessionException('invalid_response');
    }
    return GardenSetupReceipt(entryId: id, draft: draft);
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
    int maxResponseBytes = 1024 * 1024,
  }) async {
    try {
      final request = http.Request('POST', _baseUrl.resolve(endpoint))
        ..followRedirects = false
        ..headers.addAll({
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        })
        ..body = jsonEncode(body);
      final result = await (() async {
        final streamed = await _client.send(request);
        if (streamed.statusCode == 401 &&
            (endpoint == 'dampka-api' || endpoint == 'garden-photos')) {
          unawaited(
            streamed.stream.listen(null).cancel().catchError((Object _) {}),
          );
          throw const SessionException('invalid_session', statusCode: 401);
        }
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in streamed.stream) {
          if (bytes.length + chunk.length > maxResponseBytes) {
            throw const SessionException('invalid_response');
          }
          bytes.add(chunk);
        }
        return http.Response.bytes(
          bytes.takeBytes(),
          streamed.statusCode,
          headers: streamed.headers,
        );
      })().timeout(_timeout);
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
