# Shipping FastAPI to AWS ECS Fargate with Terraform

> A short, opinionated walkthrough of the IaC pattern I use when a client says
> "we just need it running on AWS, not 12-factor poetry."

---

## What we're building

A single FastAPI service, containerized, sitting behind an Application Load
Balancer, talking to a managed Postgres. Every piece is described in Terraform
and every deploy is a `git push`.

```mermaid
flowchart LR
  Dev[Developer push] --> GH[GitHub Actions]
  GH -->|docker build & push| ECR[(ECR)]
  GH -->|terraform apply| TF[Terraform]
  TF --> VPC[VPC · 2 AZs]
  TF --> ALB[ALB :80]
  TF --> ECS[ECS Fargate service · desired_count=2]
  TF --> RDS[(RDS Postgres t4g.micro)]
  ALB --> ECS
  ECS --> RDS
  ECR --> ECS
```

## Why these choices

**Fargate over EC2.** No instance management, you pay per task-second. The
mental tax of "is the cluster healthy?" disappears.

**ALB over API Gateway.** This is a long-lived HTTP service, not a function
fleet. ALB is dumber, cheaper, and never surprises me with cold starts.

**RDS over self-hosted Postgres.** Backups, point-in-time recovery and minor
version upgrades aren't worth my time on a project of this size. The Terraform
module exposes the connection string as a sensitive output and threads it into
the task definition as an env var.

**OIDC for CI.** Long-lived `AWS_ACCESS_KEY_ID` secrets in GitHub are the worst
kind of footgun. With OIDC, GitHub mints a short-lived token, AWS swaps it for
a session via an IAM role, and nothing is ever stored.

## The Terraform layout

```
terraform/
├── main.tf            # provider + module wiring
├── variables.tf
├── outputs.tf
└── modules/
    ├── network/       # VPC, subnets, NAT, routes
    ├── data/          # RDS Postgres + SG
    └── compute/       # ECR, ALB, ECS cluster, service, IAM
```

Three modules, each one owning a clear concern. No deeply nested compositions,
no "platform team" abstractions. A junior dev should be able to open `compute`
and read it top-to-bottom in a coffee.

## Deploy flow, in one diagram

```mermaid
sequenceDiagram
  participant Dev
  participant GH as GitHub Actions
  participant ECR
  participant TF as Terraform
  participant ECS
  Dev->>GH: git push main
  GH->>ECR: docker build & push :sha7
  GH->>TF: terraform apply -var image_tag=:sha7
  TF->>ECS: register new task definition + update service
  ECS-->>GH: rolling deploy (50%/200%)
  GH-->>Dev: green check ✓ (~2 min)
```

## Where the IP lives

In a real engagement the production version of this repo includes:

- A second Terraform module for observability (CloudWatch alarms, X-Ray traces).
- A custom autoscaling policy tied to ALB request count + p95 latency.
- A small admission policy that blocks `terraform apply` if the plan touches
  RDS without an approval from the maintainer.

These are deliberately not in the public boilerplate. The structure is identical
— they slot in as additional modules without touching the existing ones.

## Want this on your AWS account?

If you're sitting on a working app but don't want to spend the next two weeks
yak-shaving an ECS deploy, that's exactly the kind of work I do.
**hello@alextod.com**.
