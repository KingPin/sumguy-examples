#!/usr/bin/env bash
# Exercise autofs and systemd automount mechanics in throwaway Docker containers.
# NFS/CIFS need kernel modules most CI hosts lack, so the maps here swap the
# network source for `-fstype=bind` / `Options=bind`. Map syntax, wildcard keys,
# browse mode, and idle expiry behave the same either way.
set -euo pipefail

IMG=debian:trixie
A=sg-autofs-test
S=sg-sdauto-test
TIMEOUT=10
cleanup() { docker rm -f "$A" "$S" >/dev/null 2>&1 || true; }
trap cleanup EXIT
pass() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; exit 1; }

echo "== autofs =="
docker run -d --name "$A" --privileged "$IMG" sleep 600 >/dev/null
docker exec "$A" bash -c 'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq autofs >/dev/null 2>&1'
docker exec "$A" bash -c "
mkdir -p /srv/shares/media /srv/shares/backups /srv/shares/docs
echo hello > /srv/shares/media/file.txt
echo '/mnt/nas  /etc/auto.nas  --timeout=$TIMEOUT browse' > /etc/auto.master.d/nas.autofs
printf '%s\n' 'media  -fstype=bind  :/srv/shares/media' '*  -fstype=bind  :/srv/shares/&' > /etc/auto.nas
"
# Start the daemon detached: autofs ignores lookups from its own process group.
docker exec -d "$A" automount -f -v
sleep 3
docker exec "$A" automount -V | grep -m1 version

[ "$(docker exec "$A" ls /mnt/nas)" = "media" ] && pass "browse shows explicit key only, nothing mounted yet" || fail "browse listing"
docker exec "$A" grep -q ' /mnt/nas/media ' /proc/mounts && fail "media mounted before access" || true
[ "$(docker exec "$A" cat /mnt/nas/media/file.txt)" = "hello" ] && pass "explicit key mounts on access" || fail "explicit key"
docker exec "$A" ls /mnt/nas/docs >/dev/null && docker exec "$A" grep -q ' /mnt/nas/docs ' /proc/mounts && pass "wildcard key * with & mounts docs" || fail "wildcard"
docker exec "$A" ls /mnt/nas/nope >/dev/null 2>&1 && fail "missing source should not mount" || pass "missing source returns an error"
sleep $((TIMEOUT * 3))
docker exec "$A" grep -q ' /mnt/nas/media ' /proc/mounts && fail "media not expired" || pass "idle mounts expire after --timeout=$TIMEOUT"

# Direct map: /- puts the trigger at a full path instead of under one directory.
docker exec "$A" bash -c "
pkill automount; sleep 2
mkdir -p /srv/shares/photos
echo '/-  /etc/auto.direct  --timeout=$TIMEOUT' >> /etc/auto.master.d/nas.autofs
echo '/srv/photos  -fstype=bind  :/srv/shares/photos' > /etc/auto.direct
"
docker exec -d "$A" automount -f -v
sleep 3
docker exec "$A" ls /srv/photos >/dev/null
# Two entries on /srv/photos: the autofs trigger plus the real mount on top of it.
[ "$(docker exec "$A" grep -c ' /srv/photos ' /proc/mounts)" = "2" ] && pass "direct map /- mounts /srv/photos on access" || fail "direct map"

# Parse the shipped maps (NFS/CIFS sources are not mounted, only read).
docker cp autofs/auto.nas "$A":/etc/auto.nas
docker cp autofs/auto.cifs "$A":/etc/auto.cifs
docker cp autofs/nas.autofs "$A":/etc/auto.master.d/nas.autofs
DUMP=$(docker exec "$A" automount -m 2>&1)
for k in 'media |' 'backups |' '\* |' 'photos |'; do
  echo "$DUMP" | grep -q "^  $k" || fail "automount -m missing key $k"
done
pass "shipped maps parse: media, backups, *, photos"

echo "== systemd automount =="
docker run -d --name "$S" --privileged --cgroupns=host -v /sys/fs/cgroup:/sys/fs/cgroup:rw \
  --tmpfs /run --tmpfs /tmp "$IMG" bash -c \
  'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq systemd systemd-sysv >/dev/null 2>&1 && exec /sbin/init' >/dev/null
for _ in $(seq 1 60); do docker exec "$S" systemctl is-system-running 2>/dev/null | grep -qE 'running|degraded' && break; sleep 3; done
docker exec "$S" systemctl --version | head -1

# 1) fstab route
docker exec "$S" bash -c "
mkdir -p /srv/shares/media /srv/shares/photos
echo hello > /srv/shares/media/file.txt
echo '/srv/shares/media /mnt/media none bind,x-systemd.automount,x-systemd.idle-timeout=${TIMEOUT}s 0 0' >> /etc/fstab
systemctl daemon-reload && systemctl start mnt-media.automount
"
docker exec "$S" grep -q ' /mnt/media autofs ' /proc/mounts && pass "fstab: autofs trigger in place" || fail "fstab trigger"
[ "$(docker exec "$S" cat /mnt/media/file.txt)" = "hello" ] && pass "fstab: mounts on access" || fail "fstab access"
sleep $((TIMEOUT * 2 + 5))
[ "$(docker exec "$S" systemctl is-active mnt-media.mount)" = "inactive" ] && pass "fstab: idle-timeout unmounts" || fail "fstab expiry"

# 2) native unit route
docker exec "$S" bash -c "
cat > /etc/systemd/system/mnt-photos.mount <<EOF
[Mount]
What=/srv/shares/photos
Where=/mnt/photos
Type=none
Options=bind
EOF
cat > /etc/systemd/system/mnt-photos.automount <<EOF
[Automount]
Where=/mnt/photos
TimeoutIdleSec=$TIMEOUT
[Install]
WantedBy=local-fs.target
EOF
systemctl daemon-reload && systemctl enable --now mnt-photos.automount
"
docker exec "$S" ls /mnt/photos >/dev/null
[ "$(docker exec "$S" systemctl is-active mnt-photos.mount)" = "active" ] && pass "units: mounts on access" || fail "units access"
sleep $((TIMEOUT * 2 + 5))
[ "$(docker exec "$S" systemctl is-active mnt-photos.mount)" = "inactive" ] && pass "units: TimeoutIdleSec unmounts" || fail "units expiry"

# Parse the shipped unit files and fstab lines.
docker exec "$S" mkdir -p /kit
docker cp systemd/. "$S":/kit/
docker exec "$S" bash -c 'cp /kit/mnt-media.mount /kit/mnt-media.automount /etc/systemd/system/ 2>/dev/null; systemd-analyze verify /etc/systemd/system/mnt-media.mount /etc/systemd/system/mnt-media.automount' \
  && pass "shipped unit files pass systemd-analyze verify" || fail "unit verify"
docker exec "$S" bash -c '
rm -rf /tmp/gen && mkdir -p /tmp/gen
grep -v "^#" /kit/fstab.example > /tmp/fstab.kit
SYSTEMD_FSTAB=/tmp/fstab.kit /usr/lib/systemd/system-generators/systemd-fstab-generator /tmp/gen /tmp/gen /tmp/gen
ls /tmp/gen/mnt-media.automount /tmp/gen/mnt-photos.automount >/dev/null
grep -q "TimeoutIdleSec=5min" /tmp/gen/mnt-media.automount' \
  && pass "shipped fstab lines generate .automount units with TimeoutIdleSec=5min" || fail "fstab generator"

echo "All checks passed."
