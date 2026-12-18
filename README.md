# Highly Available 3-Tier Web Application on AWS

A production-style web application deployed with **AWS CloudFormation** (Infrastructure as Code).
It runs on EC2 instances spread across **two Availability Zones** behind an **Application Load Balancer**,
scales automatically with an **Auto Scaling Group**, and stores data in **Amazon RDS (MySQL)**.

## Architecture

![Architecture diagram](docs/architecture.png)

| Tier | Services | Placement |
|------|----------|-----------|
| Presentation | Application Load Balancer | Public subnets (2 AZs) |
| Application | EC2 (Amazon Linux 2023, Apache + PHP) in an Auto Scaling Group | Private subnets (2 AZs) |
| Data | Amazon RDS MySQL, encrypted, optional Multi-AZ | Private subnets (2 AZs) |

## Key design decisions

- **High availability**: instances run in two AZs; the ALB only routes to healthy targets (`/health.html`) and the ASG replaces failed instances (`HealthCheckType: ELB`).
- **Scalability**: target-tracking policy keeps average CPU around **50%**, scaling between 2 and 4 instances.
- **Security (least privilege)**:
  - Only the ALB is reachable from the internet. EC2 accepts traffic **only from the ALB security group**; RDS accepts port 3306 **only from the EC2 security group**.
  - EC2 and RDS live in **private subnets** with no public IPs.
  - The DB password is generated and stored in **AWS Secrets Manager** (`ManageMasterUserPassword`). It is never written in code; instances read it at boot with an IAM role that can access *only that secret*.
  - No SSH keys: administration goes through **SSM Session Manager**. IMDSv2 is enforced.
  - RDS storage is encrypted at rest.
- **Cost awareness**: one NAT Gateway (instead of one per AZ), small instance sizes, and Multi-AZ RDS as an opt-in parameter.

## Repository structure

```
.
├── template.yaml                  # CloudFormation template (whole infrastructure)
├── scripts/
│   ├── deploy.sh                  # Create / update the stack
│   ├── test-load-balancing.sh     # Show requests spread across instances
│   └── cleanup.sh                 # Delete everything
└── docs/
    └── architecture.png           # Architecture diagram
```

## Deploy

Prerequisites: an AWS account, the AWS CLI v2 configured (`aws configure`) with permission to create the resources above.

```bash
chmod +x scripts/*.sh
./scripts/deploy.sh aws-ha-webapp us-east-1
```

Deployment takes about **15 minutes** (RDS is the slowest). The `WebsiteURL` output is the address of the app.

Full high-availability mode (standby DB in a second AZ, extra cost):

```bash
aws cloudformation deploy --stack-name aws-ha-webapp --template-file template.yaml \
  --capabilities CAPABILITY_IAM --parameter-overrides DBMultiAZ=true
```

You can also deploy from the console: **CloudFormation → Create stack → Upload a template file → `template.yaml`**, and tick the IAM acknowledgement.

## Test

1. Open `WebsiteURL`. The page shows the **instance ID**, its **Availability Zone**, and a **visit counter stored in RDS**.
2. Refresh several times, or run:
   ```bash
   ./scripts/test-load-balancing.sh http://<alb-dns-name> 20
   ```
   Requests are spread over instances in different AZs.
3. **Self-healing test**: terminate one instance in the EC2 console. The site stays up, and the ASG launches a replacement within a few minutes.
4. **Scaling test** (optional): connect to an instance with Session Manager and run `sudo dnf install -y stress-ng && stress-ng --cpu 2 --timeout 600`. The ASG adds instances when CPU stays above 50%.

## Clean up (important, to avoid charges)

```bash
./scripts/cleanup.sh aws-ha-webapp us-east-1
```

The NAT Gateway, ALB and RDS are billed per hour even when idle. Delete the stack as soon as you have finished testing.

## Possible improvements

- HTTPS on the ALB with an ACM certificate and a Route 53 domain
- One NAT Gateway per AZ for full outbound resilience
- AWS WAF in front of the ALB
- CloudWatch dashboard and SNS alarms
- CI/CD pipeline (GitHub Actions → CloudFormation)
