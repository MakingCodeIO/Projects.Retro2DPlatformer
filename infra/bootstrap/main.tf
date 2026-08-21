# One-time bootstrap, applied manually by the AWS account owner — never by
# CI, since both resources below are exactly what CI needs to already exist
# before it can authenticate or run any other Terraform. Deliberately uses
# local state itself — chicken-and-egg, per
# docs/adr/0005-terraform-remote-state.md.
#
# Ownership: this directory is the one part of infra/ that is NOT
# GitHub-Actions-driven. It requires real AWS account credentials, so it's
# owned by whoever holds the AWS account (see STATUS.md roadmap Phase 3) —
# not the same "DevOps owns GitHub Actions" split that applies to the rest
# of infra/ and .github/workflows/.
#
# Stub only; Phase 0 scaffolding, no real resources yet.

terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  # Intentionally local state — see file header.
}

provider "aws" {
  region = "us-east-1" # TODO(Phase 3 — Account owner): confirm region against docs/INFRASTRUCTURE.md
}

# TODO(Phase 3 — Account owner): aws_s3_bucket (versioned, default encryption
#   enabled) for Terraform state
# TODO(Phase 3 — Account owner): aws_dynamodb_table for state locking —
#   separate from the app's RetroGameScores table
# TODO(Phase 3 — Account owner): aws_iam_openid_connect_provider for
#   token.actions.githubusercontent.com (CLAUDE.md gate G1 — OIDC, no
#   long-lived AWS keys in repo secrets)
# TODO(Phase 3 — Account owner): aws_iam_role "deploy" — trust policy `sub`
#   scoped to exactly repo:jdeleon3/Projects.Retro2DPlatformer:ref:refs/heads/main,
#   never a wildcard (CLAUDE.md gate G5, docs/INFRASTRUCTURE.md §3). Permission
#   policy needs everything modules/shared + modules/compute-lambda provision
#   (dynamodb, ecr, lambda, apigatewayv2, cloudfront, acm, ssm:GetParameter/
#   PutParameter scoped to the two secret ARNs, iam:PassRole for the Lambda
#   exec role) — least-privilege, no `*` resource.
# TODO(Phase 5 — Account owner): extend or add a second role/trust condition
#   for validate-fargate.yml's workflow_dispatch trigger — OPEN QUESTION:
#   confirm whether workflow_dispatch's `sub` claim is reliably `ref:refs/heads/main`
#   (safe to reuse the Phase 3 deploy role) or can carry other refs (needs its
#   own scoped role). Resolve before writing modules/compute-fargate's
#   permission policy.
