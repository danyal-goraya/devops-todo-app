#!/usr/bin/env bash
# Run in CloudShell: bash infra/ssh.sh ci|app|monitoring [command]
set -euo pipefail
cd "$(dirname "$0")/terraform"
export PATH="$HOME/bin:$PATH" TF_DATA_DIR=/tmp/tfdata
IP="$(terraform output -json servers | jq -r ".${1:?ci, app or monitoring}")"
shift
exec ssh -o StrictHostKeyChecking=no -o LogLevel=ERROR "ubuntu@$IP" "$@"
