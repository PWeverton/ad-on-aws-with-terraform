data "aws_kms_alias" "ssm" {
  name = "alias/aws/ssm"
}

resource "aws_ssm_parameter" "dsrm_password" {
  name        = "/${var.name_prefix}/ad/dsrm-password"
  description = "Directory Services Restore Mode password for the AD forest"
  type        = "SecureString"
  value       = var.dsrm_password
}

resource "aws_ssm_parameter" "test_user_password" {
  name        = "/${var.name_prefix}/ad/test-user-password"
  description = "Password for the AD test user"
  type        = "SecureString"
  value       = var.test_user_password
}
