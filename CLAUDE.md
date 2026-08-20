# CLAUDE.md

Instructions for working in this repo. Global defaults still apply except where overridden below.

## Session start (do this automatically, don't wait to be asked)

1. Read `STATUS.md` — current phase, what's scaffolded, what's actually implemented.
2. Read `docs/HLD.md` §0–2 for the problem/architecture; go deeper into a specific doc
   only when the current work touches it (game engine/API → `docs/DETAILED_DESIGN.md`,
   AWS/Terraform/CI → `docs/INFRASTRUCTURE.md`).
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

## Practical notes

- This repo is currently in the **design/scaffolding phase** — directory structure
  and stub files exist before real implementation. Don't implement ahead of what
  `STATUS.md` lists as in scope for the current phase.
- Update `STATUS.md` whenever a phase completes or a decision recorded in `docs/`
  turns out wrong — it's the file the next session reads first.
