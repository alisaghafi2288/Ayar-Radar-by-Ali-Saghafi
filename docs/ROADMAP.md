# Roadmap

- [x] Create independent Ayar Radar repository.
- [x] Select Rahavard 365 Ayar asset page as the requested primary data source (asset page ID: 4475).
- [x] Document Rahavard page access and API-discovery findings; no unverified endpoint is hard-coded.
- [ ] Capture actual Rahavard quote/chart requests and response schemas from an authorized browser session.
- [ ] Verify login/subscription and geographic access requirements for quote and historical chart data.
- [ ] Implement and test the Rahavard provider adapter after endpoint verification.
- [ ] Verify gold spot and FX sources.
- [ ] Implement normalized market data models and provider adapters.
- [ ] Implement OHLC history and active candle aggregation (15m, 1h, 4h, 1D).
- [ ] Implement RSI, Stochastic RSI, MACD, CCI, moving averages, volume and divergence.
- [ ] Verify theoretical valuation against official fund data.
- [ ] Implement Elliott structures, alternate counts and current-candle position.
- [ ] Build explainable signal scoring, risk controls and historical validation.
- [ ] Add automated tests, CI and Android release workflow.

A roadmap item is complete only when code and tests support it; documentation alone is not proof of implementation.
