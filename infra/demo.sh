#!/usr/bin/env bash
# Shows Kubernetes at work on the live app server. Run it from AWS CloudShell.
# Usage: infra/demo.sh pods | scale | heal | data | outage | recover
set -euo pipefail
cd "$(dirname "$0")"

app_ip=$(grep -oP '^app-server ansible_host=\K\S+' ansible/inventory.ini)

on_server() {
  ssh -q -i ~/.ssh/student-records "ubuntu@$app_ip" sudo -iu deploy bash -s -- "$@" <<'SCRIPT'
set -euo pipefail
app=http://localhost:30080
k() { echo "\$ kubectl $*"; kubectl -n student-records "$@"; echo; }

# Logs in with the password on this server and calls the API.
api() {
  # shellcheck source=/dev/null
  . /opt/student-records/.env
  token=$(curl -fsS "$app/api/login" -H 'Content-Type: application/json' \
    -d "{\"username\":\"$ADMIN_USER\",\"password\":\"$ADMIN_PASSWORD\"}" | grep -oP '"token":"\K[^"]+')
  curl -sS -H "Authorization: Bearer $token" -H 'Content-Type: application/json' "$@"
}
list() { api "$app/api/students" | sed 's/},{/},\n {/g'; echo; }

case "${1:-}" in
  pods) k get deployments,pods -o wide ;;
  scale)
    k scale deployment/backend --replicas=5
    k rollout status deployment/backend
    k get pods -l app=backend
    ;;
  heal)
    k get pods -l app=backend
    pod=$(kubectl -n student-records get pods -l app=backend -o name | head -1)
    echo "Crash: stopping the program inside $pod"
    kubectl -n student-records exec "$pod" -- kill 1
    sleep 3
    k get pods -l app=backend
    victim=$(kubectl -n student-records get pods -l app=backend -o name | tail -1)
    k delete "$victim"
    kubectl -n student-records rollout status deployment/backend --timeout=120s > /dev/null
    k get pods -l app=backend
    ;;
  data)
    for student in '"FA23-BCS-057","name":"Faran Burki"' '"FA23-BSE-014","name":"Sana Tariq"' '"FA23-BAI-032","name":"Hamza Iqbal"'; do
      api "$app/api/students" -o /dev/null -d "{\"regNo\":$student,\"department\":\"Computer Science\",\"semester\":7}"
    done
    echo "Students before:"; list
    k delete pod -l app=postgres
    k rollout status deployment/postgres
    until curl -fsS -o /dev/null "$app/api/health"; do sleep 2; done 2> /dev/null
    echo "Students after the database pod was replaced:"; list
    k get pvc
    ;;
  outage)
    k scale deployment/frontend --replicas=0
    k get deployments
    curl -s -o /dev/null -m 5 -w 'App answers with HTTP status %{http_code}\n' "$app" || true
    ;;
  recover)
    k scale deployment/frontend --replicas=2
    k rollout status deployment/frontend
    k scale deployment/backend --replicas=2
    curl -s --retry 15 --retry-all-errors --retry-delay 1 -o /dev/null -w 'App answers with HTTP status %{http_code}\n' "$app"
    ;;
  *) echo "Usage: infra/demo.sh pods | scale | heal | data | outage | recover"; exit 1 ;;
esac
SCRIPT
}

on_server "$@"
