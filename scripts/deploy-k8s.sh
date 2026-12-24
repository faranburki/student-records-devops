#!/usr/bin/env bash
# Usage: deploy-k8s.sh REGISTRY IMAGE_TAG
# Runs on the app server. Applies the Kubernetes files and waits until the new version is live.
set -euo pipefail
cd "$(dirname "$0")/.."

export REGISTRY=$1 IMAGE_TAG=$2
region=$(cut -d. -f4 <<< "$REGISTRY")

# Passwords come from the .env file that Ansible created. They are never stored in Git.
set -a
# shellcheck source=/dev/null
source .env
set +a

kubectl apply -f k8s/00-namespace.yaml
docker run --rm amazon/aws-cli ecr get-login-password --region "$region" |
  kubectl -n student-records create secret docker-registry ecr-login \
    --docker-server="$REGISTRY" --docker-username=AWS --docker-password="$(cat)" \
    --dry-run=client -o yaml | kubectl apply -f -

# Only these names are filled in, so any other $ in the files is left alone.
names='$REGISTRY $IMAGE_TAG $DB_NAME $DB_USER $DB_PASSWORD $JWT_SECRET $ADMIN_USER $ADMIN_PASSWORD'
for file in k8s/*.yaml; do
  envsubst "$names" < "$file" | kubectl apply -f -
done

for name in postgres backend frontend; do
  kubectl -n student-records rollout status "deployment/$name" --timeout=240s
done
kubectl -n student-records get deployments,pods -o wide
