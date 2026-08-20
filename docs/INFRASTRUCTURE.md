# Infrastructure Design — 2D Retro Platformer

Read `docs/HLD.md` §2–3 first. This doc is the source of truth for AWS component
sizing, the dual compute-target mechanism, cost, and CI/CD flow. `infra/` (Terraform)
must match this doc; if they diverge during implementation, fix this doc in the
same change — see `CLAUDE.md`.

## §1. AWS Component Inventory

| Component | Config | Free tier status |
|---|---|---|
| DynamoDB | `RetroGameScores`, on-demand or 5 RCU/5 WCU provisioned, encryption at rest (AWS-managed key, default) | **Perpetual** free tier: 25GB / 25 RCU / 25 WCU |
| CloudFront + ACM | Single distribution, HTTPS-only viewer protocol policy, HTTPS-only origin protocol, origin switches with `deploy_target` | **Perpetual** free tier: 1TB egress/mo, 10M requests/mo (made permanent in 2021). Also carries AWS Shield Standard automatically, no cost. |
| ECR (private) | One repo, one image, tagged by commit SHA, **scan-on-push enabled**, used by both compute targets | 500MB storage free for new accounts' first 12 months only; negligible cost after (image is <80MB) |
| Lambda + API Gateway HTTP API | Default compute target. Explicit (non-default-unlimited) throttle configured per ADR-0006. | Lambda: **perpetual** free tier (1M req + 400K GB-s/mo). API Gateway: 1M req/mo free for 12 months only, then ~$1/M — trivial at this project's traffic |
| ECS Fargate + ALB | On-demand validation target | **No free tier for either**, ever — see §2/§3 for why this is acceptable |
| SSM Parameter Store | `SecureString` params for `ORIGIN_VERIFY_SECRET`, `SESSION_SIGNING_SECRET` | Standard-tier parameters are free |
| S3 + DynamoDB (Terraform backend) | State bucket (versioned, encrypted) + lock table — separate from the app's DynamoDB table | Free tier covers this trivially at this state-file size (ADR-0005) |

See `docs/SECURITY.md` for the full rationale behind every security-driven item
above (scan-on-push, HTTPS-only, explicit throttling, SSM secrets).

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
- Neither role's DynamoDB permissions are ever a wildcard resource (`*`) — always
  the exact table ARN.

### §2.1 Secrets & container supply chain

- `ORIGIN_VERIFY_SECRET` (ADR-0004) and `SESSION_SIGNING_SECRET` (ADR-0007) are
  Terraform-generated, stored in SSM Parameter Store as `SecureString`, and
  injected as environment variables into both the Lambda function config and the
  ECS task definition — never written to a `.tfvars` file, never committed. Both
  execution roles/task roles need `ssm:GetParameter` scoped to exactly these two
  parameter ARNs.
- The `Dockerfile` runs the app as a **non-root user** and the base image is
  pinned **by digest**, not a floating tag (`node:20-alpine` drifts; a digest
  doesn't) — supply-chain hygiene independent of which compute target runs it.
- The Lambda Web Adapter binary is copied from AWS's own published public ECR
  image per their documented multi-stage build pattern — not downloaded from an
  arbitrary GitHub release URL.

## §3. CI/CD Flow

Two workflows, sharing one build step (build once, tag by commit SHA, push to ECR
once — never build a target-specific image).

**GitHub Actions authenticates via OIDC**, no long-lived AWS keys (`CLAUDE.md`
gate G1). The IAM role's trust policy condition is scoped to this exact repo,
and to `main` specifically for the deploy role:
`token.actions.githubusercontent.com:sub` = `repo:jdeleon3/Projects.Retro2DPlatformer:ref:refs/heads/main`
— never a wildcard `sub` (`repo:*` or an unscoped `repo:jdeleon3/Projects.Retro2DPlatformer:*`
would let any branch, including a PR from a fork if this repo ever accepts
external PRs, assume the deploy role).

**CloudWatch Logs retention is set explicitly** (e.g. 30 days) on both the
Lambda function's log group and the ECS task's log group — Terraform's default
for an `aws_cloudwatch_log_group` with no `retention_in_days` set is "never
expire," which both costs more over time and retains data with no defined
reason to.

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
- Both API Gateway and the ALB have their own public endpoint independent of
  CloudFront — see ADR-0004 for why this matters and how it's closed (a
  shared-secret header enforced in `server.js`, not a networking control, since
  API Gateway isn't a VPC resource a security group could restrict).

## §6. State Backend

Remote state per `docs/adr/0005-terraform-remote-state.md`: an S3 bucket
(versioned, default encryption enabled) plus a DynamoDB lock table, both
provisioned once as a bootstrap step before the rest of `infra/` runs (they
can't be created by the same Terraform configuration that depends on them
existing). Kept separate from the app's own `RetroGameScores` table.

## §7. Related Documents

- `docs/adr/0002-dual-compute-targets.md` — why dual-path over picking one.
- `docs/adr/0001-iac-tool.md` — why Terraform.
- `docs/adr/0004-cloudfront-origin-bypass-protection.md`,
  `docs/adr/0005-terraform-remote-state.md`,
  `docs/adr/0006-abuse-rate-limiting.md` — the security-driven infra decisions
  behind §2.1, §3, and §6 above.
- `docs/SECURITY.md` — consolidated security design and accepted risks.
- `docs/HLD.md` §6 — full repo layout including `infra/modules/`.
