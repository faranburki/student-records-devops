#!/usr/bin/env bash
# Deletes every server, image and network this project created. This cannot be undone.
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/.local/bin:$PATH" TF_DATA_DIR=/tmp/student-records-terraform
export TF_VAR_admin_cidr=127.0.0.1/32 TF_VAR_ssh_cidr=127.0.0.1/32
terraform -chdir=terraform init -input=false
terraform -chdir=terraform destroy -input=false
