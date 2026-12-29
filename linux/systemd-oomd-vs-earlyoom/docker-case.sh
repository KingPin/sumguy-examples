#!/bin/bash
# usage: docker-case.sh earlyoom|batch-slice
# A thrashing container with --restart unless-stopped, plus one small bystander container.
set -u; here=$(dirname "$(readlink -f "$0")"); S=/etc/systemd/system
systemctl reset-failed 2>/dev/null; systemctl stop leak web earlyoom earlyoom100 systemd-oomd.socket systemd-oomd 2>/dev/null
rm -rf $S/-.slice.d $S/system.slice.d $S/batch.slice; docker rm -f hog calm >/dev/null 2>&1
parent=()
if [ "$1" = batch-slice ]; then
  cp "$here/batch.slice" $S/; systemctl daemon-reload
  systemctl start systemd-oomd batch.slice; parent=(--cgroup-parent=batch.slice)
else
  systemctl daemon-reload; systemd-run -q --collect --unit=earlyoom100 -p OOMScoreAdjust=-100 earlyoom -r 3600 -s 100
fi
swapoff -a; swapon /swapfile; since=$(date '+%F %T')
docker run -d --name calm python:3-alpine sleep 600 >/dev/null
docker run -d --name hog --restart unless-stopped "${parent[@]}" -v "$here:/kit:ro" python:3-alpine python3 /kit/thrash.py 2000 0 >/dev/null
echo "== docker $1: $(cat /proc/$(docker inspect -f '{{.State.Pid}}' hog)/cgroup | cut -c1-60)"
timeout 45 docker events --filter event=die --filter event=oom --filter event=start --format '{{.Time}} {{.Actor.Attributes.name}} {{.Action}} exit={{index .Actor.Attributes "exitCode"}}' 2>/dev/null
docker inspect -f '{{.Name}} status={{.State.Status}} restarts={{.RestartCount}} OOMKilled={{.State.OOMKilled}} exit={{.State.ExitCode}}' hog calm
docker top hog -o pid,rss,args 2>/dev/null
journalctl --since "$since" --no-pager -o cat | grep -E 'Killed /|sending SIG(TERM|KILL) to|process\(es\) in this unit|Out of memory' | cut -c1-230 | head -5
[ "$1" = batch-slice ] && oomctl | sed -n '/Memory Pressure Monitored/,$p' | head -12
docker rm -f hog calm >/dev/null
