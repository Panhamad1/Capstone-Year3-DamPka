/// Safe error codes for the UI. Response bodies and credentials are excluded.
class SessionException implements Exception {
  const SessionException(this.code, {this.statusCode});

  final String code;
  final int? statusCode;

  @override
  String toString() => 'SessionException($code)';
}
