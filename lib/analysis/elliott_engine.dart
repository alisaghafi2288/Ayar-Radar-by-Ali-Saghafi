import '../data/rahavard_ayar_client.dart';

enum WaveKind { impulse, correction, unclear }

class WavePivot {
  const WavePivot({required this.index, required this.price, required this.isHigh});
  final int index;
  final double price;
  final bool isHigh;
}

class ElliottAnalysis {
  const ElliottAnalysis({
    required this.kind,
    required this.currentWave,
    required this.confidence,
    required this.summary,
    required this.alternate,
    required this.invalidation,
    required this.pivots,
    required this.lastClose,
    required this.fibRetracement,
  });

  final WaveKind kind;
  final String currentWave;
  final int confidence;
  final String summary;
  final String alternate;
  final double? invalidation;
  final List<WavePivot> pivots;
  final double lastClose;
  final double? fibRetracement;
}

/// Rule-based Elliott candidate scanner. It finds confirmed daily swing pivots,
/// proposes a count from the most recent alternating pivots and always reports
/// the latest candle as the active (possibly developing) wave position.
/// It is a candidate engine, not a proof of a unique Elliott count.
ElliottAnalysis analyzeElliottDaily(
  List<AyarCandle> candles, {
  int leftBars = 3,
  int rightBars = 3,
}) {
  if (candles.length < leftBars + rightBars + 8) {
    return ElliottAnalysis(
      kind: WaveKind.unclear,
      currentWave: 'Insufficient history',
      confidence: 0,
      summary: 'At least ${leftBars + rightBars + 8} daily candles are required.',
      alternate: 'No valid alternate count yet.',
      invalidation: null,
      pivots: const [],
      lastClose: candles.isEmpty ? 0 : candles.last.close,
      fibRetracement: null,
    );
  }

  final pivots = <WavePivot>[];
  for (var i = leftBars; i < candles.length - rightBars; i++) {
    final high = candles[i].high;
    final low = candles[i].low;
    var isHigh = true;
    var isLow = true;
    for (var j = i - leftBars; j <= i + rightBars; j++) {
      if (j == i) continue;
      if (candles[j].high >= high) isHigh = false;
      if (candles[j].low <= low) isLow = false;
    }
    if (isHigh) pivots.add(WavePivot(index: i, price: high, isHigh: true));
    if (isLow) pivots.add(WavePivot(index: i, price: low, isHigh: false));
  }

  pivots.sort((a, b) => a.index.compareTo(b.index));
  final alternating = <WavePivot>[];
  for (final pivot in pivots) {
    if (alternating.isEmpty || alternating.last.isHigh != pivot.isHigh) {
      alternating.add(pivot);
    } else {
      final previous = alternating.removeLast();
      final moreExtreme = pivot.isHigh
          ? pivot.price > previous.price
          : pivot.price < previous.price;
      alternating.add(moreExtreme ? pivot : previous);
    }
  }

  final recent = alternating.length > 8
      ? alternating.sublist(alternating.length - 8)
      : alternating;
  if (recent.length < 4) {
    return ElliottAnalysis(
      kind: WaveKind.unclear,
      currentWave: 'Unconfirmed swing',
      confidence: 15,
      summary: 'Daily pivots are not yet sufficient for a defensible wave count.',
      alternate: 'Wait for additional confirmed swing points.',
      invalidation: null,
      pivots: List.unmodifiable(recent),
      lastClose: candles.last.close,
      fibRetracement: null,
    );
  }

  final a = recent[recent.length - 4];
  final b = recent[recent.length - 3];
  final c = recent[recent.length - 2];
  final d = recent[recent.length - 1];
  final up = !a.isHigh && b.isHigh && !c.isHigh && d.isHigh;
  final down = a.isHigh && !b.isHigh && c.isHigh && !d.isHigh;
  final directional = up || down;
  final firstLeg = (b.price - a.price).abs();
  final retrace = (b.price - c.price).abs();
  final fib = firstLeg > 0 ? retrace / firstLeg : null;
  final inProgressBars = candles.length - 1 - d.index;
  final close = candles.last.close;

  if (directional) {
    final directionUp = up;
    final wave3Length = (d.price - c.price).abs();
    final wave1Length = firstLeg;
    final wave3Strong = wave3Length >= wave1Length * 0.618;
    final retracementValid = fib != null && fib >= 0.236 && fib <= 0.886;
    final confidence = 38 + (wave3Strong ? 18 : 0) +
        (retracementValid ? 16 : 0) + (recent.length >= 6 ? 8 : 0);
    final wave = directionUp
        ? (close >= d.price ? 'Wave 3 extension / possible wave 3' : 'Wave 3 pullback / possible wave 4')
        : (close <= d.price ? 'Wave 3 extension / possible wave 3' : 'Wave 3 rebound / possible wave 4');
    final invalidation = directionUp ? a.price : a.price;
    return ElliottAnalysis(
      kind: WaveKind.impulse,
      currentWave: wave,
      confidence: confidence.clamp(0, 85).toInt(),
      summary: '${directionUp ? 'Bullish' : 'Bearish'} impulse candidate from the latest alternating daily pivots. Latest candle is included as the active wave position; ${inProgressBars} bars have formed since the last confirmed pivot.',
      alternate: 'Alternate: the move may be a corrective A-B-C sequence rather than a new impulse. Recheck the next confirmed pivot.',
      invalidation: invalidation,
      pivots: List.unmodifiable(recent),
      lastClose: close,
      fibRetracement: fib,
    );
  }

  final correction = fib != null && fib >= 0.236 && fib <= 1.0;
  return ElliottAnalysis(
    kind: correction ? WaveKind.correction : WaveKind.unclear,
    currentWave: correction ? 'Possible corrective leg C / combination' : 'Wave count ambiguous',
    confidence: correction ? 42 : 20,
    summary: correction
        ? 'The latest swing retracement is within a common correction range. This is a corrective candidate, not a confirmed ABC label.'
        : 'Recent pivots do not satisfy a clean impulse sequence. Avoid forcing a 1–5 or ABC count.',
    alternate: 'Alternate: complex W-X-Y correction or a larger-degree trend may be active.',
    invalidation: recent.length >= 2 ? recent[recent.length - 2].price : null,
    pivots: List.unmodifiable(recent),
    lastClose: close,
    fibRetracement: fib,
  );
}
