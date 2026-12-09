# google-news-monitor-examples

Examples for calling the [Google News Monitor](https://apify.com/duongtuanvu1111/google-news-monitor) Apify actor from your own code and automation tools.

The actor takes Google News searches or topic feeds and returns one row per article:

- every article has its real publisher URL in `articleUrl`, decoded from Google's `news.google.com` redirect link,
- every row has the same fields: `query`, `title`, `sourceName`, `sourceUrl`, `publishedAt`, `articleUrl`, `urlStatus`, `googleNewsUrl`, `snippet`, `status`, `error`, `scrapedAt`,
- with `fullText: true` it also returns the article's main text as `markdown` with a `wordCount`,
- with `onlyNew: true` it returns only articles that earlier runs did not return, so a schedule becomes a feed of new mentions.

This repo contains only examples. The actor itself runs on Apify.

## Quick start

1. Create a free Apify account and copy your API token from **Console > Settings > API & Integrations**.
2. Export it. Never commit it.

   ```bash
   export APIFY_TOKEN=your_token_here
   ```

3. Run one of the examples:

   ```bash
   ./examples/curl.sh                                   # curl (+ jq if installed)

   pip install apify-client
   python examples/python_example.py                    # Python

   npm install apify-client
   node examples/javascript_example.mjs                 # Node.js 18+
   ```

Example input:

```json
{
    "queries": ["\"web scraping\" when:7d", "openai OR anthropic when:1d"],
    "topics": ["TECHNOLOGY"],
    "language": "en-US",
    "country": "US",
    "maxArticlesPerQuery": 10,
    "onlyNew": true,
    "fullText": false
}
```

All fields are optional. `queries` defaults to `["apify"]`; send `"queries": []` to monitor topics only. Google News operators work in queries: `"exact phrase"`, `OR`, `-exclude`, `site:reuters.com`, `intitle:`, `when:7d`, `after:2026-12-01`. `topics` accepts `TOP`, `WORLD`, `NATION`, `BUSINESS`, `TECHNOLOGY`, `ENTERTAINMENT`, `SPORTS`, `SCIENCE`, `HEALTH` or a topic id from a `news.google.com/topics/<id>` URL.

## What is in here

| Path | What it does |
|---|---|
| [`examples/curl.sh`](examples/curl.sh) | Runs the actor synchronously and prints one line per article |
| [`examples/python_example.py`](examples/python_example.py) | Same with the `apify-client` Python package |
| [`examples/javascript_example.mjs`](examples/javascript_example.mjs) | Same with the `apify-client` npm package |
| [`n8n/workflow.json`](n8n/workflow.json) | n8n workflow: hourly schedule, run the actor with `onlyNew`, keep `status: ok` rows, post each article to Slack |
| [`INTEGRATION.md`](INTEGRATION.md) | Step-by-step setup for n8n, Make, Zapier/webhooks, Google Sheets and plain cron |

## Good to know

- `onlyNew` memory is kept in a key-value store named `google-news-monitor-seen` in your account, one record per saved Apify task (the last 5,000 article ids). Runs started directly through the API without a task (including these examples) share one memory.
- With `onlyNew` on, an article found by several queries is returned once.
- If Google does not decode a link, `urlStatus` is `failed` and `articleUrl` is `null`; use `googleNewsUrl` instead.
- With `fullText` on, paywalled or bot-protected publishers give a row with `status: "error"` and no `markdown`, but every other field filled.
- Google News lists at most 100 articles per query and about 70 per topic feed.
- Price: $1.80 per 1,000 articles returned, platform usage included. Articles skipped by `onlyNew` are free.

## Links

- Actor page: https://apify.com/duongtuanvu1111/google-news-monitor
- Actor ID for the API: `duongtuanvu1111~google-news-monitor`
- Apify API docs: https://docs.apify.com/api/v2
- apify-client for Python: https://docs.apify.com/api/client/python
- apify-client for JavaScript: https://docs.apify.com/api/client/js
