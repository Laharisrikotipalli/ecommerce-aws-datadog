resource "aws_db_subnet_group" "main" {
  name       = "${var.name_prefix}-db-subnets"
  subnet_ids = aws_subnet.private[*].id

  tags = { Name = "${var.name_prefix}-db-subnets" }
}

# Primary (writes)
resource "aws_db_instance" "primary" {
  identifier = "${var.name_prefix}-primary"

  engine         = "postgres"
  engine_version = var.db_engine_version
  instance_class = var.db_instance_class

  allocated_storage = var.db_allocated_storage
  storage_type      = "gp3"

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  multi_az               = false
  publicly_accessible    = false
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]

  # Required for read replicas
  backup_retention_period = 1
  skip_final_snapshot     = true
  apply_immediately       = true
  deletion_protection     = false

  tags = { Name = "${var.name_prefix}-primary", Role = "primary" }
}

# Read replica (reads)
resource "aws_db_instance" "replica" {
  identifier          = "${var.name_prefix}-replica"
  replicate_source_db = aws_db_instance.primary.identifier
  instance_class      = var.db_instance_class

  multi_az               = false
  publicly_accessible    = false
  vpc_security_group_ids = [aws_security_group.rds.id]

  skip_final_snapshot = true
  apply_immediately   = true

  tags = { Name = "${var.name_prefix}-replica", Role = "replica" }
}
