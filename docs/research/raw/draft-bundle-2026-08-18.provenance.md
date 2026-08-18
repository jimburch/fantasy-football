# ESPN draft bundle — provenance (file itself intentionally NOT committed)

Source: `https://cdn1.espn.net/kona/03952a533239-1.461/_next/90216808-e960-4555-8614-95ab1fc2d5b4/page/football/draft.js`
Fetched: 2026-08-18
Size: 959812 bytes
SHA-256: `b022b43333847100c2e04ed1630ad2175da5efc2989f155539b26aca07e7e0fc`

This is ESPN's own minified production JavaScript. It is the evidence base for the socket
findings in `../live-draft-ingestion-verified.md` §4 (host, `/JOIN` URL shape, token
derivation, message verbs), but it is third-party proprietary code, so it is **gitignored
rather than redistributed**. The extracted snippets that matter are quoted in the findings doc.

To re-obtain (note: the hashed path changes when ESPN redeploys, so a 404 here means the
bundle moved, not that the finding is wrong — re-derive the URL from the draft page's
`<script src>` tags):

```
curl -sS -H 'User-Agent: Mozilla/5.0' '<url above>' -o draft-bundle.js
shasum -a 256 draft-bundle.js   # expect b022b43333847100c2e04ed1630ad2175da5efc2989f155539b26aca07e7e0fc
```
