# Unit tests: plan-only against a mocked AWS provider, so they run in CI with no credentials and no cost.
mock_provider "aws" {
  mock_data "aws_ssm_parameter" {
    defaults = {
      insecure_value = "ami-0123456789abcdef0"
    }
  }
}

variables {
  name               = "books-api"
  vpc_id             = "vpc-12345678"
  subnet_id          = "subnet-12345678"
  allowed_http_cidrs = ["10.0.0.0/16"]
}

run "secure_defaults" {
  command = plan

  assert {
    condition     = aws_instance.this.metadata_options[0].http_tokens == "required"
    error_message = "IMDSv2 must be required."
  }

  assert {
    condition     = aws_instance.this.root_block_device[0].encrypted
    error_message = "The root volume must be encrypted."
  }

  assert {
    condition     = aws_instance.this.instance_type == "t4g.small"
    error_message = "Default instance type should be t4g.small."
  }

  assert {
    condition     = data.aws_ssm_parameter.ubuntu.name == "/aws/service/canonical/ubuntu/server/24.04/stable/current/arm64/hvm/ebs-gp3/ami-id"
    error_message = "A Graviton instance must use the arm64 AMI."
  }
}

run "ingress_only_on_web_ports" {
  command = plan

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.http) == 2
    error_message = "Expected one rule each for ports 80 and 443."
  }

  assert {
    condition     = alltrue([for r in aws_vpc_security_group_ingress_rule.http : contains([80, 443], r.from_port)])
    error_message = "Only ports 80 and 443 may be opened."
  }
}

run "no_ingress_by_default" {
  command = plan

  variables {
    allowed_http_cidrs = []
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.http) == 0
    error_message = "With no CIDRs, nothing should be reachable."
  }
}

run "amd64_ami_for_x86_types" {
  command = plan

  variables {
    instance_type = "t3.small"
  }

  assert {
    condition     = strcontains(data.aws_ssm_parameter.ubuntu.name, "/amd64/")
    error_message = "An x86 instance must use the amd64 AMI."
  }
}
