output "aws_region" {
  value = var.aws_region
}

output "vpc_id" {
  value = aws_vpc.main.id
}

output "app_public_ip" {
  value = aws_instance.app.public_ip
}

output "app_url" {
  value = "http://${aws_instance.app.public_ip}:${var.app_port}"
}

output "rds_primary_identifier" {
  value = aws_db_instance.primary.identifier
}

output "rds_replica_identifier" {
  value = aws_db_instance.replica.identifier
}

output "rds_primary_endpoint" {
  value = aws_db_instance.primary.address
}

output "rds_replica_endpoint" {
  value = aws_db_instance.replica.address
}

output "datadog_integration_role_arn" {
  value = local.datadog_integration_enabled ? aws_iam_role.datadog[0].arn : ""
}
