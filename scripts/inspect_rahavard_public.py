#!/usr/bin/env python3
"""Inspect publicly accessible Rahavard Ayar page responses without credentials.

This diagnostic intentionally starts an anonymous browser context. It never reads,
stores, or uploads cookies, local storage, request headers, or authentication data.
"""
import asyncio
import json
import re
import hashlib
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import parse_qsl, urlencode, urlsplit, urlunsplit

from playwright.async_api import async_playwright

TARGET = "https://rahavard365.com/asset/4475/%D8%B9%DB%8C%D8%A7%D8%B1"
OUT = Path("rahavard_capture")
MAX_BODY = 1_500_000
SECRET_KEYS = re.compile(r"(token|auth|session|cookie|secret|signature|api.?key|password)", re.I)


def safe_url(raw: str) -> str:
    parts = urlsplit(raw)
    query = [(k, "[REDACTED]" if SECRET_KEYS.search(k) else v)
             for k, v in parse_qsl(parts.query, keep_blank_values=True)]
    return urlunsplit((parts.scheme, parts.netloc, parts.path, urlencode(query), ""))


async def main() -> None:
    OUT.mkdir(exist_ok=True)
    records: list[dict] = []
    script_findings: list[dict] = []
    chart_chunk_findings: dict = {}
    manifest_chart_chunk: str | None = None
    failures: list[str] = []
    async with async_playwright() as p:
        browser = await p.chromium.launch(headless=True)
        # Fresh anonymous context: no user account, cookies, or stored credentials.
        context = await browser.new_context(
            viewport={"width": 1440, "height": 1000},
            locale="fa-IR",
            timezone_id="Asia/Tehran",
        )
        page = await context.new_page()

        async def on_response(response):
            nonlocal manifest_chart_chunk
            try:
                parts = urlsplit(response.url)
                host = (parts.hostname or "").lower()
                if not (host == "rahavard365.com" or host.endswith(".rahavard365.com")):
                    return
                headers = await response.all_headers()
                content_type = headers.get("content-type", "")
                item = {
                    "url": safe_url(response.url),
                    "status": response.status,
                    "content_type": content_type,
                    "resource_type": response.request.resource_type,
                }
                if len(records) < 140:
                    body = await response.body()
                    if "javascript" in content_type.lower() and len(body) <= 3_000_000:
                        source = body.decode("utf-8", errors="replace")
                        if "_buildManifest.js" in response.url:
                            match = re.search(r'"/asset/\[id\]/chart":\["([^"]+)"\]', source)
                            if match:
                                manifest_chart_chunk = match.group(1)
                        patterns = re.findall(r"""[^\\\\"' ]*(?:/api/v2/|api/v2/)[A-Za-z0-9_./?={}:&%-]{2,180}""", source)
                        contexts = []
                        for needle in ("light-bars", "chart/", "timeframe", "resolution", "candles"):
                            start = 0
                            while len(contexts) < 25:
                                pos = source.lower().find(needle, start)
                                if pos < 0:
                                    break
                                contexts.append({"term": needle, "context": source[max(0, pos-180):pos+260]})
                                start = pos + len(needle)
                        script_findings.append({
                            "url": safe_url(response.url),
                            "sha256": hashlib.sha256(body).hexdigest(),
                            "api_path_candidates": sorted(set(patterns))[:100],
                            "chart_contexts": contexts,
                        })
                        item["script_inspected"] = True
                    elif ("json" in content_type.lower() or "text/plain" in content_type.lower()) and len(body) <= MAX_BODY:
                        decoded = body.decode("utf-8", errors="replace")
                        try:
                            item["json"] = json.loads(decoded)
                        except json.JSONDecodeError:
                            item["text_preview"] = decoded[:4000]
                    elif len(body) > MAX_BODY:
                        item["body_omitted"] = "over size limit"
                    records.append(item)
                else:
                    return
            except Exception as exc:
                failures.append(type(exc).__name__)

        page.on("response", on_response)
        try:
            await page.goto(TARGET, wait_until="commit", timeout=60000)
            await page.wait_for_timeout(15000)
            # A small scroll can trigger lazy-loaded chart resources.
            await page.evaluate("window.scrollTo(0, document.body.scrollHeight)")
            await page.wait_for_timeout(5000)
            dom = await page.locator("body").inner_text(timeout=10000)
            (OUT / "page_text.txt").write_text(dom[:30000], encoding="utf-8")
            links = await page.locator("a[href]").evaluate_all(
                "(els) => els.map(a => ({text: (a.innerText || '').trim(), href: a.href}))"
            )
            chart_links = [x for x in links if "/asset/4475/chart" in x.get("href", "").lower()]
            if chart_links:
                chart_url = chart_links[0]["href"]
            else:
                chart_url = TARGET.split("/عیار")[0] + "/chart"
            try:
                await page.goto(chart_url, wait_until="commit", timeout=45000)
                await page.wait_for_timeout(12000)
                chart_text = await page.locator("body").inner_text(timeout=10000)
                (OUT / "chart_page_text.txt").write_text(chart_text[:20000], encoding="utf-8")
            except Exception as exc:
                failures.append("chart-route: " + type(exc).__name__)
            runtime_findings = {}
            lazy_chunk_findings = {}
            runtime_urls = [
                item["url"] for item in script_findings
                if "/webpack-" in item.get("url", "")
            ]
            if runtime_urls:
                try:
                    runtime_response = await context.request.get(runtime_urls[0], timeout=30000)
                    runtime_source = await runtime_response.text()
                    runtime_findings = {
                        "url": safe_url(runtime_urls[0]),
                        "status": runtime_response.status,
                        "contexts": {},
                    }
                    chunk_match = re.search(r'7926:"([^"]+)"', runtime_source)
                    if chunk_match:
                        lazy_chunk_url = (
                            "https://rahavard365.com/_next/static/chunks/7926."
                            + chunk_match.group(1) + ".js"
                        )
                        try:
                            lazy_response = await context.request.get(lazy_chunk_url, timeout=30000)
                            lazy_source = await lazy_response.text()
                            lazy_chunk_findings = {
                                "url": safe_url(lazy_chunk_url),
                                "status": lazy_response.status,
                                "length": len(lazy_source),
                                "source_preview": lazy_source[:12000],
                            }
                        except Exception as exc:
                            lazy_chunk_findings = {"error": "lazy chunk fetch failed: " + type(exc).__name__}
                    for needle in ("7926", "11045", "47926"):
                        positions = []
                        start = 0
                        while len(positions) < 8:
                            found = runtime_source.find(needle, start)
                            if found < 0:
                                break
                            positions.append(runtime_source[max(0, found-180):found+240])
                            start = found + len(needle)
                        runtime_findings["contexts"][needle] = positions
                except Exception as exc:
                    runtime_findings = {"error": "runtime fetch failed: " + type(exc).__name__}
            if manifest_chart_chunk:
                chunk_url = "https://rahavard365.com/_next/" + manifest_chart_chunk
                try:
                    chunk_response = await context.request.get(chunk_url, timeout=30000)
                    chunk_source = await chunk_response.text()
                    endpoint_candidates = sorted(set(re.findall(
                        r'["\x27](/api/v2/[^"\x27 ]{2,180})',
                        chunk_source,
                    )))
                    keyword_contexts = []
                    for needle in ("light-bars", "resolution", "timeframe", "interval", "from", "to", "symbol"):
                        pos = 0
                        while len(keyword_contexts) < 40:
                            found = chunk_source.lower().find(needle, pos)
                            if found < 0:
                                break
                            keyword_contexts.append({
                                "term": needle,
                                "context": chunk_source[max(0, found-220):found+300],
                            })
                            pos = found + len(needle)
                    chart_chunk_findings = {
                        "url": safe_url(chunk_url),
                        "status": chunk_response.status,
                        "length": len(chunk_source),
                        "api_path_candidates": endpoint_candidates,
                        "keyword_contexts": keyword_contexts,
                        "source_preview": chunk_source[:12000],
                    }
                except Exception as exc:
                    failures.append("chart-chunk: " + type(exc).__name__)
            else:
                chart_chunk_findings = {"error": "Chart chunk path not found in Next.js build manifest."}
            (OUT / "chart_chunk_findings.json").write_text(
                json.dumps(chart_chunk_findings, ensure_ascii=False, indent=2), encoding="utf-8"
            )
            (OUT / "webpack_runtime_findings.json").write_text(
                json.dumps(runtime_findings, ensure_ascii=False, indent=2), encoding="utf-8"
            )
            (OUT / "chart_lazy_chunk_findings.json").write_text(
                json.dumps(lazy_chunk_findings, ensure_ascii=False, indent=2), encoding="utf-8"
            )
            (OUT / "chart_links.json").write_text(
                json.dumps(chart_links[:30], ensure_ascii=False, indent=2), encoding="utf-8"
            )
            metadata = {
                "target": TARGET,
                "captured_at_utc": datetime.now(timezone.utc).isoformat(),
                "final_url": safe_url(page.url),
                "chart_url_attempted": safe_url(chart_url),
                "chart_links_found": len(chart_links),
                "title": await page.title(),
                "response_count": len(records),
                "note": "Anonymous public-page diagnostic; no cookies, credentials, or request headers collected.",
                "capture_errors": failures[:20],
            }
            (OUT / "metadata.json").write_text(json.dumps(metadata, ensure_ascii=False, indent=2), encoding="utf-8")
            (OUT / "responses.json").write_text(json.dumps(records, ensure_ascii=False, indent=2), encoding="utf-8")
            (OUT / "script_findings.json").write_text(json.dumps(script_findings, ensure_ascii=False, indent=2), encoding="utf-8")
        except Exception as exc:
            (OUT / "navigation_error.txt").write_text(f"{type(exc).__name__}: {exc}", encoding="utf-8")
            raise
        finally:
            await context.close()
            await browser.close()


if __name__ == "__main__":
    asyncio.run(main())
