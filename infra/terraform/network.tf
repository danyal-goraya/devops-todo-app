resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "${var.project}-vpc" }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "${var.region}a"
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.project}-public-subnet" }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.project}-igw" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }
  tags = { Name = "${var.project}-public-rt" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "servers" {
  name        = "${var.project}-sg"
  description = "Web pages open, SSH from CloudShell only, all traffic between project servers"
  vpc_id      = aws_vpc.main.id
  tags        = { Name = "${var.project}-sg" }
}

locals {
  web_ports = {
    "Jenkins / app on Docker Compose" = 8080
    "SonarQube"                       = 9000
    "App on Kubernetes"               = 30080
    "Grafana"                         = 3000
    "Prometheus"                      = 9090
    "Alertmanager"                    = 9093
  }
}

resource "aws_vpc_security_group_ingress_rule" "web" {
  for_each          = local.web_ports
  security_group_id = aws_security_group.servers.id
  description       = each.key
  ip_protocol       = "tcp"
  from_port         = each.value
  to_port           = each.value
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.servers.id
  description       = "SSH from CloudShell"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.ssh_cidr
}

resource "aws_vpc_security_group_ingress_rule" "internal" {
  security_group_id            = aws_security_group.servers.id
  description                  = "Project servers talk to each other (metrics, deploys)"
  ip_protocol                  = "-1"
  referenced_security_group_id = aws_security_group.servers.id
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.servers.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}
