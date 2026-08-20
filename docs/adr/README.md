# Architecture Decision Records

Read before proposing anything that reintroduces an approach already rejected here.
Each ADR records not just the decision but *why the alternatives lost* — that's the
part worth re-reading before suggesting one of them again.

| ADR | Decision |
|---|---|
| [0001](0001-iac-tool.md) | IaC tool: Terraform |
| [0002](0002-dual-compute-targets.md) | Dual compute targets: Lambda (default) + ECS Fargate (on-demand validation) |
| [0003](0003-dynamodb-composite-sort-key.md) | DynamoDB leaderboard sort key must be composite, not a bare score |
