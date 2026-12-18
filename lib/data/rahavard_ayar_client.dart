import 'dart:convert';

import 'package:http/http.dart' as http;

/// Read-only adapter for the publicly visible Rahavard365 Ayar asset page.
///
/// The observed endpoints are undocumented and may change. This client sends
/// no credentials and never attempts to bypass account or geographic controls.
class RahavardAyarClient {
  RahavardAyarClient({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  static const String assetId = '4475';
  static const String _host = 'rahavard365.com';

  final http.Client _http;

  Future<AyarMarketData> fetchMarketData() async {
    final results = await Future.wait([
      _getJson('/api/v2/asset/$assetId'),
      _getJson(
        '/api/v2/chart/light-bars',
        query: const {'symbol': 'exchange.asset:4475:real_close'},
      ),
    ]);

    final assetRoot = results[0] as Map<String, dynamic>;
    final chartRoot = results[1] as Map<String, dynamic>;
    final assetData = _asMap(assetRoot['data']);
    final chartData = chartRoot['data'];

    if (assetData.isEmpty || chartData is! List) {
      throw const FormatException('Rahavard returned an unexpected data schema.');
    }

    final quote = AyarQuote.fromJson(assetData);
    final candles = chartData
        .whereType<Map>()
        .map((item) => AyarCandle.fromJson(Map<String, dynamic>.from(item)))
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));

    if (candles.isEmpty) {
      throw const FormatException('Rahavard returned no daily candles.');
    }
    return AyarMarketData(quote: quote, dailyCandles: candles);
  }

  Future<Map<String, dynamic>> _getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final uri = Uri.https(_host, path, query);
    final response = await _http
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw HttpException(
        'Rahavard request failed (${response.statusCode}) for $path',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map) {
      throw const FormatException('Rahavard response is not a JSON object.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  void close() => _http.close();
}

class HttpException implements Exception {
  const HttpException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AyarQuote {
  const AyarQuote({
    required this.close,
    required this.realClose,
    required this.open,
    required this.high,
    required this.low,
    required this.volume,
    required this.tradeCount,
    required this.timestamp,
    required this.instrumentState,
  });

  final double close;
  final double realClose;
  final double open;
  final double high;
  final double low;
  final int volume;
  final int tradeCount;
  final DateTime timestamp;
  final String instrumentState;

  factory AyarQuote.fromJson(Map<String, dynamic> root) {
    final trade = root['last_trade'];
    if (trade is! Map) {
      throw const FormatException('Rahavard asset response has no last_trade.');
    }
    final t = Map<String, dynamic>.from(trade);
    final rawTime = t['end_date_time'];
    if (rawTime is! String || rawTime.isEmpty) {
      throw const FormatException('Rahavard quote timestamp is missing.');
    }
    final asset = root['asset'] is Map
        ? Map<String, dynamic>.from(root['asset'] as Map)
        : <String, dynamic>{};
    final state = asset['instrument_state'] is Map
        ? Map<String, dynamic>.from(asset['instrument_state'] as Map)
        : <String, dynamic>{};

    return AyarQuote(
      close: _number(t['close_price']),
      realClose: _number(t['real_close_price']),
      open: _number(t['open_price']),
      high: _number(t['high_price']),
      low: _number(t['low_price']),
      volume: _number(t['volume']).round(),
      tradeCount: _number(t['trade_count']).round(),
      timestamp: DateTime.parse(rawTime).toUtc(),
      instrumentState: (state['description'] ?? 'unknown').toString(),
    );
  }
}

class AyarCandle {
  const AyarCandle({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  final DateTime time;
  final double open;
  final double high;
  final double low;
  final double close;
  final int volume;

  factory AyarCandle.fromJson(Map<String, dynamic> json) {
    final rawTime = json['utc'];
    if (rawTime is! String || rawTime.isEmpty) {
      throw const FormatException('Candle timestamp is missing.');
    }
    final candle = AyarCandle(
      time: DateTime.parse(rawTime).toUtc(),
      open: _number(json['open']),
      high: _number(json['high']),
      low: _number(json['low']),
      close: _number(json['close']),
      volume: _number(json['volume']).round(),
    );
    if (candle.high < candle.low ||
        candle.high < candle.open ||
        candle.high < candle.close ||
        candle.low > candle.open ||
        candle.low > candle.close) {
      throw const FormatException('Rahavard returned an invalid OHLC candle.');
    }
    return candle;
  }
}

class AyarMarketData {
  const AyarMarketData({required this.quote, required this.dailyCandles});

  final AyarQuote quote;
  final List<AyarCandle> dailyCandles;

  DateTime get latestCandleTime => dailyCandles.last.time;
}

double _number(dynamic value) {
  if (value is num) return value.toDouble();
  final parsed = double.tryParse(value?.toString() ?? '');
  if (parsed == null || !parsed.isFinite) {
    throw const FormatException('Rahavard returned a non-numeric market value.');
  }
  return parsed;
}
