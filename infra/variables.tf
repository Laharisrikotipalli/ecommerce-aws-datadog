variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "name_prefix" {
  type    = string
  default = "ecommerce"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.1.0/24"]
}

# RDS needs a subnet group spanning at least two AZs
variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "app_port" {
  type    = number
  default = 8080
}

variable "allowed_cidr" {
  description = "CIDR allowed to reach the API"
  type        = string
  default     = "0.0.0.0/0"
}

variable "ssh_cidr" {
  description = "Optional CIDR for SSH (empty disables SSH)"
  type        = string
  default     = ""
}

variable "key_name" {
  type    = string
  default = null
}

variable "app_instance_type" {
  type    = string
  default = "t3.micro"
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "db_engine_version" {
  type    = string
  default = "16"
}

variable "db_allocated_storage" {
  type    = number
  default = 20
}

variable "db_name" {
  type    = string
  default = "ecommerce"
}

variable "db_username" {
  type    = string
  default = "ecommerce_admin"
}

variable "db_password" {
  description = "Set via TF_VAR_db_password (alphanumeric only)"
  type        = string
  sensitive   = true
}

variable "repo_url" {
  description = "Public git URL of this repository (cloned by the EC2 instance)"
  type        = string
}

variable "repo_branch" {
  type    = string
  default = "main"
}

variable "dd_api_key" {
  description = "Set via TF_VAR_dd_api_key"
  type        = string
  sensitive   = true
}

variable "dd_site" {
  type    = string
  default = "datadoghq.com"
}

variable "dd_env" {
  type    = string
  default = "production"
}

variable "datadog_external_id" {
  description = "External ID from the Datadog AWS integration tile. Empty = skip creating the IAM role."
  type        = string
  default     = ""
}
