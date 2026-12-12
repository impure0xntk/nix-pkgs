"""Google Trends trending-now MCP server backed by the official RSS feed.

The previous goncaloaguer/unofficial-google-trends-mcp + trendspy 0.1.6 stack
failed with "'NoneType' object has no attribute 'raise_for_status'" whenever
the (batchexecute) upstream was unreachable, because trendspy's _get()
drops connection errors and then calls .raise_for_status() on None. This
server avoids the batchexecute/realtime endpoints entirely and reads the
same feed the Trends website exposes as RSS: no API key is required and
geo is a plain query parameter (e.g. JP, US).

Tools:
  trending_now(geo="JP", limit=25)
      Currently trending searches for a country, with approximate traffic
      and related news items.
  daily_trending(geo="JP", limit=25)
      Alias kept for callers that used the old daily-trends naming; Google
      retired the daily RSS endpoint (404), so this serves the same
      realtime feed as trending_now.
  server_status()
      Health check: backend name and feed configuration.
"""

import logging
import os
import re
import xml.etree.ElementTree as ET
from datetime import UTC, datetime
from typing import Annotated, Any

import requests
from mcp.server.fastmcp import FastMCP
from pydantic import Field

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

MCP_NAME = "google-trends"
RSS_URL = "https://trends.google.com/trending/rss"
REQUEST_TIMEOUT = float(os.environ.get("TRENDS_TIMEOUT", "15"))
USER_AGENT = os.environ.get(
    "TRENDS_USER_AGENT",
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/124.0 Safari/537.36",
)
# Cache: Google refreshes the realtime feed every ~15 minutes.
CACHE_TTL_SECONDS = 15 * 60

_cache: dict[str, tuple[float, dict[str, Any]]] = {}

mcp = FastMCP(
    MCP_NAME,
    instructions=(
        "Google Trends 'Trending now' feed server, backed by Google's public "
        "RSS feed (no API key, no unofficial batchexecute scraping). "
        "trending_now returns the searches trending right now for a country "
        "geo code ('JP', 'US', 'GB', ...; empty/'worldwide' is not a valid "
        "feed geo, use a two-letter code). Each entry has a keyword, an "
        "approximate traffic bucket such as '500+' (Google's own estimate, "
        "not exact volume), and related news items. Results are cached for "
        "15 minutes server-side; identical repeat calls are free. If Google "
        "rate-limits or blocks the feed, the tool says so plainly instead "
        "of returning a stack trace - wait a few minutes and retry."
    ),
)


def _fetch_feed(geo: str) -> str:
    """Fetch the raw RSS XML for a geo, raising a clear error on failure."""
    geo = (geo or "").strip().upper()
    if not re.fullmatch(r"[A-Z]{2}", geo):
        raise ValueError(
            f"geo must be a two-letter country code such as 'JP' or 'US', got {geo!r}"
        )
    proxy_url = os.environ.get("TRENDS_PROXY", "").strip() or None
    proxies = {"http": proxy_url, "https": proxy_url} if proxy_url else None
    try:
        resp = requests.get(
            RSS_URL,
            params={"geo": geo},
            timeout=REQUEST_TIMEOUT,
            headers={"User-Agent": USER_AGENT, "Accept": "application/rss+xml, text/xml"},
            proxies=proxies,
        )
    except requests.RequestException as exc:
        raise RuntimeError(
            f"Google Trends RSS unreachable for geo={geo}: "
            f"{type(exc).__name__}: {exc}. "
            "Check outbound network/proxy (TRENDS_PROXY) and retry shortly."
        ) from exc
    if resp.status_code == 429:
        raise RuntimeError(
            f"Google Trends rate-limited the RSS feed for geo={geo} (HTTP 429). "
            "Wait a few minutes and retry; results are cached server-side for 15 minutes."
        )
    if resp.status_code != 200:
        raise RuntimeError(
            f"Google Trends RSS returned HTTP {resp.status_code} for geo={geo}. "
            "The feed may have moved or geo may be unsupported; retry shortly."
        )
    if "<item" not in resp.text:
        raise RuntimeError(
            f"Google Trends RSS for geo={geo} returned no trending items "
            "(unexpected or blocked response). Retry shortly."
        )
    return resp.text


def _parse_rss(xml_text: str, geo: str, limit: int) -> list[dict[str, Any]]:
    """Parse <item> entries, tolerating the ht: namespace Google emits."""
    # ElementTree keeps namespaces as {uri}tag; match on local name instead.
    try:
        root = ET.fromstring(xml_text)
    except ET.ParseError as exc:
        raise RuntimeError(f"Failed to parse Google Trends RSS for geo={geo}: {exc}") from exc

    def local(tag: str) -> str:
        return tag.rsplit("}", 1)[-1]

    items: list[dict[str, Any]] = []
    for item in root.iter():
        if local(item.tag) != "item":
            continue
        fields: dict[str, Any] = {}
        news: list[dict[str, Any]] = []
        for child in item:
            name = local(child.tag)
            if name == "news_item":
                entry: dict[str, Any] = {}
                for sub in child:
                    sub_name = local(sub.tag).removeprefix("news_item_")
                    if sub.text and sub.text.strip():
                        entry[sub_name] = sub.text.strip()
                if entry.get("title"):
                    news.append(
                        {
                            "title": entry.get("title", ""),
                            "url": entry.get("url", ""),
                            "source": entry.get("source", ""),
                            "snippet": entry.get("snippet", ""),
                        }
                    )
            elif child.text and child.text.strip():
                # Repeated tags (e.g. picture) keep the first value.
                fields.setdefault(name, child.text.strip())
        keyword = fields.get("title", "")
        if not keyword:
            continue
        items.append(
            {
                "keyword": keyword,
                "approx_traffic": fields.get("approx_traffic", ""),
                "published_at": fields.get("pubDate", ""),
                "picture_source": fields.get("picture_source", ""),
                "news": news,
            }
        )
        if len(items) >= limit:
            break
    return items


def _trending(geo: str, limit: int) -> dict[str, Any]:
    geo = (geo or "JP").strip().upper()
    limit = max(1, min(int(limit), 100))
    now = datetime.now(UTC).timestamp()
    hit = _cache.get(geo)
    if hit is not None and hit[0] > now:
        cached = dict(hit[1])
        cached["cached"] = True
        return cached
    xml_text = _fetch_feed(geo)
    trending = _parse_rss(xml_text, geo, limit)
    result: dict[str, Any] = {
        "geo": geo,
        "fetched_at": datetime.now(UTC).isoformat(),
        "source": "https://trends.google.com/trending/rss (official RSS, no API key)",
        "note": (
            "approx_traffic is Google's bucketized estimate (e.g. '500+'), "
            "not an exact search volume."
        ),
        "trending": trending,
        "cached": False,
    }
    _cache[geo] = (now + CACHE_TTL_SECONDS, result)
    return result


@mcp.tool()
def trending_now(
    geo: Annotated[
        str, Field(description="Two-letter country code, e.g. 'JP', 'US', 'GB'.")
    ] = "JP",
    limit: Annotated[
        int, Field(description="Max entries to return (1-100, default 25).")
    ] = 25,
) -> dict:
    """Searches trending right now in a country (Google Trends 'Trending now' RSS feed)."""
    return _trending(geo, limit)


@mcp.tool()
def daily_trending(
    geo: Annotated[
        str, Field(description="Two-letter country code, e.g. 'JP', 'US', 'GB'.")
    ] = "JP",
    limit: Annotated[
        int, Field(description="Max entries to return (1-100, default 25).")
    ] = 25,
) -> dict:
    """Legacy alias: Google retired the daily RSS endpoint, so this serves the realtime feed."""
    return _trending(geo, limit)


@mcp.tool()
def server_status() -> dict:
    """Health check: which backend is active and how the feed is configured."""
    return {
        "ok": True,
        "server": MCP_NAME,
        "backend": "official-rss",
        "feed_url": RSS_URL,
        "api_key_required": False,
        "cache_ttl_seconds": CACHE_TTL_SECONDS,
        "timeout_seconds": REQUEST_TIMEOUT,
    }


if __name__ == "__main__":
    mcp.run(transport="stdio")
