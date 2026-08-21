// Engine: fixed-timestep game loop, AABB collision, input, HUD, API client.
// See docs/DETAILED_DESIGN.md §3-5 for the contract this must implement.
// Stub only; Phase 0 scaffolding, no implementation yet.
//
// Build order (Dev track) — see STATUS.md roadmap for full phase definitions:

// TODO(Phase 1 — Dev): minimal harness to load/render generated sprites and
//   play generated sfx from public/assets/, for visually evaluating and
//   iterating on tools/ output. Not the real engine — throwaway/replaceable
//   by Phase 2.
// TODO(Phase 2 — Dev): fixed-timestep game loop (update/render split)
// TODO(Phase 2 — Dev): AABB collision resolution + basic physics/input
// TODO(Phase 3 — Dev): API client — GET /api/session, GET /api/leaderboard,
//   POST /api/score (docs/DETAILED_DESIGN.md §5). Depends on server/ having
//   real routes, which lands in Phase 3.
// TODO(Phase 4 — Dev): physics puzzles (crates/pressure switches/barrier
//   doors), Casual / Troll Hard mode toggle, full HUD rendering, Game Over
//   modal flow wired to the Phase 3 API client
// TODO(Phase 4 — Dev): boss encounters — requirements not yet specified in
//   docs/DETAILED_DESIGN.md (only named in docs/HLD.md §1's scope table).
//   Deliberately deferred: brainstorm scope at Phase 4 kickoff once Phase 1's
//   asset tooling shows what's actually feasible to generate/animate.
