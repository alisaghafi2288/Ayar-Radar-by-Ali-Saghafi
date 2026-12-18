import 'package:flutter_test/flutter_test.dart';
import 'package:ayar_radar/data/rahavard_ayar_client.dart';

void main() {
  group('Rahavard Ayar models', () {
    test('parses quote and preserves the exchange timestamp', () {
      final quote = AyarQuote.fromJson({
        'asset': {
          'instrument_state': {'description': 'مجاز'},
        },
        'last_trade': {
          'end_date_time': '2026-12-16T18:00:00.074+03:30',
          'close_price': 671709,
          'real_close_price': 671841,
          'open_price': 675540,
          'high_price': 679999,
          'low_price': 667500,
          'volume': 55660888,
          'trade_count': 59057,
        },
      });

      expect(quote.realClose, 671841);
      expect(quote.close, 671709);
      expect(quote.volume, 55660888);
      expect(quote.instrumentState, 'مجاز');
      expect(quote.timestamp.toUtc(), DateTime.parse('2026-12-16T14:30:00.074Z'));
    });

    test('parses a daily OHLCV candle', () {
      final candle = AyarCandle.fromJson({
        'utc': '2026-12-16T18:00:00+03:30',
        'open': 675540,
        'high': 679999,
        'low': 667500,
        'close': 671841,
        'volume': 55660888,
      });

      expect(candle.open, 675540);
      expect(candle.high, 679999);
      expect(candle.low, 667500);
      expect(candle.close, 671841);
      expect(candle.volume, 55660888);
    });


    test('updates the active daily candle with a newer same-day quote', () {
      final original = AyarCandle(
        time: DateTime.parse('2026-12-16T14:30:00Z'),
        open: 675540,
        high: 679999,
        low: 667500,
        close: 670000,
        volume: 50000000,
      );
      final quote = AyarQuote(
        close: 671700,
        realClose: 671841,
        open: 675540,
        high: 681000,
        low: 666000,
        volume: 55660888,
        tradeCount: 59057,
        timestamp: DateTime.parse('2026-12-16T14:31:00Z'),
        instrumentState: 'مجاز',
      );

      final merged = mergeLatestQuoteIntoDailyBars([original], quote);

      expect(merged, hasLength(1));
      expect(merged.single.close, 671841);
      expect(merged.single.high, 681000);
      expect(merged.single.low, 666000);
      expect(merged.single.volume, 55660888);
    });

    test('does not overwrite a newer candle with an older quote', () {
      final original = AyarCandle(
        time: DateTime.parse('2026-12-16T14:30:00Z'),
        open: 675540,
        high: 679999,
        low: 667500,
        close: 671841,
        volume: 55660888,
      );
      final olderQuote = AyarQuote(
        close: 671700,
        realClose: 671700,
        open: 675540,
        high: 679000,
        low: 668000,
        volume: 50000000,
        tradeCount: 100,
        timestamp: DateTime.parse('2026-12-16T14:00:00Z'),
        instrumentState: 'مجاز',
      );

      final merged = mergeLatestQuoteIntoDailyBars([original], olderQuote);

      expect(merged.single.close, 671841);
      expect(merged.single.high, 679999);
    });

    test('appends a newer trading-date quote as the active daily candle', () {
      final previous = AyarCandle(
        time: DateTime.parse('2026-12-16T14:30:00Z'),
        open: 675540,
        high: 679999,
        low: 667500,
        close: 671841,
        volume: 55660888,
      );
      final quote = AyarQuote(
        close: 672000,
        realClose: 672100,
        open: 671900,
        high: 673000,
        low: 670500,
        volume: 1000000,
        tradeCount: 500,
        timestamp: DateTime.parse('2026-12-17T10:00:00Z'),
        instrumentState: 'مجاز',
      );

      final merged = mergeLatestQuoteIntoDailyBars([previous], quote);

      expect(merged, hasLength(2));
      expect(merged.last.close, 672100);
      expect(merged.last.time, quote.timestamp);
    });


    test('parses fund redemption NAV and calculates premium or discount', () {
      final fundValue = AyarFundValue.fromJson({
        'date': '2026-12-16T00:00:00+03:30',
        'bid_price': 683279,
        'redemption_price': 680176,
        'statistical_price': 664690,
        'nav': 0,
        'units': 5388238182,
      });
      final quote = AyarQuote(
        close: 671709,
        realClose: 671841,
        open: 675540,
        high: 679999,
        low: 667500,
        volume: 55660888,
        tradeCount: 59057,
        timestamp: DateTime.parse('2026-12-16T14:30:00Z'),
        instrumentState: 'مجاز',
      );
      final data = AyarMarketData(
        quote: quote,
        dailyCandles: [
          AyarCandle(
            time: DateTime.parse('2026-12-16T14:30:00Z'),
            open: 675540,
            high: 679999,
            low: 667500,
            close: 671841,
            volume: 55660888,
          ),
        ],
        fundValue: fundValue,
        retrievedAt: DateTime.parse('2026-12-18T10:00:00Z'),
      );

      expect(fundValue.redemptionPrice, 680176);
      expect(fundValue.units, 5388238182);
      expect(fundValue.perUnitNavFromAssets, isNull);
      expect(data.premiumDiscountPercent, closeTo(-1.225, 0.01));
    });

    test('rejects malformed OHLC candles', () {
      expect(
        () => AyarCandle.fromJson({
          'utc': '2026-12-16T18:00:00+03:30',
          'open': 675540,
          'high': 660000,
          'low': 667500,
          'close': 671841,
          'volume': 100,
        }),
        throwsFormatException,
      );
    });
  });
}
