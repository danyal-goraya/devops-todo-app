# Jenkins with Docker, Compose, AWS CLI and plugins built in. No setup wizard:
# the admin user, credentials and the pipeline job come from casc.yaml (Configuration as Code).
FROM docker:29-cli AS dockercli
FROM docker/buildx-bin:latest AS buildx
FROM docker/compose-bin:latest AS compose

FROM jenkins/jenkins:lts-jdk21
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends awscli openssh-client \
 && rm -rf /var/lib/apt/lists/*
COPY --from=dockercli /usr/local/bin/docker /usr/local/bin/docker
COPY --from=buildx /buildx /usr/libexec/docker/cli-plugins/docker-buildx
COPY --from=compose /docker-compose /usr/libexec/docker/cli-plugins/docker-compose
USER jenkins

COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt
COPY casc.yaml /usr/share/jenkins/ref/casc.yaml
ENV CASC_JENKINS_CONFIG=/usr/share/jenkins/ref/casc.yaml \
    JAVA_OPTS="-Djenkins.install.runSetupWizard=false"
