# ADR-0006: Abuse/rate-limiting — free-tier only

## Status
Accepted

## Context
`POST /api/score` has no authentication (by design — see
`docs/adr/0007-score-integrity-session-token.md` for the separate question of
score *integrity*, which this ADR does not address). Without any rate limiting,
a trivial script can spam the endpoint and fill the leaderboard with garbage.
Three options were considered: no protection, free-tier-only protection, or AWS
WAF.

## Decision
Two free, additive layers, no new billable AWS resource:
1. **API Gateway HTTP API built-in throttling** (Lambda path) — a per-account/
   per-route request-rate limit, configured (not default-unlimited), free and
   already part of the service.
2. **Application-level IP rate limiter in `server.js`** (both paths, since it's
   application code) — a simple in-memory sliding-window limiter on
   `POST /api/score` specifically. Applies uniformly to Lambda and Fargate
   without any target-specific infra config, consistent with the pattern
   established in ADR-0004.

## Rationale
- Zero added cost — stays inside the project's near-$0 steady-state cost model
  (`docs/INFRASTRUCTURE.md` §4).
- Meaningfully raises the bar over no protection (stops naive/casual spam)
  without the recurring cost of WAF.
- Application-level limiter is target-agnostic, same reasoning as ADR-0004.

## Rejected alternatives
- **AWS WAF rate-based rule** — the most robust option (IP reputation, distributed
  attack handling), but ~$5-6/mo base plus per-request cost. Rejected as
  disproportionate for a leaderboard with no monetary value or PII at stake;
  revisit if this project's threat model ever changes (e.g., real user accounts,
  payments).
- **No protection** — rejected as leaving an easily-discovered, easily-scripted
  gap for zero effort to close partially.

## Known limitation (accepted)
An in-memory rate limiter in a Lambda function is **not** a durable, shared
limit — each cold-started/concurrent Lambda instance has its own counter, so
the effective limit under high concurrency is looser than the configured
per-instance value. This is an accepted gap: closing it properly requires a
shared store (DynamoDB or ElastiCache) that isn't justified by this project's
actual risk level. Document, don't over-engineer.

## Consequences
`server.js` must implement the IP rate limiter as middleware ahead of the
`/api/score` handler; `infra/modules/compute-lambda` must set an explicit
(non-default-unlimited) throttle rate on the HTTP API route.
