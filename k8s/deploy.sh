#!/usr/bin/env bash
# Runs on the app server (Jenkins calls it over SSH). Usage: deploy.sh REGISTRY TAG
set -euo pipefail
REGISTRY="$1"; TAG="$2"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}"
cd "$(dirname "$0")"

# After the servers were stopped and started, Jenkins can be ready before Minikube is: wait up to 10 minutes.
# The answer must be "ok" from the minikube cluster: without a cluster, kubectl asks localhost:8080,
# where the Docker Compose copy of the app answers with a web page.
cluster_ready() { [ "$(kubectl --context minikube get --raw /readyz 2>/dev/null)" = "ok" ]; }
for i in $(seq 1 60); do
  cluster_ready && break
  echo "Waiting for the Kubernetes API ($i)"; sleep 10
done
cluster_ready || { echo "Minikube is not running"; exit 1; }

kubectl apply -f 00-namespace.yaml

# Database password: made once, kept in a Kubernetes Secret, never in Git
if ! kubectl -n todo-app get secret mongo-secret >/dev/null 2>&1; then
  PW="$(openssl rand -hex 16)"
  kubectl -n todo-app create secret generic mongo-secret \
    --from-literal=MONGO_INITDB_ROOT_USERNAME=todoadmin \
    --from-literal=MONGO_INITDB_ROOT_PASSWORD="$PW" \
    --from-literal=MONGODB_URI="mongodb://todoadmin:$PW@mongo:27017/TodoApp?authSource=admin"
fi

# Login for pulling from ECR (the server's IAM role allows read-only access)
kubectl -n todo-app create secret docker-registry ecr-creds \
  --docker-server="$REGISTRY" --docker-username=AWS \
  --docker-password="$(aws ecr get-login-password)" \
  --dry-run=client -o yaml | kubectl apply -f -

for f in 10-configmap.yaml 20-mongo.yaml 30-backend.yaml 40-frontend.yaml; do
  sed -e "s#IMAGE_REGISTRY#$REGISTRY#g" -e "s#IMAGE_TAG#$TAG#g" "$f" | kubectl apply -f -
done

for d in mongo backend frontend; do
  kubectl -n todo-app rollout status "deployment/$d" --timeout=300s
done
kubectl -n todo-app get pods,svc,pvc -o wide
