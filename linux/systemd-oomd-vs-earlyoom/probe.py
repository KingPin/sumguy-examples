#!/usr/bin/env python3
"""Poll the web service for up to N seconds. Report the slowest reply and when the leak was stopped."""
import ctypes, subprocess, sys, time, urllib.request
ctypes.CDLL(None).mlockall(3)
limit = float(sys.argv[1]); t0 = time.time(); worst = 0; fails = 0; stopped = None
def leaking():
    try: return len(open("/sys/fs/cgroup/system.slice/leak.service/cgroup.procs").read().split()) > 1
    except OSError: return False
while time.time() - t0 < limit:
    a = time.time()
    try: urllib.request.urlopen("http://127.0.0.1:8099", timeout=60).read()
    except Exception: fails += 1
    worst = max(worst, time.time() - a)
    if not leaking():
        stopped = time.time() - t0; break
    time.sleep(0.1)
print(f"leak stopped: {'%.1fs' % stopped if stopped else 'NO, still running'} | slowest web reply: {worst:.2f}s | failed: {fails}")
