import '../data/rahavard_ayar_client.dart';
import 'technical_indicators.dart';

enum AyarSignalDirection { buy, wait, sell, unavailable }

class AyarSignal {
  const AyarSignal({
    required this.direction,
    required this.buyScore,
    required this.sellScore,
    required this.isFresh,
    required this.reason,
    required this.factors,
  });

  final AyarSignalDirection direction;
  final int buyScore;
  final int sellScore;
  final bool isFresh;
  final String reason;
  final List<String> factors;
}

/// Transparent daily-only scoring. It deliberately refuses to issue a trade
/// signal from stale quotes or insufficient indicator history.
AyarSignal calculateAyarSignal(
  AyarMarketData market, {
  Duration maxQuoteAge = const Duration(hours: 36),
}) {
  final candles = market.dailyCandles;
  final indicators = calculateDailyIndicators(candles);
  final age = market.quoteAge;
  final fresh = !market.quoteIsFromFuture &&
      !age.isNegative &&
      age <= maxQuoteAge;

  final requiredValues = [
    indicators.rsi14,
    indicators.stochRsiK,
    indicators.stochRsiD,
    indicators.macdHistogram,
    indicators.cci20,
  ];
  if (candles.length < 35 || requiredValues.any((value) => value == null)) {
    return const AyarSignal(
      direction: AyarSignalDirection.unavailable,
      buyScore: 0,
      sellScore: 0,
      isFresh: false,
      reason: 'Insufficient verified daily history to calculate all factors.',
      factors: [],
    );
  }

  var score = 50;
  final factors = <String>[];
  final rsi = indicators.rsi14!;
  final k = indicators.stochRsiK!;
  final d = indicators.stochRsiD!;
  final macd = indicators.macdHistogram!;
  final cci = indicators.cci20!;

  if (rsi >= 35 && rsi <= 50) {
    score += 12;
    factors.add('RSI in a recovering/neutral-low zone (+12)');
  } else if (rsi > 50 && rsi <= 65) {
    score += 8;
    factors.add('RSI supports positive momentum (+8)');
  } else if (rsi > 70) {
    score -= 12;
    factors.add('RSI is overbought (-12)');
  } else if (rsi < 30) {
    score -= 3;
    factors.add('RSI is deeply oversold; reversal is not confirmed (-3)');
  } else {
    factors.add('RSI is neutral (0)');
  }

  if (k > d && k < 25) {
    score += 18;
    factors.add('Stoch RSI bullish K/D cross in oversold zone (+18)');
  } else if (k > d) {
    score += 9;
    factors.add('Stoch RSI K is above D (+9)');
  } else if (k < d && k > 80) {
    score -= 15;
    factors.add('Stoch RSI bearish K/D cross in overbought zone (-15)');
  } else if (k < d) {
    score -= 8;
    factors.add('Stoch RSI K is below D (-8)');
  } else {
    factors.add('Stoch RSI lines are equal (0)');
  }

  if (macd > 0) {
    score += 15;
    factors.add('MACD histogram is positive (+15)');
  } else if (macd < 0) {
    score -= 12;
    factors.add('MACD histogram is negative (-12)');
  } else {
    factors.add('MACD histogram is flat (0)');
  }

  if (cci > 100) {
    score += 10;
    factors.add('CCI shows strong positive momentum (+10)');
  } else if (cci > 0) {
    score += 5;
    factors.add('CCI is above zero (+5)');
  } else if (cci < -100) {
    score -= 10;
    factors.add('CCI shows negative momentum (-10)');
  } else if (cci < 0) {
    score -= 5;
    factors.add('CCI is below zero (-5)');
  }

  final startIndex = candles.length > 20 ? candles.length - 20 : 0;
  final recentCloses = candles
      .skip(startIndex)
      .map((candle) => candle.close)
      .toList();
  final sma20 = recentCloses.reduce((a, b) => a + b) / recentCloses.length;
  if (candles.last.close > sma20) {
    score += 10;
    factors.add('Latest daily close is above SMA20 (+10)');
  } else if (candles.last.close < sma20) {
    score -= 10;
    factors.add('Latest daily close is below SMA20 (-10)');
  } else {
    factors.add('Latest daily close equals SMA20 (0)');
  }

  // Separate bearish trend evidence from a safe sell-entry condition.
  // When both Stoch RSI lines are deeply oversold, downside momentum may be
  // exhausted. This is NOT a buy signal, but it blocks a fresh SELL until
  // the oscillator leaves the extreme zone or a recovery setup is confirmed.
  final stochOversold = k <= 20 && d <= 20;
  if (stochOversold) {
    score = score < 26 ? 26 : score;
    factors.add(
      'SELL BLOCKED: Stoch RSI K and D are both oversold (<=20); wait for recovery confirmation.',
    );
  }

  final buyScore = score.clamp(0, 100).toInt();
  final sellScore = 100 - buyScore;
  final direction = !fresh
      ? AyarSignalDirection.wait
      : stochOversold
          ? (k > d && k < 25
              ? AyarSignalDirection.wait
              : AyarSignalDirection.wait)
          : buyScore >= 75
              ? AyarSignalDirection.buy
              : buyScore <= 25
                  ? AyarSignalDirection.sell
                  : AyarSignalDirection.wait;

  final reason = !fresh
      ? 'NO TRADE: quote is stale or has an invalid timestamp. Last exchange quote age: ${age.inHours}h.'
      : direction == AyarSignalDirection.buy
          ? 'BUY setup: score reached the 75/100 threshold. Daily timeframe only.'
          : direction == AyarSignalDirection.sell
              ? 'SELL setup: bearish score reached the 25/100 threshold. Daily timeframe only.'
              : stochOversold\n              ? 'WAIT: Stoch RSI is deeply oversold; selling is blocked until recovery is confirmed.'\n              : 'WAIT: neither buy nor sell threshold is confirmed.';

  return AyarSignal(
    direction: direction,
    buyScore: buyScore,
    sellScore: sellScore,
    isFresh: fresh,
    reason: reason,
    factors: List.unmodifiable(factors),
  );
}
