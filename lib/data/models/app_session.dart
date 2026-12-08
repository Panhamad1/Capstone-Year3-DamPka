/// Identity and expiry returned by the trusted backend.
class SessionInfo {
  const SessionInfo({required this.userId, required this.expiresAt});

  final String userId;
  final DateTime expiresAt;

  factory SessionInfo.fromJson(Map<String, dynamic> json) {
    final userId = json['user_id'];
    final expiry = json['expires_at'];
    if (userId is! String ||
        !RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
          caseSensitive: false,
        ).hasMatch(userId) ||
        expiry is! String ||
        !RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(expiry)) {
      throw const FormatException('Invalid session response');
    }
    final expiresAt = DateTime.tryParse(expiry);
    if (expiresAt == null) {
      throw const FormatException('Invalid session expiry');
    }
    return SessionInfo(userId: userId, expiresAt: expiresAt.toUtc());
  }
}

/// Keep this object in memory. Never print it or persist its token.
class AppSession {
  const AppSession({
    required this.accessToken,
    required this.info,
    this.displayName,
  });

  final String accessToken;
  final SessionInfo info;
  final String? displayName;

  factory AppSession.fromJson(Map<String, dynamic> json) {
    final token = json['session_token'];
    final user = json['user'];
    if (json['success'] != true ||
        token is! String ||
        !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token) ||
        user is! Map<String, dynamic> ||
        (user['display_name'] != null && user['display_name'] is! String)) {
      throw const FormatException('Invalid authentication response');
    }
    return AppSession(
      accessToken: token,
      info: SessionInfo.fromJson({
        'user_id': user['user_id'],
        'expires_at': json['expires_at'],
      }),
      displayName: user['display_name'] as String?,
    );
  }
}
