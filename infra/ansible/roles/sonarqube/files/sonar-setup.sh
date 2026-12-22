#!/usr/bin/env bash
# Idempotent SonarQube setup through its web API. Secrets stay in /opt/sonarqube (root only).
set -euo pipefail
URL=http://localhost:9000
DIR=/opt/sonarqube
for i in $(seq 1 90); do
  [ "$(curl -s $URL/api/system/status | jq -r .status 2>/dev/null)" = "UP" ] && break
  sleep 5
done
[ "$(curl -s $URL/api/system/status | jq -r .status)" = "UP" ] || { echo "SonarQube did not start"; exit 1; }

if [ ! -s $DIR/admin-password ]; then
  PW="Sq$(openssl rand -hex 10)A1!"
  curl -sf -u admin:admin -X POST "$URL/api/users/change_password" \
    --data-urlencode login=admin --data-urlencode previousPassword=admin --data-urlencode "password=$PW"
  umask 077; echo "$PW" > $DIR/admin-password
  echo changed password
fi
PW="$(cat $DIR/admin-password)"

# Anyone may view project results (read-only), so screenshots need no login
curl -sf -u "admin:$PW" -X POST "$URL/api/settings/set" -d key=sonar.forceAuthentication -d value=false

if [ ! -s $DIR/jenkins-token ]; then
  curl -s -u "admin:$PW" -X POST "$URL/api/user_tokens/revoke" -d name=jenkins >/dev/null || true
  TOKEN="$(curl -sf -u "admin:$PW" -X POST "$URL/api/user_tokens/generate" -d name=jenkins | jq -r .token)"
  [ -n "$TOKEN" ] && [ "$TOKEN" != null ] || { echo "token failed"; exit 1; }
  umask 077; echo "$TOKEN" > $DIR/jenkins-token
  echo changed token
fi
echo ok
