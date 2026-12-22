#!/usr/bin/env bash
# Module 2: builds the images and runs the three tiers with Docker Compose on port 8080.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ ! -f .env ]; then
  sed "s/^MONGO_PASSWORD=.*/MONGO_PASSWORD=$(openssl rand -hex 12)/" .env.example > .env
  echo "Created .env with a random database password"
fi
docker compose up -d --build --wait
docker compose ps
echo "App: http://$(curl -s https://checkip.amazonaws.com):8080"
