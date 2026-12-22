#!/usr/bin/env bash
# Run once in AWS CloudShell: installs Terraform and Ansible in your home folder, makes an SSH key.
set -euo pipefail
mkdir -p "$HOME/bin"
if ! "$HOME/bin/terraform" version >/dev/null 2>&1; then
  V=1.17.3
  curl -sSfo /tmp/tf.zip "https://releases.hashicorp.com/terraform/$V/terraform_${V}_linux_amd64.zip"
  unzip -qo /tmp/tf.zip terraform -d "$HOME/bin" && rm /tmp/tf.zip
fi
if [ ! -x "$HOME/.venv-ansible/bin/ansible-playbook" ]; then
  PY=python3
  for p in python3.12 python3.11; do command -v $p >/dev/null && { PY=$p; break; }; done
  if [ "$PY" = python3 ] && sudo dnf install -y -q python3.11 >/dev/null 2>&1; then PY=python3.11; fi
  $PY -m venv "$HOME/.venv-ansible"
  "$HOME/.venv-ansible/bin/pip" install -q --upgrade pip
  "$HOME/.venv-ansible/bin/pip" install -q ansible-core
fi
[ -f "$HOME/.ssh/id_ed25519" ] || ssh-keygen -t ed25519 -N "" -f "$HOME/.ssh/id_ed25519" -q
grep -q 'HOME/bin' "$HOME/.bashrc" || echo 'export PATH="$HOME/bin:$HOME/.venv-ansible/bin:$PATH" TF_DATA_DIR=/tmp/tfdata' >> "$HOME/.bashrc"
"$HOME/bin/terraform" version | head -1
"$HOME/.venv-ansible/bin/ansible" --version | head -1
echo "Ready. Next: bash infra/up.sh"
