#!/usr/bin/env python3
"""Parent process that forks one worker. The worker leaks memory at a fixed rate."""
import os, sys, time
rate_mb = int(sys.argv[1]) if len(sys.argv) > 1 else 100
if os.fork() == 0:
    hog = []
    while True:
        hog.append(bytearray(os.urandom(1 << 20)) * (rate_mb // 10))
        time.sleep(0.1)
while True:          # the parent never notices that its worker is gone
    time.sleep(1)
