#!/usr/bin/env bash
# Run in CloudShell: deletes every AWS resource this project made.
set -euo pipefail
cd "$(dirname "$0")/terraform"
export PATH="$HOME/bin:$PATH" TF_DATA_DIR=/tmp/tfdata
terraform init -input=false >/dev/null
terraform destroy -input=false -auto-approve -var "ssh_cidr=$(curl -s https://checkip.amazonaws.com)/32"
