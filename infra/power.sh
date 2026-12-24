#!/usr/bin/env bash
# Usage: infra/power.sh stop | start
# Stops the servers to save credit, or starts them again. Data is kept.
set -euo pipefail
cd "$(dirname "$0")"

ids=$(aws ec2 describe-instances --region us-east-1 --output text \
  --filters Name=tag:Project,Values=student-records Name=instance-state-name,Values=running,stopped,stopping,pending \
  --query 'Reservations[].Instances[].InstanceId')

case "${1:-}" in
  stop)
    aws ec2 stop-instances --region us-east-1 --instance-ids $ids --output table \
      --query 'StoppingInstances[].[InstanceId,CurrentState.Name]'
    ;;
  start)
    # A server that is still shutting down cannot be started yet.
    aws ec2 wait instance-stopped --region us-east-1 --instance-ids $ids
    aws ec2 start-instances --region us-east-1 --instance-ids $ids --output table \
      --query 'StartingInstances[].[InstanceId,CurrentState.Name]'
    aws ec2 wait instance-status-ok --region us-east-1 --instance-ids $ids
    ./up.sh # the public addresses change after a stop, so update everything that uses them
    ;;
  *)
    echo "Usage: infra/power.sh stop | start"
    exit 1
    ;;
esac
