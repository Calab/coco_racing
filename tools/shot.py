#!/usr/bin/env python3
"""Run the disk in headless XRoar, grab the visible PMODE3 page via the GDB stub, write a PNG.
usage: shot.py out.png [seconds] [keys-hold ...]"""
import socket, subprocess, sys, time, zlib, struct, re
out = sys.argv[1]; wait = float(sys.argv[2]) if len(sys.argv) > 2 else 6
import random; PORT = random.randint(30000,60000)
p = subprocess.Popen(["xroar","-ui","null","-ao","null","-machine","cocous","-gdb","-gdb-port",str(PORT),
    "-load-fd0","build/RACER.DSK","-type",'LOADM"RACER":EXEC\r'], stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
def cs(d): return sum(d.encode()) & 255
s = None
for _ in range(50):
    try: s = socket.create_connection(("127.0.0.1", PORT)); break
    except OSError: time.sleep(0.2)
def tx(cmd):
    s.sendall(f"${cmd}#{cs(cmd):02x}".encode())
    buf = b""
    while True:
        buf += s.recv(65536)
        for m in re.finditer(rb"\$([^#]*)#..", buf):
            r = m.group(1).decode()
            s.sendall(b"+")
            if re.fullmatch(r"[ST][0-9a-f]{2}.*", r) and cmd[0] not in "cs": continue
            return r
def rd(addr, n):
    r = ""
    while n > 0:
        k = min(n, 1024); r += tx(f"m{addr:x},{k:x}"); addr += k; n -= k
    return bytes.fromhex(r)
s.sendall(b"$c#63")
time.sleep(wait)
print('waited', flush=True)
s.sendall(b"\x03"); time.sleep(0.3)
try:
    s.settimeout(1); s.recv(4096)
except Exception: pass
s.settimeout(15)
for a in sys.argv[3:]:
    ad, hx = a.split(":"); tx("M%s,%x:%s" % (ad, len(hx)//2, hx))
if len(sys.argv) > 3:
    s.sendall(b"$c#63"); time.sleep(1.5); s.sendall(b"\x03"); time.sleep(0.3)
    try:
        s.settimeout(1); s.recv(4096)
    except Exception: pass
    s.settimeout(15)
print('reading', flush=True)
v = rd(0x2000, 256)
print('read', flush=True)
f1 = struct.unpack(">H",v[0x3c:0x3e])[0]; c1 = struct.unpack(">H",v[0x40:0x42])[0]; k1 = struct.unpack(">H",v[0x54:0x56])[0]
s.sendall(b"$c#63"); time.sleep(5); s.sendall(b"\x03"); time.sleep(0.3)
try:
    s.settimeout(1); s.recv(4096)
except Exception: pass
s.settimeout(15)
v = rd(0x2000, 256)
dv = struct.unpack(">H",v[0x40:0x42])[0]-c1
dk = struct.unpack(">H",v[0x54:0x56])[0]-k1; df = struct.unpack(">H",v[0x3c:0x3e])[0]-f1
print("ticks/frame", dk/max(df,1), "vsyncs/frame", dv/max(df,1), "sfq", struct.unpack(">H",v[0x4e:0x50])[0])
print("overruns", struct.unpack(">H",v[0x5a:0x5c])[0], "of total frames", struct.unpack(">H",v[0x3c:0x3e])[0])
print("fps", (struct.unpack(">H",v[0x3c:0x3e])[0]-f1)/(dv/60.0) if dv else -1, "vsyncs", dv)
scr = rd(0x400,512)
for i in range(0,512,32): print("|"+"".join(chr(b&0x3f|0x40) if (b&0x3f)<0x20 else chr(b&0x3f) for b in scr[i:i+32])+"|")
show = struct.unpack(">H", v[2:4])[0]
mem = rd(show, 6144)
print("frames", struct.unpack(">H",v[0x3c:0x3e])[0]); print("bufShow=%04x line=%d speed=%d heading=%d roadDir=%d playerX=%d" % (show, struct.unpack(">H",v[4:6])[0],
      struct.unpack(">H",v[7:9])[0], struct.unpack(">H",v[9:11])[0], struct.unpack(">h",v[11:13])[0], struct.unpack(">h",v[13:15])[0]))
import os
if os.environ.get('DUMP'): open(os.environ['DUMP'],'wb').write(mem)
pal = [(0,0,0),(40,90,255),(235,40,40),(255,255,255)]
SC = 4
rows = []
for y in range(192):
    row = bytearray()
    for x in range(128):
        c = (mem[y*32 + x//4] >> (6 - 2*(x%4))) & 3
        row += bytes(pal[c]) * SC
    rows += [b"\0" + bytes(row)] * SC
def chunk(t, d): c = struct.pack(">I", len(d)) + t + d; return c + struct.pack(">I", zlib.crc32(t+d) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 128*SC, 192*SC, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(b"".join(rows))) + chunk(b"IEND", b"")
open(out, "wb").write(png)
p.kill()
