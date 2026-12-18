import 'package:flutter_test/flutter_test.dart';
import 'package:ayar_radar/analysis/technical_indicators.dart';
import 'package:ayar_radar/data/rahavard_ayar_client.dart';

void main() {
  group('Daily technical indicators', () {
    test('calculates RSI, Stoch RSI, MACD and CCI for rising prices', () {
      final candles = List.generate(80, (index) {
        final close = 100.0 + index;
        return AyarCandle(
          time: DateTime.utc(2026, 1, 1).add(Duration(days: index)),
          open: close - 0.5,
          high: close + 1,
          low: close - 1,
          close: close,
          volume: 1000 + index,
        );
      });

      final result = calculateDailyIndicators(candles);

      expect(result.rsi14, closeTo(100, 0.000001));
      expect(result.stochRsiK, isNotNull);
      expect(result.stochRsiD, isNotNull);
      expect(result.macd, greaterThan(0));
      expect(result.macdSignal, greaterThan(0));
      expect(result.macdHistogram, isNotNull);
      expect(result.cci20, closeTo(126.6667, 0.01));
    });

    test('returns neutral values for a flat market without division errors', () {
      final candles = List.generate(80, (index) {
        return AyarCandle(
          time: DateTime.utc(2026, 1, 1).add(Duration(days: index)),
          open: 100,
          high: 101,
          low: 99,
          close: 100,
          volume: 1000,
        );
      });

      final result = calculateDailyIndicators(candles);

      expect(result.rsi14, 50);
      expect(result.stochRsiK, 0);
      expect(result.stochRsiD, 0);
      expect(result.macd, 0);
      expect(result.macdSignal, 0);
      expect(result.macdHistogram, 0);
      expect(result.cci20, 0);
    });

    test('does not invent values before indicator warm-up completes', () {
      final candles = List.generate(10, (index) {
        final close = 100.0 + index;
        return AyarCandle(
          time: DateTime.utc(2026, 1, 1).add(Duration(days: index)),
          open: close,
          high: close + 1,
          low: close - 1,
          close: close,
          volume: 1000,
        );
      });

      final result = calculateDailyIndicators(candles);

      expect(result.rsi14, isNull);
      expect(result.stochRsiK, isNull);
      expect(result.macd, isNull);
      expect(result.cci20, isNull);
    });
  });
}
