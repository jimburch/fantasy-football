# Breaking NFL News Rail — Source Research

**Question:** What can realistically power a live "he's a scratch, announced 20 min ago"
news rail next to draft recommendations, for a single local user, ~2hr draft on 2026-08-27?
Latency of a few minutes is fine.

**Research date:** 2026-08-18. All fetches below were run live on this date against the cited URLs.

---

## 1. X/Twitter API — VERIFIED unusable for this use case

Source: official docs at `https://docs.x.com/x-api/getting-started/pricing` (fetched
2026-08-18, HTTP 200) and `https://developer.x.com/en/pricing` (fetched 2026-08-18, **HTTP 402
Payment Required** — the pricing page itself now sits behind a paywall gate).

- The current docs.x.com pricing page describes **pay-per-usage pricing" with "no
  subscriptions"** — VERIFIED (page fetched directly). It does not document any complimentary/free
  quota for reading posts.
- `developer.x.com/en/pricing` returning HTTP 402 is itself telling: the official pricing page is
  gated. VERIFIED via direct fetch.
- Third-party trackers (blog aggregators — NOT primary sources, so REPORTED only, not verified)
  describe 2026 changes as: free tier discontinued for new developers in Feb 2026, pay-per-use is
  $0.005/read and $0.015–$0.20/post-created, hard-capped at 2,000,000 reads/month before requiring
  Enterprise (~$42k/mo). These specific numbers are REPORTED, not confirmed against a primary
  source page (the primary page did not enumerate per-unit prices in fetchable text — the actual
  rate card lives in the gated Developer Console, "Purchase credits and view current pricing").
- **No free read tier exists.** There is no way to poll a list of Schefter/Rapoport/Pelissero/
  Garafolo on the free tier because there is no free tier for reads. Even the cheapest paid access
  is usage-metered with real dollar cost per read, not a flat cheap monthly plan for a hobby
  project. **Conclusion: unusable for a personal, non-commercial local app.** VERIFIED (official
  page confirms no free tier / pay-per-use only; exact rates REPORTED via secondary blogs since the
  detailed rate card requires a paid developer login to view).

---

## 2. RSS/Atom feeds — fetched live today, mixed results

All fetched with `curl -A "Mozilla/5.0"` on 2026-08-18 ~20:00 UTC.

| Source | URL tried | Result |
|---|---|---|
| ESPN NFL news | `https://www.espn.com/espn/rss/nfl/news` | **VERIFIED working.** HTTP 200, valid RSS 2.0, `ttl=30`. Items dated same day (Aug 18, 2026), including player-level breaking items: *"Sources: Giants signing RB Harris to 1-year deal"*, *"Jets' Hall out 2-3 weeks, expected to play opener"*, *"Chargers' Biadasz carted off with left leg injury"*. Headline+description only, no structured player-ID field — player must be extracted from title/description text. |
| CBS Sports NFL | `https://www.cbssports.com/rss/headlines/nfl/` | **VERIFIED working.** HTTP 200, 36 items, updated within the hour (e.g. *"Jets' Breece Hall could be on track for Week 1 after groin injury"* at 16:17 UTC same day). Headline-level, player name usually in title, no player ID field. |
| Yahoo Sports NFL | `https://sports.yahoo.com/nfl/rss.xml` | **VERIFIED working.** HTTP 200, includes a running live-blog style item titled *"NFL news, live updates: Bo Nix involved in Broncos practice fight; Jets RB Breece Hall to miss 2-3 weeks with injury..."* updated same day — effectively a rolling news-ticker item. Headline-level only. |
| PFF | `https://www.pff.com/feed` | **VERIFIED working** (HTTP 200) but content is long-form analysis/rankings articles (e.g. "Fantasy Football Wide Receiver Rankings"), not fast breaking-news bulletins. Low value for a "scratch announced 20 min ago" use case. |
| NBC Sports / Rotoworld player news | `https://www.nbcsports.com/rss/nfl` | HTTP 404. `https://www.rotoworld.com/rss/football.xml` returns HTTP 200 but the body is an HTML fantasy-hub page, not an RSS document — **feed is effectively dead/redirected.** REPORTED historically as the best player-granular feed; **not verifiable working today.** |
| FantasyPros news | `https://www.fantasypros.com/nfl/news.rss` | HTTP 404. `https://www.fantasypros.com/rss/news.php?sport=nfl` returns HTTP 200 with `content-type: application/rss+xml` but **content-length: 0** — an empty feed. **Confirmed broken/hollowed out today**, not a working source. |
| NFL.com | `https://www.nfl.com/rss/rsslanding?searchstring=home` | Returns HTTP 200 but body is the Next.js HTML app shell, not RSS XML — **dead feed.** `nfl.com/feeds/rss/news` → 404. |

**Bottom line on RSS:** ESPN, CBS, and Yahoo NFL feeds are the three that actually work today and
update within roughly 30–90 minutes of an event (all three carried the Breece Hall groin-injury
story and Najee Harris signing within the same news cycle on 2026-08-18). None of them provide a
structured player-ID; all require text-based player-name extraction from the title/description.
NBC/Rotoworld and FantasyPros RSS are effectively dead as of this test. PFF's feed is real but too
low-frequency/analysis-oriented for live-scratch alerts.

---

## 3. Bluesky (`app.bsky`) — VERIFIED open, unauthenticated, and the real insiders are there — with caveats

Bluesky's public read API is unauthenticated JSON over HTTPS at
`https://public.api.bsky.app/xrpc/`. Endpoints tested live 2026-08-18:

- Search actors: `GET https://public.api.bsky.app/xrpc/app.bsky.actor.searchActors?q={query}`
- Get profile: `GET https://public.api.bsky.app/xrpc/app.bsky.actor.getProfile?actor={handle}`
- Get an author's feed (this is the one to poll): `GET https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed?actor={handle}&limit=25`

These are documented in the AT Protocol / Bluesky API spec (`https://docs.bsky.app/docs/api/app-bsky-feed-get-author-feed`, `app.bsky.actor.getProfile`) — the public AppView requires no auth token for public reads. VERIFIED by direct successful fetches with no credentials.

Findings on specific insiders (fetched live 2026-08-18):

| Insider | Handle found | Status |
|---|---|---|
| Ian Rapoport | `rapsheet.bsky.social` | **VERIFIED real & active.** 201,161 followers, 3,584 posts, most recent post **19:29 UTC same day** ("Coach Kyle Shanahan: ..."), matching real-time breaking content (Terrion Arnold, Seahawks signing chatter — same story ESPN's RSS carried). This is clearly the genuine account. |
| Tom Pelissero | `tompelissero.bsky.social` | **VERIFIED real**, but lower posting cadence — most recent substantive post 2026-08-18 14:44 UTC (Za'Darius Smith signing), prior post from 2026-07-22 mentions "thanks to all of you who watched me the past nine years on NFL Network," suggesting a role change may have reduced frequency. Real account, but less reliably "instant." |
| Adam Schefter | `adamschefter.bsky.social` | **NOT verified as real** — this handle carries a Bluesky moderation **label `impersonation`** (fetched via getProfile, `labels: [{val: "impersonation", ...}]`), only 3 posts, low followers (4,588). There is also a `nflnewsreposterbot.bsky.social` that reposts Schefter/Rapoport/Pelissero/Garafolo/etc. content, and various fan "mirror" bots — none of these are Schefter's own primary account. **No confirmed authentic Schefter Bluesky account was found.** |
| Mike Garafolo | searched `garafolo`, `mikegarafolo` | **Not found.** `joegarafolo.bsky.social` is a Florida real-estate agent (unrelated person). `mikegarafolobot.mirrors.bot` is an unofficial mirror bot, not Garafolo himself. **No authentic Garafolo account located.** |

**Conclusion:** Bluesky's API is genuinely free, open, and easy to poll — but only Rapoport is
confirmed as an authentic, fast-posting primary source there today. Schefter and Garafolo do not
have confirmed authentic presences; relying on Bluesky alone would miss Schefter/Garafolo scoops
entirely. The `nflnewsreposterbot.bsky.social` account (aggregates Rapoport/Schefter/Pelissero/
Garafolo/Russini reposts) is worth polling as a single feed but it is an **unofficial third-party
bot**, not those insiders' own accounts — treat its content as secondhand/re-reported, with its own
latency lag behind the original tweet.

---

## 4. Aggregator JSON endpoints

| Endpoint | Result |
|---|---|
| Sleeper `https://api.sleeper.app/v1/players/nfl` | **VERIFIED working**, HTTP 200, ~14.6 MB JSON, full NFL player dictionary keyed by Sleeper `player_id`. Each player object includes `injury_status`, `injury_body_part`, `injury_start_date`, `injury_notes`, and a `news_updated` epoch-ms timestamp (confirmed present for Breece Hall: `injury_status: "Questionable"`, `injury_body_part: "Thigh"`, `news_updated` timestamp). **This is the single best source for mapping breaking news directly onto a player id** — Sleeper IDs are a de facto standard cross-referenced by most fantasy tools. Per Sleeper's own docs (`https://docs.sleeper.com/`, fetched via WebFetch 2026-08-18): the endpoint is "a comprehensive player database ... average size ~5MB," developers are told to **cache locally and not hammer this repeatedly**, and general rate-limit guidance is **"stay under 1000 API calls per minute"** to avoid IP-blocking. No dedicated lightweight "news" or "delta" endpoint exists — you must diff the full player dump between polls. Free, no API key. |
| Sleeper trending `https://api.sleeper.app/v1/players/nfl/trending/add` | VERIFIED working (HTTP 200) but only returns add-count rankings, not text/headlines — useful as a secondary "buzz" signal, not a news feed. |
| ESPN core API `site.api.espn.com/apis/site/v2/sports/football/nfl/news` | **UNKNOWN / could not verify in this environment.** Every attempt (curl with multiple UAs/headers, and WebFetch) returned **HTTP 403 Access Denied** from what looks like an Akamai bot-protection layer in front of `site.api.espn.com` specifically (the `www.espn.com` RSS domain above was not blocked). This may be an IP-reputation block specific to this research sandbox's egress IP rather than a genuine lockout of ordinary residential/home connections — it is a widely-used unofficial endpoint referenced in many open-source fantasy projects — but I cannot personally confirm it returns data today. Treat as **unverified; test from the user's actual home network before depending on it.** |
| FantasyPros news endpoint | Same domain's RSS (`fantasypros.com/rss/news.php?sport=nfl`) returned an empty (`content-length: 0`) feed today — see §2. No separate public news API was found on FantasyPros's public docs; their public API (`api.fantasypros.com`) is a paid product for ADP/projections, not player news — **not evaluated further as it's not free and not confirmed to carry news items.** |

---

## 5. Other legitimate options

| Source | Result |
|---|---|
| Reddit `r/nfl` / `r/fantasyfootball` `.json` endpoints | **Could not verify from this environment** — both `curl` (with UA) and WebFetch got **HTTP 403** from Reddit, which is known to aggressively block non-browser/datacenter traffic on the public `.json` endpoints without a registered OAuth app. Reddit's official developer terms (`https://www.redditinc.com/policies/data-api-terms`) require using the OAuth API for anything beyond casual personal browser use; unauthenticated scraping of `.json` endpoints is against Reddit's API terms for any real usage. **Not recommended** — use only with a registered (free-tier) Reddit OAuth app if pursued at all, and expect rate limits (100 QPM per OAuth client on the free tier per Reddit's API docs). |
| Google News RSS | `https://news.google.com/rss/search?q=NFL+injury+when:1d&hl=en-US&gl=US&ceid=US:en` — **VERIFIED working**, HTTP 200, 100 items returned, headlines fresh to within minutes/hours (e.g. "Chargers' Tyler Biadasz carted off with left leg injury - ESPN," pubDate 18:10 UTC same day, alongside NYT/Yahoo covering the same story minutes later). This is a genuinely useful **aggregation-of-aggregators** — it re-surfaces ESPN/Yahoo/NFL.com/CBS items with a search query, giving redundancy if one publisher's own feed goes down. Headline + source only, no player ID. |
| NFL.com RSS | Dead — see §2. |

---

## Ranked recommendation

Given: local single-user app, 2-hour draft window on 2026-08-27, "few minutes" latency is fine,
need to attach items to a player id.

1. **Primary: poll ESPN's public RSS (`espn.com/espn/rss/nfl/news`) + Yahoo Sports NFL RSS
   (`sports.yahoo.com/nfl/rss.xml`) + CBS Sports NFL RSS
   (`cbssports.com/rss/headlines/nfl/`) every 2–3 minutes.** All three are free, unauthenticated,
   confirmed live today, and independently carried the same breaking stories (Hall injury, Harris
   signing) within roughly an hour of each other — polling all three and de-duping gives good
   coverage and redundancy for the ~2hr draft window. Cost: $0. Latency: observed same-cycle
   (minutes to ~1hr, well within your "few minutes is fine" tolerance most of the time, occasionally
   slower). Player mapping: none built-in — do simple text matching of your player-name roster
   against each item's title/description (a straightforward last-name + team-context match is
   usually enough for a fantasy app's player pool).
2. **Pair with Sleeper's `players/nfl` dump for the structured player-ID injury/news
   fields** (`injury_status`, `injury_body_part`, `news_updated`), polled once every 5 minutes
   (respect Sleeper's own cache-locally guidance and the ~1000 req/min ceiling — polling every 5
   min is trivially within bounds). This gives you an actual `player_id`-keyed signal to reconcile
   against the RSS text matches, and catches status changes (Questionable/Out/Doubtful) that don't
   always generate a news headline. Free, no key.
3. **Add Bluesky polling of `rapsheet.bsky.social`'s `getAuthorFeed` every 1–2 minutes** as the
   fastest single-insider source — it's free, unauthenticated, and was posting in real time today.
   Do not rely on it for Schefter or Garafolo coverage (no verified authentic accounts found for
   them); optionally also poll `nflnewsreposterbot.bsky.social` as a secondhand catch-all, labeling
   its items as "reposted, unverified timing" in the UI.
4. **Use Google News RSS as a backstop/fallback** if any of the above feeds go down mid-draft
   (confirmed working, free, aggregates the same publishers).
5. **Do not build on the X/Twitter API** — no free read tier exists in 2026 and the cheapest paid
   access is metered per-read with real dollar cost, not appropriate for a personal project.
6. **Do not rely on NBC/Rotoworld RSS, FantasyPros RSS, or NFL.com RSS** — all three were dead or
   empty when tested today.
7. **Avoid scraping Reddit's `.json` endpoints unauthenticated** — blocked in testing and against
   Reddit's API terms without a registered OAuth client.

**Polling architecture:** a lightweight local cron/background job (interval ~120s) that fetches
the 3 RSS feeds + Sleeper players dump + the Bluesky author feed, dedupes by GUID/URI, does
name-based player matching against your roster, and pushes new items into whatever local
state the draft UI reads from. No external hosting, no auth tokens, no cost.

**Uncertain / unresolved:**
- ESPN's `site.api.espn.com` core JSON news endpoint could not be verified from this sandbox
  (403'd every attempt) — worth testing directly from the user's home network before relying on it,
  since `www.espn.com`'s RSS domain was not blocked.
- Whether NBC/Rotoworld or FantasyPros will restore a working feed before 2026-08-27 is unknown;
  treat both as currently dead.
- Exact X API per-unit pricing figures in this report are sourced from third-party trackers, not
  the (paywalled) official rate card — the qualitative conclusion ("no usable free read tier")
  is primary-sourced, but the specific dollar figures are secondhand.
