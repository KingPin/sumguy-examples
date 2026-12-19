#!/bin/bash
# Hoist timing bench: v1.9.2 (Bash, live run) vs v2.0.0-rc.2 (--check) vs v2.2.1 (--check)
# Companion to https://sumguy.com/go-rewrite-slower-than-bash/
# Expects hoist-v1.sh, hoist-rc2, a v2.2.1 hoist binary and the three configs in $B. See README.md.
B=${BENCH_DIR:-/tmp/hoist-bench}; cd $B; R=$B/results.tsv; L=$B/logs; mkdir -p $L
rl() { T=$(curl -s "https://auth.docker.io/token?service=registry.docker.io&scope=repository:ratelimitpreview/test:pull" | jq -r .token); curl -sI -H "Authorization: Bearer $T" https://registry-1.docker.io/v2/ratelimitpreview/test/manifests/latest | awk -F'[ ;]' 'tolower($1)=="ratelimit-remaining:"{print $2}'; }
run() { # name round cmd...
  local name=$1 round=$2; shift 2
  local before=$(rl) s=$(date +%s.%N)
  "$@" > $L/$name-$round.log 2>&1; local rc=$?
  local e=$(date +%s.%N)
  printf "%s\t%s\t%.3f\t%s\t%s\t%s\n" "$name" "$round" "$(echo "$e - $s" | bc)" "$rc" "$before" "$(rl)" | tee -a $R
}
v1live()  { HOIST_CONFIG=$B/v1.conf bash $B/hoist-v1.sh; }
v1dry()   { HOIST_CONFIG=$B/v1.conf bash $B/hoist-v1.sh --dry-run; }
rc2chk()  { $B/hoist-rc2 --config $B/rc2.conf --check; }
v221chk() { ${HOIST_V2:-/usr/local/bin/hoist} --config $B/v221.conf --check --verbose; }
v221dry() { ${HOIST_V2:-/usr/local/bin/hoist} --config $B/v221.conf --dry-run; }
echo -e "name\tround\tseconds\texit\trl_before\trl_after" > $R
run v1live warmup v1live
run rc2chk warmup rc2chk
run v221chk warmup v221chk
for i in 1 2 3; do
  run v1live $i v1live
  run rc2chk $i rc2chk
  run v221chk $i v221chk
  run v1dry $i v1dry
  run v221dry $i v221dry
done
echo DONE
