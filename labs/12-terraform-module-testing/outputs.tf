output "instance_id" {
  description = "ID of the EC2 instance."
  value       = aws_instance.this.id
}

output "private_ip" {
  description = "Private IP address of the instance."
  value       = aws_instance.this.private_ip
}

output "security_group_id" {
  description = "Security group attached to the instance."
  value       = aws_security_group.this.id
}

output "ssm_session_command" {
  description = "Command to open a shell without SSH."
  value       = "aws ssm start-session --target ${aws_instance.this.id}"
}
