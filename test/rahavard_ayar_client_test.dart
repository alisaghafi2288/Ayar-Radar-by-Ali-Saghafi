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
