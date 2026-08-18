# #11 — Polling `mDraftDetail` against a live ESPN mock draft (first-hand)

Run date: 2026-08-18. Season 2026. Mock league `120007187` ("Beginner 10-Team H2H Points Mock",
10-team SNAKE, standard scoring, 30s/pick, full at 10/10). Jim = `teamId` 8.
Raw payloads: `docs/research/raw/mock-120007187/`. Draft bundle: `docs/research/raw/draft-bundle-2026-08-18.js`.

Supersedes the REPORTED-only conclusion in `espn-live-draft-api.md` §1 with direct observation,
and corrects its characterisation of the failure.

## Headline

**REST cannot see picks — VERIFIED first-hand.** But the mechanism ESPN actually uses is not
opaque: the draft room is driven by a **plain-text WebSocket (with an SSE fallback)** whose
endpoint, URL shape, auth token derivation and message vocabulary are all now known.

## 1. Does `mDraftDetail` show picks during a live draft? NO — VERIFIED

With the mock draft **actively running** and picks visibly landing in Jim's browser:

```
inProgress=true  drafted=false  filled=0/160
```

Sustained across the whole polling window (3s interval). `draftDetail.picks` never gained a single
real `playerId`.

**Quantified:** 311 polls at 3s intervals spanning the live draft produced exactly **2 distinct
`draftDetail` states**, and the only transition was `inProgress` `false -> true`. The `picks`
array is **byte-identical** between the pre-draft snapshot and a mid-draft snapshot taken ~14
minutes into active drafting (`jq -cS .draftDetail.picks` diff: no difference). Raw log:
`docs/research/raw/mock-120007187/poll-log.tsv`.

**Correction to prior research:** #2 and #11 both assumed the failure mode was "`picks` stays
empty". It is not. `picks` is **pre-allocated at full length before the draft starts** — 160
entries (10 teams x 16 rounds), each `playerId: -1`, with `roundId`, `roundPickNumber`,
`overallPickNumber` and `teamId` all already correct. Snake order verified reversing properly
(r1: 1..10, r2: 10..1, r3: 1..10). So the right test is "does `playerId` flip off -1", and it
does not. A naive `picks | length` check would have read as a **false positive** (160 picks!).

**`inProgress` DOES go live.** It flipped `false -> true` when the draft started, unauthenticated.
So REST is a usable source of draft *status*, just not draft *content*.

**No REST back door — all three surfaces checked live, all blind:**

| Surface | Live during draft? |
|---|---|
| `mDraftDetail.picks[].playerId` | No — every slot stays `-1` |
| `mRoster` | No — 0 roster entries for all 10 teams |
| `kona_player_info` | No — top 50 owned players all `onTeamId=0`, `FREEAGENT` |
| `draftDetail.inProgress` | **Yes** — flipped `false -> true` at draft start |

So draft *status* is REST-visible and draft *content* is not, on any view tried.

**Usable now, regardless of #12:** the pre-allocated skeleton hands us the full draft order and
Jim's pick positions (team 8 => overall 8, 13, 28, 33, ...). "When is my next turn / how many
picks until then" is answerable from REST alone and does not depend on the brittle path.

## 2. Is auth needed? NO for reads — VERIFIED

Every read view 200s on a mock with **no cookies at all**: `mDraftDetail` (36.8KB),
`mSettings` (8.3KB), `mTeam` (26.3KB), `mRoster` (1.2KB). Full team list resolves, including
owner names. Jim's own league `1758344884` is also public and 200s unauthenticated.

`espn_s2`/`SWID` are needed only for the **draft socket token** (§3) — which shrinks the
"credential and key handling" open item, but does not eliminate it.

## 3. Mock drafts have real `leagueId`s — VERIFIED, and are a good test surface

`120007187`, a distinct league record from Jim's real league. Settings/teams/rosters all resolve.
This closes the open worry in #6: **mocks are a usable test surface.** The lobby also offers a
"League Specific Practice Draft" running Jim's exact settings against Auto teams, on demand —
a repeatable rehearsal surface, untested as of this run.

Caveat: mock timer is 30s vs the real league's 90s. Propagation-lag figures must be re-measured
against 90s before any polling design is trusted.

## 4. The real mechanism: `fantasydraft.espn.com` — VERIFIED from ESPN's own bundle

Extracted from `page/football/draft.js` (fetched 2026-08-18, archived). Three transports over one
interface, selected by fallback:

```
WSS:  wss://fantasydraft.espn.com/game-{gameId}/league-{leagueId}/JOIN?1={gameId}&2={leagueId}&3={teamId}&4={userProfileId}&5={securityToken}&6=false&7=false&8=KONA&nocache={rand}
SSE:  https://fantasydraft.espn.com/game-{gameId}/league-{leagueId}/sse/JOIN?<same params>
XHR:  https://fantasydraft.espn.com/game-{gameId}/league-{leagueId}/{COMMAND}?1=..&token={securityToken}   (send path)
```

Host is built as `fantasydraft.{espn|espnqa}.com/game-{gameId}/` + `league-{leagueId}`.

**Token derivation** (`withCredentials: true`, i.e. needs `espn_s2`/`SWID`):

```
GET https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/{seasonId}/segments/0/leagues/{leagueId}/teams/{teamId}/draftSecurity
securityToken = "{fantasyGameId}:{leagueId}:{teamId}:{memberId}:{draftSecurity}"
```

Endpoint path VERIFIED correct: unauthenticated it returns a precise
`401 "You are not authorized to draft this team."` — right route, missing credentials.
`memberId` is the SWID GUID, handed to the client in the draft-room URL itself
(`memberId={F5D699B6-...}` alongside `teamId=8`), corroborating #2's SWID-matching finding.

**Protocol is plain text, not obfuscated.** Client verbs observed in the bundle: `SELECT`, `SET`,
`PING`, `UNDO`, `AUTODRAFT`, `ASSIGN`, `ADJUST`, `AUTO_NOMINATION`, `CENSOR`. Messages are
space-delimited strings. `binaryType = "arraybuffer"` is set, so inbound framing still needs
confirming on the wire.

### Why this reframes #12

The ticket weighed DOM scraping vs network interception on the assumption interception carried
"unknown shape, possibly encrypted or heavily obfuscated, and a real research cost to find out."
That cost has now been paid and the shape is known and text-based. Further, the **SSE transport
is plain HTTP** — consumable by a Node/`curl` client with cookies, no browser, no Playwright, no
DOM selectors to break when ESPN reskins. That is a different risk profile from every option the
ticket listed.

## Still open

- **Inbound message format not yet observed on the wire.** Needs cookies to connect. Until an
  actual pick message is captured and parsed, interception is *promising*, not *proven*. This is
  the one remaining gate on #12.
- **Does a second consumer disturb the draft room?** Joining as the same team may bump Jim's own
  session. Must be tested on a mock, never on Aug 27.
- **Terms of service.** Unofficial use of a non-public endpoint. Jim's call.
- **Propagation lag** at a 90s timer, unmeasured.

## 5. Attempting to consume the feed from a script — PARTIAL

With Jim's `espn_s2`/`SWID` (326-char URL-encoded `espn_s2`; braced `SWID`):

- **`draftSecurity` token endpoint: WORKS.** `HTTP 200`, returns an 8-digit value
  (`48350576` this run). So token acquisition from a plain script is solved.
- **The draft server answers a script, in plain text.** `GET .../game-1/league-<id>/sse/JOIN?...`
  returned `ERROR 1 No team with ID 8 found in league ID: 120007187` — URL-encoded plain text,
  no obfuscation. Confirms host, path, and that the protocol is script-readable.
- **Parameter shape partly pinned down** by differential errors:
  - `game-ffl` -> `LeagueId was either missing or invalid` => path segment must be `game-1`.
  - param `1=ffl` -> `ERROR 1 Invalid arguments for command.` => `1` must be the numeric `gameId` (`1`).
  - param `3=8` and `3=7` -> both `No team with ID N found` => not an off-by-one.
- **WebSocket upgrade refused**: `1002 Expected 101 status code` — server rejects pre-upgrade,
  matching the SSE rejection.

**Blocker:** the draft server reports no teams in the league, while REST simultaneously confirms
`teamsJoined=10`, `team 8 owners=[{F5D699B6-...}]`, and `inProgress=true`. So the draft server
keeps its own session/league state that this handshake does not reach. Most likely causes, untested:
`userProfileId` (param `4`) is not the SWID but a separate numeric profile id; the token's
`fantasyGameId` component is wrong; or a mock room must be entered via the lobby handshake first.

**Status: interception is proven REACHABLE and TEXT-BASED, not yet proven to DELIVER PICKS.**
Do not let #12 treat it as settled on this evidence.

### Cheapest way to close this

Skip the guesswork: capture the handshake from Jim's own browser while a draft is live.
DevTools -> Network -> **WS** filter -> click the `JOIN` connection -> **Messages** tab.
That yields the exact `4`/`5` parameter values *and* the inbound pick-message format in one shot,
which is the last unknown. Everything else is already mapped.

## 6. Reusable harness left behind

- `scripts/poll-mock-draft.sh <leagueId>` — probes all four views authed+unauthed, then polls
  `mDraftDetail`, archiving only snapshots where `draftDetail` actually changes.
- `scripts/watch-filled.sh <leagueId>` — live console readout of filled pick slots.
- `scripts/await-draft-complete.sh <leagueId>` — blocks until `drafted=true`, then reports whether
  picks retro-populate (see §7).

Two bugs found and fixed in these while running, both of which would have produced wrong
conclusions and are worth remembering for the real app:
1. `jq`'s `//` operator treats `false` as absent, so `inProgress=false` was rendering identically
   to a missing field — which would have hidden the `false -> true` transition entirely.
2. Counting `picks | length` as progress reads 160 before a single pick is made. Progress is
   `[.picks[] | select(.playerId != -1)] | length`.

Credentials live in a gitignored `.espn.env` (`ESPN_S2`, `SWID`), sourced with `set -a`.

## 7. Post-draft: the mock league is **DELETED**, not settled — VERIFIED

Watched `120007187` from mid-draft to teardown at 10s intervals. It never reported a completed
draft. It went from `inProgress=true` straight to gone:

```
t+0s    filled=0/160  inProgress=true    drafted=false
t+858s  filled=0/160  inProgress=absent  drafted=absent   <- 404
```

All four views now return `HTTP 404`:

```json
{"messages":["This League has been deleted."],
 "details":[{"type":"LEAGUE_NOT_FOUND_DELETED"}]}
```

Jim's real league `1758344884` still returns `200`, so this is mock-specific. Teardown landed
between t+848s and t+858s — within ~15 minutes of the draft starting, essentially at draft end.

### Consequences

1. **The "post-draft reconciliation source" claim is NOT verified.** `espn-live-draft-api.md` §1
   recommends treating `mDraftDetail` as a post-draft source. On a mock that is **impossible** —
   the league ceases to exist. For a *real* league it is plausible (real leagues obviously persist)
   but remains **UNTESTED**, and this run could not test it. Do not rely on it until it is checked
   against a real completed draft.
2. **We never observed `drafted=true` at all.** The `drafted`/`inProgress` state machine is only
   half-observed: `false -> true` at start (VERIFIED), and nothing after.
3. **Mock test surfaces are ephemeral — capture live or lose it.** A completed mock cannot be
   re-read, re-polled, or scraped after the fact. Any replay-harness corpus (#6) must be written
   to disk **during** the draft. The payloads in `docs/research/raw/mock-120007187/` are now the
   only surviving record of this league; it is unreachable from ESPN.
4. **Iteration budget is ~15 minutes per mock**, from join to teardown, and mock `leagueId`s are
   not reusable.

### Harness bug found by this

`scripts/await-draft-complete.sh` terminates only on `inProgress=false && drafted=true`. That
condition never fired — the league 404'd first, and the script kept polling a deleted league until
its timeout. Any real ingestion loop needs **deletion/404 as an explicit terminal state**, not just
draft-completion. On draft day a 404 mid-session would otherwise look like a transient network
blip and be retried forever.
