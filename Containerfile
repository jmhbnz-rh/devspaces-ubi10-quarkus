FROM registry.access.redhat.com/hi/openjdk:25-builder

ARG USER_HOME_DIR="/home/user"
ARG WORK_DIR="/projects"

USER root

# Basic packages for Quarkus/Maven development
RUN dnf install --setopt=install_weak_deps=false --nodocs -y \
      maven3.9 git tar gzip unzip which findutils procps-ng && \
    dnf clean all && \
    rm -rf /var/cache/dnf /var/cache/libdnf5

# OpenShift Dev Spaces: writable home/projects for arbitrary UID (group 0)
RUN mkdir -p ${WORK_DIR} ${USER_HOME_DIR}/.m2 && \
    chgrp -R 0 /home ${WORK_DIR} && \
    chmod -R g=u /home ${WORK_DIR}

ENV HOME=${USER_HOME_DIR} \
    MAVEN_OPTS="-Duser.home=${USER_HOME_DIR}" \
    QUARKUS_HTTP_HOST="0.0.0.0"

USER 1000:0
WORKDIR ${WORK_DIR}

CMD ["tail", "-f", "/dev/null"]
