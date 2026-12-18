# Ayar Radar Architecture

## Layers
- **Data providers:** adapters for Ayar quote/NAV, gold spot and FX. Record source, exchange timestamp, retrieval timestamp and validity.
- **Market domain:** normalized instruments, quotes and OHLC candles. Store timestamps in UTC.
- **Candle aggregation:** construct 15m, 1h, 4h and 1D bars. Keep the active candle present and update it in place until the interval closes.
- **Indicators:** pure calculations over one normalized candle series, with documented warm-up requirements.
- **Valuation:** estimate theoretical fund value only after verifying fund composition, units, cash, liabilities, fees and FX conventions. Report market premium/discount separately.
- **Elliott analysis:** produce candidate structures, alternate counts, confidence and invalidation levels. Include the newest candle.
- **Signal scoring:** expose factor weights, missing inputs, timestamps and risk controls.

## Data integrity
1. Never label delayed data as live.
2. Reject stale, malformed or out-of-order ticks and retain diagnostics.
3. Do not silently fill missing candles or mix incompatible providers.
4. Suppress signals when required inputs are missing or stale.
5. Never commit provider credentials.

## Implementation order
1. Verify fund identifiers and market-data providers.
2. Implement quote ingestion and storage.
3. Normalize OHLC data and test active-candle updates.
4. Add indicator calculations and reference tests.
5. Verify the fund valuation model against official data.
6. Implement Elliott candidate generation and rule validation.
7. Add explainable scoring, risk controls and backtesting.
