# ECS Fargate + ALB — on-demand, manually validated compute target.
# See docs/INFRASTRUCTURE.md §2-3,§5, docs/adr/0002-dual-compute-targets.md.
# Stub only; Phase 0 scaffolding, no real resources yet.

# TODO(Phase 5 — DevOps): aws_ecs_cluster / aws_ecs_service / aws_ecs_task_definition
# TODO(Phase 5 — DevOps): aws_iam_role "task_execution" — ECR pull + CloudWatch Logs
#   (used by the ECS agent, not the app)
# TODO(Phase 5 — DevOps): aws_iam_role "task" — dynamodb:Query/PutItem scoped to the
#   exact table ARN (used by the running app) — kept distinct from the
#   execution role, never conflated (docs/INFRASTRUCTURE.md §2)
# TODO(Phase 5 — DevOps): ssm:GetParameter scoped to exactly the two secret parameter ARNs
# TODO(Phase 5 — DevOps): aws_lb (ALB) + aws_lb_target_group + health check on port 3000
# TODO(Phase 5 — DevOps): public subnet + restrictive security group (inbound only from
#   ALB's security group) — no NAT Gateway (docs/INFRASTRUCTURE.md §5)
# TODO(Phase 5 — DevOps): aws_cloudwatch_log_group with explicit retention_in_days
