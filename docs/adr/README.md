# Architecture Decision Records

Read before proposing anything that reintroduces an approach already rejected here.
Each ADR records not just the decision but *why the alternatives lost* — that's the
part worth re-reading before suggesting one of them again.

| ADR | Decision |
|---|---|
| [0001](0001-iac-tool.md) | IaC tool: Terraform |
| [0002](0002-dual-compute-targets.md) | Dual compute targets: Lambda (default) + ECS Fargate (on-demand validation) |
| [0003](0003-dynamodb-composite-sort-key.md) | DynamoDB leaderboard sort key must be composite, not a bare score |
| [0004](0004-cloudfront-origin-bypass-protection.md) | Origin-bypass protection: shared-secret header, enforced in `server.js` |
| [0005](0005-terraform-remote-state.md) | Terraform state: S3 + DynamoDB lock, encrypted, not local |
| [0006](0006-abuse-rate-limiting.md) | Abuse/rate-limiting: free-tier only (API GW throttle + app-level limiter) |
| [0007](0007-score-integrity-session-token.md) | Score integrity: lightweight signed session token |

See also `docs/SECURITY.md` for the consolidated security design these last
four ADRs (0004–0007) came out of.
