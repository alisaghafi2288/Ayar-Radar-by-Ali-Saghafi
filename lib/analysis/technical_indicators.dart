import '../data/rahavard_ayar_client.dart';

/// Daily technical indicators calculated only from verified Ayar OHLC candles.
class IndicatorSnapshot {
  const IndicatorSnapshot({
    required this.rsi14,
    required this.stochRsiK,
    required this.stochRsiD,
    required this.macd,
    required this.macdSignal,
    required this.macdHistogram,
    required this.cci20,
  });

  final double? rsi14;
  final double? stochRsiK;
  final double? stochRsiD;
  final double? macd;
  final double? macdSignal;
  final double? macdHistogram;
  final double? cci20;
}

IndicatorSnapshot calculateDailyIndicators(List<AyarCandle> candles) {
  if (candles.length < 2) {
    return const IndicatorSnapshot(
      rsi14: null,
      stochRsiK: null,
      stochRsiD: null,
      macd: null,
      macdSignal: null,
      macdHistogram: null,
      cci20: null,
    );
  }

  final closes = candles.map((candle) => candle.close).toList();
  final rsiValues = _rsiSeries(closes, 14);
  final stoch = _stochRsi(rsiValues, 14, 3, 3);
  final macd = _macd(closes, 12, 26, 9);
  final cci = _cci(candles, 20);

  return IndicatorSnapshot(
    rsi14: _lastValue(rsiValues),
    stochRsiK: stoch.$1,
    stochRsiD: stoch.$2,
    macd: macd.$1,
    macdSignal: macd.$2,
    macdHistogram: macd.$3,
    cci20: cci,
  );
}

List<double?> _rsiSeries(List<double> values, int period) {
  final result = List<double?>.filled(values.length, null);
  if (values.length <= period) return result;

  var gains = 0.0;
  var losses = 0.0;
  for (var i = 1; i <= period; i++) {
    final change = values[i] - values[i - 1];
    if (change > 0) {
      gains += change;
    } else {
      losses -= change;
    }
  }

  var averageGain = gains / period;
  var averageLoss = losses / period;
  result[period] = _rsiValue(averageGain, averageLoss);

  for (var i = period + 1; i < values.length; i++) {
    final change = values[i] - values[i - 1];
    final gain = change > 0 ? change : 0.0;
    final loss = change < 0 ? -change : 0.0;
    averageGain = ((averageGain * (period - 1)) + gain) / period;
    averageLoss = ((averageLoss * (period - 1)) + loss) / period;
    result[i] = _rsiValue(averageGain, averageLoss);
  }
  return result;
}

double _rsiValue(double averageGain, double averageLoss) {
  if (averageLoss == 0) return averageGain == 0 ? 50 : 100;
  if (averageGain == 0) return 0;
  final relativeStrength = averageGain / averageLoss;
  return 100 - (100 / (1 + relativeStrength));
}

(double?, double?) _stochRsi(
  List<double?> rsi,
  int period,
  int smoothK,
  int smoothD,
) {
  final raw = List<double?>.filled(rsi.length, null);
  for (var i = period - 1; i < rsi.length; i++) {
    final window = rsi.sublist(i - period + 1, i + 1);
    if (window.any((value) => value == null)) continue;
    final values = window.cast<double>();
    final lowest = values.reduce((a, b) => a < b ? a : b);
    final highest = values.reduce((a, b) => a > b ? a : b);
    final current = rsi[i]!;
    raw[i] = highest == lowest ? 0 : ((current - lowest) / (highest - lowest)) * 100;
  }

  final k = _smaNullable(raw, smoothK);
  final d = _smaNullable(k, smoothD);
  return (_lastValue(k), _lastValue(d));
}

List<double?> _smaNullable(List<double?> values, int period) {
  final result = List<double?>.filled(values.length, null);
  for (var i = period - 1; i < values.length; i++) {
    final window = values.sublist(i - period + 1, i + 1);
    if (window.any((value) => value == null)) continue;
    result[i] = window.cast<double>().reduce((a, b) => a + b) / period;
  }
  return result;
}

(double?, double?, double?) _macd(
  List<double> closes,
  int fastPeriod,
  int slowPeriod,
  int signalPeriod,
) {
  final fast = _emaSeries(closes, fastPeriod);
  final slow = _emaSeries(closes, slowPeriod);
  final macdLine = List<double?>.filled(closes.length, null);
  for (var i = 0; i < closes.length; i++) {
    if (fast[i] != null && slow[i] != null) {
      macdLine[i] = fast[i]! - slow[i]!;
    }
  }

  final compact = <double>[];
  final indices = <int>[];
  for (var i = 0; i < macdLine.length; i++) {
    if (macdLine[i] != null) {
      compact.add(macdLine[i]!);
      indices.add(i);
    }
  }
  final compactSignal = _emaSeries(compact, signalPeriod);
  final signal = List<double?>.filled(closes.length, null);
  for (var i = 0; i < indices.length; i++) {
    signal[indices[i]] = compactSignal[i];
  }

  final index = closes.length - 1;
  final line = macdLine[index];
  final signalValue = signal[index];
  if (line == null || signalValue == null) return (line, signalValue, null);
  return (line, signalValue, line - signalValue);
}

List<double?> _emaSeries(List<double> values, int period) {
  final result = List<double?>.filled(values.length, null);
  if (values.length < period) return result;

  var ema = values.take(period).reduce((a, b) => a + b) / period;
  result[period - 1] = ema;
  final multiplier = 2 / (period + 1);
  for (var i = period; i < values.length; i++) {
    ema = (values[i] - ema) * multiplier + ema;
    result[i] = ema;
  }
  return result;
}

double? _cci(List<AyarCandle> candles, int period) {
  if (candles.length < period) return null;
  final typicalPrices = candles
      .map((candle) => (candle.high + candle.low + candle.close) / 3)
      .toList();
  final window = typicalPrices.sublist(typicalPrices.length - period);
  final average = window.reduce((a, b) => a + b) / period;
  final meanDeviation = window
          .map((value) => (value - average).abs())
          .reduce((a, b) => a + b) /
      period;
  if (meanDeviation == 0) return 0;
  return (window.last - average) / (0.015 * meanDeviation);
}

double? _lastValue(List<double?> values) {
  for (var i = values.length - 1; i >= 0; i--) {
    if (values[i] != null) return values[i];
  }
  return null;
}
