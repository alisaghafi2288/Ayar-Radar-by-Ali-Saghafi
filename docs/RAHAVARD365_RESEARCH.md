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
