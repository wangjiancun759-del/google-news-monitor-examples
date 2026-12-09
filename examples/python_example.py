"""Run Google News Monitor and print the articles it returns.

pip install apify-client
APIFY_TOKEN=... python python_example.py
"""
import os

from apify_client import ApifyClient

client = ApifyClient(os.environ["APIFY_TOKEN"])

run_input = {
    "queries": ['"web scraping" when:7d', "openai OR anthropic when:1d"],
    "topics": ["TECHNOLOGY"],
    "language": "en-US",
    "country": "US",
    "maxArticlesPerQuery": 5,
    "fullText": False,  # True: add the article text as Markdown (slower, same price)
    # True: return only articles not returned by earlier runs. Direct API runs share one memory.
    "onlyNew": False,
}

# Starts the run and waits for it to finish.
run = client.actor("duongtuanvu1111/google-news-monitor").call(run_input=run_input)

for article in client.dataset(run["defaultDatasetId"]).iterate_items():
    if article["status"] != "ok":
        print(f"[error] {article['query']}: {article['error']}")
        continue
    # articleUrl is null when Google did not decode the link; googleNewsUrl still works in a browser.
    url = article["articleUrl"] or article["googleNewsUrl"]
    print(f"{article['publishedAt']}  [{article['query']}] {article['title']} ({article['sourceName']})")
    print(f"    {url}")
