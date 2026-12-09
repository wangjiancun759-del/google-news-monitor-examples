# Integration guide

How to get new Google News articles about your brand, competitors or topics delivered to Slack, a spreadsheet or your own system, using the [Google News Monitor](https://apify.com/duongtuanvu1111/google-news-monitor) actor.

All options below rely on the same facts:

- Each result row is one article (`query`, `title`, `sourceName`, `publishedAt`, `articleUrl`, `urlStatus`, `googleNewsUrl`, `status`, ...).
- `articleUrl` is the real publisher URL. When `urlStatus` is `failed` it is `null`; fall back to `googleNewsUrl`.
- With `"onlyNew": true`, a run returns only articles that earlier runs did not return, each once even if several queries find it. With nothing new, the result is an empty array. The first run returns the latest articles.
- `onlyNew` memory is kept per saved Apify task in a key-value store named `google-news-monitor-seen` in your account. Runs started straight from the API without a task share one memory. Use one saved task per monitor, or one direct-call input.
- `"fullText": true` adds `markdown` and `wordCount`, but makes runs slower and rows bigger. Leave it off for alerts.

Useful API endpoints (send your token as `Authorization: Bearer <APIFY_TOKEN>`):

| What | Endpoint |
|---|---|
| Run and wait for the rows (max 300 s) | `POST https://api.apify.com/v2/acts/duongtuanvu1111~google-news-monitor/run-sync-get-dataset-items` |
| Start a run without waiting | `POST https://api.apify.com/v2/acts/duongtuanvu1111~google-news-monitor/runs` |
| Rows of the last successful run | `GET https://api.apify.com/v2/acts/duongtuanvu1111~google-news-monitor/runs/last/dataset/items?status=SUCCEEDED` |

Get your token in **Apify Console > Settings > API & Integrations**.

## Option 0: schedule inside Apify (recommended base for all options)

1. Open the [actor page](https://apify.com/duongtuanvu1111/google-news-monitor) and click **Try for free**.
2. Type your searches, one per line (for example `"Your Brand" OR yourbrand.com`), set Language and Country if needed, and turn on **Only new articles**.
3. Click **Start** once. This first run is the baseline.
4. Click **Save as a new task**. Give it a name such as `brand-mentions-hourly`. The task now has its own `onlyNew` memory.
5. Go to **Schedules > Create new**, choose hourly or daily, and add the task.

Now each run contains only new articles. The sections below send them somewhere you will see them.

## n8n

Import [`n8n/workflow.json`](n8n/workflow.json), or build it yourself:

1. In n8n, create a credential of type **Header Auth**. Set **Name** to `Authorization` and **Value** to `Bearer <your Apify token>`.
2. Add a **Schedule Trigger** node: every hour.
3. Add an **HTTP Request** node:
   - Method: `POST`
   - URL: `https://api.apify.com/v2/acts/duongtuanvu1111~google-news-monitor/run-sync-get-dataset-items`
   - Authentication: Generic Credential Type, then Header Auth, then the credential from step 1
   - Send Body: on, Body Content Type: JSON, Specify Body: Using JSON
   - JSON: `{"queries": ["\"Your Brand\" when:7d"], "maxArticlesPerQuery": 20, "onlyNew": true, "fullText": false}`
   - Options, Timeout: `310000` (the sync endpoint waits up to 300 seconds)

   n8n turns each row of the returned array into one item. If there are no new articles, the array is empty and the workflow stops here.
4. Add an **IF** node with the string condition `{{ $json.status }}` **is equal to** `ok`. This drops error rows (a query feed that could not be read).
5. On the true branch, add a **Slack** node (Send Message) with the text:

   ```
   {{ $json.title }} ({{ $json.sourceName }})
   {{ $json.articleUrl || $json.googleNewsUrl }}
   ```

6. After importing the JSON file, open the HTTP Request and Slack nodes and select your own credentials. The file contains placeholders (`REPLACE_WITH_YOUR_CREDENTIAL_ID`) instead of real credentials. Change the queries and the Slack channel, then activate the workflow.

This workflow calls the actor directly, so it uses the shared memory. If you prefer to keep the schedule in Apify (Option 0), replace the HTTP Request with a GET to the "rows of the last successful run" endpoint and run n8n shortly after the Apify schedule. That endpoint returns the last successful run of the actor in your account, whichever task started it, so it fits best with one monitor.

## Make

1. Create a scenario and set its schedule to **Every hour** or **Every day**.
2. Add **HTTP > Make a request**:
   - URL: `https://api.apify.com/v2/acts/duongtuanvu1111~google-news-monitor/run-sync-get-dataset-items`
   - Method: `POST`
   - Headers: `Authorization` = `Bearer <your Apify token>`
   - Body type: Raw, Content type: JSON (application/json)
   - Request content: `{"queries": ["\"Your Brand\" when:7d"], "maxArticlesPerQuery": 20, "onlyNew": true}`
   - Parse response: Yes
   - Timeout: 300
3. Run the module once so Make learns the response structure.
4. Add **Flow Control > Iterator** and map the response **Data** array into it. Each bundle is now one article.
5. Add a **filter** after the Iterator: `status` **Equal to** `ok`.
6. Add **Slack > Create a Message** and map `title`, `sourceName` and `articleUrl` into the text.
7. Save and turn the scenario on.

Make also has an official Apify app. With it you can use **Watch Actor Runs** on the task from Option 0, then **Get Dataset Items**, so the task's own `onlyNew` memory is used.

## Zapier, or any webhook receiver, via Apify integrations

This keeps the schedule in Apify (Option 0) and pushes to the other tool when a run finishes.

Zapier:

1. Create a Zap. As the trigger, choose the **Apify** app and the **Finished Task Run** event, connect your Apify account, and select the task from Option 0.
2. Add the action **Apify > Fetch Dataset Items** and map the dataset ID from the trigger.
3. If several rows come at once, add **Looping by Zapier** so each article is handled separately. Add **Filter by Zapier** to continue only if `status` is `ok`.
4. Add **Slack > Send Channel Message**, **Gmail > Send Email** or any other action, using `title`, `sourceName` and `articleUrl`.

Plain webhook:

1. Open the task from Option 0 and go to the **Integrations** tab.
2. Add an **HTTP webhook**. Set the event to **Run succeeded** and the URL to your endpoint.
3. Apify sends a JSON payload that includes `resource.defaultDatasetId`. Your endpoint fetches `https://api.apify.com/v2/datasets/<defaultDatasetId>/items` with your token. Key your records on `articleUrl` (or `googleNewsUrl` when it is null).

The **Integrations** tab also has ready-made Slack and email integrations. They send one message per finished run, not one per article, so use them as a "new mentions are in" notice.

## Google Sheets

1. Open the task from Option 0, go to **Integrations**, and add **Google Sheets** (connect your Google account when asked).
2. Choose the spreadsheet and set it to append the run's rows after each successful run.
3. Keep **Fetch full article text** off in the task so cells stay readable.

With `onlyNew` on, the sheet becomes a log of every mention, one row per article, with `publishedAt` for sorting, `sourceName` for counting mentions per outlet and `articleUrl` for clicking through.

Alternative: in n8n or Make, follow the steps above and replace the Slack node with **Google Sheets > Append row**.

Do not paste a URL that contains `?token=` into a spreadsheet formula such as `IMPORTDATA`. Anyone with access to the sheet could read your token.

## Plain cron + curl

1. Save the script below as `/usr/local/bin/news-mentions.sh` and make it executable.

   ```bash
   #!/usr/bin/env bash
   set -euo pipefail
   rows=$(curl -sS --fail-with-body -X POST \
     "https://api.apify.com/v2/acts/duongtuanvu1111~google-news-monitor/run-sync-get-dataset-items" \
     -H "Authorization: Bearer ${APIFY_TOKEN}" \
     -H "Content-Type: application/json" \
     -d '{"queries": ["\"Your Brand\" when:7d"], "maxArticlesPerQuery": 20, "onlyNew": true}')
   news=$(echo "$rows" | jq -r '.[] | select(.status == "ok") | "\(.title) (\(.sourceName))\n  \(.articleUrl // .googleNewsUrl)"')
   if [ -n "$news" ]; then
     echo "$news" | mail -s "New mentions" you@example.com
   fi
   ```

2. Put the token in a file only your user can read, for example `~/.apify_token` with `chmod 600`.
3. Add a crontab line with `crontab -e`:

   ```
   0 * * * * APIFY_TOKEN=$(cat ~/.apify_token) /usr/local/bin/news-mentions.sh
   ```

4. Make sure `jq` and a working `mail` command are installed, or replace `mail` with a `curl` POST to a Slack incoming webhook.

The run uses the shared API memory, so keep one input per script.
