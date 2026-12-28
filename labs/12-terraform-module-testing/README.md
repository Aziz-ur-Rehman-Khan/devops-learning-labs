# Lab 12: Terraform module with tests

A reusable AWS module for a hardened web server VM, with input validation, secure defaults and a test suite that runs in seconds without AWS credentials. The example deploys the books API using the cloud-init user data from lab 13.

## The idea in one minute

**Infrastructure as code** means servers, networks and permissions are described in files, reviewed in pull requests and applied by a tool, instead of clicked together in a console. A **module** packages a pattern (here: "a secure web VM") so every team gets the same safe defaults.

Modules are code, so they need tests. Since Terraform 1.6, `terraform test` runs assertions against a plan. With a **mocked provider** (Terraform 1.7+), the tests need no cloud account, cost nothing and run on every pull request.

## What's in here

| Concept | Where | Why it matters |
|---------|-------|----------------|
| Input validation | `variables.tf` | Bad names, invalid CIDRs and expensive instance types fail at plan time with a clear message |
| No SSH, SSM instead | IAM role + `AmazonSSMManagedInstanceCore` | No port 22, no key pairs to lose; sessions are logged |
| IMDSv2 required | `metadata_options` | Blocks the SSRF-to-credentials attack used in the Capital One breach |
| Encrypted gp3 root volume | `root_block_device` | Encryption at rest by default |
| AMI from SSM parameter | `data "aws_ssm_parameter"` | Always the latest Ubuntu 24.04, correct architecture for Graviton or x86 |
| Least-privilege egress | `aws_vpc_security_group_egress_rule` | Only HTTPS out, not "all traffic anywhere" |
| `for_each` over `setproduct` | ingress rules | One rule per CIDR and port, each with a description |
| Unit tests | `tests/*.tftest.hcl` | 7 tests: secure defaults, port rules, architecture choice, and 3 rejected inputs |
| Linting and policy | `.tflint.hcl`, Checkov in lab 09 | Catches deprecated syntax, invalid instance types and insecure settings |

## Try it

```bash
terraform init -backend=false
terraform test          # 7 passed, 0 failed (no AWS credentials needed)
tflint --init && tflint

# Real deployment (needs AWS credentials and an existing VPC/subnet)
cd examples/web-server
terraform init
terraform plan -var vpc_id=vpc-... -var subnet_id=subnet-...
```

## Things I learned

- `expect_failures` tests are as valuable as the happy path: they prove the guard rails actually stop bad input.
- `ignore_changes = [ami]` stops every plan from wanting to replace the server whenever Canonical publishes a new image; instance refreshes become a deliberate change.
- Mock providers made module tests fast enough to run on every commit, which is when people actually look at them.
