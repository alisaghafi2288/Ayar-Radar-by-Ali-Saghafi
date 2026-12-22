import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Read-only adapter for Rahavard365's publicly reachable Ayar data endpoints.
///
/// These endpoints are undocumented and may change. No credentials, cookies,
/// or account state are sent. The chart endpoint currently returns daily bars;
/// this class does not manufacture intraday candles from daily data.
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

    final assetData = _asMap(results[0]['data']);
    final chartData = results[1]['data'];
    if (assetData.isEmpty || chartData is! List) {
      throw const FormatException('Rahavard returned an unexpected data schema.');
    }

    final quote = AyarQuote.fromJson(assetData);
    final rawFundValues = assetData['fund_values'];
    final fundValues = rawFundValues is List
        ? rawFundValues
            .whereType<Map>()
            .map((item) => AyarFundValue.fromJson(
                  Map<String, dynamic>.from(item),
                ))
            .toList()
        : <AyarFundValue>[];
    fundValues.sort((a, b) => b.date.compareTo(a.date));
    AyarFundValue? latestFundValue;
    for (final value in fundValues) {
      if (value.redemptionPrice > 0) {
        latestFundValue = value;
        break;
      }
    }
    final candles = chartData
        .whereType<Map>()
        .map((item) => AyarCandle.fromJson(Map<String, dynamic>.from(item)))
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));

    if (candles.isEmpty) {
      throw const FormatException('Rahavard returned no daily candles.');
    }
    _validateChronology(candles);

    return AyarMarketData(
      quote: quote,
      dailyCandles: mergeLatestQuoteIntoDailyBars(candles, quote),
      fundValue: latestFundValue,
      retrievedAt: DateTime.now().toUtc(),
    );
  }

  Future<Map<String, dynamic>> _getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final uri = Uri.https(_host, path, query);
    final cacheKey = 'rahavard_cache_v1_${base64Url.encode(utf8.encode(uri.toString()))}';
    final preferences = await SharedPreferences.getInstance();
    Object? lastNetworkError;

    // Retry transient DNS/socket/timeout failures with short backoff.
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final response = await _http
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 15));

        if (response.statusCode != 200) {
          throw RahavardHttpException(response.statusCode, path);
        }
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is! Map) {
          throw const FormatException('Rahavard response is not a JSON object.');
        }
        final result = Map<String, dynamic>.from(decoded);
        await preferences.setString(cacheKey, jsonEncode(result));
        return result;
      } on SocketException catch (error) {
        lastNetworkError = error;
      } on TimeoutException catch (error) {
        lastNetworkError = error;
      } on http.ClientException catch (error) {
        lastNetworkError = error;
      }

      if (attempt < 2) {
        await Future<void>.delayed(Duration(seconds: attempt + 1));
      }
    }

    // A previously validated response can keep the dashboard populated.
    // Its original exchange timestamp is preserved, so stale-signal guards
    // in the signal engine continue to suppress outdated BUY/SELL signals.
    final cached = preferences.getString(cacheKey);
    if (cached != null) {
      final decoded = jsonDecode(cached);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }

    if (lastNetworkError != null) throw lastNetworkError;
    throw const SocketException('Rahavard network request failed.');
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  void close() => _http.close();
}

class RahavardHttpException implements Exception {
  const RahavardHttpException(this.statusCode, this.path);

  final int statusCode;
  final String path;

  @override
  String toString() => 'Rahavard HTTP $statusCode for $path';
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

    final quote = AyarQuote(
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

    if (quote.high < quote.low ||
        quote.high < quote.open ||
        quote.high < quote.realClose ||
        quote.low > quote.open ||
        quote.low > quote.realClose ||
        quote.volume < 0 ||
        quote.tradeCount < 0) {
      throw const FormatException('Rahavard returned an invalid quote OHLCV.');
    }
    return quote;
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
        candle.low > candle.close ||
        candle.volume < 0) {
      throw const FormatException('Rahavard returned an invalid OHLCV candle.');
    }
    return candle;
  }

  AyarCandle copyWith({
    double? open,
    double? high,
    double? low,
    double? close,
    int? volume,
  }) =>
      AyarCandle(
        time: time,
        open: open ?? this.open,
        high: high ?? this.high,
        low: low ?? this.low,
        close: close ?? this.close,
        volume: volume ?? this.volume,
      );
}

class AyarFundValue {
  const AyarFundValue({
    required this.date,
    required this.bidPrice,
    required this.redemptionPrice,
    required this.statisticalPrice,
    required this.totalNav,
    required this.units,
  });

  final DateTime date;
  final double bidPrice;
  final double redemptionPrice;
  final double statisticalPrice;
  final double totalNav;
  final int units;

  double? get perUnitNavFromAssets =>
      totalNav > 0 && units > 0 ? totalNav / units : null;

  factory AyarFundValue.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date'];
    if (rawDate is! String || rawDate.isEmpty) {
      throw const FormatException('Fund valuation date is missing.');
    }
    return AyarFundValue(
      date: DateTime.parse(rawDate).toUtc(),
      bidPrice: _number(json['bid_price']),
      redemptionPrice: _number(json['redemption_price']),
      statisticalPrice: _number(json['statistical_price']),
      totalNav: _number(json['nav']),
      units: _number(json['units']).round(),
    );
  }
}

class AyarMarketData {
  const AyarMarketData({
    required this.quote,
    required this.dailyCandles,
    required this.fundValue,
    required this.retrievedAt,
  });

  final AyarQuote quote;
  final List<AyarCandle> dailyCandles;
  final AyarFundValue? fundValue;
  final DateTime retrievedAt;

  DateTime get latestCandleTime => dailyCandles.last.time;

  Duration get quoteAge => retrievedAt.difference(quote.timestamp);

  bool get quoteIsFromFuture => quote.timestamp.isAfter(retrievedAt.add(const Duration(minutes: 2)));

  double? get premiumDiscountPercent {
    final nav = fundValue?.redemptionPrice ?? 0;
    if (nav <= 0) return null;
    return (quote.realClose / nav - 1) * 100;
  }

  /// True only when the quote's exchange timestamp is on the latest candle's
  /// Tehran trading date. Tehran's calendar date is evaluated at UTC+03:30,
  /// independent of the phone's local timezone.
  bool get latestDailyBarIncludesQuote =>
      !quote.timestamp.isBefore(latestCandleTime) &&
      _tehranDateKey(quote.timestamp) == _tehranDateKey(latestCandleTime);
}

List<AyarCandle> mergeLatestQuoteIntoDailyBars(
  List<AyarCandle> source,
  AyarQuote quote,
) {
  final candles = List<AyarCandle>.of(source);
  if (candles.isEmpty || quote.timestamp.isBefore(candles.last.time)) {
    return List.unmodifiable(candles);
  }

  final last = candles.last;
  if (_tehranDateKey(quote.timestamp) == _tehranDateKey(last.time)) {
    final high = quote.high > last.high ? quote.high : last.high;
    final low = quote.low < last.low ? quote.low : last.low;
    candles[candles.length - 1] = last.copyWith(
      high: high,
      low: low,
      close: quote.realClose,
      volume: quote.volume > last.volume ? quote.volume : last.volume,
    );
  } else if (quote.timestamp.isAfter(last.time)) {
    candles.add(AyarCandle(
      time: quote.timestamp,
      open: quote.open,
      high: quote.high,
      low: quote.low,
      close: quote.realClose,
      volume: quote.volume,
    ));
  }
  return List.unmodifiable(candles);
}

String _tehranDateKey(DateTime utc) {
  final tehran = utc.toUtc().add(const Duration(hours: 3, minutes: 30));
  final month = tehran.month.toString().padLeft(2, '0');
  final day = tehran.day.toString().padLeft(2, '0');
  return '${tehran.year}-$month-$day';
}

void _validateChronology(List<AyarCandle> candles) {
  for (var i = 1; i < candles.length; i++) {
    if (!candles[i].time.isAfter(candles[i - 1].time)) {
      throw const FormatException('Rahavard candles are duplicated or out of order.');
    }
  }
}

double _number(dynamic value) {
  if (value is num && value.isFinite) return value.toDouble();
  final parsed = double.tryParse(value?.toString() ?? '');
  if (parsed == null || !parsed.isFinite) {
    throw const FormatException('Rahavard returned a non-numeric market value.');
  }
  return parsed;
}
