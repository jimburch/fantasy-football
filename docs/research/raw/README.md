# Raw captured payloads

Verbatim API responses backing the findings in `../`. Kept because some of these sources are
**unrecoverable**: ESPN deletes mock leagues at draft end (`LEAGUE_NOT_FOUND_DELETED`), so
`mock-120007187/` is the only surviving record of that league.

**Redaction:** ESPN account GUIDs (SWIDs) are persistent per-account identifiers. Every SWID here
has been replaced with a stable pseudonym — `{REDACTED-JIM-SWID}` and
`{REDACTED-MOCK-OWNER-NN}` — so the structural evidence (owner-to-team mapping, SWID matching)
survives without committing real identifiers for the nine strangers who joined that public mock.

Credentials live in a gitignored `.espn.env` and appear nowhere here.
