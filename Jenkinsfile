// CI/CD pipeline: runs on the CI server for every new commit on main (Jenkins checks GitHub every 2 minutes).
// REGISTRY, APP_HOST, AWS_REGION and SONAR_HOST_URL come from the Jenkins server's environment (set by Ansible).
pipeline {
  agent any

  options {
    timestamps()
    disableConcurrentBuilds()
    buildDiscarder(logRotator(numToKeepStr: '20'))
    timeout(time: 40, unit: 'MINUTES')
  }

  environment {
    IMAGE_TAG            = "${env.BUILD_NUMBER}"
    COMPOSE_PROJECT_NAME = "ci-${env.BUILD_NUMBER}"
    APP_PORT             = '8081'
    MONGO_USER           = 'citest'
    MONGO_PASSWORD       = 'citest-only-password'
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
        sh 'git log -1 --pretty="Commit %h by %an: %s"'
      }
    }

    stage('SonarQube Analysis') {
      steps {
        withCredentials([string(credentialsId: 'sonar-token', variable: 'SONAR_TOKEN')]) {
          // Fails the build if the SonarQube quality gate fails
          sh '''
            docker run --rm --network host \
              -e SONAR_HOST_URL="$SONAR_HOST_URL" -e SONAR_TOKEN \
              -v "$WORKSPACE:/usr/src" \
              sonarsource/sonar-scanner-cli:latest \
              -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=300
          '''
        }
      }
    }

    stage('Build Images') {
      steps {
        sh 'docker compose build'
        sh 'docker images "$REGISTRY/*" --format "{{.Repository}}:{{.Tag}}  {{.Size}}" | grep ":$IMAGE_TAG " || true'
      }
    }

    stage('Trivy Image Scan') {
      steps {
        sh '''
          mkdir -p reports
          for img in todo-frontend todo-backend; do
            echo "===== Trivy: $img ====="
            # Full report of HIGH and CRITICAL issues
            docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivy-cache:/root/.cache \
              aquasec/trivy:0.76.2 image --scanners vuln --severity HIGH,CRITICAL --no-progress \
              "$REGISTRY/$img:$IMAGE_TAG" | tee "reports/trivy-$img.txt"
            # Gate: stop the pipeline on any CRITICAL issue that has a fix
            docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivy-cache:/root/.cache \
              aquasec/trivy:0.76.2 image --scanners vuln --severity CRITICAL --ignore-unfixed \
              --exit-code 1 --no-progress --quiet "$REGISTRY/$img:$IMAGE_TAG"
          done
        '''
      }
      post {
        always { archiveArtifacts artifacts: 'reports/trivy-*.txt', allowEmptyArchive: true }
      }
    }

    stage('UI Tests (Playwright)') {
      steps {
        sh 'docker compose up -d --no-build --wait'
        sh '''
          docker run --rm --network host --ipc=host \
            -e BASE_URL="http://localhost:$APP_PORT" \
            -v "$WORKSPACE/tests:/tests" -w /tests \
            mcr.microsoft.com/playwright/python:v1.58.0-noble \
            sh -c 'pip install -q --break-system-packages pytest==8.3.4 playwright==1.58.0 && python3 -m pytest -v --junitxml=results.xml; rc=$?; chown -R 1000:1000 /tests; exit $rc'
        '''
      }
      post {
        always {
          junit 'tests/results.xml'
          archiveArtifacts artifacts: 'tests/screenshots/*.png', allowEmptyArchive: true
          sh 'docker compose down -v'
        }
      }
    }

    stage('Push to ECR') {
      steps {
        sh '''
          aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$REGISTRY"
          docker compose push frontend backend
        '''
      }
    }

    stage('Deploy to Kubernetes') {
      steps {
        sh '''
          SSH="ssh -o StrictHostKeyChecking=accept-new"
          scp -o StrictHostKeyChecking=accept-new -r k8s "ubuntu@$APP_HOST:/tmp/k8s-$BUILD_NUMBER"
          $SSH "ubuntu@$APP_HOST" "bash /tmp/k8s-$BUILD_NUMBER/deploy.sh $REGISTRY $IMAGE_TAG; rc=\\$?; rm -rf /tmp/k8s-$BUILD_NUMBER; exit \\$rc"
        '''
      }
    }
  }

  post {
    success { echo "Deployed build ${env.BUILD_NUMBER} to Kubernetes" }
    always  { sh 'docker image prune -f >/dev/null || true' }
  }
}
