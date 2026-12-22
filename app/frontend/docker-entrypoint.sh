#!/bin/sh
# Puts the backend address into the site config, then starts nginx in the foreground
set -e
envsubst '${BACKEND_URL}' < /etc/nginx/templates/default.conf.template > /tmp/default.conf
exec nginx -e /dev/stderr -g 'daemon off;'
