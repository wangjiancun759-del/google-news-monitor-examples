// Run Google News Monitor and print the articles it returns.
//
// npm install apify-client
// APIFY_TOKEN=... node javascript_example.mjs
import { ApifyClient } from 'apify-client';

const client = new ApifyClient({ token: process.env.APIFY_TOKEN });

const input = {
    queries: ['"web scraping" when:7d', 'openai OR anthropic when:1d'],
    topics: ['TECHNOLOGY'],
    language: 'en-US',
    country: 'US',
    maxArticlesPerQuery: 5,
    fullText: false, // true: add the article text as Markdown (slower, same price)
    onlyNew: false, // true: return only articles not returned by earlier runs (direct API runs share one memory)
};

// Starts the run and waits for it to finish.
const run = await client.actor('duongtuanvu1111/google-news-monitor').call(input);
const { items } = await client.dataset(run.defaultDatasetId).listItems();

for (const article of items) {
    if (article.status !== 'ok') {
        console.log(`[error] ${article.query}: ${article.error}`);
        continue;
    }
    // articleUrl is null when Google did not decode the link; googleNewsUrl still works in a browser.
    const url = article.articleUrl ?? article.googleNewsUrl;
    console.log(`${article.publishedAt}  [${article.query}] ${article.title} (${article.sourceName})`);
    console.log(`    ${url}`);
}
