# Ayar Radar Architecture

## Layers
- **Primary exchange provider:** TSETMC CDN API for the Ayar instrument search, instrument metadata, closing-price snapshot, daily history, best limits and client-type data. Resolve the instrument code by searching the symbol `عیار`; never guess or hard-code an `insCode`.
- **Additional providers:** gold spot and FX are separate feeds; TSETMC is not assumed to provide these global inputs.
- Record source, exchange timestamp, retrieval timestamp and validity for every observation.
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
1. Resolve and verify the Ayar instrument through TSETMC symbol search; persist the confirmed `insCode` and instrument identity.
2. Verify TSETMC quote, daily-history and order-book payloads against the live symbol page.
3. Implement quote ingestion and storage.
4. Normalize OHLC data and test active-candle updates.
5. Add indicator calculations and reference tests.
6. Verify the fund valuation model against official fund data.
7. Implement Elliott candidate generation and rule validation.
8. Add explainable scoring, risk controls and backtesting.
