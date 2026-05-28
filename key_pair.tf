resource "tls_private_key" "windows" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "windows" {
  key_name   = "${var.name_prefix}-key"
  public_key = tls_private_key.windows.public_key_openssh
}

resource "local_sensitive_file" "windows_private_key" {
  content         = tls_private_key.windows.private_key_pem
  filename        = "${path.module}/${var.name_prefix}-key.pem"
  file_permission = "0400"
}
