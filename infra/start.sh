#!/usr/bin/env bash
# Run in CloudShell: starts the stopped servers, then runs Terraform and Ansible again,
# because the public addresses change after a stop. Prints the new web addresses at the end.
set -euo pipefail
IDS="$(aws ec2 describe-instances --region us-east-1 --query 'Reservations[].Instances[].InstanceId' --output text \
  --filters Name=tag:Project,Values=todo-devops Name=instance-state-name,Values=stopped)"
if [ -n "$IDS" ]; then
  # shellcheck disable=SC2086
  aws ec2 start-instances --region us-east-1 --instance-ids $IDS --query 'StartingInstances[].[InstanceId,CurrentState.Name]' --output text
  # shellcheck disable=SC2086
  aws ec2 wait instance-status-ok --region us-east-1 --instance-ids $IDS
fi
exec bash "$(dirname "$0")/up.sh"
