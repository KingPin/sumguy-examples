# Throwaway "host": Debian 13 + systemd + an older Docker Engine from Docker's apt repo.
FROM debian:trixie
ARG DOCKER_VERSION=5:29.10.0-1~debian.13~trixie
ARG CONTAINERD_VERSION=2.4.2-4~debian.13~trixie
RUN apt-get update -qq \
 && apt-get install -y -qq systemd systemd-sysv dbus ca-certificates curl iptables iproute2 procps >/dev/null \
 && install -m 0755 -d /etc/apt/keyrings \
 && curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc \
 && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian trixie stable" \
      > /etc/apt/sources.list.d/docker.list \
 && apt-get update -qq \
 && apt-get install -y -qq docker-ce=$DOCKER_VERSION docker-ce-cli=$DOCKER_VERSION containerd.io=$CONTAINERD_VERSION >/dev/null \
 # Debian images ship a policy-rc.d that blocks service restarts. Leave it in
 # place and the upgrade test passes without ever restarting the daemon.
 && rm -f /usr/sbin/policy-rc.d
VOLUME ["/var/lib/docker", "/var/lib/containerd"]
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
