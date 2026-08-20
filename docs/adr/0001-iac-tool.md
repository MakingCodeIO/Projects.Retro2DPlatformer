# ADR-0001: IaC tool — Terraform

## Status
Accepted

## Context
The original design sketch listed `main.tf / cdk.ts` as interchangeable — needed to
pick exactly one before scaffolding `infra/`.

## Decision
Terraform (HCL).

## Rationale
- Most commonly required IaC skill across DevOps job postings — the highest
  transfer value for a learning project whose explicit purpose is skill-building.
- Cloud-agnostic syntax and mental model, vs. CDK which teaches AWS- and
  language-specific abstractions on top of CloudFormation.
- Largest body of third-party learning material and example modules to compare
  against while building this project's own modules.

## Rejected alternatives
- **AWS CDK (TypeScript)** — would match a TS-flavored client stack, but ties the
  IaC skill learned to CDK's abstraction layer specifically rather than raw
  resource/module composition.
- **AWS CDK (Python)** — same tradeoff as TS CDK; rejected for the same reason,
  language match to `tools/` wasn't worth the narrower transferable skill.

## Consequences
`infra/` is HCL throughout, organized as `modules/shared`, `modules/compute-lambda`,
`modules/compute-fargate` per `docs/INFRASTRUCTURE.md` §2. No CDK or CloudFormation
should be introduced without a new ADR superseding this one.
