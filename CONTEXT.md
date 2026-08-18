# CONTEXT

Working glossary for the ESPN draft companion. Terms are settled decisions, not proposals —
each points at the issue that settled it. See `docs/research/` for verified source facts.

## The league (verified from ESPN `mSettings`, 2026-08-18)

**Showit Little League** — `leagueId` 1758344884, public (reads need no auth).
10 teams · SNAKE · pick order set at draft start · **90s per pick** · no keepers ·
`H2H_POINTS` with **receptions not scored (standard, not PPR)**.
Starting lineup QB / 2 RB / 2 WR / TE / FLEX / D-ST / K, plus 7 bench and 1 IR. 16 rounds.
**Draft: Thu 2026-08-27 12:00pm** — the map's hard date.

## The recommendation engine (#5)

**Arithmetic half** — the deterministic ranker. Owns value, market price, survival probability,
and *chronic* injury risk. Always available; never calls a model.

**Reasoning layer** — a single LLM pass over the arithmetic shortlist. Owns *acute* injury reads,
depth-chart situation, and the one-line rationale. May be unavailable; the app still works.

**Value over replacement (VOR)** — the ranking currency. A player's projected season points minus
the **replacement level** for their position. Answers "how much does starting this player beat the
alternative I'd otherwise start", which is what an expert drafter is actually comparing.

**Replacement level** — the last player at a position who would be *starting* somewhere in the
league, with the league's 10 FLEX slots allocated across RB/WR/TE (skewed to RB under standard
scoring). Not waiver level, which would compress the differences that matter.

**Value tier** — a group of candidates whose VOR differs by less than the noise in the projections.
The unit that bounds the LLM: inside a tier arithmetic has no real opinion.

**Tier-bounded reordering** — the line between the halves. The LLM reorders freely *within* a tier
and may promote across **at most one** tier, with a stated reason. Big value gaps are arithmetic's
to keep.

**Chronic injury risk** — a mechanical durability discount applied to projected points, derived
from games-missed history (nflverse). Symmetric, stable, always available. Arithmetic's.

**Acute injury risk** — today's status: in a boot, questionable for week 1. Read from live injury
flags and headlines. The reasoning layer's, and the one case where it may *promote* the player
behind an injured starter.

**Survival probability** — the chance a player is still undrafted at Jim's next pick, estimated
from FFC's `high`/`low` ADP spread. Breaks near-ties toward whoever won't last.
**Degrades optimistically on a lossy pick feed** — an incomplete "who's gone" list makes players
look available when they aren't.

**Shortlist** — the headline output. **Five rows**, each: name + position + team, one headline value
number, survival %, an injury chip only when non-clean, and a rationale of **≤10 words**. A field
earns a place only if it would change which name Jim clicks.

**The board** — everything below the fold: full pool by position, tiers, VOR-vs-ADP breakdown,
durability discounts, and the per-row audit trail.

**Provenance marker** — `#7 → #3` on a shortlist row, meaning the LLM moved it off the arithmetic
rank. One glyph, because "why is this guy above better numbers?" will come up on the clock.

**The 3-picks-out rule** — arithmetic recomputes on every pick; the LLM pass fires when Jim is ~3
picks away. Warm shortlist without ~160 speculative model calls, and ~4½ minutes of retry headroom.

**Last confirmed pick** — a persistent on-screen `#N`. The one defence against a stale board
looking exactly like a fresh one.

## Ingestion (#11, #12)

**The REST gap** — ESPN's read API **cannot see a draft in progress**. Verified: 311 polls across a
live mock, `picks` byte-identical throughout; `mRoster` and `kona_player_info` are blind too.
Only `draftDetail.inProgress` goes live. Draft *status* is REST-visible; draft *content* is not.

**The pick skeleton** — before a draft starts, `draftDetail.picks` is **pre-allocated** to full
length (160 slots for this league) with `playerId: -1` and the whole snake order already correct.
So it yields the draft *order* offline — but never *who is gone*. Counting `picks.length` as
progress is a false positive.

**The draft socket** — what ESPN's own draft room actually uses:
`wss://fantasydraft.espn.com/game-1/league-{leagueId}/JOIN`, plain-text protocol
(`SELECT`, `SET`, `PING`, `AUTODRAFT`, …), with an **SSE fallback over ordinary HTTP** — so
consuming it needs no browser. Token via `…/teams/{teamId}/draftSecurity` (needs cookies).
**Not yet proven to deliver picks** — no inbound message captured. Gate on #12.

**Mock teardown** — mock leagues are **deleted at draft end** (`LEAGUE_NOT_FOUND_DELETED`),
~15 minutes from join, ids not reusable. The pick sequence exists only on the wire, only while the
draft runs: **capture live or lose it.** A 404 must be a **terminal** state, never retried.

## Data sources (#3, #4)

**The free skeleton** — ESPN `kona_player_info` (projections, ADP, ownership, injury status),
FFC ADP, Sleeper (metadata + live injury status), nflverse (history, depth charts, injury reports).

**League-scoped projections** — ESPN's endpoint returns numbers already in *this league's* scoring:
`draftRanksByRankType.STANDARD` and season `appliedTotal`. So the standard-vs-PPR mismatch hits
**FFC ADP only**, not the VOR spine.

**The `teams` trap** — FFC's `teams` parameter is **cosmetic**. `meta` echoes `"teams":10` but ADP
is identical across `teams=8/10/14`. There is no team-count-specific ADP.
Standard-format ADP also rests on ~1,466 drafts vs ~6,809 for PPR — **~4.6× noisier**.

**The pre-draft bake** — nflverse ships as R/Python static files from GitHub Releases, so the
durability history is baked before draft day, not looked up live. A constraint on #7.

**The expert gap** — nothing free gives multi-expert consensus *with spread*, credentialed
projections, or player news *text*. Trigger and deadline for paying: #5's Q11, decide by **Aug 24**.

## Conventions

- Issues on `jimburch/fantasy-football` via `gh`. This map plans; it does not build.
- Research findings live in `docs/research/`; raw payloads in `docs/research/raw/`.
- ESPN cookies in a gitignored `.espn.env` (`ESPN_S2`, `SWID`), sourced with `set -a`.
- Harness: `scripts/poll-mock-draft.sh`, `scripts/watch-filled.sh`, `scripts/await-draft-complete.sh`.
- **Nothing is committed without Jim's say-so.**
