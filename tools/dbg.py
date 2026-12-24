import socket, subprocess, sys, time, re, random
PORT = random.randint(30000,60000)
p = subprocess.Popen(["xroar","-ui","null","-ao","null","-machine","cocous","-gdb","-gdb-port",str(PORT),
    "-load-fd0","build/RACER.DSK","-type",'LOADM"RACER":EXEC\r'], stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
def cs(d): return sum(d.encode()) & 255
for _ in range(50):
    try: s = socket.create_connection(("127.0.0.1", PORT)); break
    except OSError: time.sleep(0.2)
def tx(cmd, to=20):
    s.sendall(f"${cmd}#{cs(cmd):02x}".encode()); s.settimeout(to)
    buf = b""
    while True:
        buf += s.recv(65536)
        m = re.search(rb"\$([^#]*)#..", buf)
        if m: s.sendall(b"+"); return m.group(1).decode()
print(tx("Z0,2100,1"))
print("stop:", tx("c"))
tx("z0,2100,1")
for k in range(6):
    s.sendall(b"$c#63"); time.sleep(1.5); s.sendall(b"\x03"); time.sleep(0.3)
    s.settimeout(1)
    try: s.recv(4096)
    except Exception: pass
    print("regs", tx("g"))
p.kill()
