# High-Level Design — 2D Retro Platformer

## §0. Purpose

A collaborative DevOps learning project: build and deploy a 2D retro HTML5 Canvas
platformer as a real, cost-controlled AWS deployment. The game itself is the vehicle;
the point is the infrastructure, CI/CD, and platform-comparison engineering around it.

## §1. Scope & Ownership

| Domain | Deliverables |
|---|---|
| Game Engineering | HTML5 Canvas game loop, AABB collision/physics, puzzle mechanics, boss encounters, HUD, API client integration. |
| DevOps & Cloud Infra | Docker containerization, dual-target compute (Lambda + ECS Fargate), DynamoDB, IAM least-privilege, GitHub Actions CI/CD. |
| Asset & Audio Pipeline | Local Python CLI: Stable Diffusion sprite generation, background removal, pixel quantization, procedural chiptune synthesis. |

## §2. Architecture Overview

One container image, one Express server (`server/`) serving both the static game
client (`public/`) and the REST API — no separate frontend/backend services. The
same image runs behind **two swappable compute targets**, selected by a Terraform
variable and a CI/CD repo variable (see §3, and `docs/adr/0002-dual-compute-targets.md`
for the full rationale):

```mermaid
flowchart TB
    subgraph Client
        Browser
    end
    Browser -->|HTTPS| CF[CloudFront + ACM]
    CF --> Origin{deploy_target}
    Origin -->|lambda default| APIGW[API Gateway HTTP API]
    APIGW --> Lambda[Lambda: container image\n+ Lambda Web Adapter]
    Origin -->|fargate on-demand| ALB[Application Load Balancer]
    ALB --> Fargate[ECS Fargate task\nsame container image]
    Lambda --> Ddb[(DynamoDB\nRetroGameScores)]
    Fargate --> Ddb
    ECR[(ECR: one image,\nboth targets)] -.image source.-> Lambda
    ECR -.image source.-> Fargate
```

**Why one image, two targets:** the [AWS Lambda Web Adapter](https://github.com/awslabs/aws-lambda-web-adapter)
lets the unmodified Express server run inside Lambda with no code fork — the same
`Dockerfile` produces the artifact both compute paths run. See
`docs/INFRASTRUCTURE.md` §2 for the mechanism and `docs/DETAILED_DESIGN.md` §6 for
the server-side implication.

## §3. Compute Strategy (summary — full detail in docs/INFRASTRUCTURE.md)

- **Default / ongoing:** Lambda + API Gateway HTTP API. Near-$0/month at hobby
  traffic (Lambda's free tier is perpetual, not time-limited).
- **On-demand / validated:** ECS Fargate + ALB, deployed via manual
  `workflow_dispatch`, smoke-tested, then torn down — demonstrates container
  orchestration and ALB ingress without paying for it 24/7.
- Selected by `deploy_target = "lambda" | "fargate"` in Terraform; both paths share
  DynamoDB, ECR, CloudFront, and base IAM.
- Rationale, cost model, and teardown safety net: `docs/adr/0002-dual-compute-targets.md`.

## §4. Data & API (summary — full contracts in docs/DETAILED_DESIGN.md)

Single DynamoDB table (`RetroGameScores`), constant partition key, **composite**
sort key (`${paddedScore}#${timestamp}`) to avoid same-score write collisions —
see `docs/adr/0003-dynamodb-composite-sort-key.md`. Two REST endpoints:
`GET /api/leaderboard`, `POST /api/score`.

## §5. Game Design (summary — full mechanics in docs/DETAILED_DESIGN.md)

16-bit "Saturday morning cartoon" aesthetic, squash-and-stretch player animation,
absurd meme collectibles, physics puzzles (crates/pressure switches/barrier doors),
dual difficulty modes (Casual: 3-heart/checkpoints; Troll Hard: 1-hit/inverted
springs/hidden hazards), REST-persisted Top 10 leaderboard with 3-character tags.

## §6. Repository Layout

```
retro-platformer/                  (this repo root)
├── public/                        # Static game client
│   ├── index.html                 # Canvas viewport, HUD & modals
│   ├── style.css                  # 16-bit cartoon styling
│   ├── game.js                    # Engine: physics, traps, API connector
│   └── assets/                    # Generated sprites (.png) & sfx (.wav)
├── server/                        # REST API & static server
│   ├── server.js                  # Express app: serves public/ + /api routes
│   ├── db.js                      # DynamoDB client (AWS SDK v3)
│   └── package.json
├── tools/                         # Local generative pipeline (never runtime deps)
│   ├── generate_sprites.py        # Stable Diffusion + pixel quantizer
│   ├── generate_sfx.py            # Chiptune wave synthesizer
│   └── requirements.txt
├── infra/                         # Terraform
│   ├── main.tf                    # Root: selects compute module via deploy_target
│   ├── modules/
│   │   ├── shared/                # DynamoDB, ECR, CloudFront, ACM, base IAM
│   │   ├── compute-lambda/        # Lambda + API Gateway HTTP API
│   │   └── compute-fargate/       # ECS service + ALB + target group
│   └── Dockerfile                 # Multi-stage Alpine image (both compute targets)
├── docs/
│   ├── HLD.md                     # This file
│   ├── DETAILED_DESIGN.md         # Game mechanics, API contracts, data model
│   ├── INFRASTRUCTURE.md          # AWS components, cost model, CI/CD design
│   └── adr/                       # Architecture decision records
└── .github/workflows/
    ├── deploy-lambda.yml          # Runs on merge to main
    └── validate-fargate.yml       # Manual workflow_dispatch, smoke-test, teardown
```

## §7. Related Documents

- `docs/DETAILED_DESIGN.md` — game mechanics, REST contracts, DynamoDB schema, server/tools internals.
- `docs/INFRASTRUCTURE.md` — AWS component sizing, dual compute path detail, cost tables, CI/CD flow.
- `docs/SECURITY.md` — threat model, controls, and accepted risks for the design above.
- `docs/adr/` — decision records; read `docs/adr/README.md` before proposing an approach already rejected there.
- `STATUS.md` — current phase and what's actually implemented vs scaffolded.
