# Security Design — 2D Retro Platformer

Design-level security review of the architecture in `docs/HLD.md`,
`docs/DETAILED_DESIGN.md`, and `docs/INFRASTRUCTURE.md`. This is a threat-model
and controls document, not a code scan — no application code exists yet. Revisit
it once real implementation lands, the same way `docs/adr/` decisions get
revisited if reality diverges from the design.

## §1. Threat Model Summary

What this app is: a public, low-stakes arcade leaderboard with no PII, no
payments, and no user accounts. The realistic threat surface is small —
leaderboard spam/forgery and infra misconfiguration are the two categories worth
real engineering effort here; this is explicitly not a system defending
high-value data or funds, and controls are sized accordingly (see the accepted
risks in §4 for what was deliberately *not* built).

## §2. Controls (implemented by design)

| Area | Control | Reference |
|---|---|---|
| Transport | HTTPS-only via CloudFront + ACM; both compute origins reached over HTTPS | `docs/INFRASTRUCTURE.md` §1, §5 |
| Origin bypass | Shared-secret header (`X-Origin-Verify`) enforced in `server.js`, blocks direct-to-origin requests that skip CloudFront/Shield | `docs/adr/0004-cloudfront-origin-bypass-protection.md` |
| Abuse/spam | API Gateway throttling + app-level IP rate limiter on `POST /api/score` | `docs/adr/0006-abuse-rate-limiting.md` |
| Score forgery | Signed, time-bounded session token required to submit a score | `docs/adr/0007-score-integrity-session-token.md` |
| CORS | Same-origin only — no wildcard `Access-Control-Allow-Origin`, ever. See rationale below. | `docs/DETAILED_DESIGN.md` §6 |
| IAM | Lambda execution role and ECS task role each scoped to `dynamodb:Query`/`PutItem` on the exact table ARN — never a wildcard resource or a shared over-broad role | `docs/INFRASTRUCTURE.md` §2 |
| CI/CD identity | GitHub Actions OIDC trust policy scoped to this exact repo (and branch, where applicable) — never a wildcard `sub` condition | `docs/INFRASTRUCTURE.md` §3 |
| Secrets | `X-Origin-Verify` value and `SESSION_SIGNING_SECRET` live in SSM Parameter Store (`SecureString`), injected as env vars at runtime — never in `.tfvars`, never committed | `CLAUDE.md` gate G6 |
| Terraform state | Remote backend (S3, encrypted + versioned) + DynamoDB lock — state holds secret values, so encryption-at-rest is load-bearing, not hygiene | `docs/adr/0005-terraform-remote-state.md` |
| Container supply chain | Non-root user in the `Dockerfile`; base image pinned by digest, not a floating tag; Lambda Web Adapter binary pulled from AWS's documented public ECR source, not an arbitrary third-party release | `docs/INFRASTRUCTURE.md` §2 |
| Image scanning | ECR scan-on-push enabled | `docs/INFRASTRUCTURE.md` §1 |
| Logging | CloudWatch Logs with an explicit finite retention period (not the default "never expire") on both compute targets | `docs/INFRASTRUCTURE.md` §3 |
| Data at rest | DynamoDB encryption at rest (AWS-managed key) — on by default, no action needed, noted here so it isn't mistaken for a gap | — |
| DDoS | CloudFront carries AWS Shield Standard automatically at no cost — no action needed, noted as an existing control | — |

## §3. CORS rationale

`public/` and `server/` are served from the same origin behind one CloudFront
distribution — no cross-origin requests are legitimate. Because
`POST /api/score` has weaker protection than a typical authenticated write
endpoint (see §4), an open CORS policy would let any external site trigger
forged submissions from a victim's browser, compounding the accepted risk in §4
rather than adding an independent one. **Never add a wildcard
`Access-Control-Allow-Origin` to this API**, including "temporarily" for local
development — use a same-origin dev proxy instead.

## §4. Accepted risks (deliberate, not oversights)

- **Rate limiting is best-effort, not durable.** The app-level IP limiter is
  per-Lambda-instance under concurrency, not a shared/global limit. Accepted per
  `docs/adr/0006-abuse-rate-limiting.md` — closing this properly needs a shared
  store, not justified by this project's actual risk level.
- **Score integrity is forgery-resistant, not cheat-proof.** The signed session
  token bounds plausibility; it does not simulate gameplay server-side.
  Accepted per `docs/adr/0007-score-integrity-session-token.md`.
- **Single hot DynamoDB partition** for the leaderboard (`docs/DETAILED_DESIGN.md`
  §4) is a scaling tradeoff, not a security one, but noted here since it's the
  same "accept it at this project's actual scale" reasoning pattern.
- **No WAF.** Rejected on cost grounds in both `docs/adr/0004` and
  `docs/adr/0006` — revisit only if the threat model changes (real accounts,
  payments, or evidence of actual sustained abuse).

## §5. Decision log

| Decision | Outcome | ADR |
|---|---|---|
| Origin-bypass protection | Shared-secret header, app-level enforcement | 0004 |
| Terraform state backend | S3 + DynamoDB lock, encrypted | 0005 |
| Abuse/rate limiting | Free-tier only (API GW throttle + app-level limiter) | 0006 |
| Score integrity | Lightweight signed session token | 0007 |

## §6. Related documents

- `docs/INFRASTRUCTURE.md` — where these controls are actually provisioned.
- `docs/DETAILED_DESIGN.md` §5–6 — API contract and `server.js` changes these
  controls require.
- `CLAUDE.md` — safety gates G4–G6 encode the non-negotiable subset of this doc.
