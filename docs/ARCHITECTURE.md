# Ayar Radar Architecture

## Layers
- **Requested primary market-data source:** Rahavard 365 asset page for Ayar: https://rahavard365.com/asset/4475/%D8%B9%DB%8C%D8%A7%D8%B1 . Rahavard asset identifier: `4475`. Do not confuse this page identifier with a TSETMC `insCode`.
- **Rahavard integration status:** an anonymous GitHub Actions Chromium capture verified HTTP 200 responses and JSON schemas for `/api/v2/asset/4475` (quote snapshot) and `/api/v2/chart/light-bars?symbol=exchange.asset:4475:real_close` (101 daily bars on the dedicated chart route). These endpoints are undocumented and observed data may be delayed; they are not a supported API guarantee. The adapter sends no credentials. It must not bypass login, subscription or geographic restrictions.
- **No silent provider substitution:** TSETMC may be used only as a separately identified diagnostic/optional provider after explicit product decision. It must not silently replace Rahavard data in the UI.
- Record provider, asset ID, exchange timestamp, retrieval timestamp, entitlement/access state and validity for every observation.
- **Market domain:** normalized instruments, quotes and OHLC candles. Store timestamps in UTC.
- **Candle aggregation:** construct 15m, 1h, 4h and 1D bars only from verified source data. Keep the active candle present and update it in place until the interval closes.
- **Indicators:** pure calculations over one normalized candle series, with documented warm-up requirements.
- **Valuation:** estimate theoretical fund value only after verifying fund composition, units, cash, liabilities, fees and FX conventions. Report market premium/discount separately.
- **Elliott analysis:** produce candidate structures, alternate counts, confidence and invalidation levels. Include the newest candle.
- **Signal scoring:** expose factor weights, missing inputs, timestamps and risk controls.

## Data integrity
1. Never label delayed data as live.
2. Reject stale, malformed or out-of-order ticks and retain diagnostics.
3. Do not silently fill missing candles or mix incompatible providers.
4. Suppress signals when required inputs are missing or stale.
5. Never commit provider credentials or session cookies.
6. Respect Rahavard account entitlements, terms and access controls; do not bypass authentication or geographic restrictions.

## Implementation order
1. [x] Identify the requested Rahavard Ayar asset page and page identifier `4475`.
2. [x] Capture public Rahavard quote and daily-candle response schemas anonymously.
3. [ ] Verify longer chart history and intraday feed access under permitted account terms.
4. [x] Implement read-only quote and daily-candle adapter for the observed public responses.
5. [x] Normalize OHLC data, validate chronology, and update the active daily candle only when the quote timestamp is newer.
6. [ ] Verify indicator calculations against independent reference fixtures.
7. [ ] Verify the fund valuation model against official NAV and portfolio reports.
8. [ ] Implement Elliott candidate generation and rule validation.
9. [ ] Add explainable scoring, risk controls and backtesting.

## Research note
Rahavard's public product descriptions advertise live market quotes, order-book data and technical charts. That does not, by itself, establish a public developer API. A third-party open-source market-map reader uses browser automation (Selenium) to read rendered page elements, which is evidence of a browser-rendered interface, not proof of a supported API for this asset page. See the project research notes in `docs/RAHAVARD365_RESEARCH.md`.


## Current data-refresh behavior
- The Flutter dashboard refreshes the Rahavard quote and daily-bars request every 60 seconds while open, and refreshes again when the app resumes.
- The UI displays the exchange timestamp separately from the local retrieval timestamp. A recent retrieval does not mean the underlying exchange quote is live.
- The daily active candle is updated from the latest quote only when the quote timestamp is not older than the latest bar. A quote from a newer Tehran calendar date creates a new active daily bar.
- The adapter does not generate 15m/1h/4h bars from daily bars. Those timeframes remain unavailable until a genuine intraday feed is verified.
- Signal Radar now calculates a rules-based daily score from RSI, Stoch RSI K/D, MACD histogram, CCI and SMA20. BUY requires score ≥75; SELL requires score ≤25; otherwise WAIT. The score is informational and is not Elliott- or intraday-confirmed.\n- The engine suppresses trade signals when quote age exceeds 36 hours, quote timestamps are invalid/future-dated, or indicator warm-up history is insufficient.

## Fund NAV and premium/discount
- The public asset payload includes a `fund_values` array with date, bid price, redemption price, statistical price, total NAV, and units.
- The adapter selects the newest dated record with a positive `redemption_price`; it does not treat `nav: 0` as a valid total NAV.
- Market premium/discount is calculated as `(real_close / redemption_price - 1) × 100`. The dashboard labels the benchmark explicitly as redemption NAV.
- On the captured 2026-12-16 payload, real close was 671,841 and redemption price was 680,176, implying approximately -1.23% versus redemption NAV. These are historical capture values, not today's quote.
- When the total NAV field is positive, total NAV divided by units is retained as a separate cross-check; it is not substituted for the published redemption price.
- Gold spot, FX, and full portfolio composition are still not verified. The dashboard therefore does not calculate theoretical gold-backed fair value yet.

## Daily indicator engine
- RSI(14) uses Wilder smoothing.
- Stoch RSI uses a 14-period RSI range with 3-period %K and 3-period %D smoothing.
- MACD uses EMA(12), EMA(26), and signal EMA(9).
- CCI uses 20-period typical price and mean deviation.
- Indicators return null until their full warm-up window exists; no missing values are fabricated.
- These calculations currently run on verified 1D bars only. They are not labeled as 15m/1h/4h values.

## Intraday access boundary
- The public Next.js route bundle for /asset/[id]/chart sets needLogin = true and dynamically loads the legacy chart component only when its login/access condition is met.
- The anonymous page reports is_domestic_ip: false from Rahavard's IP-check endpoint and displays a prompt to disable VPN. This environment-specific response is recorded as an access limitation, not a reason to bypass it.
- Rahavard's public license payload advertises chart_updater.interval = 10, but this is a UI/license setting, not proof that an anonymous API can provide live 10-second candles.
- No intraday endpoint or response schema has been verified. Do not invent 15m/1h/4h candles or bypass account/geographic restrictions.


## Initial daily signal engine
- The dashboard displays FINAL SIGNAL (BUY / WAIT / SELL), BUY SCORE and SELL SCORE, plus each factor's contribution.
- The daily score starts at 50 and applies explicit signed contributions from RSI(14), Stoch RSI K/D relationship, MACD histogram, CCI(20), and the latest close relative to SMA20. The score is clamped to 0–100; SELL SCORE is its complement.
- BUY threshold: 75 or higher. SELL threshold: 25 or lower. All other scores are WAIT.
- A quote older than 36 hours, a future-dated quote, or insufficient daily indicator history suppresses the signal. A recent retrieval timestamp does not override an old exchange timestamp.
- This is a transparent first-pass heuristic, not a statistically validated strategy. It has no backtest yet and does not include Elliott Wave, intraday confirmation, stop placement, position sizing, or guaranteed returns. Do not treat it as a standalone instruction to trade.
