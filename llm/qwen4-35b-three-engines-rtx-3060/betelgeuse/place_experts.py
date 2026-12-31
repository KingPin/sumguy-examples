#!/usr/bin/env python3
"""Convert a local Q4T1 calibration trace into per-layer expert permutations."""
import argparse
from collections import Counter
import struct
from pathlib import Path

def calibrate(path, decode_weight):
    counts = [Counter() for _ in range(40)]
    with path.open("rb") as source:
        header = source.read(24)
        magic, version, size, stride, layers, _, experts, k, _ = struct.unpack("<4sIIIHHHBB", header)
        if (magic, version, layers, experts, k) != (b"Q4T1", 1, 40, 256, 8) or not 352 <= stride <= 100000 or size < 24:
            raise ValueError("unsupported calibration trace")
        source.seek(size)
        while row := source.read(stride):
            if len(row) != stride:
                raise ValueError("truncated calibration trace")
            if row[20] not in (0, 2):
                continue
            active = struct.unpack_from("<Q", row, 24)[0]
            for layer, freq in enumerate(counts):
                if not active & (1 << layer):
                    continue
                first = 32 + layer*8
                selected = row[first:first + 8]
                if len(set(selected)) != 8:
                    raise ValueError("incomplete top-k")
                freq.update(selected * (decode_weight if row[20] == 0 else 1))
    if not all(counts):
        raise ValueError("empty calibration trace")
    return b"".join(bytes(sorted(range(256), key=lambda e: (-freq[e], e))) for freq in counts)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--decode-weight", type=int, choices=range(1, 33), default=8)
    args = parser.parse_args()
    order = calibrate(args.trace, args.decode_weight)
    with args.output.open("xb") as dest:
        dest.write(order)