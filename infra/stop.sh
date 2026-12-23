#!/usr/bin/env bash
# Run in CloudShell: stops the three servers. Nothing is deleted; only the disks still cost money.
set -euo pipefail
IDS="$(aws ec2 describe-instances --region us-east-1 --query 'Reservations[].Instances[].InstanceId' --output text \
  --filters Name=tag:Project,Values=todo-devops Name=instance-state-name,Values=running,pending)"
[ -n "$IDS" ] || { echo "No running project servers"; exit 0; }
# shellcheck disable=SC2086
aws ec2 stop-instances --region us-east-1 --instance-ids $IDS --query 'StoppingInstances[].[InstanceId,CurrentState.Name]' --output text
# shellcheck disable=SC2086
aws ec2 wait instance-stopped --region us-east-1 --instance-ids $IDS
echo "All project servers are stopped. Start them again with: bash infra/start.sh"
