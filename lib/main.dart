// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';

import 'analysis/technical_indicators.dart';
import 'analysis/signal_engine.dart';
import 'analysis/elliott_engine.dart';
import 'data/rahavard_ayar_client.dart';

void main() => runApp(const AyarRadarApp());

class AyarRadarApp extends StatelessWidget {
  const AyarRadarApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Ayar Radar',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFD6A84F),
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF101319),
          useMaterial3: true,
        ),
        home: const RadarHomePage(),
      );
}

class RadarHomePage extends StatefulWidget {
  const RadarHomePage({super.key});

  @override
  State<RadarHomePage> createState() => _RadarHomePageState();
}

class _RadarHomePageState extends State<RadarHomePage>
    with WidgetsBindingObserver {
  final RahavardAyarClient _client = RahavardAyarClient();
  late Future<AyarMarketData> _marketFuture;
  Timer? _refreshTimer;
  bool _refreshInFlight = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _marketFuture = _client.fetchMarketData();
    _startRefreshTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
      _startRefreshTimer();
    } else {
      _refreshTimer?.cancel();
      _refreshTimer = null;
    }
  }

  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _refresh(),
    );
  }

  void _refresh() {
    if (!mounted || _refreshInFlight) return;
    _refreshInFlight = true;
    final next = _client.fetchMarketData().whenComplete(() {
      _refreshInFlight = false;
    });
    setState(() => _marketFuture = next);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('AYAR RADAR'),
          actions: [
            IconButton(
              tooltip: 'Refresh Rahavard data',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(
                child: Chip(
                  avatar: Icon(Icons.cloud_done, size: 16),
                  label: Text('RAHAVARD'),
                ),
              ),
            ),
          ],
        ),
        body: FutureBuilder<AyarMarketData>(
          future: _marketFuture,
          builder: (context, snapshot) {
            final data = snapshot.data;
            final loading = snapshot.connectionState == ConnectionState.waiting;
            final error = snapshot.error?.toString();
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _StatusPanel(data: data, loading: loading, error: error),
                if (data != null) ...[
                  const SizedBox(height: 16),
                  _SignalRadarPanel(data: data),
                ],
                const SizedBox(height: 18),
                const _SectionTitle('MARKET OVERVIEW'),
                const SizedBox(height: 8),
                if (data != null)
                  _MetricGrid(data: data)
                else
                  _OfflineMetricGrid(loading: loading),
                if (data != null) ...[
                  const SizedBox(height: 16),
                  _DailyCandleChart(candles: data.dailyCandles),
                  const SizedBox(height: 16),
                  _ElliottPanel(candles: data.dailyCandles),
                  const SizedBox(height: 16),
                  _ValuationPanel(data: data),
                ],
                const SizedBox(height: 20),
                const _SectionTitle('ANALYSIS ENGINES'),
                const SizedBox(height: 8),
                _EngineTile(
                  icon: Icons.candlestick_chart,
                  title: 'Candles & Indicators',
                  subtitle: '1D verified feed | 15m · 1h · 4h pending intraday source',
                  status: data == null
                      ? 'Waiting for verified market data'
                      : 'Daily RSI, Stoch RSI, MACD and CCI calculated from ${data.dailyCandles.length} bars; intraday history pending',
                ),
                _EngineTile(
                  icon: Icons.waves,
                  title: 'Elliott Wave Engine',
                  subtitle: 'Daily swing pivots, impulse/correction candidates, alternate count and invalidation',
                  status: data == null ? 'Waiting for daily candles' : 'Daily candidate analysis is active; confidence and alternate count are displayed above.',
                ),
                _EngineTile(
                  icon: Icons.track_changes,
                  title: 'Ayar Valuation Model',
                  subtitle: 'Gold spot, FX, fund composition, NAV and premium/discount',
                  status: data == null ? 'Waiting for fund data' : 'Published redemption NAV and market premium/discount are calculated. Theoretical gold/FX NAV is not shown without verified inputs.',
                ),
                _EngineTile(
                  icon: Icons.radar,
                  title: 'Signal Radar',
                  subtitle: 'Explainable 0–100 score, risk and invalidation levels',
                  status: 'Daily BUY / WAIT / SELL scores and factor explanations are active. Signals are suppressed on stale quotes and deep Stoch RSI oversold conditions.',
                ),
                const SizedBox(height: 20),
                const Text(
                  'Rahavard data is read from publicly accessible endpoints. The endpoints are undocumented; prices are shown with their source timestamp. Daily signals are rules-based and provisional; they are not backtested or Elliott-confirmed.',
                  style: TextStyle(color: Colors.white60, height: 1.4),
                ),
              ],
            );
          },
        ),
      );
}



class _SignalRadarPanel extends StatelessWidget {
  const _SignalRadarPanel({required this.data});
  final AyarMarketData data;

  @override
  Widget build(BuildContext context) {
    final signal = calculateAyarSignal(data);
    final title = switch (signal.direction) {
      AyarSignalDirection.buy => 'BUY',
      AyarSignalDirection.sell => 'SELL',
      AyarSignalDirection.wait => 'WAIT',
      AyarSignalDirection.unavailable => 'NOT ENOUGH DATA',
    };
    final color = switch (signal.direction) {
      AyarSignalDirection.buy => const Color(0xFF35C98A),
      AyarSignalDirection.sell => const Color(0xFFEF6464),
      AyarSignalDirection.wait => const Color(0xFFD6A84F),
      AyarSignalDirection.unavailable => Colors.white54,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.radar, color: Color(0xFFD6A84F)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('FINAL SIGNAL · 1D',
                      style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.6)),
                ),
                Chip(
                  label: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                  side: BorderSide(color: color.withValues(alpha: 0.6)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(signal.reason, style: const TextStyle(height: 1.4)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _ScoreBar(label: 'BUY SCORE', score: signal.buyScore, color: const Color(0xFF35C98A))),
                const SizedBox(width: 14),
                Expanded(child: _ScoreBar(label: 'SELL SCORE', score: signal.sellScore, color: const Color(0xFFEF6464))),
              ],
            ),
            const SizedBox(height: 12),
            Text('Signal validity: ${signal.isFresh ? 'FRESH QUOTE' : 'STALE / INVALID QUOTE'}',
                style: TextStyle(fontSize: 11, color: signal.isFresh ? Colors.white70 : const Color(0xFFD6A84F))),
            const Divider(height: 22),
            const Text('WHY THIS SCORE?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.5)),
            const SizedBox(height: 6),
            ...signal.factors.map((factor) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text('• $factor', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                )),
            const SizedBox(height: 8),
            const Text(
              'Rules-based daily indicator score, not a guaranteed prediction. Elliott Wave and intraday confirmation are not included yet.',
              style: TextStyle(fontSize: 10, color: Colors.white54, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({required this.label, required this.score, required this.color});
  final String label;
  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.white60)),
          const SizedBox(height: 4),
          Text('$score / 100', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 6,
              color: color,
              backgroundColor: Colors.white12,
            ),
          ),
        ],
      );
}


class _ElliottPanel extends StatelessWidget {
  const _ElliottPanel({required this.candles});
  final List<AyarCandle> candles;

  @override
  Widget build(BuildContext context) {
    final result = analyzeElliottDaily(candles);
    final color = result.kind == WaveKind.impulse
        ? const Color(0xFF35C98A)
        : result.kind == WaveKind.correction
            ? const Color(0xFFD6A84F)
            : Colors.white60;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.waves, color: Color(0xFFD6A84F)),
            const SizedBox(width: 8),
            const Expanded(child: Text('ELLIOTT WAVE · DAILY', style: TextStyle(fontWeight: FontWeight.bold))),
            Chip(label: Text('${result.confidence}% confidence', style: TextStyle(color: color))),
          ]),
          const SizedBox(height: 8),
          Text(result.currentWave, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 8),
          Text(result.summary, style: const TextStyle(color: Colors.white70, height: 1.4)),
          const Divider(height: 22),
          Text('ALTERNATE COUNT: ${result.alternate}', style: const TextStyle(fontSize: 12, color: Colors.white70, height: 1.4)),
          const SizedBox(height: 8),
          Text('Fibonacci retracement: ${result.fibRetracement == null ? '—' : (result.fibRetracement! * 100).toStringAsFixed(1) + '%'}'),
          const SizedBox(height: 5),
          Text('Invalidation reference: ${result.invalidation == null ? '—' : _formatNumber(result.invalidation!)}'),
          const SizedBox(height: 5),
          Text('Confirmed pivots: ${result.pivots.length} · Latest close: ${_formatNumber(result.lastClose)}',
              style: const TextStyle(fontSize: 11, color: Colors.white54)),
          const SizedBox(height: 8),
          const Text('Automatic pivot-based Elliott candidate, not a certified count. Daily bars only; intraday confirmation is unavailable from the currently verified feed.',
              style: TextStyle(fontSize: 10, color: Colors.white54, height: 1.4)),
        ]),
      ),
    );
  }
}

class _ValuationPanel extends StatelessWidget {
  const _ValuationPanel({required this.data});
  final AyarMarketData data;

  @override
  Widget build(BuildContext context) {
    final fund = data.fundValue;
    final premium = data.premiumDiscountPercent;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.track_changes, color: Color(0xFFD6A84F)),
            SizedBox(width: 8),
            Text('FUND VALUATION · RAHAVARD NAV', style: TextStyle(fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 12),
          _valuationRow('Market real close', _formatNumber(data.quote.realClose)),
          _valuationRow('Redemption NAV / unit', fund == null ? 'Not published' : _formatNumber(fund.redemptionPrice)),
          _valuationRow('Statistical price', fund == null ? '—' : _formatNumber(fund.statisticalPrice)),
          _valuationRow('Fund valuation date', fund == null ? '—' : _dateTime(fund.date)),
          _valuationRow('Premium / discount', premium == null ? 'Unavailable' : '${premium >= 0 ? '+' : ''}${premium.toStringAsFixed(2)}%'),
          if (fund?.perUnitNavFromAssets != null)
            _valuationRow('NAV / unit cross-check', _formatNumber(fund!.perUnitNavFromAssets!)),
          const SizedBox(height: 8),
          const Text('This module compares the traded price with Rahavard-published redemption NAV. It does not claim theoretical gold fair value: live ounce price, FX and verified fund holdings are not yet connected.',
              style: TextStyle(fontSize: 10, color: Colors.white54, height: 1.4)),
        ]),
      ),
    );
  }

  Widget _valuationRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12))),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
    ]),
  );
}

class _DailyCandleChart extends StatelessWidget {
  const _DailyCandleChart({required this.candles});

  final List<AyarCandle> candles;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'AYAR DAILY CANDLES',
                    style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.7),
                  ),
                  const Spacer(),
                  const Chip(label: Text('1D')),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 230,
                width: double.infinity,
                child: CustomPaint(
                  painter: _CandleChartPainter(candles),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Latest daily bar: ${_dateTime(candles.last.time)} · Tehran time',
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
              const Text(
                'The final candle is updated from the latest quote only when its timestamp is newer.',
                style: TextStyle(color: Colors.white54, fontSize: 10),
              ),
            ],
          ),
        ),
      );
}

class _CandleChartPainter extends CustomPainter {
  const _CandleChartPainter(this.candles);

  final List<AyarCandle> candles;

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty || size.width <= 60 || size.height <= 30) return;

    const left = 4.0;
    const right = 54.0;
    const top = 10.0;
    const bottom = 22.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    final lows = candles.map((c) => c.low);
    final highs = candles.map((c) => c.high);
    var minPrice = lows.reduce((a, b) => a < b ? a : b);
    var maxPrice = highs.reduce((a, b) => a > b ? a : b);
    if (maxPrice <= minPrice) {
      minPrice -= 1;
      maxPrice += 1;
    }
    final range = maxPrice - minPrice;

    double yFor(double price) =>
        plot.bottom - ((price - minPrice) / range) * plot.height;

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    final labelStyle = const TextStyle(
      color: Colors.white54,
      fontSize: 9,
    );

    for (var i = 0; i <= 4; i++) {
      final y = plot.top + (plot.height * i / 4);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      final value = maxPrice - (range * i / 4);
      final text = TextPainter(
        text: TextSpan(text: value.toStringAsFixed(0), style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: right - 4);
      text.paint(canvas, Offset(plot.right + 5, y - text.height / 2));
    }

    final step = plot.width / candles.length;
    final proposedBodyWidth = step * 0.66;
    final bodyWidth = proposedBodyWidth < 1.2
        ? 1.2
        : proposedBodyWidth > 7.0
            ? 7.0
            : proposedBodyWidth;
    for (var i = 0; i < candles.length; i++) {
      final candle = candles[i];
      final x = plot.left + step * (i + 0.5);
      final rising = candle.close >= candle.open;
      final color = rising ? const Color(0xFF35C98A) : const Color(0xFFEF6464);
      final wickPaint = Paint()
        ..color = color
        ..strokeWidth = i == candles.length - 1 ? 1.8 : 1.0;
      canvas.drawLine(
        Offset(x, yFor(candle.high)),
        Offset(x, yFor(candle.low)),
        wickPaint,
      );

      final openY = yFor(candle.open);
      final closeY = yFor(candle.close);
      final upperY = openY < closeY ? openY : closeY;
      final lowerY = openY > closeY ? openY : closeY;
      final body = Rect.fromLTRB(
        x - bodyWidth / 2,
        upperY,
        x + bodyWidth / 2,
        lowerY == upperY ? upperY + 1.2 : lowerY,
      );
      final bodyPaint = Paint()..color = color;
      canvas.drawRect(body, bodyPaint);

      if (i == candles.length - 1) {
        final outline = Paint()
          ..color = const Color(0xFFD6A84F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
        canvas.drawRect(body.inflate(1.4), outline);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CandleChartPainter oldDelegate) =>
      !identical(oldDelegate.candles, candles);
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.data, required this.loading, this.error});

  final AyarMarketData? data;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final connected = data != null;
    final title = connected
        ? 'Rahavard data received'
        : loading
            ? 'Connecting to Rahavard365…'
            : 'Market feed unavailable';
    final message = connected
        ? 'Exchange quote: ${_dateTime(data!.quote.timestamp)}\nFetched: ${_dateTime(data!.retrievedAt)}\nSource timestamp age: ${_durationLabel(data!.quoteAge)}\nDaily candle includes quote: ${data!.latestDailyBarIncludesQuote ? 'yes' : 'no'}'
        : loading
            ? 'Loading the Ayar quote and daily candle history.'
            : 'Could not load verified market data. ${error ?? ''}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              connected ? Icons.cloud_done : Icons.info_outline,
              color: const Color(0xFFD6A84F),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(message, style: const TextStyle(color: Colors.white70, height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.data});
  final AyarMarketData data;

  @override
  Widget build(BuildContext context) {
    final indicators = calculateDailyIndicators(data.dailyCandles);
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.8,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      children: [
        _MetricCard('AYAR REAL CLOSE', _formatNumber(data.quote.realClose), 'Rahavard'),
        _MetricCard('OFFICIAL CLOSE', _formatNumber(data.quote.close), 'Rahavard'),
        _MetricCard('DAILY CANDLES', data.dailyCandles.length.toString(), 'History received'),
        _MetricCard('TRADED VOLUME', _formatNumber(data.quote.volume), 'Latest quote session'),
        _MetricCard(
          'NAV REDEMPTION',
          data.fundValue == null
              ? '—'
              : _formatNumber(data.fundValue!.redemptionPrice),
          data.fundValue == null
              ? 'Not reported'
              : 'Rahavard · ${_dateTime(data.fundValue!.date)}',
        ),
        _MetricCard(
          'PREMIUM / DISCOUNT',
          data.premiumDiscountPercent == null
              ? '—'
              : '${data.premiumDiscountPercent! >= 0 ? '+' : ''}${data.premiumDiscountPercent!.toStringAsFixed(2)}%',
          data.fundValue == null
              ? 'Waiting for NAV'
              : data.premiumDiscountPercent! < 0
                  ? 'Below redemption NAV'
                  : 'Above redemption NAV',
        ),
        _MetricCard('RSI 14 · 1D', _indicatorValue(indicators.rsi14), 'Wilder'),
        _MetricCard('STOCH RSI · 1D', _indicatorValue(indicators.stochRsiK), 'K · 3,3'),
        _MetricCard('MACD HIST · 1D', _indicatorValue(indicators.macdHistogram), '12,26,9'),
        _MetricCard('CCI 20 · 1D', _indicatorValue(indicators.cci20), 'Typical price'),
      ],
    );
  }
}

class _OfflineMetricGrid extends StatelessWidget {
  const _OfflineMetricGrid({required this.loading});
  final bool loading;

  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.8,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        children: [
          _MetricCard('AYAR PRICE', '—', loading ? 'Loading' : 'Unavailable'),
          _MetricCard('OFFICIAL CLOSE', '—', 'No verified quote'),
          _MetricCard('DAILY CANDLES', '—', 'No verified history'),
          _MetricCard('TRADED VOLUME', '—', 'No verified quote'),
        ],
      );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(this.label, this.value, this.note);

  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.white60)),
              const SizedBox(height: 5),
              Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
              Text(note, style: const TextStyle(fontSize: 10, color: Colors.white54)),
            ],
          ),
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          letterSpacing: 1.2,
          fontWeight: FontWeight.bold,
          color: Color(0xFFD6A84F),
        ),
      );
}

class _EngineTile extends StatelessWidget {
  const _EngineTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String status;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: Icon(icon, color: const Color(0xFFD6A84F)),
          title: Text(title),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('$subtitle\n$status'),
          ),
          isThreeLine: true,
        ),
      );
}

String _indicatorValue(double? value) => value == null ? '—' : value.toStringAsFixed(2);

String _formatNumber(num value) {
  final raw = value.round().toString();
  final result = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    if (i > 0 && (raw.length - i) % 3 == 0) result.write(',');
    result.write(raw[i]);
  }
  return result.toString();
}

String _durationLabel(Duration value) {
  if (value.isNegative) return 'clock mismatch';
  if (value.inDays > 0) return '${value.inDays}d ${value.inHours % 24}h';
  if (value.inHours > 0) return '${value.inHours}h ${value.inMinutes % 60}m';
  if (value.inMinutes > 0) return '${value.inMinutes}m';
  return '${value.inSeconds}s';
}

String _dateTime(DateTime value) {
  final local = value.toUtc().add(const Duration(hours: 3, minutes: 30));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}';
}
