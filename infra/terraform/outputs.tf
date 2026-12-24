output "links" {
  value = {
    app_on_kubernetes     = "http://${aws_instance.server["app"].public_ip}:30080"
    app_on_docker_compose = "http://${aws_instance.server["app"].public_ip}:8080"
    jenkins               = "http://${aws_instance.server["ci"].public_ip}:8080"
    sonarqube             = "http://${aws_instance.server["ci"].public_ip}:9000"
    grafana               = "http://${aws_instance.server["monitoring"].public_ip}:3000"
    prometheus            = "http://${aws_instance.server["monitoring"].public_ip}:9090"
    alertmanager          = "http://${aws_instance.server["monitoring"].public_ip}:9093"
  }
}

output "instance_ids" {
  value = { for name, server in aws_instance.server : name => server.id }
}

output "ecr_repositories" {
  value = [for repo in aws_ecr_repository.images : repo.repository_url]
}
