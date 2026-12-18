# Ayar Radar Architecture

## Layers
- **Requested primary market-data source:** Rahavard 365 asset page for Ayar: https://rahavard365.com/asset/4475/%D8%B9%DB%8C%D8%A7%D8%B1 . Rahavard asset identifier: `4475`. Do not confuse this page identifier with a TSETMC `insCode`.
- **Rahavard integration status:** the public page is JavaScript-rendered; the browser-readable response currently exposes only a minimal shell, not the quote/chart payload. No documented public Rahavard API endpoint or response schema has been verified yet. Do not invent endpoint paths, parse placeholder HTML as market data, or display simulated prices. Next step is to capture the actual browser network requests for this asset page from a permitted session and confirm authentication/access requirements.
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
2. [ ] Capture and document actual Rahavard quote/chart network requests and response schemas from an authorized browser session.
3. [ ] Verify whether the chart history and intraday feed are accessible without login or require an account/plan.
4. [ ] Implement a Rahavard adapter only after endpoint and schema verification.
5. [ ] Normalize OHLC data and test active-candle updates.
6. [ ] Add indicator calculations and reference tests.
7. [ ] Verify the fund valuation model against official fund data.
8. [ ] Implement Elliott candidate generation and rule validation.
9. [ ] Add explainable scoring, risk controls and backtesting.

## Research note
Rahavard's public product descriptions advertise live market quotes, order-book data and technical charts. That does not, by itself, establish a public developer API. A third-party open-source market-map reader uses browser automation (Selenium) to read rendered page elements, which is evidence of a browser-rendered interface, not proof of a supported API for this asset page. See the project research notes in `docs/RAHAVARD365_RESEARCH.md`.
