#!/usr/bin/env bash
# Run in CloudShell: shows the web addresses and the admin passwords (kept on the servers).
set -euo pipefail
cd "$(dirname "$0")/terraform"
export PATH="$HOME/bin:$PATH" TF_DATA_DIR=/tmp/tfdata
terraform output urls
S() { ssh -o StrictHostKeyChecking=no -o LogLevel=ERROR "ubuntu@$(terraform output -json servers | jq -r ".$1")" "$2"; }
echo "Jenkins admin password:   $(S ci 'sudo cat /opt/jenkins/admin-password')"
echo "SonarQube admin password: $(S ci 'sudo cat /opt/sonarqube/admin-password')"
echo "Grafana admin password:   $(S monitoring 'cat /opt/monitoring/grafana-admin-password')"
