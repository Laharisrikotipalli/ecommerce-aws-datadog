# Optional: IAM role for the Datadog AWS integration (pulls RDS metrics from CloudWatch).
# Enable by setting datadog_external_id (from Datadog > Integrations > AWS > Add account).
locals {
  datadog_integration_enabled = var.datadog_external_id != ""
}

resource "aws_iam_role" "datadog" {
  count = local.datadog_integration_enabled ? 1 : 0
  name  = "${var.name_prefix}-datadog-integration"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { AWS = "arn:aws:iam::464622532012:root" }
      Condition = { StringEquals = { "sts:ExternalId" = var.datadog_external_id } }
    }]
  })
}

resource "aws_iam_role_policy" "datadog" {
  count = local.datadog_integration_enabled ? 1 : 0
  name  = "${var.name_prefix}-datadog-readonly"
  role  = aws_iam_role.datadog[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "cloudwatch:Get*",
        "cloudwatch:List*",
        "cloudwatch:Describe*",
        "ec2:Describe*",
        "rds:Describe*",
        "rds:List*",
        "tag:GetResources",
        "tag:GetTagKeys",
        "tag:GetTagValues"
      ]
      Resource = "*"
    }]
  })
}
