# CLAUDE.md

Instructions for working in this repo. Global defaults still apply except where overridden below.

## Session start (do this automatically, don't wait to be asked)

1. Read `STATUS.md` — current phase, what's scaffolded, what's actually implemented.
2. Read `docs/HLD.md` §0–2 for the problem/architecture; go deeper into a specific doc
   only when the current work touches it (game engine/API → `docs/DETAILED_DESIGN.md`,
   AWS/Terraform/CI → `docs/INFRASTRUCTURE.md`, anything touching auth/secrets/CORS/
   rate-limiting → `docs/SECURITY.md`).
3. Check `git log --oneline -10` since `STATUS.md` is hand-maintained and may trail the
   last session.

## Project shape

Three independently-scoped tracks sharing one repo and one deploy artifact:
- `public/` — browser-side HTML5 Canvas game (rendering, physics, input, HUD).
- `server/` — Express REST API + DynamoDB client that serves `public/` and the
  leaderboard endpoints. Ships as **one container** with `public/` — never split
  these into separate services; that's the whole point of the single-container design.
- `tools/` — local-only Python asset/audio generation pipeline. Its output is
  committed static files (`public/assets/`); nothing in `tools/` is ever imported or
  invoked at request time by `server/`.
- `infra/` — Terraform. Provisions everything under `docs/INFRASTRUCTURE.md`.

## Code style (overrides global default where noted per area)

- `server/` + `public/`: Node/Express, plain JavaScript (no build step) unless a
  later design decision introduces TypeScript — check `docs/DETAILED_DESIGN.md`
  before assuming.
- `tools/`: Python. Must stay fully decoupled from `server/` — a missing local model
  or GPU must never break the deployed app; these scripts only ever write finished
  files into `public/assets/`.
- `infra/`: Terraform (HCL), one state per environment. No hand-edited AWS console
  changes once real infra exists — console drift defeats the reproducibility this
  project exists to teach.

## Safety gates — never bypass

- **G1 — no secrets in repo.** AWS credentials and API keys are never committed.
  GitHub Actions authenticates to AWS via OIDC — no long-lived AWS keys in repo
  secrets.
- **G2 — no live AWS spend without a current cost estimate.** Before `terraform apply`
  on anything that provisions billable compute (ECS/EC2/Lambda/ALB), confirm the
  estimate in `docs/INFRASTRUCTURE.md` is still accurate. This is a cost-controlled
  learning project, not a production budget — a surprise bill is a design failure.
- **G3 — DynamoDB sort key stays composite.** Leaderboard writes use
  `${paddedScore}#${timestamp}` as the sort key, never a bare numeric score — a bare
  score silently overwrites any other entry with the same score. See
  `docs/DETAILED_DESIGN.md` §4 for the schema.
- **G4 — no wildcard CORS.** `Access-Control-Allow-Origin` on the API is never `*`
  and never dynamically reflects the request origin. `public/` and `server/` share
  an origin — no cross-origin request is ever legitimate here, and `POST /api/score`
  has weak enough auth that open CORS would let any external site trigger forged
  submissions from a victim's browser. See `docs/SECURITY.md` §3.
- **G5 — OIDC trust policy stays scoped.** The GitHub Actions IAM role's trust
  policy `sub` condition names this exact repo (and `main` specifically for the
  deploy role) — never a wildcard. See `docs/INFRASTRUCTURE.md` §3.
- **G6 — app secrets live in SSM Parameter Store only.** `ORIGIN_VERIFY_SECRET` and
  `SESSION_SIGNING_SECRET` (and any future app-level secret) are Terraform-generated
  `SecureString` parameters injected at runtime — never in a `.tfvars` file, never
  committed, never hardcoded. See `docs/SECURITY.md` §2 and `docs/adr/0004`/`0007`.

## Practical notes

- This repo is currently in the **design/scaffolding phase** — directory structure
  and stub files exist before real implementation. Don't implement ahead of what
  `STATUS.md` lists as in scope for the current phase.
- Update `STATUS.md` whenever a phase completes or a decision recorded in `docs/`
  turns out wrong — it's the file the next session reads first.
