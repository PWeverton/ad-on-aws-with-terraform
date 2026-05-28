data "aws_ami" "windows_2022" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["Windows_Server-2022-English-Full-Base-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "windows" {
  ami                    = data.aws_ami.windows_2022.id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.windows.key_name
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.rdp.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_bootstrap.name

  user_data = templatefile("${path.module}/scripts/user_data.ps1.tftpl", {
    bucket_name         = aws_s3_bucket.this.id
    region              = var.aws_region
    domain_name         = var.domain_name
    dsrm_param_name     = aws_ssm_parameter.dsrm_password.name
    testuser_param_name = aws_ssm_parameter.test_user_password.name
  })

  root_block_device {
    encrypted             = true
    volume_type           = "gp3"
    volume_size           = 50
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  depends_on = [
    aws_s3_object.bootstrap,
    aws_s3_object.post_promotion,
    aws_iam_role_policy.s3_read,
    aws_iam_role_policy.ssm_read,
    aws_ssm_parameter.dsrm_password,
    aws_ssm_parameter.test_user_password,
  ]

  tags = {
    Name = "${var.name_prefix}-win2022"
  }
}
