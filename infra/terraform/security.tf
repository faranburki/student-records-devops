resource "aws_security_group" "server" {
  for_each    = var.servers
  name        = "${var.project}-${each.key}"
  description = "${var.project} ${each.key} server"
  vpc_id      = aws_vpc.main.id
  tags        = { Name = "${var.project}-${each.key}" }
}

locals {
  # Who may reach what from outside AWS.
  web_rules = {
    app_compose    = { server = "app", port = 8080, cidr = "0.0.0.0/0" }
    app_kubernetes = { server = "app", port = 30080, cidr = "0.0.0.0/0" }
    jenkins        = { server = "ci", port = 8080, cidr = var.admin_cidr }
    sonarqube      = { server = "ci", port = 9000, cidr = var.admin_cidr }
    grafana        = { server = "monitoring", port = 3000, cidr = var.admin_cidr }
    prometheus     = { server = "monitoring", port = 9090, cidr = var.admin_cidr }
    alertmanager   = { server = "monitoring", port = 9093, cidr = var.admin_cidr }
  }

  # Who may reach what between the servers.
  internal_rules = {
    deploy_over_ssh    = { from = "ci", to = "app", port = 22 }
    app_node_metrics   = { from = "monitoring", to = "app", port = 9100 }
    kubernetes_metrics = { from = "monitoring", to = "app", port = 6443 }
    app_check_compose  = { from = "monitoring", to = "app", port = 8080 }
    app_check          = { from = "monitoring", to = "app", port = 30080 }
    ci_node_metrics    = { from = "monitoring", to = "ci", port = 9100 }
    jenkins_check      = { from = "monitoring", to = "ci", port = 8080 }
    sonarqube_check    = { from = "monitoring", to = "ci", port = 9000 }
  }
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  for_each          = var.servers
  security_group_id = aws_security_group.server[each.key].id
  description       = "SSH for Ansible"
  cidr_ipv4         = var.ssh_cidr
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "web" {
  for_each          = local.web_rules
  security_group_id = aws_security_group.server[each.value.server].id
  description       = each.key
  cidr_ipv4         = each.value.cidr
  ip_protocol       = "tcp"
  from_port         = each.value.port
  to_port           = each.value.port
}

resource "aws_vpc_security_group_ingress_rule" "internal" {
  for_each                     = local.internal_rules
  security_group_id            = aws_security_group.server[each.value.to].id
  description                  = each.key
  referenced_security_group_id = aws_security_group.server[each.value.from].id
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
}

resource "aws_vpc_security_group_egress_rule" "all" {
  for_each          = var.servers
  security_group_id = aws_security_group.server[each.key].id
  description       = "Downloads and updates"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
