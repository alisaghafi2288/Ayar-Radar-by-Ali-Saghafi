import 'dart:convert';

import 'package:http/http.dart' as http;

/// Read-only client for the publicly accessible TSETMC CDN API.
///
/// TSETMC does not publish a stability guarantee for these endpoints.
/// Callers must surface retrieval time and handle stale/empty responses.
class TsetmcClient {
  TsetmcClient({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  static const String _base = 'https://cdn.tsetmc.com/api';
  final http.Client _http;

  Future<Map<String, dynamic>> _getObject(String path) async {
    final uri = Uri.parse('$_base/$path');
    final response = await _http.get(
      uri,
      headers: const {
        'Accept': 'application/json',
        'User-Agent': 'Mozilla/5.0 (compatible; AyarRadar/0.1)',
      },
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw TsetmcException(
        'TSETMC returned HTTP ${response.statusCode} for $path',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const TsetmcException('Unexpected TSETMC response format');
    }
    return decoded;
  }

  /// Resolves the symbol by name at runtime; does not hard-code insCode.
  Future<List<Map<String, dynamic>>> searchInstrument(String symbol) async {
    final encoded = Uri.encodeComponent(symbol);
    final data = await _getObject('Instrument/GetInstrumentSearch/$encoded');
    final rows = data['instrumentSearch'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> instrumentInfo(String insCode) async {
    final data = await _getObject('Instrument/GetInstrumentInfo/$insCode');
    return _unwrap(data, 'instrumentInfo');
  }

  Future<Map<String, dynamic>> closingPriceInfo(String insCode) async {
    final data =
        await _getObject('ClosingPrice/GetClosingPriceInfo/$insCode');
    return _unwrap(data, 'closingPriceInfo');
  }

  /// n=0 requests the full daily history as provided by TSETMC.
  Future<List<Map<String, dynamic>>> dailyHistory(
    String insCode, {
    int days = 0,
  }) async {
    final data = await _getObject(
      'ClosingPrice/GetClosingPriceDailyList/$insCode/$days',
    );
    final rows = data['closingPriceDaily'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> bestLimits(String insCode) async {
    final data = await _getObject('BestLimits/$insCode');
    final rows = data['bestLimits'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> clientType(String insCode) async {
    final data = await _getObject('ClientType/GetClientType/$insCode/1/0');
    return _unwrap(data, 'clientType');
  }

  Map<String, dynamic> _unwrap(
    Map<String, dynamic> data,
    String key,
  ) {
    final value = data[key];
    if (value is Map<String, dynamic>) return value;
    if (value is List && value.isNotEmpty && value.first is Map) {
      return Map<String, dynamic>.from(value.first as Map);
    }
    return const {};
  }

  void close() => _http.close();
}

class TsetmcException implements Exception {
  const TsetmcException(this.message);
  final String message;

  @override
  String toString() => 'TsetmcException: $message';
}
