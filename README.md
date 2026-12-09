# AWS VPC & Least-Privilege IAM as Code (Terraform + LocalStack)

An Infrastructure as Code (IaC) cloud security lab deploying a segmented AWS VPC, chained stateful Security Groups, a hardened S3 storage bucket, and least-privilege IAM roles—tested locally at $0 cost using Docker and LocalStack.

## Architecture

```text
[Public Internet]
       │  HTTPS (443) ONLY
       ▼
┌────────────────────────────── VPC (10.0.0.0/16) ──────────────────────────────┐
│                                                                               │
│  [Internet Gateway]                                                           │
│          │                                                                    │
│  ┌───────▼──── Public DMZ Subnet (10.0.1.0/24) ────────┐                      │
│  │  Security Group: web-dmz-sg                         │                      │
│  │  • Inbound:  TCP 443 from 0.0.0.0/0                 │                      │
│  │  • Outbound: TCP 5432 ONLY -> private-db-sg         │                      │
│  └──────────────────────────┬──────────────────────────┘                      │
│                             │  PostgreSQL (5432) via SG Chaining              │
│  ┌──────────────────────────▼──────────────────────────┐                      │
│  │           Private Internal Subnet (10.0.2.0/24)     │  (No IGW Route)      │
│  │  Security Group: private-db-sg                      │                      │
│  │  • Inbound:  TCP 5432 ONLY <- web-dmz-sg            │                      │
│  │  • Outbound: None (stateful return traffic only)    │                      │
│  └─────────────────────────────────────────────────────┘                      │
└───────────────────────────────────────────────────────────────────────────────┘

┌─────────────────── Data & Identity Controls (AWS S3 + IAM) ───────────────────┐
│  • S3 Bucket: secure-lab-app-data-bucket                                      │
│    └─ Public Access Block (All 4 enabled) + AES256 Encryption + Versioning    │
│  • IAM Role 1: app-s3-access-role (List/Get/Put on single bucket; NO Delete)  │
│  • IAM Role 2: security-auditor-role (Read-only EC2/S3/IAM metadata; NO data) │
└───────────────────────────────────────────────────────────────────────────────┘
```

## Security Controls Implemented
- **VPC Network Segmentation:** Separated `public-dmz-subnet` (`10.0.1.0/24`, routed to an Internet Gateway) from `private-internal-subnet` (`10.0.2.0/24`, local VPC routing only, `map_public_ip_on_launch = false`).
- **Security Group Chaining:** Configured `private-db-sg` to accept TCP `5432` strictly from `web-dmz-sg` by Security Group ID rather than CIDR blocks, with zero outbound rules to block unauthorized data exfiltration.
- **Hardened S3 Storage:** Enforced all four S3 Public Access Block flags, default `AES256` server-side encryption at rest, and bucket versioning for overwrite/ransomware recovery.
- **Least-Privilege IAM Separation:**
  - `app-s3-access-role` restricts application access to a single S3 bucket ARN and explicitly omits `s3:DeleteObject`.
  - `security-auditor-role` allows read-only security posture inspection (`ec2:Describe*`, `s3:GetBucketPublicAccessBlock`, `iam:List*`) without permitting `s3:GetObject` access to file contents.

## Project Structure
- `docker-compose.yml` — Runs LocalStack (`4.14`) emulating EC2, S3, IAM, and STS on `localhost:4566`.
- `providers.tf` — Configures the HashiCorp AWS provider against the local endpoint.
- `network.tf` — Provisions the VPC, IGW, Public/Private Subnets, and Route Tables.
- `security_groups.tf` — Defines `web-dmz-sg`, `private-db-sg`, and standalone ingress/egress rules.
- `storage.tf` — Deploys the encrypted, versioned, non-public S3 bucket.
- `iam.tf` — Configures Trust Policies, Least-Privilege Policies, and Role Attachments.
- `outputs.tf` — Exposes generated VPC, Subnet, Security Group, S3, and IAM ARNs.

## Quick Start

```powershell
# 1. Start local AWS emulator
docker compose up -d

# 2. Initialize and deploy all 23 resources
terraform init
terraform plan
terraform apply

# 3. Verify via AWS CLI
$env:AWS_ACCESS_KEY_ID="test"
$env:AWS_SECRET_ACCESS_KEY="test"
$env:AWS_DEFAULT_REGION="us-east-1"

aws --endpoint-url=http://localhost:4566 ec2 describe-security-groups --filters "Name=group-name,Values=private-db-sg"
aws --endpoint-url=http://localhost:4566 s3api get-public-access-block --bucket secure-lab-app-data-bucket
aws --endpoint-url=http://localhost:4566 sts assume-role --role-arn arn:aws:iam::000000000000:role/security-auditor-role --role-session-name audit-test
```

## Verification Results
- **Terraform Deployment:** `terraform apply` cleanly deployed all 23 resources across networking, firewalls, storage, and IAM.
- **Database Firewall Isolation:** `ec2 describe-security-groups` confirmed `private-db-sg` has empty `IpRanges: []` and accepts port `5432` exclusively from `web-dmz-sg`.
- **S3 Compliance:** `get-public-access-block` returned all four public-block flags as `true`; `get-bucket-encryption` confirmed `AES256`.
- **IAM Trust Policy:** `sts assume-role` issued temporary credentials for `security-auditor-role`.

### Evidence
![Security Group Chaining Proof](screenshots/sg-chaining.png)
![S3 Lock and IAM AssumeRole Proof](screenshots/s3-iam-audit.png)