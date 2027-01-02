#!/usr/bin/env bash
# Report pending service restarts and reboots on Debian/Ubuntu (needrestart)
# or Fedora/RHEL (dnf needs-restarting). Changes nothing.
# Exit codes: 0 = nothing pending, 1 = services need a restart, 2 = reboot needed,
# 3 = could not check. Run as root.
set -u
export PATH="$PATH:/usr/sbin:/sbin" LC_ALL=C
rc=0

[[ $EUID -eq 0 ]] || { echo "run as root" >&2; exit 3; }

if command -v needrestart >/dev/null; then
    out=$(needrestart -b 2>/dev/null) || { echo "needrestart failed" >&2; exit 3; }
    svcs=$(sed -n 's/^NEEDRESTART-SVC: //p' <<<"$out")
    ksta=$(sed -n 's/^NEEDRESTART-KSTA: //p' <<<"$out")
    # KSTA: 0 unknown, 1 current, 2 ABI-compatible upgrade pending, 3 version upgrade pending
    if [[ "${ksta:-0}" -ge 2 ]]; then echo "reboot: kernel upgrade pending"; rc=2; fi
elif command -v dnf >/dev/null; then
    r_out=$(dnf -q needs-restarting -r 2>&1); r=$?
    s_out=$(dnf -q needs-restarting -s 2>&1); s=$?
    svcs=$(grep '^[^ ].*\.service$' <<<"$s_out")
    # dnf also exits non-zero when it breaks, so read the text, not just the status
    if [[ $r_out == *"Reboot is required"* || $s_out == *"require a reboot"* ]]; then
        echo "reboot: core packages updated since boot"; rc=2
    elif [[ $r -ne 0 || ( $s -ne 0 && -z $svcs ) ]]; then
        echo "dnf needs-restarting failed" >&2; exit 3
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
