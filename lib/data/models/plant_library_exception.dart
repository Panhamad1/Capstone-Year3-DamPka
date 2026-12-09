/// Safe catalogue errors. Never retain response bodies or request URLs here.
class PlantLibraryException implements Exception {
  const PlantLibraryException(this.code, {this.statusCode});

  final String code;
  final int? statusCode;

  @override
  String toString() => 'PlantLibraryException($code)';
}
