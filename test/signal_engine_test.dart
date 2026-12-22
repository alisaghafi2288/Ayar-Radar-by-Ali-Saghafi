import 'package:flutter_test/flutter_test.dart';
import 'package:ayar_radar/analysis/signal_engine.dart';
import 'package:ayar_radar/data/rahavard_ayar_client.dart';

AyarMarketData marketWith(List<AyarCandle> candles, {required Duration quoteAge}) {
  final now = DateTime.utc(2026, 12, 18, 12);
  final close = candles.last.close;
  return AyarMarketData(
    quote: AyarQuote(
      close: close,
      realClose: close,
      open: close,
      high: close + 1,
      low: close - 1,
      volume: 1000,
      tradeCount: 10,
      timestamp: now.subtract(quoteAge),
      instrumentState: 'open',
    ),
    dailyCandles: candles,
    fundValue: null,
    retrievedAt: now,
  );
}

List<AyarCandle> risingCandles() => List.generate(100, (i) {
      final close = 500.0 + i;
      return AyarCandle(
        time: DateTime.utc(2026, 9, 1).add(Duration(days: i)),
        open: close,
        high: close + 1,
        low: close - 1,
        close: close,
        volume: 1000,
      );
    });

List<AyarCandle> acceleratingDeclineCandles() => List.generate(100, (i) {
      final close = 2000.0 - (i * i * 0.2);
      return AyarCandle(
        time: DateTime.utc(2026, 9, 1).add(Duration(days: i)),
        open: close,
        high: close + 1,
        low: close - 1,
        close: close,
        volume: 1000,
      );
    });

void main() {
  group('Ayar signal radar', () {
    test('suppresses a signal when the exchange quote is stale', () {
      final signal = calculateAyarSignal(
        marketWith(risingCandles(), quoteAge: const Duration(hours: 44)),
      );

      expect(signal.direction, AyarSignalDirection.wait);
      expect(signal.isFresh, isFalse);
      expect(signal.reason, contains('NO TRADE'));
      expect(signal.buyScore, inInclusiveRange(0, 100));
      expect(signal.sellScore, 100 - signal.buyScore);
    });

    test('blocks a fresh sell when Stoch RSI is deeply oversold', () {
      final signal = calculateAyarSignal(
        marketWith(
          acceleratingDeclineCandles(),
          quoteAge: const Duration(minutes: 5),
        ),
      );

      expect(signal.isFresh, isTrue);
      expect(signal.direction, AyarSignalDirection.wait);
      expect(signal.sellScore, lessThan(75));
      expect(signal.reason, contains('oversold'));
      expect(signal.factors.join(' '), contains('SELL BLOCKED'));
    });

    test('does not score when daily history is insufficient', () {
      final shortHistory = risingCandles().take(20).toList();
      final signal = calculateAyarSignal(
        marketWith(shortHistory, quoteAge: const Duration(minutes: 5)),
      );

      expect(signal.direction, AyarSignalDirection.unavailable);
      expect(signal.isFresh, isFalse);
    });
  });
}
