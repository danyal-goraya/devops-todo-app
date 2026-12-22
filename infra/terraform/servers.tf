data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_key_pair" "deployer" {
  key_name   = "${var.project}-key"
  public_key = file(pathexpand(var.public_key_path))
}

locals {
  profiles = {
    ci  = aws_iam_instance_profile.ci.name
    app = aws_iam_instance_profile.app.name
  }
}

resource "aws_instance" "server" {
  for_each               = var.servers
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = each.value.type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.servers.id]
  key_name               = aws_key_pair.deployer.key_name
  iam_instance_profile   = lookup(local.profiles, each.key, null)

  root_block_device {
    volume_size = each.value.disk
    volume_type = "gp3"
    encrypted   = true
  }

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2 # lets containers use the server's IAM role
  }

  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "${var.project}-${each.key}" }
}

# Ansible inventory, written from the real addresses
resource "local_file" "inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0644"
  content         = <<-EOT
    [ci]
    ci ansible_host=${aws_instance.server["ci"].public_ip} private_ip=${aws_instance.server["ci"].private_ip}

    [app]
    app ansible_host=${aws_instance.server["app"].public_ip} private_ip=${aws_instance.server["app"].private_ip}

    [monitoring]
    monitoring ansible_host=${aws_instance.server["monitoring"].public_ip} private_ip=${aws_instance.server["monitoring"].private_ip}

    [all:vars]
    ansible_user=ubuntu
    aws_region=${var.region}
    registry=${split("/", aws_ecr_repository.images["todo-backend"].repository_url)[0]}
    repo_url=${var.repo_url}
  EOT
}
