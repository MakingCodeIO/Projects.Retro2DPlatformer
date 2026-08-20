# Detailed Design — 2D Retro Platformer

Read `docs/HLD.md` first for architecture context. This doc covers game mechanics,
the REST API, the data model, and server/tooling internals in enough detail to
implement against — it does not itself contain implementation.

## §1. Aesthetic & Visual Direction

- Palette: Slate Indigo `#252846`, Bubblegum Pink `#FF7597`, Sky Cyan `#45CAFF`,
  Mustard Yellow `#FFD13B`.
- Player: squash-and-stretch rectangular body, googly eyes that react to directional
  velocity and jump impulse.
- Collectibles: Rubber Chicken (+250), Floppy Disk (+500), Golden Meme Coin (+1000),
  each with a sinusoidal floating idle animation.

## §2. Gameplay Mechanics

- **Physics puzzles:** movable crates (gravity + friction) onto pressure switches,
  actuating vertical barrier doors.
- **Casual Mode (default):** 3-heart health, mid-level checkpoint respawn,
  predictable/telegraphed trap timing.
- **Troll Hard Mode (toggle):** instant 1-hit elimination, inverted spring
  trajectories, hidden proximity spikes, collapsing floor triggers.
- **Game Over flow:** modal captures a 3-character player tag, immediately POSTs to
  `/api/score`, then fetches the refreshed Top 10 leaderboard for display.

## §3. Client Architecture (`public/`)

- `game.js` owns: the fixed-timestep game loop, AABB collision resolution, input
  handling, HUD rendering, and the API client (fetch wrapper around the two
  endpoints in §5).
- No build step assumed by default — plain ES modules served directly by
  `server.js`. Revisit only if a concrete need (bundling, TS) arises; don't add
  tooling speculatively.
- `assets/` is populated entirely by `tools/` output (§7) — the client never
  generates or transforms art/audio at runtime.

## §4. Data Model — DynamoDB

**Table:** `RetroGameScores`

| Attribute | Type | Role |
|---|---|---|
| `pk` | String | Partition key, constant value `"LEADERBOARD"` |
| `sk` | String | Sort key — **composite**, see below |
| `player` | String | 3-character tag |
| `score` | Number | Raw score (duplicated outside the sort key for easy read access) |
| `mode` | String | `"casual"` \| `"hard"` |
| `timestamp` | String | ISO-8601 |

**Sort key format:** `${paddedScore}#${timestamp}`, where `paddedScore` is the score
zero-padded to a fixed width (e.g. 10 digits) so lexical sort order matches numeric
order. Example: `0000001750#2026-08-19T14:03:00Z`.

This is a correctness fix over a naive bare-numeric sort key — see
`docs/adr/0003-dynamodb-composite-sort-key.md` for why a bare score collides on
ties (two different players scoring 1750 would silently overwrite one another
under `pk="LEADERBOARD", sk=1750`).

**Read pattern:** `Query` on `pk="LEADERBOARD"`, `ScanIndexForward=false`,
`Limit=10` — descending score order falls out of the zero-padded lexical sort
without a `Scan`.

**Known scaling tradeoff (accepted, not fixed):** a single constant partition key
is a hot-partition pattern. At this project's expected traffic (a learning
project's leaderboard, not a live game with concurrent players) this is
intentional simplicity, not an oversight. Flag it in the ADR set if traffic
assumptions ever change.

## §5. REST API Contracts

See `docs/SECURITY.md` §2 before implementing any of these — origin-verify
header, rate limiting, and the session token below are security controls, not
optional polish.

### `GET /api/session`

Called once when a game run starts. No request body.

Response:
```json
{ "token": "<base64 payload>.<hmac signature>" }
```

The token encodes `{ issuedAt: <ISO-8601 timestamp> }`, signed with the server's
`SESSION_SIGNING_SECRET` (HMAC-SHA256). Stateless — nothing is persisted
server-side. See `docs/adr/0007-score-integrity-session-token.md`.

### `GET /api/leaderboard`

Returns the top 10 scores, descending:

```json
[
  { "rank": 1, "player": "ABC", "score": 1750 },
  { "rank": 2, "player": "LOL", "score": 1200 }
]
```

### `POST /api/score`

Request:
```json
{ "player": "WIN", "score": 1750, "mode": "casual", "token": "<from /api/session>" }
```

Response:
```json
{ "status": "success", "rank": 1 }
```

Validation the handler must enforce, in order, each with an early `400`/`403`
(never coerce or silently drop invalid fields):
1. `X-Origin-Verify` header present and correct — `403` if not (ADR-0004).
2. Per-IP rate limit not exceeded — `429` if it is (ADR-0006).
3. `token` present, HMAC-valid, and not expired (max session length ~30 min) —
   `403` if not (ADR-0007).
4. `player` is exactly 3 characters (alphanumeric), `score` is a non-negative
   integer within the plausibility ceiling derived from the token's `issuedAt`,
   `mode` is one of the two allowed values — `400` if not.

## §6. Server Internals (`server/`)

- `server.js`: Express app. Serves `public/` as static assets and mounts the two
  `/api` routes from §5. Listens on port `3000` in both compute targets (see
  `docs/INFRASTRUCTURE.md` §2 for how Lambda Web Adapter proxies to this same port
  without any server-side awareness of which compute target it's running under —
  `server.js` must stay completely unaware of Lambda vs Fargate; that boundary
  lives entirely in the container's entrypoint, not in application code).
- `db.js`: thin DynamoDB client wrapper (AWS SDK v3), implementing the query/put
  operations implied by §4/§5. No business logic beyond marshaling.
- Security middleware (origin-verify check, rate limiter, session-token
  validation — §5) applies uniformly ahead of the `/api` routes regardless of
  compute target, per `docs/adr/0004` and `docs/adr/0006`'s reasoning that
  application-level enforcement is the one mechanism that covers both Lambda and
  Fargate without target-specific infra config.
- **CORS: same-origin only, never a wildcard `Access-Control-Allow-Origin`.**
  `public/` and `server/` share an origin behind one CloudFront distribution, so
  no cross-origin request is legitimate — see `docs/SECURITY.md` §3 for why this
  matters more than it would on a normal authenticated API.

## §7. Local Asset & Audio Pipeline (`tools/`)

- `generate_sprites.py`: local Stable Diffusion v1.5 → Rembg background removal →
  nearest-neighbor downscale (32×32 / 64×64) → 16-color median-cut quantization →
  writes finished `.png` files to `public/assets/`.
- `generate_sfx.py`: NumPy + stdlib `wave` — square-wave sweeps and decaying
  white-noise bursts for jump/pickup/death cues → writes `.wav` files to
  `public/assets/`.
- Both scripts are **build-time, developer-machine tools**, never invoked by
  `server.js` or any deployed compute target. Their output is committed like any
  other static asset. A missing GPU or missing Python environment must never be
  able to break a deploy.
