# Multi-stage Alpine image, used by both compute targets (Lambda + Fargate).
# See docs/INFRASTRUCTURE.md §2, §2.1.
# Stub only; Phase 0 scaffolding, no real build yet.
#
# Build order (DevOps track, local-only until Phase 3):

# TODO(Phase 2 — DevOps, local): FROM node:20-alpine@sha256:<pin>
# TODO(Phase 2 — DevOps, local): non-root USER
# TODO(Phase 2 — DevOps, local): COPY server/ + public/
# TODO(Phase 2 — DevOps, local): EXPOSE 3000, CMD ["node", "server.js"]
#   Validated with local `docker build` + `docker run` only — no ECR/AWS
#   involved yet, no Terraform apply.
# TODO(Phase 3 — DevOps): COPY --from=public.ecr.aws/awsguru/aws-lambda-adapter:<ver>
#   /lambda-adapter /opt/extensions/lambda-adapter — only needed once the
#   Lambda compute target (infra/modules/compute-lambda) sets the adapter as
#   the function handler. Unused by the Fargate target's CMD either way.
