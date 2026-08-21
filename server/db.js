// Thin DynamoDB client wrapper (AWS SDK v3). No business logic beyond
// marshaling. See docs/DETAILED_DESIGN.md §4 for the RetroGameScores schema.
// Stub only; Phase 0 scaffolding, no implementation yet.

// TODO(Phase 3 — Dev): DynamoDB client init
// TODO(Phase 3 — Dev): queryTopScores() — Query pk="LEADERBOARD", ScanIndexForward=false, Limit=10
// TODO(Phase 3 — Dev): putScore() — sk MUST be composite "${paddedScore}#${timestamp}"
//   (CLAUDE.md gate G3, docs/adr/0003-dynamodb-composite-sort-key.md) —
//   never a bare numeric score.
