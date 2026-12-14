#!/usr/bin/env bash
# Report pending service restarts and reboots on Debian/Ubuntu (needrestart)
# or Fedora/RHEL (dnf needs-restarting). Changes nothing.
# Exit codes: 0 = nothing pending, 1 = services need a restart, 2 = reboot needed.
set -u
rc=0

if command -v needrestart >/dev/null; then
    out=$(needrestart -b 2>/dev/null)
    svcs=$(sed -n 's/^NEEDRESTART-SVC: //p' <<<"$out")
    ksta=$(sed -n 's/^NEEDRESTART-KSTA: //p' <<<"$out")
    # KSTA: 0 unknown, 1 current, 2 ABI-compatible upgrade pending, 3 version upgrade pending
    if [[ "${ksta:-0}" -ge 2 ]]; then echo "reboot: kernel upgrade pending"; rc=2; fi
elif command -v dnf >/dev/null; then
    svcs=$(dnf -q needs-restarting -s 2>/dev/null | grep '\.service$')
    if ! dnf -q needs-restarting -r >/dev/null 2>&1; then
        echo "reboot: core packages updated since boot"; rc=2
    fi
else
    echo "neither needrestart nor dnf found" >&2; exit 3
fi

if [[ -n "${svcs:-}" ]]; then
    echo "services to restart:"; sed 's/^/  /' <<<"$svcs"
    [[ $rc -eq 0 ]] && rc=1
fi
[[ $rc -eq 0 ]] && echo "nothing pending"
exit $rc
