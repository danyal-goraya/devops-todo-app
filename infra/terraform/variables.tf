variable "region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "todo-devops"
}

variable "ssh_cidr" {
  description = "Only this address may use SSH (the CloudShell address, set by infra/up.sh)"
  type        = string
  validation {
    condition     = can(cidrhost(var.ssh_cidr, 0)) && var.ssh_cidr != "0.0.0.0/0"
    error_message = "Use a single address such as 203.0.113.7/32."
  }
}

variable "public_key_path" {
  type    = string
  default = "~/.ssh/id_ed25519.pub"
}

variable "repo_url" {
  type    = string
  default = "https://github.com/danyal-goraya/devops-todo-app.git"
}

# One server per job. These sizes are covered by the AWS free plan credits.
variable "servers" {
  type = map(object({ type = string, disk = number }))
  default = {
    ci         = { type = "m7i-flex.large", disk = 40 } # Jenkins, SonarQube, Trivy, tests: 2 CPU, 8 GB
    app        = { type = "c7i-flex.large", disk = 30 } # Docker Compose and Minikube: 2 CPU, 4 GB
    monitoring = { type = "t3.small", disk = 20 }       # Prometheus, Grafana: 2 CPU, 2 GB
  }
}
