# STATUS.md

## Phase 0 — Design & Scaffolding (in progress)

- [x] High-level design reviewed; repo root, IaC tool, and docs layout finalized.
- [x] Git repo initialized, `.gitignore`, `CLAUDE.md`.
- [x] Compute platform decision — dual-target (Lambda default + Fargate on-demand),
      see `docs/adr/0002-dual-compute-targets.md`.
- [x] `docs/HLD.md`, `docs/DETAILED_DESIGN.md`, `docs/INFRASTRUCTURE.md` written.
- [x] ADRs written (`docs/adr/0001`–`0003`).
- [x] Security audit complete — `docs/SECURITY.md` written, ADRs 0004–0007 added,
      `CLAUDE.md` safety gates G4–G6 added, existing docs updated to match.
- [ ] Directory scaffolding (`public/`, `server/`, `tools/`, `infra/` incl. both
      compute modules, `.github/workflows/`) with stub files, no real
      implementation.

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

## Next up

1. Scaffold stub files per the repo layout in `docs/HLD.md` §6 — `public/`,
   `server/`, `tools/`, `infra/modules/{shared,compute-lambda,compute-fargate}`,
   `.github/workflows/{deploy-lambda,validate-fargate}.yml`. Stubs only — no
   implementation.
2. First real implementation pass (Phase 1 — TBD scope) once scaffolding is
   reviewed.
