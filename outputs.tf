output "instance_id" {
  description = "ID of the Windows Server EC2 instance"
  value       = aws_instance.windows.id
}

output "instance_public_ip" {
  description = "Public IP address for RDP connections"
  value       = aws_instance.windows.public_ip
}

output "instance_public_dns" {
  description = "Public DNS name of the instance"
  value       = aws_instance.windows.public_dns
}

output "security_group_id" {
  description = "ID of the RDP security group"
  value       = aws_security_group.rdp.id
}

output "s3_bucket_name" {
  description = "Name of the created S3 bucket"
  value       = aws_s3_bucket.this.id
}

output "s3_bucket_arn" {
  description = "ARN of the created S3 bucket"
  value       = aws_s3_bucket.this.arn
}

output "domain_name" {
  description = "FQDN the instance will promote itself into"
  value       = var.domain_name
}
