# ADR-0005: Terraform remote state — S3 + DynamoDB lock table

## Status
Accepted

## Context
The original infra design never specified a state backend, implying local
state. Local state has no locking (concurrent applies can corrupt it), no
guaranteed encryption at rest, and is easy to lose. It also cannot hold secrets
safely (see `docs/adr/0004-cloudfront-origin-bypass-protection.md`'s consequence
that state will contain the origin-verify secret and the session-signing secret).

## Decision
Remote backend: an S3 bucket (versioned, default encryption enabled) for state
storage, plus a DynamoDB table for state locking — both provisioned once,
outside the `deploy_target`-conditional modules, alongside `modules/shared`.

## Rationale
- Standard, minimal-cost Terraform best practice — the state file for this
  project is a few KB; S3 storage and DynamoDB lock-table usage both stay well
  within their respective free tiers.
- Directly required by ADR-0004: state will contain secret values, so
  encryption-at-rest and access-restricted storage are load-bearing, not
  optional.
- Versioned bucket gives a recovery path if a bad apply corrupts state.

## Rejected alternatives
- **Local state** — original implicit default; rejected for the reasons in
  Context.
- **Terraform Cloud free tier** — viable alternative, but adds a second external
  system/account to manage for a project whose stated goal is AWS-specific
  learning; an S3+DynamoDB backend is itself a small additional demonstration of
  AWS resource provisioning, which local state or an external SaaS wouldn't be.

## Consequences
`infra/` needs a `backend.tf` (or equivalent) pointing at the S3 bucket/DynamoDB
table, provisioned via a small bootstrap step before the rest of `infra/` can
run (the backend resources can't be created by the same Terraform run that
depends on them existing — standard chicken-and-egg for remote state, solved by
provisioning the bucket/lock table first, either manually once or via a separate
minimal Terraform config with local state just for the bootstrap).
