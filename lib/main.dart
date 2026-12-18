import 'package:flutter/material.dart';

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

class RadarHomePage extends StatelessWidget {
  const RadarHomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('AYAR RADAR'),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(
                child: Chip(
                  avatar: Icon(Icons.cloud_off, size: 16),
                  label: Text('DATA OFFLINE'),
                ),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            _StatusPanel(),
            SizedBox(height: 18),
            _SectionTitle('MARKET OVERVIEW'),
            SizedBox(height: 8),
            _MetricGrid(),
            SizedBox(height: 20),
            _SectionTitle('ANALYSIS ENGINES'),
            SizedBox(height: 8),
            _EngineTile(
              icon: Icons.candlestick_chart,
              title: 'Candles & Indicators',
              subtitle: '15m · 1h · 4h · 1D | RSI · Stoch RSI · MACD · CCI',
              status: 'Waiting for verified market data',
            ),
            _EngineTile(
              icon: Icons.waves,
              title: 'Elliott Wave Engine',
              subtitle: 'Impulse, corrections, combinations and live wave position',
              status: 'Not calculated — no verified candles',
            ),
            _EngineTile(
              icon: Icons.track_changes,
              title: 'Ayar Valuation Model',
              subtitle: 'Gold spot, FX, fund composition, NAV and premium/discount',
              status: 'Awaiting verified fund specifications',
            ),
            _EngineTile(
              icon: Icons.radar,
              title: 'Signal Radar',
              subtitle: 'Explainable 0–100 score, risk and invalidation levels',
              status: 'Disabled until data validation',
            ),
            SizedBox(height: 20),
            Text(
              'No simulated prices, candles or trading signals are displayed. Live analysis will be enabled only after data sources are verified.',
              style: TextStyle(color: Colors.white60, height: 1.4),
            ),
          ],
        ),
      );
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel();

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Icon(Icons.info_outline, color: Color(0xFFD6A84F)),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Market feed not connected',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 6),
                    Text(
                      'The application foundation is ready. Prices, candles and signals remain unavailable until reliable providers and instrument mappings are configured.',
                      style: TextStyle(color: Colors.white70, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid();

  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.8,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        children: const [
          _MetricCard('AYAR PRICE', '—', 'No verified quote'),
          _MetricCard('FUND NAV', '—', 'Provider not selected'),
          _MetricCard('GOLD SPOT', '—', 'Live feed unavailable'),
          _MetricCard('USD / IRR', '—', 'Live feed unavailable'),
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
