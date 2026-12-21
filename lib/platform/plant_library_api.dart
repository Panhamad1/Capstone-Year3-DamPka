import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../data/models/plant_details_preview_data.dart';
import '../data/models/plant_library_exception.dart';
import '../data/models/plant_library_page.dart';
import '../data/models/plant_summary.dart'
    show plantLibraryCategories, plantLibraryDifficulties;

/// Adapter for the approved public catalogue contract (not deployed yet).
/// Publication/rights checks belong on the server, not in this HTTP client.
/// The caller owns the injected client and must close it when finished.
class PlantLibraryApi {
  PlantLibraryApi({
    required this._client,
    Uri? functionsBaseUrl,
    bool allowLocalPreview = false,
    Duration timeout = const Duration(seconds: 15),
  }) : _baseUrl =
           functionsBaseUrl ??
           Uri.parse('https://kugffyrzcegwykinenjs.supabase.co/functions/v1/'),
       _timeout = timeout {
    final localPreview =
        allowLocalPreview &&
        _baseUrl.scheme == 'http' &&
        _baseUrl.host == '127.0.0.1' &&
        (_baseUrl.port == 8000 || _baseUrl.port == 7357);
    if ((_baseUrl.scheme != 'https' && !localPreview) ||
        _baseUrl.host.isEmpty ||
        _baseUrl.userInfo.isNotEmpty ||
        _baseUrl.hasQuery ||
        _baseUrl.hasFragment ||
        !_baseUrl.path.endsWith('/') ||
        timeout <= Duration.zero) {
      throw ArgumentError('Invalid catalogue HTTP configuration');
    }
  }

  final http.Client _client;
  final Uri _baseUrl;
  final Duration _timeout;

  static const _maxResponseBytes = 1024 * 1024;

  Future<PlantLibraryPage> listPlants({
    String query = '',
    String? category,
    String? difficulty,
    int limit = 20,
    int offset = 0,
  }) async {
    final search = query.trim();
    if (search.runes.length > 100 ||
        (category != null && !plantLibraryCategories.contains(category)) ||
        (difficulty != null &&
            !plantLibraryDifficulties.contains(difficulty)) ||
        limit < 1 ||
        limit > 50 ||
        offset < 0) {
      throw const PlantLibraryException('invalid_request');
    }

    return _read({
      'action': 'list',
      'query': search,
      'category': category,
      'difficulty': difficulty,
      'limit': limit,
      'offset': offset,
    }, (json) => _page(json, limit: limit, offset: offset));
  }

  Future<PlantDetailsPreviewData?> getPlantDetails(String plantId) async {
    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{0,79}$').hasMatch(plantId)) {
      throw const PlantLibraryException('invalid_request');
    }
    try {
      return await _read({'action': 'detail', 'plant_id': plantId}, (json) {
        final page = _page(json, limit: 1, offset: 0);
        if (page.totalMatches != 1 || page.plants.single.plantId != plantId) {
          throw const FormatException('Unexpected catalogue plant');
        }
        return PlantDetailsPreviewData.fromCatalogue(
          page.plants.single,
          json['data'] as Map<String, dynamic>,
        );
      });
    } on PlantLibraryException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  PlantLibraryPage _page(
    Map<String, dynamic> json, {
    required int limit,
    required int offset,
  }) {
    final page = PlantLibraryPage.fromJson(json);
    if (page.limit != limit || page.offset != offset) {
      throw const FormatException('Unexpected catalogue pagination');
    }
    return page;
  }

  Future<T> _read<T>(
    Map<String, Object?> body,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final request = http.Request('POST', _baseUrl.resolve('plant-library'))
      ..followRedirects = false
      ..headers.addAll({
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      })
      ..body = jsonEncode(body);

    try {
      // One deadline covers both connection and response-body delivery.
      final response = await _send(request).timeout(_timeout);
      final contentType = response.headers['content-type']
          ?.split(';')
          .first
          .trim()
          .toLowerCase();
      if (contentType != 'application/json') {
        throw const PlantLibraryException('invalid_response');
      }
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is! Map<String, dynamic>) {
        throw const PlantLibraryException('invalid_response');
      }
      return parse(json);
    } on TimeoutException {
      throw const PlantLibraryException('network_timeout');
    } on http.ClientException {
      throw const PlantLibraryException('network_error');
    } on FormatException {
      throw const PlantLibraryException('invalid_response');
    }
  }

  Future<http.Response> _send(http.Request request) async {
    final response = await _client.send(request);
    if (response.statusCode != 200) {
      // Drain no error body: status alone supplies a safe, predictable code.
      // This also handles HTML errors generated by a proxy or gateway.
      // Cleanup must not delay reporting an already-known HTTP failure.
      // Some stream implementations acknowledge cancellation asynchronously.
      unawaited(
        response.stream.listen(null).cancel().catchError((Object _) {}),
      );
      throw PlantLibraryException(switch (response.statusCode) {
        400 => 'invalid_request',
        405 => 'method_not_allowed',
        415 => 'unsupported_media_type',
        429 => 'rate_limited',
        >= 500 => 'catalogue_unavailable',
        _ => 'http_error',
      }, statusCode: response.statusCode);
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      if (bytes.length + chunk.length > _maxResponseBytes) {
        throw const PlantLibraryException('invalid_response');
      }
      bytes.add(chunk);
    }
    return http.Response.bytes(
      bytes.takeBytes(),
      response.statusCode,
      headers: response.headers,
    );
  }
}
