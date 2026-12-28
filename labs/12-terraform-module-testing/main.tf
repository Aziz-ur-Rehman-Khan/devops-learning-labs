locals {
  tags = merge({ Name = var.name, ManagedBy = "terraform", Module = "web-server" }, var.tags)
  arch = startswith(var.instance_type, "t4g") ? "arm64" : "amd64"

  # one ingress rule per (CIDR, port) pair
  ingress = {
    for pair in setproduct(var.allowed_http_cidrs, [80, 443]) :
    "${pair[0]}-${pair[1]}" => { cidr = pair[0], port = pair[1] }
  }
}

# Latest Ubuntu 24.04 AMI from Canonical's public SSM parameter: no hard-coded AMI IDs
data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/${local.arch}/hvm/ebs-gp3/ami-id"
}

resource "aws_security_group" "this" {
  name_prefix = "${var.name}-"
  description = "HTTP and HTTPS for ${var.name}; no SSH (use SSM Session Manager)"
  vpc_id      = var.vpc_id
  tags        = local.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  for_each = local.ingress

  security_group_id = aws_security_group.this.id
  cidr_ipv4         = each.value.cidr
  from_port         = each.value.port
  to_port           = each.value.port
  ip_protocol       = "tcp"
  description       = "Port ${each.value.port} from ${each.value.cidr}"
}

resource "aws_vpc_security_group_egress_rule" "https_out" {
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "HTTPS out for package updates and SSM"
}

# Instance role: SSM Session Manager replaces SSH keys and open port 22
resource "aws_iam_role" "this" {
  name_prefix = "${var.name}-"
  tags        = local.tags
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "this" {
  name_prefix = "${var.name}-"
  role        = aws_iam_role.this.name
}

resource "aws_instance" "this" {
  ami                         = data.aws_ssm_parameter.ubuntu.insecure_value
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.this.id]
  iam_instance_profile        = aws_iam_instance_profile.this.name
  user_data                   = var.user_data
  user_data_replace_on_change = true
  monitoring                  = true
  ebs_optimized               = true
  tags                        = local.tags

  # IMDSv2 only: blocks the SSRF-to-credentials attack used in the 2019 Capital One breach
  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    http_endpoint               = "enabled"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    encrypted             = true
    delete_on_termination = true
  }

  lifecycle {
    # The AMI parameter moves with every Ubuntu release; roll instances deliberately, not on every plan
    ignore_changes = [ami]
  }
}
