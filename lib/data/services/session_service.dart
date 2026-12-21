import '../../platform/session_api.dart';
import '../models/app_session.dart';
import '../models/garden_entry_summary.dart';
import '../models/session_exception.dart';
import '../models/garden_care_snapshot.dart';
import '../models/garden_care_edit.dart';
import '../models/garden_care_change.dart';
import '../models/garden_photo.dart';
import '../models/garden_setup_draft.dart';
import '../models/saved_garden_reminder.dart';

/// Owns the in-memory session. The UI never needs to handle its token.
class SessionService {
  SessionService({required this._api, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final SessionApi _api;
  final DateTime Function() _now;
  AppSession? _session;
  bool _signingIn = false;
  bool _launchAttempted = false;
  bool _disposed = false;
  int _generation = 0;

  SessionInfo? get sessionInfo => _activeSession?.info;
  String? get displayName => _activeSession?.displayName;
  bool get requiresFreshLaunch => _launchAttempted && _activeSession == null;

  AppSession? get _activeSession {
    final current = _session;
    return !_disposed &&
            current != null &&
            current.info.expiresAt.isAfter(_now())
        ? current
        : null;
  }

  Future<void> signIn(String initData) async {
    if (_disposed) throw const SessionException('service_closed');
    if (_signingIn) throw const SessionException('operation_in_progress');
    if (_activeSession != null) return;
    if (initData.isEmpty) throw const SessionException('open_in_telegram');
    if (_launchAttempted) throw const SessionException('reopen_telegram');

    _signingIn = true;
    _launchAttempted = true;
    final generation = ++_generation;
    try {
      final issued = await _api.signIn(initData);
      if (generation != _generation || _disposed) {
        // Logout/disposal may have happened while sign-in was in flight.
        // Revoke a late-issued session if the network still allows it.
        try {
          await _api.logout(issued.accessToken);
        } on SessionException {
          // No active local session is restored. Server expiry remains the fallback.
        }
        return;
      }
      if (!issued.info.expiresAt.isAfter(_now())) {
        throw const SessionException('invalid_session');
      }
      _session = issued;
    } finally {
      _signingIn = false;
    }
  }

  Future<void> verifySession() async {
    final current = _requireSession();
    final generation = _generation;
    final info = await _withSession(
      (session) => _api.checkSession(session.accessToken),
    );
    if (generation != _generation || _disposed) {
      throw const SessionException('invalid_session');
    }
    if (info.userId != current.info.userId) {
      _session = null;
      _generation++;
      throw const SessionException('invalid_response');
    }
    if (!info.expiresAt.isAfter(_now())) {
      _session = null;
      _generation++;
      throw const SessionException('invalid_session');
    }
    _session = AppSession(
      accessToken: current.accessToken,
      info: info,
      displayName: current.displayName,
    );
  }

  Future<List<GardenEntrySummary>> listGardens() {
    return _withSession((session) => _api.listGardens(session.accessToken));
  }

  /// Restores an existing opaque credential only after the server verifies it.
  /// Used by the loopback staging harness; it never accepts a claimed identity.
  Future<void> restoreSession(String token) async {
    if (_disposed) throw const SessionException('service_closed');
    if (_signingIn) throw const SessionException('operation_in_progress');
    if (!RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token)) {
      throw const SessionException('invalid_session', statusCode: 401);
    }
    _session = null;
    final generation = ++_generation;
    final info = await _api.checkSession(token);
    if (_disposed ||
        generation != _generation ||
        !info.expiresAt.isAfter(_now())) {
      throw const SessionException('invalid_session', statusCode: 401);
    }
    _session = AppSession(accessToken: token, info: info);
  }

  Future<
    ({List<GardenEntrySummary> entries, List<SavedGardenReminder> reminders})
  >
  gardenDashboard() =>
      _withSession((s) => _api.getGardenDashboard(s.accessToken));
  Future<GardenCareSnapshot> gardenWorkspace(String id) =>
      _withSession((s) => _api.getGardenWorkspace(s.accessToken, id));
  Future<void> saveGardenPlan(GardenCareEdit edit) =>
      _withSession((s) => _api.saveGardenCare(s.accessToken, edit));
  Future<void> changeGarden(GardenCareChange change) =>
      _withSession((s) => _api.changeGardenCare(s.accessToken, change));
  Future<GardenSetupReceipt> createGarden(GardenSetupOperation operation) =>
      _withSession((s) => _api.createGarden(s.accessToken, operation));
  Future<List<SavedGardenReminder>> reminders() =>
      _withSession((s) => _api.listReminders(s.accessToken));
  Future<GardenHistoryPage> gardenHistory(String id, int offset) =>
      _withSession(
        (s) => _api.getGardenHistory(s.accessToken, id, offset: offset),
      );
  Future<GardenPhotoPage> gardenPhotos(String id, int offset) => _withSession(
    (s) => _api.listGardenPhotos(s.accessToken, id, offset: offset),
  );
  Future<GardenPhotoImage> gardenPhoto(String entry, String photo) =>
      _withSession((s) => _api.getGardenPhoto(s.accessToken, entry, photo));
  Future<void> uploadGardenPhoto(GardenPhotoUpload upload) =>
      _withSession((s) => _api.uploadGardenPhoto(s.accessToken, upload));
  Future<void> deleteGardenPhoto(
    String entry,
    String photo,
    String operation,
  ) => _withSession(
    (s) => _api.deleteGardenPhoto(s.accessToken, entry, photo, operation),
  );

  AppSession _requireSession() {
    final current = _activeSession;
    if (current == null) {
      _session = null;
      throw const SessionException('invalid_session', statusCode: 401);
    }
    return current;
  }

  Future<T> _withSession<T>(Future<T> Function(AppSession) operation) async {
    final current = _requireSession();
    final generation = _generation;
    try {
      final result = await operation(current);
      if (generation != _generation || _disposed || _activeSession == null) {
        throw const SessionException('invalid_session');
      }
      return result;
    } on SessionException catch (error) {
      if (error.statusCode == 401 &&
          _session?.accessToken == current.accessToken) {
        _session = null;
        _generation++;
      }
      rethrow;
    }
  }

  Future<void> logout({bool allSessions = false}) async {
    final current = _session;
    _session = null;
    _generation++;
    if (current == null) return;
    try {
      await _api.logout(current.accessToken, allSessions: allSessions);
    } on SessionException catch (error) {
      if (error.statusCode != 401 || allSessions) {
        // The UI must say server revocation is unconfirmed if this fails offline.
        throw const SessionException('logout_not_confirmed');
      }
    }
  }

  void dispose() {
    _disposed = true;
    _session = null;
    _generation++;
    _api.close();
  }
}
