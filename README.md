# prefect-ecs-infra
# prefect-ecs-infra

Terraform project to provision AWS infrastructure for running Prefect workflows on ECS Fargate. Includes VPC with public/private subnets, ECS cluster, service discovery, IAM roles for secret access, ECS task and service definitions, and CloudWatch logging for full automation and monitoring of Prefect workers.

# Prefect Worker on Amazon ECS Fargate - Terraform Deployment

## Purpose of the Setup

This Terraform project automates the deployment of a Prefect worker on Amazon ECS using the Fargate launch type. The Prefect worker runs containerized workflows managed by Prefect Cloud, enabling scalable, serverless execution of data pipelines. The infrastructure includes a VPC with public and private subnets, NAT gateway, ECS cluster, IAM roles, and integration with AWS Secrets Manager for securely handling Prefect API credentials.

## Chosen IaC Tool and Rationale

**Terraform** was chosen as the Infrastructure as Code (IaC) tool due to its:

- Cloud-agnostic nature, supporting multiple cloud providers.
- Declarative, human-readable configuration language (HCL).
- Strong community and module ecosystem.
- Ability to manage the complete lifecycle of AWS resources consistently and repeatably.
- Ease of version control and collaboration for infrastructure management.

This choice enhances maintainability and flexibility in managing cloud infrastructure.

## Step-by-Step Deployment Instructions

1. **Prerequisites:**

   - Ensure [Terraform (>= 1.2.0)](https://www.terraform.io/downloads) and [AWS CLI](https://aws.amazon.com/cli/) are installed and configured.
   - AWS credentials with permissions to create ECS clusters, IAM roles, VPCs, and related resources.
   - Prefect Cloud account with an API key stored securely in AWS Secrets Manager.

2. **Clone the Repository:**

   - Download or clone this Terraform project.

3. **Configure Variables:**

   - Update `variables.tf` with your AWS region, CIDR blocks, and Secrets Manager ARN containing your Prefect API key.

4. **Initialize Terraform:**
   terraform init

5. **Create Terraform Execution Plan:**
   terraform plan > plan_output.txt

6. **Apply Terraform Plan to Deploy Resources:**
   terraform apply

## Verification Steps

1. **AWS Console:**

- Confirm the VPC, subnets, NAT gateway, and ECS cluster (`prefect-cluster`) exist.
- Verify the ECS service named `dev-worker` is running on Fargate.
- Check CloudWatch Logs for the `/ecs/prefect` log group to monitor task logs.

2. **Prefect Cloud:**

- Log into Prefect Cloud and verify the work pool named `ECS-POOL` is active.
- Optionally, deploy and run a test Prefect flow targeting this work pool to ensure successful execution.

## Resource Cleanup Instructions

To avoid ongoing charges, clean up resources when no longer needed:
-> terraform destroy

- Confirm by typing `yes` at the prompt.
- This will delete all AWS resources created by this Terraform project.
