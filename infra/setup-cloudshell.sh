#!/usr/bin/env bash
# Installs Terraform and Ansible in AWS CloudShell and creates the SSH key for the servers.
set -euo pipefail

version=1.17.3
file="terraform_${version}_linux_amd64.zip"
mkdir -p ~/.local/bin

if ! ~/.local/bin/terraform version 2> /dev/null | grep "v$version" > /dev/null; then
  tmp=$(mktemp -d)
  pushd "$tmp" > /dev/null
  curl -fsSO "https://releases.hashicorp.com/terraform/$version/$file"
  curl -fsS "https://releases.hashicorp.com/terraform/$version/terraform_${version}_SHA256SUMS" |
    grep " $file\$" | sha256sum --check --quiet
  unzip -qo "$file" terraform -d ~/.local/bin
  popd > /dev/null
  rm -rf "$tmp"
fi

python3 -m pip install --quiet --user ansible-core
[ -f ~/.ssh/student-records ] || ssh-keygen -q -t ed25519 -N "" -C student-records -f ~/.ssh/student-records

~/.local/bin/terraform version | head -1
~/.local/bin/ansible --version | head -1
