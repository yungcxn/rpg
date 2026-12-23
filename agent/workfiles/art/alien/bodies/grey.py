# grey.py [variant]: skins of a, b, c out of old/: sky main, snow only as the top light. writes src/a b c
import re, sys
v = sys.argv[1] if len(sys.argv) > 1 else 'x'
base = open('base/a1_down.txt').read(), open('base/a1_right.txt').read()
EYES = {'down': {4: {1: 'k', 6: 'k'}, 5: {1: 'k', 2: 'k', 5: 'k', 6: 'k'}}, 'right': {5: {5: 'k', 6: 'k', 7: 'k'}, 6: {5: 'k'}, 7: {10: 'k'}}}
A = {**{c: c for c in 'k.'}}
def parts(t): return re.split(r'(?m)^(?=part |@ )', t)
def rows(p): l = p.split('\n'); return l[0], [r for r in l[1:] if r and ' ' not in r], [r for r in l[1:] if r and ' ' in r]
olda = open('old/a.txt').read(); a1 = {}; blk = ''
for p in parts(olda):
    if p.startswith('@'): blk = p.split()[1]
    elif blk.startswith('a1'): h, r, _ = rows(p); a1[blk[3:], h.split()[1]] = (h, r)
bs = {}
for f, t in zip(('down', 'right'), base):
    for p in parts(t):
        if p.startswith('part'): h, r, _ = rows(p); bs[f, h.split()[1]] = r
def light(part, f, y, x, first):
    d = x - first
    if part == 'head': return (1 <= y <= 4 and d < 2) if f == 'down' else (1 <= y <= 4 and 0 < d < 4 - y // 3) or (y == 1 and d < 6)
    if part == 'body' and f == 'down': return 1 <= y <= 3 and d < 2
    if part == 'arm': return y in (0, 1) and d < 3
    if part == 'legs': return s_ == 'a' and d < 1 and y in (1, 2, 3)
    if part == 'body': return s_ == 'a' and y in (1, 2) and d < 2
    return False
def skin(s, part, f, rs, hood=0):
    global s_; s_ = s
    out = []
    for y, r in enumerate(rs):
        first = min([x for x, c in enumerate(r) if c != '.'] or [0]); last = max([x for x, c in enumerate(r) if c != '.'] or [0]); q = ''
        for x, c in enumerate(r):
            if c in 'k.': q += c; continue
            if s == 'a': c = {'W': 'y', 'y': 'n' if part != 'arm' else 'n', 'n': 'n'}[c]
            if s == 'b': c = {'W': 'y', 'y': 'p', 'n': 'w' if x >= last - (1 if part == 'head' else 0) or part in ('legs',) and x > 6 else 'p'}[c]
            if s == 'c': c = {'y': 'y', 'b': 'n', 'n': 'n' if part == 'legs' or (f == 'down' and x == last) else 'k'}[c]
            if c == 'y' and light(part, f, y - hood, x, first): c = 'W' if s != 'c' or (part == 'head' and y - hood in (1, 2) and x == first) else 'y'
            q += c
        out.append(q)
    return out
def eyes(rs, f, dy=0, dx=0, ring=None):
    g = [list(r) for r in rs]
    for y, d in EYES[f].items():
        for x, c in d.items(): g[y + dy][x + dx] = c
    if ring:
        for y in range(len(g)):
            for x in range(len(g[y])):
                if g[y][x] in 'n' and any(0 <= y + b < len(g) and 0 <= x + a < len(g[y]) and (y + b - dy) in (4, 5, 6, 7) and g[y + b][x + a] == 'k' and (a, b) != (0, -1) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) and 3 <= y - dy <= 8 and x - dx < (7 if f == 'down' else 11): g[y][x] = ring
    return [''.join(r) for r in g]
for s in 'abc':
    t = open(f'old/{s}.txt').read(); out = []; b = ''
    t = t.replace('copy a1_down -\n', '').replace('copy a1_right -\n', '')
    if s == 'c':
        for f in ('down', 'right'):
            i = olda.index(f'@ a1_{f}\n') + len(f'@ a1_{f}\n'); j = olda.index('part legs', i); t = t.replace(f'@ c1_{f}\n', f'@ c1_{f}\n' + olda[i:j])
    for p in parts(t):
        if p.startswith('@'): b = p.split()[1]; out.append(p); continue
        if not p.startswith('part'): out.append(p); continue
        h, r, extra = rows(p); n = h.split()[1]; f = b[3:]; l = b[1]
        if l == '1' and n in ('head', 'body', 'legs', 'arm'):
            src = bs[f, n] if s == 'c' else a1[f, n][1]
            if n == 'head' and s == 'c' : src = bs[f, n]
            r = skin(s, n, f, src)
            if n == 'head': r = eyes(r, f, ring='y' if s == 'c' else None)
        elif s == 'a' and l == '3' and n == 'head':
            r = [q.replace('W', 'y') for q in r]; r = eyes(r, f, 3, 1 if f == 'down' else 3)
            if f == 'down': r[7:14] = ['.' + q + '.' for q in eyes(skin('a', 'head', f, a1[f, 'head'][1]), f)[4:11]]
            else: r[8:14] = ['...' + q for q in eyes(skin('a', 'head', f, a1[f, 'head'][1]), f)[5:11]]
        elif s == 'b' and n == 'feelers': r = [''.join({'p': 'w', 'w': 'p'}.get(c, c) for c in q) for q in r]
        elif s == 'a' and n in ('arm', 'body'):
            r = [q.replace('W', 'y') for q in r]
        elif s == 'b' and n in ('arm', 'limb') : r = [q.replace('y', 'p').replace('W', 'y') for q in r]
        elif s == 'c' and n in ('plates', 'plate', 'arm', 'shins', 'shin'):
            r = [re.sub('y', 'n', q).replace('WWW', 'Wyy' if n != 'arm' else 'yyy').replace('WW', 'yy').replace('W', 'y' ) if n != 'plates' and n != 'plate' else re.sub('y', 'n', q).replace('W', 'y') for q in r]
        out.append('\n'.join([h] + r + extra) + '\n')
    open(f'src/{s}.txt', 'w').write(''.join(out))
