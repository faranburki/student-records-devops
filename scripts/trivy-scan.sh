#!/usr/bin/env bash
# Usage: trivy-scan.sh IMAGE REPORT_NAME
# Saves a report of all HIGH and CRITICAL vulnerabilities, then fails on fixable CRITICAL ones.
set -euo pipefail
cd "$(dirname "$0")/.."

image=$1
report="trivy-$2.txt"
mkdir -p reports

trivy() {
  docker run --rm \
    --volume /var/run/docker.sock:/var/run/docker.sock \
    --volume trivy-cache:/root/.cache/trivy \
    aquasec/trivy:0.77.0 image --quiet --scanners vuln "$@" "$image"
}

trivy --severity HIGH,CRITICAL > "reports/$report"
cat "reports/$report"

echo "--- Checking $image for CRITICAL vulnerabilities that have a fix"
trivy --severity CRITICAL --ignore-unfixed --exit-code 1
