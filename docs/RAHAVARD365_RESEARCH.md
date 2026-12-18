# Rahavard 365 integration research

## Target
- User-provided asset page: https://rahavard365.com/asset/4475/%D8%B9%DB%8C%D8%A7%D8%B1
- Rahavard page identifier: `4475`
- Target symbol: `عیار`

## What is verified
- The exact asset URL opens on the public domain, but the web-readable response contains only a minimal page shell and an iframe reference; no quote, OHLC or chart JSON is exposed in the readable response.
- Public descriptions of Rahavard advertise real-time prices, supply/demand (order book), historical charting and technical-analysis tools.
- An open-source Rahavard market-map reader uses Selenium/headless Chrome and reads rendered DOM attributes. This indicates browser-rendered content is used by at least one scraper, but it does not identify a supported endpoint for the Ayar asset page.
- A public discussion has reported possible access limitations for Rahavard from outside Iran. This is anecdotal and must not be treated as a confirmed current geo-block.

## Not verified
- No official/public Rahavard API documentation has been found.
- No actual JSON endpoint, WebSocket channel, authentication requirement, cookie requirement or response schema for asset 4475 has been confirmed.
- No live quote or candle payload has been successfully retrieved in this development environment.
- The number `4475` is the Rahavard page identifier only; it is not assumed to be TSETMC's instrument code.

## Required next capture
From a browser session that is legitimately signed in to Rahavard (if sign-in is required):
1. Open the target Ayar page and its chart view.
2. Open browser Developer Tools → Network.
3. Enable Preserve log, then reload the page.
4. Filter Fetch/XHR and WS; inspect requests that return quote, history/candles, order book, NAV or fund premium data.
5. Record request URL, method, query parameters, response JSON shape, timestamps, and whether the request requires cookies or a bearer token. Redact all credentials, cookies and personal identifiers before sharing.
6. Repeat after changing chart timeframe to determine how intraday/daily history is requested.

Do not share session cookies, passwords, bearer tokens or other secrets. The app should use a documented/authorized access method and should not bypass login, subscription or geographic restrictions.

## Sources
- Rahavard asset page: https://rahavard365.com/asset/4475/%D8%B9%DB%8C%D8%A7%D8%B1
- Rahavard product description and advertised market-data/chart features: https://t.me/s/rahavard365?before=18791
- Open-source market-map reader demonstrating Selenium/DOM extraction: https://github.com/kamyargerami/Rahavard365-Market-Map-Reader
- Anecdotal report of possible access limitations outside Iran: https://www.forexfactory.com/thread/post/15041570


## Anonymous browser capture results (2026-12-18)

A GitHub Actions run using a fresh anonymous Chromium context successfully rendered the Ayar asset page and captured these public responses:

- `GET https://rahavard365.com/api/v2/asset/4475` — HTTP 200. The JSON `data` object includes asset identity, instrument state, `last_trade` (close/real close, OHLC, volume, trade count, timestamp), bid/ask depth, four recent `trades` records, and fund-related fields.
- `GET https://rahavard365.com/api/v2/chart/light-bars?symbol=exchange.asset%3A4475%3Areal_close` — HTTP 200 on the dedicated chart route `/asset/4475/chart`. The observed response contained 101 daily OHLCV bars spanning 2026-07-26 through 2026-12-16.
- `GET https://rahavard365.com/api/v2/page-settings?path=asset%2F4475` — page settings, not market candles.
- The anonymous session also received HTTP 401 from `/api/v2/accounts/access-token`; the asset and daily-bars endpoints nevertheless returned public data.

The captured quote timestamp was 2026-12-16 18:00:00.074 (+03:30), and the last daily bar timestamp was 2026-12-16 18:00 (+03:30). This is a dated observation, not proof of a real-time feed. The capture ran on 2026-12-18; do not label these values as live.

The initial overview-page request to `chart/light-bars` returned an empty data object; opening the dedicated `/asset/4475/chart` route returned the 101 bars. The chart route in the anonymous runner also showed a sign-in prompt and an instruction to disable VPN, while the public endpoints remained readable. This suggests account/region restrictions may affect full chart UI or deeper history.

## Implementation status

- [x] Add an anonymous, credential-free GitHub Actions browser diagnostic.
- [x] Verify public quote and daily-bars response shapes for asset 4475.
- [x] Add a read-only Flutter adapter for the observed quote and daily OHLCV endpoints.
- [x] Connect the Ayar Radar dashboard to display quote values, source timestamps, and daily-bar count.
- [x] Add parser tests and Flutter analyze/test workflow.
- [ ] Verify endpoint terms, stability, and permitted automated use before relying on it in production.
- [ ] Determine whether longer history and intraday intervals are available through an authorized access tier.
- [ ] Verify the active candle update mechanism and market-session freshness rules.
- [ ] Add independent gold, FX, NAV and fund-composition sources before valuation and signal scoring.


## Follow-up implementation (2026-12-18)

- The Flutter client now validates quote OHLCV and daily-bar OHLCV, rejects malformed or duplicated/out-of-order bars, and records the local retrieval timestamp separately from the exchange timestamp.
- The app reuses one HTTP client, refreshes the feed every 60 seconds while open, and refreshes on resume.
- The latest quote is merged into the active daily candle only if its exchange timestamp is at least as new as the last daily bar. A stale quote cannot overwrite a newer candle.
- The Tehran trading-date comparison uses UTC+03:30 and is independent of the phone's configured timezone.
- Automated tests cover same-day active-bar updates, stale quote protection, and a newer trading-date quote.
- This remains a daily timeframe feed. No 15m, 1h or 4h endpoint/schema has yet been confirmed, so those bars are not synthesized.

## Fund NAV and premium/discount
- The public asset payload includes a `fund_values` array with date, bid price, redemption price, statistical price, total NAV, and units.
- The adapter selects the newest dated record with a positive `redemption_price`; it does not treat `nav: 0` as a valid total NAV.
- Market premium/discount is calculated as `(real_close / redemption_price - 1) × 100`. The dashboard labels the benchmark explicitly as redemption NAV.
- On the captured 2026-12-16 payload, real close was 671,841 and redemption price was 680,176, implying approximately -1.23% versus redemption NAV. These are historical capture values, not today's quote.
- When the total NAV field is positive, total NAV divided by units is retained as a separate cross-check; it is not substituted for the published redemption price.
- Gold spot, FX, and full portfolio composition are still not verified. The dashboard therefore does not calculate theoretical gold-backed fair value yet.
