#!/usr/bin/env bash
# Run in AWS CloudShell: creates everything with Terraform, then sets up the servers with Ansible.
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/bin:$HOME/.venv-ansible/bin:$PATH" TF_DATA_DIR=/tmp/tfdata TF_IN_AUTOMATION=1 PYTHONWARNINGS=ignore
MYIP="$(curl -s https://checkip.amazonaws.com)/32"
echo "CloudShell address: $MYIP"
cd terraform
terraform init -input=false
terraform apply -input=false -auto-approve -var "ssh_cidr=$MYIP"
cd ../ansible
ansible-playbook site.yml
cd ../terraform
terraform output urls
