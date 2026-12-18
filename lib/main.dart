// ignore: deprecated_member_use
import 'package:flutter/material.dart';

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

class _RadarHomePageState extends State<RadarHomePage> {
  late Future<AyarMarketData> _marketFuture;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    setState(() {
      _marketFuture = RahavardAyarClient().fetchMarketData();
    });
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
                const SizedBox(height: 18),
                const _SectionTitle('MARKET OVERVIEW'),
                const SizedBox(height: 8),
                if (data != null)
                  _MetricGrid(data: data)
                else
                  _OfflineMetricGrid(loading: loading),
                const SizedBox(height: 20),
                const _SectionTitle('ANALYSIS ENGINES'),
                const SizedBox(height: 8),
                _EngineTile(
                  icon: Icons.candlestick_chart,
                  title: 'Candles & Indicators',
                  subtitle: '15m · 1h · 4h · 1D | RSI · Stoch RSI · MACD · CCI',
                  status: data == null
                      ? 'Waiting for verified market data'
                      : 'Loaded ${data.dailyCandles.length} verified daily bars; intraday history not yet verified',
                ),
                _EngineTile(
                  icon: Icons.waves,
                  title: 'Elliott Wave Engine',
                  subtitle: 'Impulse, corrections, combinations and live wave position',
                  status: 'Waiting for verified multi-timeframe candles',
                ),
                _EngineTile(
                  icon: Icons.track_changes,
                  title: 'Ayar Valuation Model',
                  subtitle: 'Gold spot, FX, fund composition, NAV and premium/discount',
                  status: 'Awaiting verified gold, FX and fund-composition feeds',
                ),
                _EngineTile(
                  icon: Icons.radar,
                  title: 'Signal Radar',
                  subtitle: 'Explainable 0–100 score, risk and invalidation levels',
                  status: 'Disabled until all required inputs and market freshness are validated',
                ),
                const SizedBox(height: 20),
                const Text(
                  'Rahavard data is read from publicly accessible endpoints. The endpoints are undocumented; prices are shown with their source timestamp. No simulated candles or trading signals are generated.',
                  style: TextStyle(color: Colors.white60, height: 1.4),
                ),
              ],
            );
          },
        ),
      );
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
        ? 'Last quote: ${_dateTime(data!.quote.timestamp)}\nLatest daily candle: ${_dateTime(data!.latestCandleTime)}'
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
  Widget build(BuildContext context) => GridView.count(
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
        ],
      );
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

String _formatNumber(num value) {
  final raw = value.round().toString();
  final result = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    if (i > 0 && (raw.length - i) % 3 == 0) result.write(',');
    result.write(raw[i]);
  }
  return result.toString();
}

String _dateTime(DateTime value) {
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}';
}
