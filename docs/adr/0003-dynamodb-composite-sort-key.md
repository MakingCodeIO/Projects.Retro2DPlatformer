# ADR-0003: DynamoDB leaderboard sort key must be composite

## Status
Accepted

## Context
The original schema used `pk="LEADERBOARD"` (constant) with `sk=score` (bare
number). DynamoDB requires `pk`+`sk` to be unique together — two different
players submitting the *same* score would collide on the same `sk` and silently
overwrite one entry with the other. This is a real correctness bug, not a style
preference: on a leaderboard, tied scores are an expected, not edge-case, event.

## Decision
Sort key is `${paddedScore}#${timestamp}` — the score zero-padded to a fixed
width (so lexical order matches numeric order) concatenated with an ISO-8601
timestamp for uniqueness. See `docs/DETAILED_DESIGN.md` §4 for the exact format
and the read-side query pattern.

## Rationale
- Guarantees `pk`+`sk` uniqueness without a secondary uniqueness check or
  conditional write.
- Zero-padding preserves the ability to `Query` with `ScanIndexForward=false` and
  get correct descending numeric order "for free" from lexical sort — no
  application-side re-sorting needed.
- Timestamp as the tiebreaker is simple and sufficient; a bare `player` tag would
  also make `sk` unique but would sort ties inconsistently (alphabetically by tag)
  rather than by submission order.

## Rejected alternatives
- **Bare numeric score as `sk`** (original design) — rejected, causes silent
  data loss on tied scores.
- **UUID as `sk`** — guarantees uniqueness but destroys the ability to
  `Query`-and-sort by score without a `Scan` or a GSI; rejected as unnecessary
  complexity given the zero-padded composite key achieves the same uniqueness
  guarantee while keeping the query pattern free.

## Consequences
Any code writing to `RetroGameScores` must construct `sk` via the composite
format — never write a bare score. This is called out as safety gate G3 in
`CLAUDE.md`.
