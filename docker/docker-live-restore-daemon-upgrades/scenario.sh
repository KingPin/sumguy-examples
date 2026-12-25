#!/usr/bin/env bash
# Runs INSIDE the throwaway host. Called by run.sh.
scenario=$1 live=$2
TARGET_DOCKER=${TARGET_DOCKER:-5:29.10.2-1~debian.13~trixie}
TARGET_CONTAINERD=${TARGET_CONTAINERD:-2.4.3-1~debian.13~trixie}

wait_up() { until docker info >/dev/null 2>&1; do sleep 0.1; done; }
snapshot() { docker inspect -f '{{.Name}} pid={{.State.Pid}} started={{.State.StartedAt}}' web client always norestart; }

# Four ways to reach the same nginx, polled about 10 times a second.
probe() {
  local host_ip
  host_ip=$(ip -4 -o addr show eth0 | awk '{print $4}' | cut -d/ -f1)
  # Look the client process up on every try: a restarted container has a new PID.
  from_client() { nsenter -t "$(pgrep -xo -f 'sleep 2d')" -n -m wget -q -T1 -O /dev/null "$1"; }
  loop() {
    local out=/tmp/probe.$1; shift
    while [ ! -e /tmp/stop ]; do
      if "$@" >/dev/null 2>&1; then echo ok; else echo "FAIL $(date +%T.%1N)"; fi
      sleep 0.1
    done >"$out"
  }
  loop published-localhost curl -sf -m1 http://127.0.0.1:8080/ &
  loop published-host-ip   curl -sf -m1 "http://$host_ip:8080/" &
  loop container-by-ip     from_client http://10.50.0.10/ &
  loop container-by-name   from_client http://web/ &
}
report() {
  touch /tmp/stop; sleep 2.5
  for f in /tmp/probe.*; do
    printf '%-20s ok=%-4s fail=%-4s first=%s last=%s\n' "${f#/tmp/probe.}" "$(grep -c ok "$f")" \
      "$(grep -c FAIL "$f")" "$(grep FAIL "$f" | head -1 | cut -c6-)" "$(grep FAIL "$f" | tail -1 | cut -c6-)"
  done
}

wait_up
docker network create --subnet 10.50.0.0/24 app >/dev/null
docker run -q -d --name web --network app --ip 10.50.0.10 -p 8080:80 --restart unless-stopped nginx:alpine >/dev/null
docker run -q -d --name client --network app --restart unless-stopped busybox sleep 2d >/dev/null
docker run -q -d --name always --restart always busybox sleep 1d >/dev/null
docker run -q -d --name norestart busybox sleep 1d >/dev/null
if [ "$live" = on ]; then
  mkdir -p /etc/docker && cp /kit/daemon.json /etc/docker/daemon.json
  systemctl reload docker; sleep 1
fi
docker info -f 'server={{.ServerVersion}} live-restore={{.LiveRestoreEnabled}}'

if [ "$scenario" = logs ]; then
  # A container that logs about 500 lines per second while nobody drains the pipe.
  docker run -d --name chatty busybox sh -c \
    'i=0; while :; do i=$((i+1)); echo "line $i $(printf %072d 0)"; echo $i >/tmp/n; usleep 1000; done' >/dev/null
  pid=$(docker inspect -f '{{.State.Pid}}' chatty); 
  # Retry: the file is empty for an instant every time the container rewrites it.
  n() { local v=; for _ in 1 2 3 4 5; do v=$(cat "/proc/$pid/root/tmp/n" 2>/dev/null); [ -n "$v" ] && break; done; echo "$v"; }
  sleep 1; systemctl stop docker.socket docker
  for t in 0 2 4 6 8; do echo "daemon down ${t}s: line $(n)"; sleep 2; done
  systemctl start docker; wait_up; sleep 2; echo "daemon back: line $(n)"
  exit
fi

snapshot | tee /tmp/before; probe; sleep 2; echo "start $(date +%T.%1N)"
case $scenario in
  upgrade) apt-get install -y -o Dpkg::Options::=--force-confold docker-ce="$TARGET_DOCKER" \
             docker-ce-cli="$TARGET_DOCKER" containerd.io="$TARGET_CONTAINERD" 2>&1 | tee /tmp/apt.log | grep 'Setting up'
           [ "${PIPESTATUS[0]}" -eq 0 ] || { tail -5 /tmp/apt.log; exit 1; } ;;
  outage)  systemctl stop docker.socket docker; sleep 8; systemctl start docker ;;
  crash)   kill -9 "$(pidof dockerd)"; sleep 1 ;;
esac
wait_up; echo "daemon up $(date +%T.%1N)"; sleep "${SETTLE:-3}"; report
docker info -f 'server={{.ServerVersion}} live-restore={{.LiveRestoreEnabled}}'
snapshot | diff /tmp/before - && echo 'RESULT: same PIDs, same start times'
docker ps -a --format '{{.Names}}: {{.Status}}'
