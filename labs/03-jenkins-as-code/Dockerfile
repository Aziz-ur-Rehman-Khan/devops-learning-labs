# syntax=docker/dockerfile:1.7
FROM jenkins/jenkins:2.528.3-lts-jdk21

# Skip the setup wizard: everything it would ask is answered by casc.yaml
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false" \
    CASC_JENKINS_CONFIG=/var/jenkins_home/casc.yaml

COPY --chown=jenkins:jenkins plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt --verbose

COPY --chown=jenkins:jenkins casc.yaml /var/jenkins_home/casc.yaml

# uid 1000 is the "jenkins" user that ships with the official image
USER 1000:1000
HEALTHCHECK --interval=30s --timeout=5s --start-period=90s --retries=3 \
  CMD ["curl", "-fsS", "http://localhost:8080/login"]
