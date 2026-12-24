#!/usr/bin/env bash
# Starts a throwaway copy of the app from the built images and runs the UI tests on it.
# Used by both Jenkins and GitHub Actions. Fails if any test fails.
set -euo pipefail
cd "$(dirname "$0")/.."

export COMPOSE_PROJECT_NAME="ui-tests-${BUILD_NUMBER:-$$}"
DB_PASSWORD=$(openssl rand -hex 16)
JWT_SECRET=$(openssl rand -hex 32)
ADMIN_PASSWORD=$(openssl rand -hex 16)
export DB_NAME=students DB_USER=students ADMIN_USER=admin DB_PASSWORD JWT_SECRET ADMIN_PASSWORD

compose() { docker compose -f docker-compose.yml -f docker-compose.ci.yml "$@"; }
cleanup() {
  compose logs --no-color > reports/app-containers.log 2>&1 || true
  compose down --volumes --remove-orphans > /dev/null 2>&1 || true
}

mkdir -p reports
trap cleanup EXIT

run_suite() {
  local name=$1 image="student-records-tests-$1"
  docker build --quiet --tag "$image" "tests/$name" > /dev/null
  echo "--- $name tests"
  docker run --rm --network "${COMPOSE_PROJECT_NAME}_web" --shm-size 1g \
    --user "$(id -u):$(id -g)" --env HOME=/tmp \
    --env BASE_URL=http://frontend:8080 --env SELENIUM_URL=http://selenium:4444/wd/hub \
    --env ADMIN_USER --env ADMIN_PASSWORD \
    --volume "$PWD/reports:/reports" "$image"
}

compose up --detach --no-build --quiet-pull --wait --wait-timeout 180

status=0
run_suite playwright || status=1
run_suite pylenium || status=1
exit "$status"
