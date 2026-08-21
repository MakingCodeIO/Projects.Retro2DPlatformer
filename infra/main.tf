# Root module: instantiates modules/shared unconditionally, then exactly one
# of modules/compute-lambda / modules/compute-fargate based on deploy_target.
# See docs/INFRASTRUCTURE.md §2.
# Stub only; Phase 0 scaffolding, no real resources yet.
#
# Build order (DevOps track) — depends on infra/bootstrap being applied first
# (Phase 3, account owner) since backend + provider auth both point at
# bootstrap's output:

terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # TODO(Phase 3 — DevOps): backend "s3" { ... } pointing at infra/bootstrap's
  # state bucket + lock table (docs/adr/0005-terraform-remote-state.md).
}

variable "deploy_target" {
  description = "Which compute target to provision: \"lambda\" (default) or \"fargate\" (on-demand validation). See docs/adr/0002-dual-compute-targets.md."
  type        = string
  default     = "lambda"

  validation {
    condition     = contains(["lambda", "fargate"], var.deploy_target)
    error_message = "deploy_target must be \"lambda\" or \"fargate\"."
  }
}

provider "aws" {
  region = "us-east-1" # TODO(Phase 3 — DevOps): confirm region against docs/INFRASTRUCTURE.md
}

# TODO(Phase 3 — DevOps): module "shared" { source = "./modules/shared" }  — always created
# TODO(Phase 3 — DevOps): module "compute_lambda"  { source = "./modules/compute-lambda"  count = var.deploy_target == "lambda"  ? 1 : 0 }
# TODO(Phase 3 — DevOps): CloudFront origin wiring for the Lambda module output
# TODO(Phase 5 — DevOps): module "compute_fargate" { source = "./modules/compute-fargate" count = var.deploy_target == "fargate" ? 1 : 0 }
# TODO(Phase 5 — DevOps): CloudFront origin wiring for the Fargate module output
