#!/usr/bin/env bash
# Module 3 demo on the app server: scaling, self-healing, persistent volume.
# Usage: demo.sh scale | crash | delete | volume | reset
set -euo pipefail
k() { kubectl -n todo-app "$@"; }
case "${1:-}" in
  scale)  k scale deployment/backend --replicas=5; k rollout status deployment/backend; k get pods -l app=backend -o wide ;;
  crash)  POD=$(k get pod -l app=backend -o jsonpath='{.items[0].metadata.name}')
          echo "Killing the process inside $POD"; k exec "$POD" -- sh -c 'kill 1'; sleep 15
          k get pods -l app=backend ;;
  delete) POD=$(k get pod -l app=backend -o jsonpath='{.items[0].metadata.name}')
          k delete pod "$POD" --wait=false; sleep 3; k get pods -l app=backend ;;
  volume) echo "Todos before:"; curl -s localhost:30080/api; echo
          k delete pod -l app=mongo; k rollout status deployment/mongo --timeout=180s
          sleep 10; k rollout status deployment/backend; echo "Todos after the database pod was replaced:"; curl -s localhost:30080/api; echo
          k get pvc ;;
  reset)  k scale deployment/backend --replicas=2; k rollout status deployment/backend; k get pods ;;
  *) echo "Usage: $0 scale|crash|delete|volume|reset"; exit 1 ;;
esac
