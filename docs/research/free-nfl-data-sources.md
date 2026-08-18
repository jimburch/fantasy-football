# Free data sources for 2026 fantasy football draft prep

Research date: 2026-08-18. Season: 2026 NFL (draft season in progress — Sleeper's own
`/v1/state/nfl` reports `"season":"2026","season_type":"pre","week":2`, confirmed live below).

Legend: **VERIFIED** = I hit the primary source myself (official docs page rendered, or a
live API call) during this research session. **REPORTED** = summarized from a primary-source
page via an automated fetch/summarization tool I could not independently re-render (e.g.
JS-heavy page), so treat the paraphrase as secondhand of a primary source, not a secondary
source. **UNKNOWN** = primary source doesn't state it or I could not reach it.

---

## 1. FantasyPros API

- Landing/pricing page: https://www.fantasypros.com/api-data/ — **REPORTED** (fetched via tool;
  page did not render machine-parseable pricing table but tool summarized it consistently
  across two independent fetches).
- Signup: `https://secure.fantasypros.com/api-keys/request/` — **REPORTED**, corroborated by
  the support article title "How do I request access to the FantasyPros API?"
  (https://support.fantasypros.com/hc/en-us/articles/49749297704475) — **REPORTED** (WebFetch
  of this URL directly returned 403; content came from a web-search snippet of the same page,
  so this is one level more removed — treat the exact wording as **REPORTED with lower
  confidence**).
- Official API reference (`https://api.fantasypros.com/v2/docs`) returned **HTTP 403** to both
  WebFetch and would likely require auth/browser — **UNKNOWN** for the authoritative endpoint
  list and exact rate-limit numbers. I could not verify the full endpoint catalogue from the
  reference docs itself.

**What free unlocks (per the pricing/signup page, REPORTED):**
- Free tier ($0/mo): "all endpoints, sample data," a "generous daily call limit" (no number
  given), explicitly scoped to **"non-production use"** — i.e., prototyping/testing, not for
  running a real app on an ongoing basis.
- Premium ($8.99/mo, bundled with FantasyPros HOF membership): "personal-use license,"
  described elsewhere as "personal & non-commercial apps," unlocking rankings, projections,
  players, news, and injuries for actual (non-testing) personal use.
- Commercial (custom pricing): commercial license, redistribution rights, historical/bulk
  access, custom SLA — contact sales.

**Important contradiction found in FantasyPros' own materials:** the `/api-data/` pricing page
explicitly labels the $0 tier "non-production use," while a web-search snippet of the support
article states "Free access is available for personal, non-commercial use." These are not the
same thing (testing vs. actually running your app). I could not resolve this discrepancy
because the authoritative docs page (`api.fantasypros.com/v2/docs`) blocked automated access
(403). **Bottom line: do not assume the free key is licensed for a live, ongoing personal draft
tool — get written confirmation from FantasyPros support, or budget for the $8.99/mo HOF tier,
before relying on it past prototyping.**

**Does free require HOF?** No — a free key can be requested without any paid membership
(REPORTED). HOF/Premium is only required for the "personal-use license" that covers real
(non-test) apps.

**Data on offer (when a key is granted):** ECR (expert consensus rankings), ADP, tiers,
projections, and the spread of expert opinion (best/worst/std-dev) are all named on the
pricing page as included, across NFL/NBA/MLB/NHL — **REPORTED**, not independently confirmed
against a live response since I have no key and the docs page was blocked.

**Rate limits:** No exact numbers found anywhere reachable. "Generous daily call limit" (free)
vs. "higher rate limits" (premium) — **UNKNOWN** for actual figures.

**Licensing / attribution:** Per a web-search summary of FantasyPros policy: you may not build
a product that directly competes with FantasyPros, and FantasyPros must be credited when
publishing research/analysis built from API data — **REPORTED**, not from a page I could
render directly (the ToS URL `fantasypros.com/terms.php` 404'd; `fantasypros.com/about/legal/`
was not fetched due to time — treat this clause as REPORTED, verify before shipping anything
public).

**Verdict:** Real ECR/ADP/tiers/projections data exists behind this API, but (a) I could not
verify the free tier is actually licensed for continuous personal use vs. testing only, and
(b) I could not obtain a key or see a real response in this session — everything about actual
response shape is **UNKNOWN**.

---

## 2. Sleeper API — free, unauthenticated, VERIFIED live

Docs: https://docs.sleeper.com/ — **VERIFIED** (rendered, and cross-checked against live calls).

Base URL: `https://api.sleeper.app/v1/`

### Endpoints confirmed to exist (VERIFIED against docs + live calls)
- `GET /v1/state/nfl` — current week/season state.
- `GET /v1/players/nfl` — full player metadata dump (~5MB).
- `GET /v1/players/nfl/trending/<add|drop>` — trending adds/drops.

### Live response, fetched today (VERIFIED, real 2026 data)
`GET https://api.sleeper.app/v1/state/nfl` →
```json
{"week":2,"leg":0,"season":"2026","season_type":"pre","league_season":"2026",
 "previous_season":"2025","season_start_date":"2026-08-06","display_week":2,
 "league_create_season":"2026","season_has_scores":true}
```

`GET https://api.sleeper.app/v1/players/nfl`, Christian McCaffrey's record (trimmed, VERIFIED
live data pulled today):
```json
{
  "player_id": "4034", "full_name": "Christian McCaffrey", "team": "SF", "position": "RB",
  "status": "Active", "injury_status": "Questionable", "injury_body_part": "Undisclosed",
  "injury_start_date": null, "injury_notes": null,
  "news_updated": 1787080803621,
  "depth_chart_position": "RB", "depth_chart_order": 1,
  "espn_id": 3117251, "yahoo_id": 30121, "rotowire_id": 11690, "sportradar_id": "..."
}
```

**What it exposes:** player metadata (name, team, position, age, college, depth-chart slot),
cross-reference IDs to ESPN/Yahoo/Rotowire/Sportradar/etc (useful for joining other free
sources), `injury_status`/`injury_body_part`/`injury_start_date`/`injury_notes`, and a
`news_updated` timestamp. **It does NOT expose the news text itself, only a timestamp** — no
headline or blurb field exists in the object (VERIFIED — the McCaffrey record above has no
news-content field despite `news_updated` being set 3 minutes before I pulled it).

**Rankings/projections:** Sleeper's docs do not document any rankings or projections endpoint
— confirmed by the docs page listing only players/trending/state (VERIFIED). Sleeper computes
projections/rankings internally for its own app UI but does not expose them via the public
documented API.

**Auth:** none. **Rate limit:** docs state "stay under 1000 API calls per minute" or risk an IP
ban (VERIFIED, quoted from docs), and recommend pulling the full `/players/nfl` dump at most
once/day given its size.

**ToS/licensing:** Sleeper's docs describe the API as read-only ("cannot modify contents") but
I found no explicit personal/commercial licensing clause on the docs site itself — **UNKNOWN**
for redistribution rights; treat as "use at your own risk, no license granted" absent a
separate ToS page (not located in this session).

---

## 3. ESPN fantasy football endpoints (undocumented, no official docs)

ESPN publishes **no official public API documentation** for these endpoints — everything below
is empirically observed against ESPN's own servers today (**VERIFIED as "this URL returns this
JSON right now"**, but field *meanings* beyond the obviously-named ones are **REPORTED**/
community-inferred, since ESPN itself documents none of it).

Base URL that worked without auth or a league ID, VERIFIED live today:
`https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/2026/players?view=<view>`

Working example (VERIFIED, executed today):
```
GET https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/2026/players?view=kona_player_info
Header: x-fantasy-filter: {"players":{"filterIds":{"value":[4241389]},
  "filterStatsForTopScoringPeriodIds":{"value":2,"additionalValue":["002026","102026","002025"]}}}
```
returned real per-player JSON including:
```json
{
  "fullName": "Jaishawn Barham", "injured": false, "injuryStatus": "ACTIVE",
  "lastNewsDate": 1787013174000,
  "ownership": {"percentOwned": 0.96, "percentStarted": 0.16,
                "averageDraftPosition": 170.26, "averageDraftPositionPercentChange": 0.01},
  "draftRanksByRankType": {"STANDARD": {"rank": 782, "published": false}, "PPR": {...}},
  "stats": [{"scoringPeriodId": 13, "seasonId": 2026, "statSourceId": 1,
             "statSplitTypeId": 1, "stats": {"93": 0.0000628, "94": 0.000785, ...}}]
}
```

**What's reachable without auth (VERIFIED via live call):**
- `ownership.percentOwned` / `percentStarted` / `averageDraftPosition` — ESPN's own
  cross-league ownership% and ADP, refreshed continuously (the payload includes a live
  `ownership.date` epoch timestamp).
- `injured` (bool) and `injuryStatus` (e.g. "ACTIVE") — ESPN's own injury designation.
- `draftRanksByRankType` — ESPN's own STANDARD/PPR/SUPERFLEX ranks (this is the "Mike Clay"-
  style ESPN rank set fantasy media commonly cites; ESPN's docs don't attribute authorship,
  so calling it "Mike Clay's rankings" is a **REPORTED** convention from fantasy media, not
  something ESPN's API itself labels).
- `stats[].statSourceId` — community-documented convention (not ESPN-documented) is that
  `statSourceId: 0` = actual stats and `statSourceId: 1` = projected stats. **This mapping is
  REPORTED (community reverse-engineering), not confirmed by any ESPN document**, since ESPN
  publishes no schema for this endpoint at all.
- `lastNewsDate` — a timestamp only, like Sleeper; **no news text field was present** in this
  response (VERIFIED absence in the payload captured today).

**What did NOT work:** `site.api.espn.com/apis/site/v2/sports/football/nfl/news` and
`site.api.espn.com/apis/fantasy/v2/games/ffl/news/players` both returned **HTTP 403 Access
Denied** from ESPN's edge/WAF in this session (VERIFIED, today) — so I could not confirm actual
player news blurb text is reachable without auth. `fantasy.espn.com/apis/v3/games/ffl/news/players`
returned HTTP 200 but only the HTML app shell, not a JSON payload (VERIFIED) — i.e. no working
unauthenticated news-text endpoint was found in this session. Treat "ESPN exposes player news
blurbs for free" as **UNKNOWN/unverified**, contrary to what's sometimes claimed in blog
write-ups.

**Auth:** none needed for the `players` view endpoint I tested (VERIFIED — no cookie/token
sent). **Rate limits/ToS:** ESPN publishes no public rate-limit policy or ToS for this
endpoint because it isn't an official product — **UNKNOWN**, use at your own risk; this is
the same undocumented endpoint set that many open-source ESPN fantasy libraries scrape, and
ESPN could change or block it without notice.

---

## 4. nflverse / nfl_data_py

Primary sources: https://nflverse.nflverse.com/ (**VERIFIED**, rendered) and
https://github.com/nflverse/nflreadr source (`load_injuries.R`, `load_depth_charts.R`,
**VERIFIED** — read the actual R source in this session).

**What it covers (VERIFIED from function docs read directly):**
- `load_pbp()` — play-by-play back to 1999.
- `load_rosters()`, `load_depth_charts()` — "week-level depth charts for each team back to
  2001."
- `load_injuries()` — "weekly injury report data," available "since 2009," one file per
  season (`injuries_<season>.csv` etc., served from GitHub Releases) — this is the **official
  weekly NFL injury report** (Q/D/O designations from practice participation), not a
  real-time/live injury feed. Data available at **weekly** cadence tied to the official
  Wed/Thu/Fri practice-report cycle, not hourly.
- `load_snap_counts()`, `load_player_stats()`, `load_schedules()`, `load_contracts()`,
  `load_combine()`, `load_draft_picks()`, `load_next_gen_stats()`, `load_ff_playerids()` (a
  cross-reference ID table joining GSIS/ESPN/Sleeper/Yahoo/PFF/etc IDs — useful glue for
  combining the other free sources above).
- Update mechanism: data is "primarily automated via GitHub Actions" per the nflreadr
  README (REPORTED via tool summary of the README) — exact cron cadence not confirmed in this
  session; nflverse-data release pages (VERIFIED to exist, e.g. `injuries`, `schedules`,
  `weekly_rosters`, `players` releases browsed on GitHub) update through the season but are
  not hourly/live.

**What it explicitly does NOT cover:** nflverse has no function anywhere in `nflreadr` for
expert/consensus rankings, ADP, or forward-looking fantasy point projections for the upcoming
season — every dataset above is stats/roster/administrative data about what already happened
or is structurally true (depth chart slot, contract, draft round), not a projection product.
This is a straightforward absence, not a contested claim: no `load_projections()` or
`load_adp()` function exists in the package's exported function list.

---

## 5. Fantasy Football Calculator (FFC) ADP API — free, no auth, VERIFIED live

Base URL, confirmed working today: `https://fantasyfootballcalculator.com/api/v1/adp/<format>`

Live call executed today (VERIFIED, real current 2026 draft-season data):
```
GET https://fantasyfootballcalculator.com/api/v1/adp/ppr?teams=12&year=2026
```
returned:
```json
{"status":"Success",
 "meta":{"type":"PPR","teams":12,"rounds":15,"total_drafts":6809,
         "start_date":"2026-08-11","end_date":"2026-08-18"},
 "players":[
   {"player_id":5670,"name":"Bijan Robinson","position":"RB","team":"ATL",
    "adp":1.7,"adp_formatted":"1.02","times_drafted":1167,"high":1,"low":4,
    "stdev":0.7,"bye":11},
   {"player_id":5672,"name":"Jahmyr Gibbs","position":"RB","team":"DET","adp":1.8, ...},
   ...
 ]}
```
- `meta.start_date`/`end_date` show the ADP window is a **rolling 7-day window ending today**
  (2026-08-18) — i.e. this is genuinely current, live draft-season ADP, not stale (VERIFIED).
- `meta.total_drafts: 6809` shows real sample size behind the average (VERIFIED).
- Format param (`ppr`/`standard`/`half-ppr`/`2qb`/etc.) and `teams`/`year` query params work
  (VERIFIED for `ppr`, `teams=12`, `year=2026`).
- **Auth:** none. **Rate limits / ToS:** no rate-limit or licensing statement was found on the
  API's own pages in this session — the `/api/` docs page I tried to fetch 404'd
  (**UNKNOWN** for rate limits and ToS; the live endpoint itself works and is undocumented
  beyond what the JSON shape shows).

**Coverage:** ADP only. No rankings, projections, or injury data.

---

## Comparison table

| Source | Rankings/ECR | Projections | ADP | Injury status | News text | Auth | Update cadence | Personal-use license | Confidence |
|---|---|---|---|---|---|---|---|---|---|
| FantasyPros API | Yes (free tier, claimed) | Yes (claimed) | Yes (claimed) | Yes (claimed) | Yes (claimed) | Free key, `x-api-key` header | UNKNOWN | **Disputed**: free tier says "non-production use" on pricing page; support snippet says "personal, non-commercial." Real ongoing use likely needs $8.99/mo HOF/Premium | REPORTED (docs page blocked, no key obtained) |
| Sleeper API | No | No | No | Yes, `injury_status`/`injury_body_part`/`injury_start_date`/`injury_notes` fields (VERIFIED live) | No (timestamp only, `news_updated`) | None | Player dump: pull ≤1x/day; live fields update continuously | No explicit license found; read-only, docs imply free personal use | VERIFIED |
| ESPN fantasy `players` endpoint | Yes, `draftRanksByRankType` (undocumented) | Yes, `stats[].statSourceId==1` rows (community convention, unconfirmed by ESPN) | Yes, `ownership.averageDraftPosition` (VERIFIED live) | Yes, `injured`/`injuryStatus` (VERIFIED live) | No (timestamp only, `lastNewsDate`); dedicated news JSON endpoints returned 403/HTML in testing | None for this view | Continuous (ownership carries live epoch timestamp) | No ToS at all — fully undocumented/unofficial, could be blocked anytime | VERIFIED (endpoint works), REPORTED (field semantics) |
| nflverse / nfl_data_py | No | No | No | Yes, but **weekly official report**, not live | No | None (static files via GitHub Releases / R or Python package) | Weekly during season, historical back to 1999-2009 depending on dataset | Open data, nflverse project — no commercial restriction found | VERIFIED |
| FFC ADP API | No | No | Yes (VERIFIED, live, rolling 7-day window) | No | No | None | Continuous/rolling window | No ToS/rate-limit page found | VERIFIED (endpoint), UNKNOWN (ToS) |

---

## The decisive question: what's genuinely missing from a free-only stack?

Putting the above together, a free stack (Sleeper + ESPN's undocumented endpoint + nflverse +
FFC ADP, possibly plus a FantasyPros free/testing key) can piece together:
- ADP: FFC (verified, current) and/or ESPN `ownership.averageDraftPosition` (verified, current).
- Injury status: Sleeper `injury_status` (verified, current) and ESPN `injuryStatus` (verified,
  current); nflverse for the historical/official weekly report trail.
- Some ranking signal: ESPN's own `draftRanksByRankType` (verified live, but ESPN's own
  house view only, not a cross-expert consensus).

**Specific gaps that remain unfilled by anything I could verify as free-and-current:**

1. **Multi-expert consensus rankings (ECR) with spread of opinion (best/worst/std-dev).**
   Nothing free-and-verified provides this. ESPN gives you ESPN's own rank only, not a
   consensus across many analysts. FantasyPros' API claims to have exactly this, but I could
   not verify the free tier is licensed for real (non-testing) use, and could not confirm the
   response shape. **Closes with:** FantasyPros Premium API access, $8.99/mo (bundled with HOF
   membership) — per the pricing page (REPORTED).

2. **Forward-looking fantasy point projections from a named, credentialed source** (e.g. a
   real season-long weekly projection model, not just ESPN's opaque `statSourceId==1` blob
   with no stated methodology). ESPN's projection numbers exist but are unlabeled/undocumented
   (I couldn't confirm what model or expert produces them, or their accuracy). nflverse
   explicitly has none. **Closes with:** FantasyPros Premium API ($8.99/mo) for projections
   with named data, or a paid ESPN/Yahoo product tier if one exists (not investigated further
   here — out of scope for what I could verify from primary ESPN docs, since ESPN publishes
   none).

3. **Actual player news text (headlines/blurbs), not just a "something changed" timestamp.**
   Neither Sleeper nor ESPN's tested endpoints exposed news body text for free in this session
   — both only exposed a `news_updated`/`lastNewsDate` timestamp. Dedicated ESPN news JSON
   endpoints returned 403 or an HTML shell rather than data in my testing today. **Closes
   with:** FantasyPros API news endpoint (claimed on their pricing page, unverified) or Rotowire/
   RotoWorld's own paid feeds — not independently investigated in this session.

4. **A documented, stable, ToS-covered contract for any of this.** Every source that gave
   real current data today (Sleeper, ESPN, FFC) is either explicitly undocumented (ESPN),
   silent on redistribution/commercial terms (Sleeper, FFC), or internally inconsistent about
   what "free" actually licenses (FantasyPros). None of them, including the paid FantasyPros
   tier, gives a documented SLA at the free level — the FantasyPros Commercial tier is the
   only one with a stated SLA, and that's "custom pricing," contact sales.

---

## Sources cited above

- https://www.fantasypros.com/api-data/
- https://secure.fantasypros.com/api-keys/request/
- https://support.fantasypros.com/hc/en-us/articles/49749297704475-How-do-I-request-access-to-the-FantasyPros-API
- https://api.fantasypros.com/v2/docs (blocked, 403)
- https://docs.sleeper.com/
- https://api.sleeper.app/v1/state/nfl (live call)
- https://api.sleeper.app/v1/players/nfl (live call)
- https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/2026/players?view=kona_player_info (live call)
- https://nflverse.nflverse.com/
- https://github.com/nflverse/nflreadr (R/load_injuries.R, R/load_depth_charts.R source read directly)
- https://github.com/nflverse/nflverse-data/releases
- https://fantasyfootballcalculator.com/api/v1/adp/ppr?teams=12&year=2026 (live call)
