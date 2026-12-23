# sub.py <set>: stdin "@ <level>_<facing>" lines then "part .." blocks: replaces (or appends) those parts in art/<set>.txt; "del <part>" removes
import re, sys
p = f'art/{sys.argv[1]}.txt'; t = open(p).read(); lv = None
def span(name):
    i = t.index('== ' + lv); q = re.compile(r'\n(?===)').search(t, i); end = q.start() if q else len(t.rstrip('\n'))
    m = re.compile(r'\npart ' + re.escape(name) + r'[!^]? ').search(t, i, end)
    if not m: return end, end
    e = re.compile(r'\n(?=part |==)').search(t, m.start() + 1); return m.start(), e.start() if e else len(t.rstrip('\n'))
for c in re.split(r'(?m)^(?=@ |part |del )', sys.stdin.read()):
    c = c.strip('\n')
    if not c: continue
    if c[0] == '@': lv = c[2:].strip(); continue
    n = c.split()[1].rstrip('!^'); a, b = span(n); t = t[:a] + ('\n' + c if c.startswith('part') else '') + t[b:]
open(p, 'w').write(t)
