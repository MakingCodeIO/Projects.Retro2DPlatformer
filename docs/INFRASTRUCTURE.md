# Infrastructure Design — 2D Retro Platformer

Read `docs/HLD.md` §2–3 first. This doc is the source of truth for AWS component
sizing, the dual compute-target mechanism, cost, and CI/CD flow. `infra/` (Terraform)
must match this doc; if they diverge during implementation, fix this doc in the
same change — see `CLAUDE.md`.

## §1. AWS Component Inventory

| Component | Config | Free tier status |
|---|---|---|
| DynamoDB | `RetroGameScores`, on-demand or 5 RCU/5 WCU provisioned | **Perpetual** free tier: 25GB / 25 RCU / 25 WCU |
| CloudFront + ACM | Single distribution, origin switches with `deploy_target` | **Perpetual** free tier: 1TB egress/mo, 10M requests/mo (made permanent in 2021) |
| ECR (private) | One repo, one image, tagged by commit SHA, used by both compute targets | 500MB storage free for new accounts' first 12 months only; negligible cost after (image is <80MB) |
| Lambda + API Gateway HTTP API | Default compute target | Lambda: **perpetual** free tier (1M req + 400K GB-s/mo). API Gateway: 1M req/mo free for 12 months only, then ~$1/M — trivial at this project's traffic |
| ECS Fargate + ALB | On-demand validation target | **No free tier for either**, ever — see §2/§3 for why this is acceptable |

## §2. Dual Compute Target — Mechanism

Full rationale in `docs/adr/0002-dual-compute-targets.md`. This section covers how
it's actually built.

**One image, two entrypoints.** The container includes the
[AWS Lambda Web Adapter](https://github.com/awslabs/aws-lambda-web-adapter) binary
(copied in via a multi-stage `Dockerfile` build, per AWS's documented pattern) in
addition to `server.js`. `server.js` always just listens on port 3000 and knows
nothing about which compute target it's running under:

- **Lambda mode:** the adapter binary is set as the Lambda function's handler; it
  starts `server.js` as a subprocess and proxies API Gateway events to it over
  HTTP on port 3000. This is AWS's documented, supported pattern for running
  unmodified web servers on Lambda — not a hack.
- **Fargate mode:** the container's normal `CMD` starts `server.js` directly; the
  adapter binary is simply unused (present in the image, never invoked). ALB
  health checks hit port 3000 directly.

**Terraform: variable-driven module selection.**

```
infra/
├── main.tf                  # var "deploy_target" { type = string }  # "lambda" | "fargate"
├── modules/
│   ├── shared/               # DynamoDB, ECR, CloudFront, ACM, base IAM — always created
│   ├── compute-lambda/       # Lambda fn (image-based) + API Gateway HTTP API + exec role
│   └── compute-fargate/      # ECS cluster/service/task def + ALB + target group + task role
```

`main.tf` instantiates `modules/shared` unconditionally and exactly one of
`modules/compute-lambda` / `modules/compute-fargate` based on `deploy_target` —
never both. CloudFront's origin is set to whichever compute module's output
(API Gateway invoke URL or ALB DNS name) is active.

**IAM shapes differ meaningfully between targets** (this is deliberate learning
surface area, not incidental complexity):
- Lambda: a single execution role with `dynamodb:Query`/`PutItem` on the table ARN,
  plus the standard Lambda basic-execution managed policy for CloudWatch Logs.
- Fargate: a **task execution role** (ECR pull, CloudWatch Logs — used by the ECS
  agent, not the app) separate from a **task role** (DynamoDB access — used by the
  running app). Conflating these two is a common real-world ECS mistake; keeping
  them distinct here is intentional.

## §3. CI/CD Flow

Two workflows, sharing one build step (build once, tag by commit SHA, push to ECR
once — never build a target-specific image):

### `deploy-lambda.yml` — runs on merge to `main`

1. Build & push image to ECR (commit SHA tag).
2. `terraform apply -var deploy_target=lambda` (idempotent — no-op if already in
   Lambda mode).
3. `aws lambda update-function-code` with the new image tag.
4. Smoke-test the API Gateway endpoint before considering the deploy complete.

### `validate-fargate.yml` — manual `workflow_dispatch` only, never automatic

1. Build & push image to ECR if not already pushed for this commit.
2. `terraform apply -var deploy_target=fargate` — stands up ECS service + ALB.
3. Wait for ALB target group health checks to pass.
4. Run the same smoke-test suite against the ALB DNS name.
5. **Teardown decision:** default behavior is automatic teardown
   (`terraform apply -var deploy_target=lambda` immediately after a passing smoke
   test, which destroys the Fargate/ALB resources since they're no longer in the
   desired state). A workflow input flag allows leaving it up temporarily for
   manual inspection — if used, a scheduled nightly workflow force-applies
   `deploy_target=lambda` as a cost safety net regardless, so a forgotten
   validation run can't run up a full month's ALB charge.

## §4. Cost Model

Steady state (Lambda mode, which is what runs unattended):

| Component | Monthly cost |
|---|---|
| Lambda + API Gateway | ~$0–1 (hobby traffic, both effectively free-tier) |
| DynamoDB | $0 (within perpetual free tier) |
| CloudFront | $0 (within perpetual free tier) |
| ECR | ~$0 (image well under 500MB) |
| **Total steady-state** | **~$0–1/month** |

Fargate validation run (occasional, on-demand):

| Item | Cost |
|---|---|
| Fargate compute (0.25 vCPU / 0.5GB) | ~$0.012/hr |
| ALB | ~$0.0225/hr base + negligible LCU at smoke-test traffic |
| Typical validation window (2–4 hrs, build → health check → smoke test → teardown) | **~$0.10–0.20 per run** |
| If teardown is skipped and the nightly safety net catches it | Worst case ~1 day of ALB+Fargate ≈ ~$0.85 before auto-teardown |

Net: this project costs **cents to low single dollars per month**, not the
~$26-30/month a permanently-on Fargate+ALB deployment would run.

## §5. Networking Notes

- Fargate tasks run in a **public subnet with a restrictive security group**
  (inbound only from the ALB's security group) rather than a private subnet behind
  a NAT Gateway — a NAT Gateway has its own hourly + per-GB cost with no free tier
  and would undermine the entire cost model for a workload with no need for
  outbound-only isolation. Document this as an accepted tradeoff, not an oversight,
  if it's ever questioned in review.
- Lambda in this design does **not** attach to a VPC (no VPC-hosted resources it
  needs to reach — DynamoDB and CloudFront are accessed over public AWS APIs),
  which also avoids ENI cold-start latency VPC-attached Lambdas incur.

## §6. Related Documents

- `docs/adr/0002-dual-compute-targets.md` — why dual-path over picking one.
- `docs/adr/0001-iac-tool.md` — why Terraform.
- `docs/HLD.md` §6 — full repo layout including `infra/modules/`.
