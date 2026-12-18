# Rahavard public-page diagnostic

Run the **Inspect public Rahavard Ayar data** workflow from the GitHub Actions tab
(or wait for its weekly scheduled run). It opens the Ayar asset page in a fresh,
anonymous Chromium session and records the rendered page text plus same-domain
response metadata and small JSON/text responses.

- Target: Rahavard asset page `4475` (عیار).
- No login, cookies, local storage, authorization headers, or account credentials are used or collected.
- Query parameters with secret-like names are redacted.
- The capture is diagnostic only. It does not assume that undocumented endpoints are stable or authorized for production use.
- Download the artifact `rahavard-ayar-public-capture` from the workflow run. Review `metadata.json`, `page_text.txt`, and `responses.json`.
- If the page requires sign-in or blocks the runner, the workflow will record the navigation error; do not add personal session cookies to GitHub Actions.

A successful capture is not yet a production data adapter. Before wiring a provider into the app,
verify response schema, timestamps, access terms, and whether the feed is genuinely live.
