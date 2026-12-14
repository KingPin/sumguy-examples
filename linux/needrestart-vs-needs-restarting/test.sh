#!/usr/bin/env bash
# Host-side driver: builds a Debian and a Fedora container with systemd as PID 1,
# replaces the OpenSSL library under a running sshd, and checks what each tool reports.
set -euo pipefail
cd "$(dirname "$0")"
fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
run() { docker run -d --name "$1" --privileged --cgroupns=host \
          -v /sys/fs/cgroup:/sys/fs/cgroup:rw "$2" >/dev/null; sleep 6; }
cleanup() { docker rm -f nr-debian nr-fedora >/dev/null 2>&1 || true; }
trap cleanup EXIT
cleanup

echo "== Debian trixie + needrestart"
docker build -q -t nr-debian -f Dockerfile.debian . >/dev/null
run nr-debian nr-debian
docker cp check-restarts.sh nr-debian:/usr/local/bin/
docker exec nr-debian needrestart -b | grep VER
docker exec nr-debian check-restarts.sh; check "clean box reports nothing" "[ \$? -eq 0 ]" || true
docker exec -e DEBIAN_FRONTEND=noninteractive nr-debian apt-get install -y -qq --reinstall libssl3t64 >/dev/null
out=$(docker exec nr-debian needrestart -b)
echo "$out"
check "ssh.service flagged after libssl3t64 swap (apt hook only listed it)" "grep -q 'NEEDRESTART-SVC: ssh.service' <<<\"\$out\""
set +e; docker exec nr-debian check-restarts.sh; rc=$?; set -e
check "check-restarts.sh exits 1" "[ $rc -eq 1 ]"
docker exec nr-debian mkdir -p /etc/needrestart/conf.d
docker cp needrestart/50-autorestart.conf nr-debian:/etc/needrestart/conf.d/
docker exec nr-debian needrestart -r a >/dev/null
out=$(docker exec nr-debian needrestart -b)
check "ssh.service gone after needrestart -r a" "! grep -q 'NEEDRESTART-SVC: ssh.service' <<<\"\$out\""
check "systemd-logind.service still deferred" "grep -q 'NEEDRESTART-SVC: systemd-logind.service' <<<\"\$out\""
docker exec -e DEBIAN_FRONTEND=noninteractive nr-debian apt-get install -y -qq --reinstall libssl3t64 >/dev/null
out=$(docker exec nr-debian needrestart -b)
check "with 50-autorestart.conf the apt hook restarts ssh itself" "! grep -q 'NEEDRESTART-SVC: ssh.service' <<<\"\$out\""

echo "== Fedora + dnf5 needs-restarting"
docker build -q -t nr-fedora -f Dockerfile.fedora . >/dev/null
run nr-fedora nr-fedora
docker cp check-restarts.sh nr-fedora:/usr/local/bin/
docker exec nr-fedora bash -c 'ssh-keygen -A >/dev/null && systemctl start sshd'
docker exec nr-fedora dnf --version | head -1
set +e; docker exec nr-fedora dnf -q needs-restarting -r >/dev/null; rc=$?; set -e
check "fresh container: needs-restarting -r exits 0" "[ $rc -eq 0 ]"
docker exec nr-fedora dnf -y -q reinstall openssl-libs >/dev/null 2>&1
out=$(docker exec nr-fedora dnf -q needs-restarting -s 2>&1 || true)  # exits 1 when it lists services
echo "$out"
check "sshd.service flagged after openssl-libs reinstall" "grep -q '^sshd.service' <<<\"\$out\""
set +e; docker exec nr-fedora dnf -q needs-restarting -r >/dev/null; rc=$?; set -e
check "needs-restarting -r exits 1 (openssl-libs is a core package)" "[ $rc -eq 1 ]"
set +e; docker exec nr-fedora check-restarts.sh; rc=$?; set -e
check "check-restarts.sh exits 2" "[ $rc -eq 2 ]"

[ $fail -eq 0 ] && echo "ALL PASS" || { echo "SOME CHECKS FAILED"; exit 1; }
