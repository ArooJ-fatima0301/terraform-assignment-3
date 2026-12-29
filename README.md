# Assignment No. 3 — Terraform Practice

**Course:** DevOps  
**Student:** Arooj Fatima

This Terraform project provisions an Amazon EC2 instance, an Amazon RDS MySQL instance and an Amazon S3 bucket, together with their network and security configuration.

## Resources

| Service | Configuration |
| --- | --- |
| EC2 | Amazon Linux 2023, t3.micro, encrypted 8 GiB gp3 root volume |
| RDS | MySQL 8.4, db.t3.micro, single-AZ, encrypted 20 GiB gp3 storage |
| S3 | Unique bucket name, public access blocked, SSE-S3 encryption |
| Networking | Dedicated VPC, 2 private subnets in separate Availability Zones, dedicated security groups and RDS subnet group |

The database accepts MySQL traffic only from the EC2 security group. This is an isolated resource-provisioning demo; neither instance has public access, and there is no SSH, NAT gateway or Internet gateway. RDS creates and manages the master password in AWS Secrets Manager; the password is not part of source code.

## Prerequisites

- Terraform >= 1.12 installed
- AWS CLI with an authenticated AWS profile or temporary lab credentials
- AWS account permissions for EC2/VPC, RDS, S3, AWS Secrets Manager, SSM public parameters and needed service-linked roles
- Git and VS Code (HashiCorp Terraform extension recommended)

Open this folder in VS Code and use the integrated terminal. Verify your AWS session without publishing any credential:

```powershell
aws sts get-caller-identity
terraform version
terraform init
terraform fmt -check
terraform validate
terraform plan -out=assignment.tfplan
```

Review the plan and estimated costs before proceeding. The default region is `us-east-1`; use `-var="aws_region=YOUR_REGION"` on the plan if your lab requires a different region. The saved plan records that region.

```powershell
terraform apply assignment.tfplan
terraform output
terraform state list
```

## Assignment evidence

After the real apply succeeds, capture these screenshots before destroying resources:

1. VS Code with `main.tf` and the successful apply summary.
2. Terminal with `terraform output`.
3. AWS EC2 console: named instance in Running state.
4. AWS RDS console: named MySQL database in Available state.
5. AWS S3 console: generated bucket in the bucket list.
6. GitHub public repository and its complete URL.

Never publish Terraform state, plan files, AWS credentials, sensitive outputs or unredacted account information. Keep the screenshots in the private submission unless required otherwise.

## Cleanup

This configuration can incur EC2, EBS, RDS, S3 and Secrets Manager costs. Do not assume that micro instances are free for your AWS account. Delete the practice infrastructure after capturing evidence:

```powershell
terraform destroy
terraform state list
```

Pass the same region variable to destroy if you used a non-default region. Confirm the destroy plan only for this assignment's own resources. The bucket must be empty before it can be deleted. This demo deliberately skips the final RDS snapshot; do not use it for important data.

## Verification

The public GitHub URL and real deployment screenshots will be added only after GitHub publication and an authorized AWS deployment. This source alone is not evidence of a successful apply.

## Offline checks

```powershell
terraform fmt -check -recursive
terraform validate
terraform test
```

The included Terraform test uses a mocked AWS provider and performs a plan-only configuration check; it does not create real AWS resources. The preparation environment allowed provider installation but blocked the local provider RPC socket, so schema validation and the mock test still need to run in the deployment environment.
