#!/usr/bin/env python3
"""Worker whose working set does not fit in RAM. It never leaks: it holds a fixed size and keeps using it.
usage: thrash.py ANON_MB FILE_MB"""
import mmap, os, sys, time
anon_mb, file_mb = int(sys.argv[1]), int(sys.argv[2])
if os.fork() == 0:
    hold = [bytearray(os.urandom(1 << 20)) for _ in range(anon_mb)]
    m = None
    if file_mb:
        path = f"/var/tmp/thrash-{file_mb}.bin"
        f = open(path, "rb"); m = mmap.mmap(f.fileno(), 0, prot=mmap.PROT_READ)
    while True:
        for b in hold:
            b[::4096] = b"\1" * 256
        if m:
            sum(m[::4096])
while True:
    time.sleep(1)
