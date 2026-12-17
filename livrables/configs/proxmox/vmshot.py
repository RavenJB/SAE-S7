#!/usr/bin/env python3
# Usage: vmshot.py VMID sortie.png  (capture de la console de la VM en PNG)
import sys, subprocess, zlib, struct
vmid, out = sys.argv[1], sys.argv[2]
subprocess.run(["qm","monitor",vmid], input="screendump /tmp/vm%s.ppm\n" % vmid, text=True, capture_output=True, check=True)
d = open("/tmp/vm%s.ppm" % vmid,"rb").read()
parts = d.split(maxsplit=4); w, h = int(parts[1]), int(parts[2]); px = parts[4]
raw = b"".join(b"\x00" + px[y*w*3:(y+1)*w*3] for y in range(h))
def chunk(t, b): return struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b) & 0xffffffff)
open(out,"wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))
