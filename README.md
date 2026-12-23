# Todo App: DevOps Semester Project

**Student:** Danyal Ahmad (FA23-BCS-075)

A 3-tier web application with a complete DevOps setup built around it. Everything runs on AWS
servers and is done with commands: no desktop apps.

| Tier | Technology | Container |
|---|---|---|
| Presentation | React, served by nginx | `todo-frontend` |
| Application | Node.js, Express (with Prometheus metrics) | `todo-backend` |
| Data | MongoDB 8 with a persistent volume | `mongo` |

The application code is based on Docker's
[awesome-compose](https://github.com/docker/awesome-compose/tree/master/react-express-mongodb) sample (CC0).

## Architecture

```mermaid
flowchart LR
  dev[Developer] -->|push / pull request| gh[GitHub]
  gh -->|every push and PR| gha[GitHub Actions<br/>build, Trivy, tests]
  cs[AWS CloudShell] -->|terraform apply| aws[(VPC, security group,<br/>IAM roles, ECR, 3 EC2)]
  cs -->|ansible-playbook| servers
  subgraph servers[AWS EC2 servers]
    subgraph ci[CI/CD server]
      jenkins[Jenkins] --> sonar[SonarQube]
      jenkins --> trivy[Trivy]
      jenkins --> pw[Playwright tests]
    end
    subgraph app[App server]
      compose[Docker Compose :8080]
      mk[Minikube :30080<br/>frontend x2, backend x2, mongo + PVC]
    end
    subgraph mon[Monitoring server]
      prom[Prometheus] --> graf[Grafana]
      prom --> am[Alertmanager]
    end
  end
  gh -->|polled every 2 min| jenkins
  jenkins -->|push images| ecr[(Amazon ECR)]
  jenkins -->|deploy over SSH| mk
  ecr -->|pull| mk
  prom -->|scrape| ci
  prom -->|scrape| app
```

## Modules

| # | Module | Where |
|---|---|---|
| 1 | Version control: `main`, `dev`, `feature/*` branches, pull requests | GitHub |
| 2 | Containers: Dockerfiles, Docker Compose, images in Amazon ECR, running on EC2 | `app/*/Dockerfile`, `docker-compose.yml` |
| 3 | Orchestration: Minikube with Deployments, Services, ConfigMap, Secret, PVC | `k8s/` |
| 4 | Automation: Terraform builds the cloud, Ansible sets up every server | `infra/terraform`, `infra/ansible` |
| 5 | CI/CD: Jenkins pipeline and GitHub Actions | `Jenkinsfile`, `.github/workflows/ci.yml`, `ci/jenkins` |
| 6 | Testing: Playwright UI tests; the pipeline stops if one fails | `tests/` |
| 7 | Monitoring: Prometheus, Grafana, Alertmanager on their own server | `monitoring/` |
| 8 | DevSecOps: SonarQube quality gate and Trivy image scan; build fails on critical issues | `Jenkinsfile` |

## Servers

| Server | Size | Runs |
|---|---|---|
| CI/CD | m7i-flex.large (2 CPU, 8 GB) | Jenkins, SonarQube, Trivy, Playwright |
| App | c7i-flex.large (2 CPU, 4 GB) | Docker Compose, Minikube, cAdvisor |
| Monitoring | t3.small (2 CPU, 2 GB) | Prometheus, Grafana, Alertmanager, Blackbox exporter |

Monitoring runs on its own server, so it keeps working if the pipeline fails.
Every server also runs node_exporter. No access keys are stored anywhere: the servers use IAM roles.

## Pipeline

```
Checkout → SonarQube (quality gate) → Build images → Trivy scan → Playwright UI tests → Push to ECR → Deploy to Kubernetes
```

## How to run it (in AWS CloudShell)

```bash
git clone https://github.com/danyal-goraya/devops-todo-app.git && cd devops-todo-app
bash infra/setup-cloudshell.sh   # installs Terraform and Ansible, makes an SSH key
bash infra/up.sh                 # terraform apply + ansible-playbook (about 20 minutes)
bash infra/info.sh               # web addresses and admin passwords
```

Module 2: Ansible deploys the app with Docker Compose on the app server (port 8080). To run it by hand: `bash infra/ssh.sh app`, then `cd devops-todo-app && bash scripts/compose-up.sh`.
Module 3 demo on the app server: `bash k8s/demo.sh scale|crash|delete|volume|reset`.

Between work sessions: `bash infra/stop.sh` stops the servers and `bash infra/start.sh` brings them back
(the public addresses change; the script prints the new ones).
Delete everything when finished: `bash infra/down.sh`.

## Secrets

No passwords are in this repository. Ansible makes random admin passwords on the servers, the database
password is a Kubernetes Secret made at the first deploy, and AWS access uses IAM roles.
