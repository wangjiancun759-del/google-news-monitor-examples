#!/usr/bin/env bash
# Run Google News Monitor and print one line per article.
# Usage: APIFY_TOKEN=... ./curl.sh
# Needs: curl. jq is optional (used only to format the output).
set -euo pipefail
: "${APIFY_TOKEN:?Set APIFY_TOKEN (Apify Console > Settings > API & Integrations)}"

ACTOR="duongtuanvu1111~google-news-monitor"

# Starts a run, waits for it to finish (up to 300 s) and returns the dataset items as JSON.
# onlyNew: true would return only articles not returned before (direct API runs share one memory).
curl -sS --fail-with-body -X POST \
  "https://api.apify.com/v2/acts/${ACTOR}/run-sync-get-dataset-items" \
  -H "Authorization: Bearer ${APIFY_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
        "queries": ["\"web scraping\" when:7d", "openai OR anthropic when:1d"],
        "language": "en-US",
        "country": "US",
        "maxArticlesPerQuery": 5,
        "onlyNew": false,
        "fullText": false
      }' \
  | if command -v jq >/dev/null; then
      jq -r '.[] | "\(.publishedAt)\t\(.query)\t\(.sourceName)\t\(.title)\t\(.articleUrl // .googleNewsUrl)"'
    else
      cat
    fi
