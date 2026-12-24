variable "project" {
  description = "Name used for every resource"
  type        = string
  default     = "student-records"
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "ssh_cidr" {
  description = "Address that may use SSH. scripts set this to the machine that runs Ansible."
  type        = string
}

variable "admin_cidr" {
  description = "Address that may open Jenkins, SonarQube, Prometheus, Alertmanager and Grafana"
  type        = string
}

variable "public_key_path" {
  type    = string
  default = "~/.ssh/student-records.pub"
}

variable "servers" {
  description = "The three servers. Monitoring has its own, so it keeps working if the pipeline fails."
  type = map(object({
    instance_type = string
    disk_gb       = number
  }))
  default = {
    app        = { instance_type = "c7i-flex.large", disk_gb = 25 }
    ci         = { instance_type = "m7i-flex.large", disk_gb = 30 }
    monitoring = { instance_type = "t3.small", disk_gb = 12 }
  }
}
