data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_instance" "app" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.app_instance_type
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.app.id]
  associate_public_ip_address = true
  key_name                    = var.key_name

  user_data = templatefile("${path.module}/user_data.sh.tpl", {
    repo_url       = var.repo_url
    repo_branch    = var.repo_branch
    db_writer_host = aws_db_instance.primary.address
    db_reader_host = aws_db_instance.replica.address
    db_name        = var.db_name
    db_user        = var.db_username
    db_password    = var.db_password
    dd_api_key     = var.dd_api_key
    dd_site        = var.dd_site
    dd_env         = var.dd_env
  })
  user_data_replace_on_change = true

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  tags = { Name = "${var.name_prefix}-app" }
}
