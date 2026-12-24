#!/usr/bin/env bash
# Runs the backend unit tests in a container and writes the coverage file for SonarQube.
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p app/backend/coverage
docker run --rm --user "$(id -u):$(id -g)" --env HOME=/tmp \
  --volume "$PWD/app/backend:/app" --workdir /app \
  node:24-alpine sh -c "npm ci --no-fund --no-audit && npm test"
