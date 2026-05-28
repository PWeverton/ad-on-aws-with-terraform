variable "aws_region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "us-east-2"
}

variable "name_prefix" {
  description = "Prefix applied to resource names and tags"
  type        = string
  default     = "demo"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet hosting the DC"
  type        = string
  default     = "10.0.1.0/24"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.medium"
}

variable "rdp_allowed_cidrs" {
  description = "CIDR blocks"
  type        = list(string)
}

variable "bucket_name" {
  description = "s3 bucket name"
  type        = string
}

variable "domain_name" {
  description = "FQDN for the AD forest root (e.g. corp.example.local)"
  type        = string
  default     = "corp.example.local"
}

variable "dsrm_password" {
  description = "DSRM password. Stored as an SSM SecureString and fetched by the instance at boot."
  type        = string
  sensitive   = true
}

variable "test_user_password" {
  description = "Password for the AD test user. Stored as an SSM SecureString."
  type        = string
  sensitive   = true
}
