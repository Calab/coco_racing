import socket, subprocess, sys, time, re, random
PORT = random.randint(30000,60000)
p = subprocess.Popen(["xroar","-ui","null","-ao","null","-machine","cocous","-gdb","-gdb-port",str(PORT),
    "-load-fd0","build/RACER.DSK","-type",'LOADM"RACER":EXEC\r'], stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
def cs(d): return sum(d.encode()) & 255
for _ in range(50):
    try: s = socket.create_connection(("127.0.0.1", PORT)); break
    except OSError: time.sleep(0.2)
s.sendall(b"$c#63")
for k in range(4):
    time.sleep(4)
    s.sendall(b"\x03"); time.sleep(0.5); s.settimeout(2)
    try: s.recv(4096)
    except Exception: pass
    cmd="g"; s.sendall(f"${cmd}#{cs(cmd):02x}".encode()); time.sleep(0.5)
    print(s.recv(4096)); s.sendall(b"$c#63")
p.kill()
