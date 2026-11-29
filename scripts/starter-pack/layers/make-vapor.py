# SPDX-License-Identifier: CC0-1.0
import math, random, struct, zlib
from pathlib import Path
rng = random.Random(81)
grid = [[rng.random() for x in range(32)] for y in range(32)]
def noise(x, y):
    i, j = int(x), int(y)
    u, v = x-i, y-j
    u, v = u*u*(3-2*u), v*v*(3-2*v)
    return sum(grid[(j+b)%32][(i+a)%32] * (u if a else 1-u) * (v if b else 1-v) for b in range(2) for a in range(2))
data = bytearray()
for y in range(80):
    data.append(0)
    for x in range(80):
        dx, dy = (x-40)/39, (y-40)/39
        grain = noise(x/13,y/13)*.63 + noise(x/5,y/5)*.27 + noise(x/2,y/2)*.1
        opacity = max(0,1-dx*dx-dy*dy)**1.9 * min(1,max(0,(grain-.27)*2.7))
        data.extend((237,224,216,round(225*opacity)))
def chunk(t,b):
    return struct.pack('>I',len(b))+t+b+struct.pack('>I',zlib.crc32(t+b))
Path(__file__).with_name('vapor.png').write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',80,80,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(data))+chunk(b'IEND',b''))
