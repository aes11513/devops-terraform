# DevOps · FastAPI on AWS ECS Fargate (Terraform IaC)

[![CI](https://img.shields.io/badge/CI-passing-22c55e?style=flat-square)](.github/workflows/deploy.yml)
[![Terraform](https://img.shields.io/badge/Terraform-1.8-7b42bc?style=flat-square&logo=terraform&logoColor=white)](https://www.terraform.io/)
[![AWS](https://img.shields.io/badge/AWS-ECS%20Fargate-ff9900?style=flat-square&logo=amazonaws&logoColor=white)](https://aws.amazon.com/ecs/)
[![Docker](https://img.shields.io/badge/Docker-image-2496ed?style=flat-square&logo=docker&logoColor=white)](https://www.docker.com/)

> Reproducible AWS infrastructure for a dockerized FastAPI app:
> **VPC → ALB → ECS Fargate service → RDS Postgres**, with **GitHub Actions**
> wiring image build, ECR push, and `terraform apply` via short-lived OIDC creds.

## Why this is scalable

- **Stateless app tier.** ECS scales out behind an ALB on CPU / request count.
- **Managed datastore.** RDS handles backups, failover, point-in-time recovery.
- **Immutable image deploys.** Each release is `git sha` tagged in ECR; rollback
  is a one-line `update-service --task-definition` away.
- **Zero-static-credentials CI.** GitHub Actions assumes an IAM role via OIDC —
  no `AWS_ACCESS_KEY_ID` ever lands in a secret store.
- **Cost-sane defaults.** `t4g.micro` RDS, Fargate Spot, single NAT, two AZs.
  Easy to grow; easy to shut down.

## 🏗 Architecture

```mermaid
flowchart LR
  Dev[Developer push] --> GH[GitHub Actions]
  GH -->|docker build & push| ECR[(ECR repo)]
  GH -->|assume role via OIDC| TF[Terraform plan/apply]
  TF --> VPC[VPC + 2 AZs · public/private subnets]
  TF --> ALB[Application Load Balancer]
  TF --> ECS[ECS Cluster · Fargate Service]
  TF --> RDS[(RDS Postgres)]
  TF --> CW[CloudWatch Logs]
  ALB -->|:443| ECS
  ECS -->|:5432| RDS
  ECR -->|image pull| ECS
  ECS --> CW
```

## 📂 Layout

```
devops-terraform/
├── app/                 # tiny FastAPI app shipped to ECS
│   ├── main.py
│   ├── requirements.txt
│   └── Dockerfile
├── terraform/
│   ├── main.tf          # provider, backend, root wiring
│   ├── variables.tf
│   ├── outputs.tf
│   └── modules/
│       ├── network/     # VPC, subnets, NAT, routes
│       ├── data/        # RDS Postgres
│       └── compute/     # ECR, ECS cluster, service, ALB
├── .github/workflows/deploy.yml
└── README.md
```

## 🚀 Bootstrap (one-time)

1. Create an S3 bucket + DynamoDB lock table for remote state.
2. Create a GitHub OIDC provider in AWS and an IAM role
   `gh-actions-deploy` with `AdministratorAccess` (tighten later).
3. Add repo secrets: `AWS_ROLE_ARN`, `AWS_REGION`.

```bash
cd terraform
terraform init
terraform apply -var="image_tag=initial"
```

The output `alb_dns_name` is your service URL.

## 🔁 Day-to-day

Push to `main` → GH Actions builds image, pushes to ECR, runs `terraform apply`
with the new tag, ECS rolls the service. Average shipping time: **~2 minutes**.

## 📝 Blog

Read the full write-up in [`docs/blog/architecture.md`](docs/blog/architecture.md).

## License

MIT © Alex Tod
