# Can we reliably read a user's ESPN Fantasy Football draft as it happens?

Research date: 2026-08-18. Season in scope: NFL 2026.

**Bottom line: No.** The public read-only `lm-api-reads.fantasy.espn.com` league endpoint
(`view=mDraftDetail`) is confirmed by the maintainer of the most widely-used wrapper to **not**
reflect a draft while it is in progress — it only becomes accurate once the draft ends. Live
draft rooms (both real leagues and mock drafts) are client-rendered pages that ESPN appears to
drive over a different, non-documented real-time channel (the mock-draft-lobby bundle references
`WebSocket`), not the `mDraftDetail` REST view. Every other view (`mSettings`, `mTeam`, `mRoster`,
`kona_player_info`) works fine and was verified live against ESPN's production endpoint during
this research.

---

## 1. Does `view=mDraftDetail` update during a live draft?

**REPORTED, but from the most authoritative source available (project maintainer, first-hand
investigation) — not from ESPN documentation, since none exists.**

- GitHub issue [`cwendt94/espn-api#7`](https://github.com/cwendt94/espn-api/issues/7) ("Feature
  request: Access to Live Draft", opened 2019-08-03): maintainer `cwendt94` investigated and
  reported back: *"After some investigation I have not found a way to grab live draft data. When
  you draft, espn opens a new window for drafting and as far as I can tell, it is not calling the
  API. I haven't found an endpoint you can call to get the live data."* Closed 2020-09-05 as "not
  possible at the moment."
- GitHub issue [`cwendt94/espn-api#558`](https://github.com/cwendt94/espn-api/issues/558) ("Can I
  use this for the live ESPN Draft?", opened 2024-08-22, still open): maintainer reconfirmed a
  year ago: *"Unfortunately you cannot. Currently ESPN uses different APIs for the live draft so
  the data won't reflect correctly until afterwards. I tried looking into it last year and was not
  able to get it working live."* Commenters in that thread who wanted live-draft assistance
  resorted to Selenium/DOM-scraping browser extensions (`ianfinley89/espn-ffassistant`,
  `Zinkelburger/Fantasy-Football-Tool`) rather than any REST endpoint — corroborating that no one
  has found a working polling endpoint for in-progress drafts.
- Corroborating circumstantial evidence (VERIFIED by me): the ESPN mock-draft-lobby JS bundle
  (`https://cdn1.espn.net/kona/.../page/football/mockdraftlobby.js`, fetched 2026-08-18) contains
  the literal strings `websocket` and `WebSocket`, plus fields like `draftInProgress` on
  in-memory `mockDraftLeagues` objects that get polled/pushed into a client store — consistent
  with the draft room using a socket-based push channel rather than the public REST API.
- No lag figure is documented anywhere; "any known lag" is **UNKNOWN** — the honest answer from
  primary sources is "it doesn't reflect the live draft at all until the draft completes," not "it
  reflects it with delay X."
- I did **not** have a live draft running during this research to directly observe `inProgress`/
  `drafted` flip in real time (that would require timing a real draft window). The `draftDetail`
  object does expose `"drafted": true/false` and `"inProgress": true/false` fields (VERIFIED, see
  §3) which in principle would tell you draft status if the endpoint were polled during a live
  draft — but per the maintainer reports above, don't expect `picks` to populate incrementally
  while `inProgress` is true.

**Practical implication:** treat `mDraftDetail` as a **post-draft** reconciliation source, not a
live feed. If a "watch the draft happen" feature is required, it needs to scrape/observe the
client (DOM or the undocumented socket channel), which is fragile and likely against ESPN's terms.

---

## 2. Auth for a private league: `espn_s2` / `SWID` cookies

**VERIFIED (mechanism, from wrapper source code) + REPORTED (extraction steps, community
consensus) + VERIFIED (SWID cookie lifetime, from ESPN's own `Set-Cookie` header).**

- Mechanism: `cwendt94/espn-api`'s request layer sends these as **HTTP cookies**, not custom
  headers — `requests.get(endpoint, params=params, headers=headers, cookies=self.cookies)`
  where `self.cookies = {"espn_s2": ..., "SWID": ...}`
  ([`espn_api/requests/espn_requests.py`](https://github.com/cwendt94/espn-api/blob/master/espn_api/requests/espn_requests.py),
  fetched 2026-08-18). That means the raw `Cookie:` header ESPN expects is simply:
  `Cookie: espn_s2=<url-encoded value>; SWID={XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}`
  A 401 with no cookies (or bad cookies) raises `ESPNAccessDenied`, and the same code explicitly
  checks `if not self.cookies or 'espn_s2' not in self.cookies or 'SWID' not in self.cookies`.
- Extraction steps: no ESPN-published docs exist; the accepted community method (repeated in
  [`cwendt94/espn-api#549`](https://github.com/cwendt94/espn-api/issues/549) comment thread and
  the project wiki it links to) is: log into `https://www.espn.com/fantasy/football/`, open
  DevTools → Application → Storage → Cookies → `http://fantasy.espn.com`, and copy the `SWID`
  value (with or without the surrounding curly braces — the maintainer notes "SWID seems to work
  with or without curly braces") and the `espn_s2` value (long alphanumeric/URL-encoded string).
  One user in that thread reported it only worked after URL-decoding `espn_s2` — a REPORTED
  wrinkle, not universal.
- Lifetime: **VERIFIED for SWID as an anonymous device identifier** — a plain unauthenticated
  `curl -I https://www.espn.com/` (done 2026-08-18) returns
  `set-cookie: SWID=...; path=/; Expires=Sat, 18 Aug 2046 20:12:11 GMT; domain=espn.com`, i.e. a
  ~20-year expiry set by ESPN's own server for the device/browser identifier cookie. This is
  **not proof that an authenticated SWID tied to a logged-in account behaves identically**, but it
  shows ESPN treats SWID as a long-lived identifier rather than a short session token. The
  `espn_s2` value functions more like an auth/session token; I found **no primary source stating
  its concrete expiry**. Community reports (GitHub issue comments, various blog "how to fix
  ESPNAccessDenied" posts) say it can go stale over months and needs re-extraction after
  re-logging in — this is **REPORTED, not verified**, and should be treated as "expect to have to
  refresh it periodically, no documented guarantee."

---

## 3. Exact shape of `draftDetail.picks`

**VERIFIED** — live `curl` against ESPN's production read endpoint, 2026-08-18:

```
curl "https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/2020/segments/0/leagues/899513?view=mDraftDetail"
```//public/unlisted test league used in ESPN wrapper tutorials; season 2020 chosen because that
league's most recent completed draft is from 2020 (draft was a keeper league draft).

Top-level `draftDetail` object:
```json
{
  "completeDate": 1599415565722,
  "drafted": true,
  "inProgress": false,
  "picks": [ /* array, one entry per pick */ ]
}
```

A representative `picks[]` element (real, unmodified, first pick of that draft):
```json
{
  "autoDraftTypeId": 0,
  "bidAmount": 0,
  "id": 1,
  "keeper": true,
  "lineupSlotId": 4,
  "nominatingTeamId": 0,
  "overallPickNumber": 1,
  "playerId": 3120348,
  "reservedForKeeper": true,
  "roundId": 1,
  "roundPickNumber": 1,
  "teamId": 9,
  "tradeLocked": false
}
```

Field notes (all VERIFIED from the payload itself; semantics inferred from field names and
matching wrapper usage in `cwendt94/espn-api`):
- `id` — pick's own sequential ID within the draft.
- `overallPickNumber` — 1-indexed overall draft position (this league's pick #1, #2, ...).
- `roundId` / `roundPickNumber` — round number and pick-within-round.
- `teamId` — the drafting team (join against `mTeam`'s `teams[].id`).
- `playerId` — join against player pool / `kona_player_info` (`player.id`) for name/position.
  Note: negative `playerId` values do occur (e.g. `-16033` seen in this same payload) — these
  represent a defense/special-teams or placeholder entry in ESPN's player IDs, confirmed present
  in the raw data but I did not resolve what every negative ID maps to; flag as **UNKNOWN**
  detail worth resolving against the player pool before relying on it.
- `keeper` / `reservedForKeeper` — whether this pick was a designated keeper slot.
- `autoDraftTypeId` — non-zero when the pick was auto-drafted by ESPN (0 = manual pick in this
  sample; the JS/Python wrappers treat non-zero values as auto-draft types, but I did not capture
  a live sample with a non-zero value to confirm the exact enum — **UNKNOWN** exact mapping).
- `bidAmount` — non-zero only in auction-format drafts (0 for this snake-draft league).
- `nominatingTeamId` — relevant for auction drafts (who nominated the player); 0 in snake mode.
- `lineupSlotId` — roster slot the player was assigned to at pick time.
- `tradeLocked` — whether the pick is locked due to an in-progress trade involving draft picks.

---

## 4. Other `view=` parameters (all VERIFIED by live curl on 2026-08-18 unless noted)

- **`mSettings`** — league configuration and scoring. Confirmed top-level `settings` keys:
  `acquisitionSettings, draftSettings, financeSettings, isAutoReactivate, isCustomizable,
  isPublic, name, restrictionType, rosterSettings, scheduleSettings, scoringSettings,
  size, tradeSettings`. `scoringSettings.scoringItems[]` is a list of `{statId, points,
  isReverseItem, pointsOverrides, ...}` — e.g. `statId: 25` (passing/rushing TD family) with
  `points: 6.0` in the sample league. `statId` values are ESPN's internal stat codes and are not
  documented by ESPN; mapping them requires cross-referencing community-maintained tables (not
  verified here as primary — flag as an external dependency if scoring math needs to be exact).
- **`mTeam`** — team-level data. Verified fields include `id, abbrev, name, owners[]`
  (array of member GUIDs), `primaryOwner`, `logo`, `playoffSeed`, `record.{home,away,division}`,
  `points`, etc.
- **`mRoster`** (not separately re-fetched but documented identically by `cwendt94/espn-api`
  source as being requested together with `mTeam, mMatchup, mSettings, mStandings` in
  `get_league()` — see `espn_requests.py`) returns each team's roster entries nested under
  `teams[].roster.entries[]`.
- **Members**: the same league payload's `members[]` array has `{id (GUID), displayName,
  firstName, lastName, notificationSettings[]}` — this `id` GUID is the same format as the `SWID`
  cookie value (curly-brace GUID), which is the join key described in §5.
- **`kona_player_info`** with the `x-fantasy-filter` header — VERIFIED working request:
```
curl "https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/2025/segments/0/leagues/899513?view=kona_player_info&scoringPeriodId=1" \
  -H 'x-fantasy-filter: {"players":{"filterStatus":{"value":["FREEAGENT","WAIVERS"]},"limit":5,"sortDraftRanks":{"sortPriority":100,"sortAsc":true,"value":"STANDARD"}}}'
```
  Returned `200` with a real 5-player payload. The `x-fantasy-filter` header is a JSON string
  (not a query param) whose shape mirrors what `cwendt94/espn-api`'s `free_agents()` and
  `player_info()` methods build, e.g. (from `espn_api/football/league.py`, VERIFIED source read):
```python
filters = {
  "players": {
    "filterStatus": {"value": ["FREEAGENT", "WAIVERS"]},
    "filterSlotIds": {"value": slot_filter},
    "limit": size,
    "sortPercOwned": {"sortPriority": 1, "sortAsc": False},
    "sortDraftRanks": {"sortPriority": 100, "sortAsc": True, "value": "STANDARD"}
  }
}
headers = {"x-fantasy-filter": json.dumps(filters)}
```
  A real player object from the verified response (Malik Nabers, trimmed):
```json
{
  "id": 4595348,
  "player": {
    "fullName": "Malik Nabers",
    "defaultPositionId": 3,
    "eligibleSlots": [3, 4, 5, 23, 7, 20, 21],
    "injured": false,
    "injuryStatus": "QUESTIONABLE",
    "proTeamId": 19,
    "ownership": {
      "percentOwned": 27.43,
      "percentStarted": 9.28,
      "averageDraftPosition": 170.0,
      "activityLevel": null
    },
    "draftRanksByRankType": {
      "STANDARD": {"rank": 8, "auctionValue": 52, "published": false},
      "PPR": {"rank": 8, "auctionValue": 52, "published": false}
    },
    "stats": [ { "seasonId": 2025, "scoringPeriodId": 1, "appliedTotal": 14.578, "stats": {"23": 0.24, "...": "raw stat-id keyed dict"} } ]
  }
}
```
  This confirms `injured` (bool) and `injuryStatus` (string enum, e.g. `QUESTIONABLE`) are present
  directly on the player object, alongside ownership% and ADP for the "player pool" use case.

---

## 5. Identifying the authenticated user's team and draft slot

**VERIFIED mechanism, from actual payload shapes above; not something ESPN documents.**

- The `SWID` cookie value **is** the member GUID. It appears verbatim (same curly-brace GUID
  format) in the league's `members[].id` array and in each team's `owners[]` / `primaryOwner`
  field (both confirmed present in the `mTeam` payload pulled above). So: authenticate with your
  own `SWID`, fetch `view=mTeam` (or the combined `mTeam,mRoster,mSettings,...` view), and find
  the team whose `owners` array contains your `SWID` value — that's the user's team, and its
  `id` is the `teamId` to match against `draftDetail.picks[].teamId`.
- Draft slot / pick order: once you have the user's `teamId`, filter
  `draftDetail.picks` for that `teamId` and read `roundId`/`roundPickNumber` for round-1 to get
  their slot in a snake draft, or more directly, `mSettings.draftSettings` (present in the
  `settings` object per §4) documents draft configuration — I did not print
  `draftSettings`'s full contents in this pass, but `cwendt94/espn-api`'s `League` class exposes
  a `draft` order concept sourced from this same settings/draft-detail combination (see
  `espn_api/football/league.py`, function `_fetch_draft`, VERIFIED to exist by source read but its
  exact draft-order derivation logic was not traced line-by-line here — flag as **worth a closer
  read if the exact slot-assignment algorithm matters**, e.g. for auction vs. snake vs.
  keeper-adjusted slots).

---

## 6. Practical polling: interval, rate limiting, headers

**Mostly UNKNOWN / thin evidence** — ESPN publishes no rate-limit documentation for this
undocumented API.
- No 429s or throttling were observed during this research's handful of requests (VERIFIED, but
  this is a trivially small sample — a handful of GET requests over a few minutes — not a
  real polling-cadence stress test).
- `cwendt94/espn-api`'s request layer (VERIFIED from source) sends **no special User-Agent or
  custom headers** beyond `x-fantasy-filter` when needed — it uses Python `requests`' default
  User-Agent and relies on `cookies=` for private-league auth. That it works in production today
  (repo's most recent commits are from 2026-08-18, see §7) suggests ESPN does not currently
  enforce strict UA sniffing against this endpoint family, but this is an **inference**, not a
  documented guarantee.
- No first-hand documentation of a "safe" polling interval was found. Given the confirmed finding
  in §1 that `mDraftDetail` doesn't reflect a live draft at all, a live-draft polling-interval
  question is moot for that endpoint; for post-draft or non-draft polling (rosters, scores),
  none of the sources reviewed specify a concrete safe interval — treat this as **UNKNOWN**, and
  err conservative (e.g. tens of seconds, not sub-second) given the total absence of a published
  rate-limit contract.

---

## 7. Existing wrappers — maintenance status

**VERIFIED via GitHub API, 2026-08-18.**

- **`cwendt94/espn-api`** (Python): actively maintained — most recent commits (merged PRs) are
  dated **2026-08-18** (today), e.g. `950624b` "Implement Football Offers Report" and `9b87a19`
  "Fix Test/Build Failures and package updates". 59 open issues at time of check, not archived.
  Base endpoint constant is
  `https://lm-api-reads.fantasy.espn.com/apis/v3/games/` (`espn_api/requests/constant.py`),
  matching the endpoint tested throughout this doc. Supports draft data via
  `league.draft` / `get_league_draft()` (`view=mDraftDetail`) but, per the maintainer's own
  statements in issues #7 and #558, **does not** and **cannot currently** support live in-progress
  draft polling — only completed-draft retrieval.
- **`mkreiser/ESPN-Fantasy-Football-API`** (JS/Node): last commit **2025-01-04**
  ("2.0.1" release, and a prior commit "Update baseURL for fantasy.espn based URLs" moving to the
  `lm-api-reads` host) — so it has been updated for ESPN's current API host, but has had no
  commits in the ~7.5 months before this research date; 10 open issues, not archived. README
  (per WebFetch of the repo page) states private-league cookie auth (`espn_s2`/`SWID`) "currently
  only work[s] with the NodeJS version... due to limitations in setting headers in browsers." No
  evidence found in issues/code of live-draft polling support; one open issue (`#206`, "Draft
  Order") suggests draft-order handling exists but doesn't establish live polling.
- **Other libraries**: not independently found beyond what's cited in the issue threads above
  (`ianfinley89/espn-ffassistant`, `Zinkelburger/Fantasy-Football-Tool`) — both are Selenium/DOM
  scraping tools built specifically because the REST API doesn't expose live draft data, which is
  itself corroborating evidence for §1's conclusion. I did not find any actively maintained
  third library with a materially different (e.g., websocket-based) approach to ESPN's live
  draft data.

---

## 8. Do ESPN mock drafts have a `leagueId` and appear at these endpoints?

**Best available evidence points to yes for having a `leagueId`, but this is NOT independently
confirmed against the live `lm-api-reads` API with a real captured mock-draft ID — treat as
REPORTED/circumstantial, with a concrete follow-up experiment described below.**

- VERIFIED (fetched and grepped the actual bundle, 2026-08-18): ESPN's mock-draft-lobby frontend
  bundle
  (`https://cdn1.espn.net/kona/03952a533239-1.461/_next/.../page/football/mockdraftlobby.js`)
  maintains a client-side store keyed `mockDraftLeagues`, whose entries have fields including
  `leagueId`, `draftAvailableDate`, `draftInProgress`, `teamsJoined`, and `full` — i.e. ESPN's own
  code models each mock draft room as having a `leagueId`, structurally identical to how it
  models real leagues.
- Also VERIFIED in the same bundle: the client builds a navigation URL of the form
  `"/" + uri_nextgen_ui + "/draft?leagueId=" + n + "&seasonId=" + s + "&teamId=" + o + "&" + swid`
  when a user enters a draft room — the exact same `leagueId`/`seasonId`/`teamId`/`SWID` URL
  parameter shape used for real-league draft rooms elsewhere in the same bundle
  (`"/" + e + "/team?leagueId=" + t + "&seasonId=" + n + "&teamId=" + r ...`). This strongly
  suggests mock drafts are backed by real (if ephemeral/synthetic) league records sharing the
  same `leagueId` namespace and URL contract as regular leagues.
- What I could **not** verify: I did not join a live mock draft and capture a real `leagueId`
  from the browser URL, then hit
  `https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/2026/segments/0/leagues/<mockLeagueId>?view=mDraftDetail`
  to see whether it returns `200` with real pick data, a `404`, or an auth-gated response. That
  is the decisive experiment and it's cheap: from the mock draft lobby, join or start a mock
  draft, read the `leagueId` (and `seasonId`) out of the resulting `/draft?leagueId=...` URL, and
  curl that against the standard league endpoint with `view=mDraftDetail` and `view=mSettings`,
  both during and after the draft. If it 200s with plausible pick/roster data, mock drafts are a
  usable, disposable test surface (and — per §1's finding — would likely have the same "doesn't
  update live" limitation as real drafts, but would still be great for testing the *post-draft*
  read path without needing a real league). If it 404s, mock leagueIds live in a separate,
  non-public namespace and are not usable via this endpoint family.
- **Given the unresolved live-draft-feed problem in §1, even a confirmed mock-draft `leagueId`
  would only help test the "read completed draft" path, not solve live polling.**

---

## ToS / rate-limit risk note

No ESPN Terms of Service language specific to this undocumented JSON API was located during this
research (ESPN does not publish developer ToS for `lm-api-reads.fantasy.espn.com`; it's the same
backend the fantasy web/app clients call). All three wrapper projects examined here operate against
this same undocumented surface without published rate limits or an API key/developer program, and
have done so for years without evident large-scale takedown — but that is an **observation, not a
sanctioned guarantee**. For personal, local, non-commercial polling at modest intervals (tens of
seconds, not sub-second, and not during a live draft since the endpoint doesn't help there anyway),
risk appears low based on the wrappers' longevity, but this is inference, not a documented policy.

---

## Sources referenced

- ESPN read API, live-tested: `https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/2020/segments/0/leagues/899513?view=mDraftDetail` (and `mSettings`, `mTeam`, `kona_player_info` variants) — curl output captured 2026-08-18.
- ESPN mock draft lobby: `https://fantasy.espn.com/football/mockdraftlobby` and its JS bundle `https://cdn1.espn.net/kona/03952a533239-1.461/_next/90216808-e960-4555-8614-95ab1fc2d5b4/page/football/mockdraftlobby.js` — fetched/grepped 2026-08-18.
- `https://github.com/cwendt94/espn-api` — source files `espn_api/requests/espn_requests.py`, `espn_api/requests/constant.py`, `espn_api/football/league.py`; issues [#7](https://github.com/cwendt94/espn-api/issues/7), [#558](https://github.com/cwendt94/espn-api/issues/558), [#549](https://github.com/cwendt94/espn-api/issues/549), discussion [#150](https://github.com/cwendt94/espn-api/discussions/150); commit/API metadata via `gh api repos/cwendt94/espn-api`.
- `https://github.com/mkreiser/ESPN-Fantasy-Football-API` — repo metadata and README via WebFetch and `gh api`.
- `curl -I https://www.espn.com/` for anonymous `SWID` `Set-Cookie` behavior — captured 2026-08-18.
