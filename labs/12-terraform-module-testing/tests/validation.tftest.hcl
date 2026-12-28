# Input validation tests: bad input must fail at plan time with a clear message.
mock_provider "aws" {}

variables {
  name      = "books-api"
  vpc_id    = "vpc-12345678"
  subnet_id = "subnet-12345678"
}

run "rejects_expensive_instance_types" {
  command = plan
  variables {
    instance_type = "m7i.24xlarge"
  }
  expect_failures = [var.instance_type]
}

run "rejects_invalid_cidr" {
  command = plan
  variables {
    allowed_http_cidrs = ["not-a-cidr"]
  }
  expect_failures = [var.allowed_http_cidrs]
}

run "rejects_bad_names" {
  command = plan
  variables {
    name = "Books_API"
  }
  expect_failures = [var.name]
}
