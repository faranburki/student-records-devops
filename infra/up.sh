#!/usr/bin/env bash
# Creates or updates everything: servers with Terraform, then software with Ansible.
# Usage: infra/up.sh [ADMIN_CIDR]
#   ADMIN_CIDR  who may open Jenkins, SonarQube, Grafana and Prometheus, such as 203.0.113.7/32.
#               It is remembered. Use 0.0.0.0/0 to open them to everyone for a demo.
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/.local/bin:$PATH"

saved=~/.student-records-admin-cidr
if [ $# -gt 0 ]; then echo "$1" > "$saved"; fi
[ -f "$saved" ] || { echo "First run: infra/up.sh YOUR_IP/32"; exit 1; }

TF_VAR_admin_cidr=$(cat "$saved")
TF_VAR_ssh_cidr="$(curl -fsS https://checkip.amazonaws.com)/32"
export TF_VAR_admin_cidr TF_VAR_ssh_cidr
export TF_DATA_DIR=/tmp/student-records-terraform # the AWS plugin is too big for the CloudShell home folder

terraform -chdir=terraform init -input=false
terraform -chdir=terraform apply -input=false -auto-approve
(cd ansible && ansible-playbook site.yml)
terraform -chdir=terraform output links
