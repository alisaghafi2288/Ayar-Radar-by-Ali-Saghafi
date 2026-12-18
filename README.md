# Ayar Radar

An independent Flutter application for research and technical analysis of the Ayar Gold Fund. This repository is separate from BTC Radar.

## Initial foundation
- Flutter application manifest and dark dashboard.
- Explicit offline state: no fabricated prices, candles, indicators, Elliott counts or trade signals.
- Architecture and staged implementation roadmap.

## Planned capabilities
- Verified Ayar quote and NAV, gold spot and FX data.
- 15m, 1h, 4h and daily OHLC charts with the active candle retained and updated.
- RSI, Stochastic RSI, MACD, CCI, moving averages, volume and divergence.
- Elliott Wave candidates, alternate counts, invalidation and current position including the latest candle.
- Explainable 0–100 signal score with risk controls and historical validation.

## Run locally
Requires Flutter SDK:
```bash
flutter pub get
flutter test
flutter run
```

## Data integrity
No live feed is connected yet. Do not treat the dashboard as a trading tool until data sources, fund specifications, calculations and tests have been verified.
