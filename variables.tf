variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "ap-south-1"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDRs for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDRs for private subnets"
  type        = list(string)
  default     = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]
}

variable "prefect_secret_arn" {
  description = "ARN of the AWS Secrets Manager secret containing Prefect API key"
  type        = string
  default     = "arn:aws:secretsmanager:ap-south-1:879381269644:secret:PrefectECSWorkerAPIKey-hmHruq"
}

variable "cluster_name" {
  description = "ECS cluster name"
  type        = string
  default     = "prefect-cluster"
}

variable "work_pool_name" {
  description = "Prefect work pool name"
  type        = string
  default     = "ECS-POOL"
}
