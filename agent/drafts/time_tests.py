# runs a zig test binary, times each test from its progress line, prints the slowest
import subprocess, sys, time
p = subprocess.Popen([sys.argv[1]], stderr=subprocess.PIPE, stdout=subprocess.DEVNULL, cwd=sys.argv[2])
buf = b''; name = None; t0 = time.time(); times = []
while True:
    c = p.stderr.read(1)
    if not c: break
    buf += c
    if buf.endswith(b'...'):
        name = buf.split(b'\n')[-1][:-3].decode(errors='replace'); t0 = time.time(); buf = b''
    elif c == b'\n':
        if name: times.append((time.time() - t0, name))
        name = None; buf = b''
p.wait()
times.sort(reverse=True)
total = sum(t for t, _ in times)
print(f'total {total:.0f} s over {len(times)} tests')
for t, n in times[:25]: print(f'{t:7.1f} {n}')
