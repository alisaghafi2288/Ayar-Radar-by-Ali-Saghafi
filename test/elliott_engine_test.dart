import 'package:flutter_test/flutter_test.dart';
import 'package:ayar_radar/analysis/elliott_engine.dart';
import 'package:ayar_radar/data/rahavard_ayar_client.dart';

void main() {
  test('Elliott engine returns a current-candle status and finite confidence', () {
    final bars = List.generate(80, (i) {
      final wave = (i % 12 < 6) ? i % 12 : 12 - (i % 12);
      final close = 1000.0 + i * 2 + wave * 7;
      return AyarCandle(
        time: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
        open: close - 2,
        high: close + 4,
        low: close - 4,
        close: close,
        volume: 100,
      );
    });
    final result = analyzeElliottDaily(bars);
    expect(result.confidence, inInclusiveRange(0, 100));
    expect(result.lastClose, bars.last.close);
    expect(result.currentWave, isNotEmpty);
  });

  test('Elliott engine refuses to force a count on short history', () {
    final result = analyzeElliottDaily(const []);
    expect(result.kind, WaveKind.unclear);
    expect(result.confidence, 0);
  });
}
