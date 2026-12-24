data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_key_pair" "ansible" {
  key_name   = var.project
  public_key = file(pathexpand(var.public_key_path))
}

resource "aws_instance" "server" {
  for_each      = var.servers
  ami           = data.aws_ssm_parameter.ubuntu.insecure_value
  instance_type = each.value.instance_type
  subnet_id     = aws_subnet.public.id

  # Visitors must reach the app, so a public address is needed. The security groups decide who gets in.
  associate_public_ip_address = true # NOSONAR

  vpc_security_group_ids = [aws_security_group.server[each.key].id]
  key_name               = aws_key_pair.ansible.key_name
  iam_instance_profile   = try(aws_iam_instance_profile.server[each.key].name, null)
  tags                   = { Name = "${var.project}-${each.key}" }

  root_block_device {
    volume_type = "gp3"
    volume_size = each.value.disk_gb
    encrypted   = true
  }

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2 # lets containers use the server's role
  }

  lifecycle {
    ignore_changes = [ami] # a newer Ubuntu image must not replace a running server
  }

  depends_on = [aws_internet_gateway.main]
}

resource "local_file" "inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0600"
  content = templatefile("${path.module}/inventory.tftpl", {
    servers  = aws_instance.server
    registry = split("/", aws_ecr_repository.images["student-records-backend"].repository_url)[0]
  })
}
