# Ayar Radar

A Flutter research and technical-analysis dashboard for the Ayar Gold Fund (عیار). This repository is separate from BTC Radar.

## Implemented
- Anonymous, read-only Rahavard365 quote adapter for asset page 4475.
- Public daily OHLCV history adapter from Rahavard's chart endpoint.
- Fund redemption NAV parsing and market premium/discount calculation.
- Quote timestamp and local retrieval timestamp shown separately.
- 60-second refresh while the app is open; polling pauses in the background and refreshes on resume.
- Daily active-candle update: a newer quote updates the latest daily candle in place, or creates a new daily candle when a newer Tehran trading date appears. Older quotes cannot overwrite newer bars.
- Daily candlestick chart with the newest candle highlighted.
- Daily RSI(14), Stoch RSI(14,3,3), MACD(12,26,9), and CCI(20).\n- Explainable daily signal radar with BUY / WAIT / SELL, separate buy/sell scores, factor-by-factor reasons, and a 75/25 threshold.\n- Automatic NO TRADE / WAIT suppression when the quote is older than 36 hours, future-dated, or required history is incomplete.\n- Flutter CI runs formatting, analyzer, unit/widget tests, and builds a release APK artifact.
- Flutter analyzer and automated unit/widget tests run in GitHub Actions.

## Data limitations
- The verified public history currently returns daily candles only. 15m, 1h and 4h candles are not fabricated or aggregated from daily bars.
- Rahavard's chart page requires login; the anonymous browser session also received a non-domestic IP indication. Do not bypass login, subscription or geographic restrictions.
- The observed Rahavard endpoints are undocumented and may change. The quote timestamp is authoritative for data age; a recent app refresh does not prove that the underlying quote is live.
- The dashboard does not yet calculate theoretical gold-backed NAV because live gold, FX and current fund-portfolio composition feeds have not been independently verified.
- The first signal engine is explicitly daily-only and rules-based; it is not a multi-timeframe or Elliott-confirmed trade recommendation. It suppresses signals on stale data. Backtesting and independent validation are still required before relying on it with real money.

## Run locally
Requires Flutter SDK:
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Source and research
- Primary requested source: [Rahavard365 Ayar asset page](https://rahavard365.com/asset/4475/%D8%B9%DB%8C%D8%A7%D8%B1)
- Integration research: [docs/RAHAVARD365_RESEARCH.md](docs/RAHAVARD365_RESEARCH.md)
- Architecture and data-integrity rules: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
