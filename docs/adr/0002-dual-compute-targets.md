# ADR-0002: Dual compute targets — Lambda (default) + ECS Fargate (on-demand)

## Status
Accepted

## Context
The original design specified ECS Fargate + ALB as the sole compute target,
framed as "optimized for AWS Free Tier hosting." That framing doesn't hold:
neither Fargate nor ALB has any free tier, and running them 24/7 costs roughly
$26–30/month even at the smallest viable sizing (see `docs/INFRASTRUCTURE.md` §4).

Three options were considered for reconciling the cost-control goal with the
project's stated devops-learning goal:
1. Keep Fargate + ALB permanently, accept the real cost.
2. Replace it entirely with Lambda + API Gateway (genuinely near-$0).
3. Replace it entirely with a single EC2 instance (free for 12 months, ~$8/mo after).

None of these were fully satisfying: (1) breaks the cost-control goal that's in
the project's own title; (2) and (3) each drop real, commonly-required learning
surface — ECS task definitions, ALB target groups/health checks, and the IAM
task-role/task-execution-role split are all things a "DevOps learning project"
should cover.

## Decision
Run **both**, selected by a Terraform variable (`deploy_target = "lambda" |
"fargate"`) and a GitHub Actions repo variable/manual trigger:
- **Lambda + API Gateway HTTP API** is the default, always-on target — what `main`
  deploys to on every merge.
- **ECS Fargate + ALB** is a validated, on-demand target — deployed via manual
  `workflow_dispatch`, smoke-tested, then torn down (with an automatic nightly
  safety net in case teardown is skipped).

Both run the **same container image**, made possible by the
[AWS Lambda Web Adapter](https://github.com/awslabs/aws-lambda-web-adapter), so
there is exactly one build artifact and one application codebase — not a fork.
Mechanism detail: `docs/INFRASTRUCTURE.md` §2–3.

## Rationale
- Cost stays near the original "Free Tier" intent (~$0-1/month steady-state,
  cents per occasional Fargate validation run) — see `docs/INFRASTRUCTURE.md` §4.
- No learning surface is dropped: ECS/ALB/task-role patterns are still built and
  exercised, just not paid for continuously.
- Forces genuinely useful comparative learning that a single-target project
  wouldn't: two IAM role shapes, two ingress models (API Gateway integration vs
  ALB target group health checks), Terraform module composition driven by a
  variable, and CI/CD with a manual approval gate instead of only push-to-deploy.
- The portable-container pattern (Lambda Web Adapter) is itself a relevant,
  under-demonstrated skill.

## Rejected alternatives
See Context above — single-target Fargate, single-target Lambda, and
single-target EC2 were each rejected for dropping either the cost goal or
learning surface area that dual-path preserves.

## Risks and mitigations
- **Portfolio risk — reads as indecision.** Mitigated by this ADR itself: the repo
  should make the "why two paths" reasoning visible (link this ADR from the repo's
  README/HLD), not just present two Terraform modules with no explanation.
- **Forgotten Fargate teardown running up cost.** Mitigated by the nightly
  safety-net workflow described in `docs/INFRASTRUCTURE.md` §3, independent of
  whether the validation workflow's own teardown step ran.
- **Two IAM shapes to maintain.** Accepted deliberately — see Rationale; this is
  treated as learning value, not incidental complexity to minimize.

## Consequences
`infra/` must contain `modules/compute-lambda` and `modules/compute-fargate` as
described in `docs/INFRASTRUCTURE.md` §2, never a single merged compute module.
`server/` must never contain any code that branches on which compute target it's
running under — that boundary lives entirely in the container entrypoint/adapter,
per `docs/DETAILED_DESIGN.md` §6.
