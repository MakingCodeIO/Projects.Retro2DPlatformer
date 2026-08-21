# STATUS.md

## Phase 0 — Design & Scaffolding (complete)

- [x] High-level design reviewed; repo root, IaC tool, and docs layout finalized.
- [x] Git repo initialized, `.gitignore`, `CLAUDE.md`.
- [x] Compute platform decision — dual-target (Lambda default + Fargate on-demand),
      see `docs/adr/0002-dual-compute-targets.md`.
- [x] `docs/HLD.md`, `docs/DETAILED_DESIGN.md`, `docs/INFRASTRUCTURE.md` written.
- [x] ADRs written (`docs/adr/0001`–`0003`).
- [x] Security audit complete — `docs/SECURITY.md` written, ADRs 0004–0007 added,
      `CLAUDE.md` safety gates G4–G6 added, existing docs updated to match.
- [x] Directory scaffolding (`public/`, `server/`, `tools/`, `infra/` incl. both
      compute modules + `infra/bootstrap/`, `.github/workflows/`) with stub
      files, no real implementation. Every stub is tagged `TODO(Phase N — Owner)`
      per the roadmap below and cross-references the design doc section it
      must satisfy.

## Decisions locked

| Decision | Choice |
|---|---|
| IaC tool | Terraform (`docs/adr/0001`) |
| Repo root | this directory (no nested subfolder) |
| Design docs | separate files under `docs/` |
| Compute platform | Dual: Lambda+API Gateway (default) / ECS Fargate+ALB (on-demand validation) (`docs/adr/0002`) |
| DynamoDB sort key | Composite `${paddedScore}#${timestamp}`, not bare score (`docs/adr/0003`) |
| Origin-bypass protection | Shared-secret header, enforced in `server.js` (`docs/adr/0004`) |
| Terraform state backend | S3 + DynamoDB lock, encrypted (`docs/adr/0005`) |
| Abuse/rate-limiting | Free-tier only: API GW throttle + app-level IP limiter (`docs/adr/0006`) |
| Score integrity | Lightweight signed session token (`docs/adr/0007`) |

## Roadmap (Phase 1–5)

Owner column: **Dev** = game/API application code. **DevOps** = Terraform +
GitHub Actions, repo-owned, runs under the OIDC deploy role. **Account owner**
= requires real AWS account credentials, applied manually, never by CI (this
is currently me — a dedicated least-privilege IAM user for DevOps work is a
possible later refinement, not needed for a solo project; revisit if that
changes).

| Phase | Owner | Deliverables |
|---|---|---|
| **1** | Dev | `tools/generate_sprites.py`, `generate_sfx.py` — asset/audio pipeline. Minimal `public/` harness to render/play the output for evaluation (throwaway, replaced in Phase 2). No infra, no server. |
| **2** | Dev + DevOps (local) | Core game loop (fixed-timestep update/render, AABB collision, basic input). Minimal `server.js` (static-serve `public/` only, no `/api`). `infra/Dockerfile` (base image, non-root user, `CMD node server.js`) validated with local `docker build`/`run` only — no ECR, no Terraform apply. |
| **3** | Dev + DevOps + **Account owner** | Dev: full `/api` routes, security middleware (origin-verify → rate limit → session token, in that order), real `db.js`. DevOps: `infra/modules/{shared,compute-lambda}`, `deploy-lambda.yml`. **Account owner (manual, one-time, before any of the above can run in CI):** `infra/bootstrap/` — state backend (ADR-0005) *and* the GitHub OIDC provider + deploy IAM role (gate G5) that `deploy-lambda.yml` assumes. First AWS spend and first live deploy — gates G1/G2/G5/G6 all become load-bearing here, not aspirational. |
| **4** | Dev | Physics puzzles, Casual/Troll Hard modes, full HUD, leaderboard UI wired to the real Phase 3 API. Boss encounters: requirements deliberately deferred to this phase's kickoff — `docs/DETAILED_DESIGN.md` never specified them (only named in `docs/HLD.md` §1's scope table); brainstorm scope then, informed by what Phase 1's tooling actually made possible. |
| **5** | DevOps (+ account owner if the open question below needs a new role) | `infra/modules/compute-fargate`, `validate-fargate.yml`, nightly teardown safety net. Open question to resolve before writing the workflow's OIDC step: does `workflow_dispatch`'s `sub` claim stay `ref:refs/heads/main` (reuse the Phase 3 deploy role) or can it vary (needs its own scoped role)? |

## Next up

1. Scaffolding review — confirm stub files match `docs/HLD.md` §6 and each
   `TODO(Phase N — Owner)` marker points at the right design-doc section and
   the right owner.
2. Start Phase 1 (`tools/` pipeline + asset-viewer harness) — no dependencies
   on anything else in the roadmap.
