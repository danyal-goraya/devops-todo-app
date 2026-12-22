output "servers" {
  value = { for k, s in aws_instance.server : k => s.public_ip }
}

output "urls" {
  value = {
    jenkins            = "http://${aws_instance.server["ci"].public_ip}:8080"
    sonarqube          = "http://${aws_instance.server["ci"].public_ip}:9000"
    app_docker_compose = "http://${aws_instance.server["app"].public_ip}:8080"
    app_kubernetes     = "http://${aws_instance.server["app"].public_ip}:30080"
    grafana            = "http://${aws_instance.server["monitoring"].public_ip}:3000"
    prometheus         = "http://${aws_instance.server["monitoring"].public_ip}:9090"
    alertmanager       = "http://${aws_instance.server["monitoring"].public_ip}:9093"
  }
}

output "ecr_repositories" {
  value = { for k, r in aws_ecr_repository.images : k => r.repository_url }
}
