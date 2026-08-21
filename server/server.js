// Express app: serves public/ as static assets and mounts /api routes.
// Listens on port 3000 under both compute targets — must stay unaware of
// Lambda vs Fargate; see docs/INFRASTRUCTURE.md §2.
// Stub only; Phase 0 scaffolding, no implementation yet.
//
// Build order (Dev track) — see STATUS.md roadmap for full phase definitions:

// TODO(Phase 2 — Dev): minimal static-serve of public/ + listen on port 3000.
//   Just enough for infra/Dockerfile to have something real to containerize
//   and health-check locally — no /api routes yet.
// TODO(Phase 3 — Dev): security middleware ahead of /api routes, in order —
//   X-Origin-Verify check (ADR-0004), per-IP rate limiter (ADR-0006),
//   session-token validation (ADR-0007). See docs/DETAILED_DESIGN.md §5.
// TODO(Phase 3 — Dev): CORS — same-origin only, never a wildcard
//   Access-Control-Allow-Origin (CLAUDE.md gate G4, docs/SECURITY.md §3).
// TODO(Phase 3 — Dev): GET  /api/session      — docs/DETAILED_DESIGN.md §5
// TODO(Phase 3 — Dev): GET  /api/leaderboard  — docs/DETAILED_DESIGN.md §5
// TODO(Phase 3 — Dev): POST /api/score        — docs/DETAILED_DESIGN.md §5
