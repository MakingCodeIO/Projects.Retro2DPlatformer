# Always-created resources shared by both compute targets: DynamoDB table,
# ECR repo, CloudFront distribution, ACM cert, base IAM. See
# docs/INFRASTRUCTURE.md §1-2.
# Stub only; Phase 0 scaffolding, no real resources yet.

# TODO(Phase 3 — DevOps): aws_dynamodb_table "scores" — RetroGameScores, pk/sk per
#   docs/DETAILED_DESIGN.md §4, encryption at rest (default AWS-managed key)
# TODO(Phase 3 — DevOps): aws_ecr_repository — scan-on-push enabled (docs/SECURITY.md §2)
# TODO(Phase 3 — DevOps): aws_cloudfront_distribution — HTTPS-only viewer + origin
#   protocol policy, origin switches with deploy_target
# TODO(Phase 3 — DevOps): aws_acm_certificate
# TODO(Phase 3 — DevOps): SSM SecureString params — ORIGIN_VERIFY_SECRET,
#   SESSION_SIGNING_SECRET, Terraform-generated (e.g. random_password), never
#   hand-entered (CLAUDE.md gate G6, docs/adr/0004, docs/adr/0007)
# TODO(Phase 3 — DevOps): base IAM shared across compute targets
