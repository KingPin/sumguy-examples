#!/bin/bash
# usage: run-case.sh kernel|earlyoom|earlyoom-s100|oomd-default|oomd-tuned|oomd-low SECONDS leak.py RATE_MB_PER_S
#        run-case.sh kernel|earlyoom|earlyoom-s100|oomd-default|oomd-tuned|oomd-low SECONDS thrash.py ANON_MB FILE_MB
set -u; mode=$1 secs=$2 job=$3; shift 3; here=$(dirname "$(readlink -f "$0")")
S=/etc/systemd/system
systemctl stop leak web earlyoom earlyoom100 systemd-oomd.socket systemd-oomd 2>/dev/null; systemctl reset-failed 2>/dev/null
rm -rf $S/-.slice.d $S/system.slice.d
limit=50% dur=20s; [ $mode = oomd-low ] && limit=10% dur=10s
if [ $mode = oomd-tuned ] || [ $mode = oomd-low ]; then
  mkdir -p $S/-.slice.d $S/system.slice.d
  printf '[Slice]\nManagedOOMSwap=kill\n' >$S/-.slice.d/60-oomd.conf
  printf '[Slice]\nManagedOOMMemoryPressure=kill\nManagedOOMMemoryPressureLimit=%s\nManagedOOMMemoryPressureDurationSec=%s\n' $limit $dur >$S/system.slice.d/60-oomd.conf
fi
systemctl daemon-reload
case $mode in earlyoom) systemctl start earlyoom;; earlyoom-s100) systemd-run -q --collect --unit=earlyoom100 -p OOMScoreAdjust=-100 earlyoom -r 3600 -s 100;; oomd-*) systemctl start systemd-oomd;; esac
if swapon --noheadings | grep -q .; then swapoff -a; swapon /swapfile; fi
sync; echo 3 >/proc/sys/vm/drop_caches
sleep 1; since=$(date '+%F %T')
[ $job = thrash.py ] && [ "$2" -gt 0 ] && [ ! -e /var/tmp/thrash-$2.bin ] && head -c ${2}M /dev/urandom >/var/tmp/thrash-$2.bin
systemd-run -q --unit=web python3 $here/web.py; sleep 3
systemd-run -q --unit=leak -p OOMPolicy=continue -p RemainAfterExit=yes python3 $here/$job "$@"
echo "== $mode swap=$(free -m | awk '/Swap/{print $2}')M job=$job $*"
systemd-run -q --wait --pipe --unit=probe$RANDOM -p OOMScoreAdjust=-1000 python3 $here/probe.py $secs
echo "system.slice $(grep full /sys/fs/cgroup/system.slice/memory.pressure)"
echo "$(free -m | awk '/Mem/{a=$7}/Swap/{print "avail " a "M, swap used " $3 "M of " $2 "M"}')"
echo "web: $(systemctl is-active web)  leak unit: $(systemctl show -p ActiveState,SubState,Result --value leak | xargs)  leak procs left: $(wc -l 2>/dev/null </sys/fs/cgroup/system.slice/leak.service/cgroup.procs)"
journalctl --since "$since" --no-pager -o short-precise | grep -iE 'earlyoom.*(sending|escal|exited|avail:)|systemd-oomd.*(kill|swap|pressure)|Out of memory: |invoked oom|leak.service: (Fail|Main|A process|systemd-oomd)' | cut -c1-260 | grep -v 'avail:  1[67]' | tail -7
systemctl stop leak web 2>/dev/null
