# Lambda + API Gateway HTTP API — default, always-on compute target.
# See docs/INFRASTRUCTURE.md §2-3, docs/adr/0002-dual-compute-targets.md.
# Stub only; Phase 0 scaffolding, no real resources yet.

# TODO(Phase 3 — DevOps): aws_lambda_function — image-based, Lambda Web Adapter binary
#   set as handler, explicit throttle config (docs/adr/0006)
# TODO(Phase 3 — DevOps): aws_iam_role — single execution role: dynamodb:Query/PutItem
#   scoped to the exact table ARN (never "*"), plus AWSLambdaBasicExecutionRole
#   equivalent for CloudWatch Logs
# TODO(Phase 3 — DevOps): ssm:GetParameter scoped to exactly the two secret parameter ARNs
# TODO(Phase 3 — DevOps): aws_apigatewayv2_api (HTTP API) + integration + stage
# TODO(Phase 3 — DevOps): aws_cloudwatch_log_group with explicit retention_in_days
