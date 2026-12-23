# sets.py [sets]: the man is r6_zombie's e 1 to the px (body, head, ring); a set is where the blade sits in him; chain.py's chain lies behind
import sys
from eng import *
sys.path.insert(0, D + '/base'); import r6sets
import math
import chain as C
def mir(g, c): return {(c - x, y): v for (x, y), v in g.items()}
# hilts, the pommel first; the px marked by * is where the blade's first light px goes on
STEEP = {1: '''
.oo
.uw
..uw.o
..uwoo
.ooou*
.oo
''', 2: '''
oo
uw
.uw
.uw..o
..uwoo
.ooou
oou*
''', 3: '''
.oo
ouuo
.uuw
..uw
..uuw...o
...uw.ooo
...uooou
..ooouu
oooou*
.uu
'''}
DIAG = {1: '''
.oo
ouu
.uuw..o
..uwoo
...ou
..ou*
..u
''', 2: '''
.oo
ouu
.uuw...o
..uuw.oo
...uwoou
....oou
...oou*
...uu
''', 3: '''
.oo
ouuo
ouuw
.uuuw....o
...uuw..oo
....uuwoou
.....uoou
.....oou*
....oou
...oou
...uu
'''}
FLAT = {1: '''
.....o
o....o
uuuuuo*
uwwwwu
.....u
''', 2: '''
......o
......oo
o.....ou
ouuuuuou*
uwwwwwou
......uu
......uw
''', 3: '''
.......oo
.......oo
o......ou
ouuuuuuou*
ouwwwwwou
u......ou
.......uu
.......uw
'''}
RISE = {1: '''
.oo...o
ouuu.oo
uwwuuou
..wwwou*
....ouu
....uw
''', 2: '''
.oo
ouuu...oo
uwwuuu.oo
..wwwuuou
....wwoou*
......ou
.....ouu
.....uw
''', 3: '''
.oo
oouu.....oo
ouuuuu...oo
.uwwuuuuoou
...wwwuuuou
.....wwwoou*
........ou
.......oou
.......uu
.......ww
'''}
DROOP = {1: '''
.....o
.....oo*
oouuuou
ouwww.ou
.u....uw
''', 2: '''
......o
......oo
......oo*
...uuuou
oouuwwwou
ouww...ou
.u.....uw
........w
''', 3: '''
.......o
.......oo
.......oo*
....uuuuou
oouuuuuwou
oouuwwwwou
uuww....ou
.uu.....uw
.........w
'''}
def hilt(t, x, y):
    """laid so that its * falls on x, y"""
    rows = t.strip('\n').split('\n'); j = next(j for j, r in enumerate(rows) if '*' in r); i = rows[j].index('*')
    return {(x + a - i, y + b - j): c for b, r in enumerate(rows) for a, c in enumerate(r) if c not in '.*'}
def shade(g, near, dark={'W': 'y', 'y': 'b', 'b': 'n'}):
    return {k: (dark.get(c, c) if near(*k) else c) for k, c in g.items()}
def lever(inner, outer, b, late, d):
    """the blade inside him goes with the chest; the heavy hilt follows a frame late, by d. inner reaches one px under outer"""
    def f(i, x, y):
        q = x - d[0] * late[i], y - b[i] - d[1] * late[i]
        return q if late[i] and q in outer else (x, y - b[i]) if (x, y - b[i]) in inner or not late[i] else (-9, -9)
    return f
LATE = (0, 0, 0, 0, 0, 1, 1, 1)   # the chest is down in frames 4 to 6
class Set: pass
def blades(k, f, l):
    """-> back px, hilt px, d of the lever, front px (over the trunk), cloth px, over: the blade lies over the trunk, not behind it"""
    s = Set(); s.over = False; s.front = {}; s.cloth = {}; s.back = {}; s.d = (0, 1); w = {1: 'Wb', 2: 'Wyb', 3: 'Wyb'}[l]; dn = f == 'down'
    if k == 'a' and dn:
        n = {1: 4, 2: 6, 3: 8}[l]; s.b = line(26 - (n + 1) // 2, 37 - n, 26, 37, w); s.h = hilt(STEEP[l], 26 - (n + 1) // 2, 37 - n); s.d = (-1, 0); s.near = lambda x, y: y > 33
        s.cloth = {(28, 36): 'k', (29, 37): 'w', (28, 38): 'w'}
        if l == 3: s.front = px('40 Wyb\n41 .Wy\n42 ..W', 31); s.cloth.update({(30, 39): 'w', (29, 38): 'w', (34, 38): 'n', (31, 39): 'k', (32, 39): 'k', (33, 39): 'k'})
    if k == 'a' and not dn:
        n = {1: 3, 2: 4, 3: 6}[l]; s.b = line(28 - n, 38 - n, 28, 38, w if l == 1 else 'Wyb' if l == 2 else 'WWyb'); s.h = hilt(DIAG[l], 28 - n, 38 - n); s.near = lambda x, y: x > 26
        s.cloth = {(28, 37): 'k', (28, 38): 'k', (29, 38): 'k', (28, 39): 'w', (29, 37): 'w'}
        if l == 3: s.front = px('40 WWb\n41 .Wyb\n42 ..WW', 35); s.cloth.update({(34, 39): 'k', (35, 39): 'k', (34, 38): 'w'})
    if k == 'b' and dn:
        n = {1: 1, 2: 3, 3: 5}[l]; s.b = line(26 - (n + 1) // 2, 34 - n, 27, 35, w[::-1]); s.h = hilt(STEEP[l], 26 - (n + 1) // 2, 34 - n); s.d = (1, 0); s.near = lambda x, y: y > 32
        s.b, s.h = mir(s.b, 64), mir(s.h, 64)
        if l == 3: s.front = px('39 .W\n40 Wyb\n41 .b', 31); s.cloth = {(30, 38): 'w', (34, 38): 'w', (31, 38): 'k', (33, 38): 'k', (32, 38): 'k', (30, 39): 'k', (34, 39): 'k'}
    if k == 'b' and not dn:
        n = {1: 3, 2: 4, 3: 5}[l]; s.b = {(28 - i, 37 + j - i // 2): c for i in range(n + 1) for j, c in enumerate(w)}; s.h = hilt(RISE[l], 28 - n, 37 - n // 2); s.near = lambda x, y: x > 25
        s.cloth = {(28, 37): 'k', (28, 38): 'k', (28, 39): 'w', (29, 37): 'w'}
        if l == 3: s.front = px('40 WWb\n41 .yyW\n42 ..b', 36); s.cloth.update({(35, 39): 'k', (35, 40): 'k', (35, 41): 'k', (34, 39): 'w'})
    if k == 'c' and dn:
        n = {1: 2, 2: 3, 3: 5}[l]; s.b = {(27 - i, 37 + j - (i + 1) // 3): c for i in range(n + 1) for j, c in enumerate(w)}; s.h = hilt(FLAT[l] if l < 3 else RISE[l], 27 - n, 37 - (n + 1) // 3); s.near = lambda x, y: x > 24
        if l == 3: s.back = px('38 WWWW\n39 yyyyW\n40 bbb', 38)
    if k == 'c' and not dn:
        n = {1: 2, 2: 4, 3: 5}[l]; s.over = True; s.d = (0, 1); s.near = lambda x, y: x > 28
        s.b = {(30 - i, 36 + j - (i > 2)): c for i in range(n + 1) for j, c in enumerate(w)}; s.h = hilt(FLAT[l], 30 - n, 36 - (n > 2))
        s.cloth = {(28, 39): 'k', (28, 40): 'k', (28, 41): 'k', (31, 36): 'k', (31, 37): 'k', (31, 38): 'k', (32, 37): 'w', (32, 38): 'w'}
        if l == 3: s.front = px('37 WWW\n38 yyyW\n39 .bb', 36)
    s.b = shade(s.b, s.near)
    return s
# where a chain hangs from, off the middle of his feet (31.5, 46): right, down the ground, up.
HANG = {('down', 'wrist'): (-7.4, 0.9, 4.4), ('right', 'wrist'): (-3.0, 0.8, 4.2), ('down', 'ankle'): (4.5, -0.6, 0.6), ('right', 'ankle'): (0.5, -1.2, 0.6)}
KIND = {'wrist': 'ring', 'ankle': 'bolt'}
def hang(f, part, foot, up=0.0): x, y, z = HANG[f, part]; return foot[0] + x, foot[1] + y, z + up
# how he came to where he stands in the strips: how the chain lay (degrees, bend, half waves), then steps (ticks, dx, dy)
FLAT_LAY = (6, -14, 2, ((3, 0, 1), (8, -1, 0)))   # c: low, under the sword's point
CAME = {('right', 'wrist'): (172, 0, 2, ((24, .7, 0),)), ('right', 'ankle'): (150, 0, 1, ((36, .5, 0),)),
        ('down', 'wrist'): (174, 34, 2, ((3, 0, 1), (3, 1, 0))), ('down', 'ankle'): (-4, 45, 2, ((3, 0, 1), (3, 1, 0))),
        ('down', 'ankle', 'c'): FLAT_LAY, ('right', 'ankle', 'c'): (156, 0, 1, ((36, .5, 0),))}
def lay(a, ang, bow, half, n):
    p = [a]
    for i in range(1, n + 1): x, y, _ = p[-1]; t = math.radians(ang + bow * (math.sin if half == 2 else math.cos)(i / n * half * math.pi)); p.append((x + 2.9 * math.cos(t), y - 2.9 * math.sin(t), 0.0))
    return C.Chain(p)
def settled(f, parts, b, k='', per=9):
    """he comes, he stands, 120 ticks later the chains have settled; then one breath of eight frames, per ticks each"""
    way = {p: CAME.get((f, p, k), CAME[f, p]) for p in parts}; ch = {}; steps = way[parts[-1]][3]; foot = [31.5 - sum(n * dx for n, dx, _ in steps), 46 - sum(n * dy for n, _, dy in steps)]
    for p in parts: ch[p] = lay(hang(f, p, foot), *way[p][:3], C.LINKS[p])
    def tick(up=0):
        for p in parts: ch[p].tick(hang(f, p, foot, up if p == 'wrist' else 0))
        if len(parts) > 1: C.apart(*ch.values())
    for n, dx, dy in steps:
        for _ in range(n): foot[0] += dx; foot[1] += dy; tick()
    for _ in range(120): tick()
    out = {p: [] for p in parts}
    for i in range(24):
        for _ in range(per): tick(-b[i % 8])
        if i >= 16:
            for p in parts: out[p].append([q[:] for q in ch[p].p])
    return out
class At:
    def __init__(s, p): s.p = p
def chains(k, l, f, b): return [[C.draw(At(p), KIND[part]) for p in fr] for part, fr in settled(f, ('wrist', 'ankle')[:l - 1], b, k).items()]
def each(fr, front, base=46.6):
    """the links before him or behind him, eight frames"""
    return [merge(*([q for y, q in f if (y > base) == front] or [{}])) for f in fr]
CUFF = {'down': px('44 yWyb\n45 ybbn', 33), 'right': px('44 yWb\n45 ybn', 33)}
# the walk, six frames of 8 ticks as the player's, his rise too (a row up in frames 2 and 5). legs, what the arm and the chained foot do
A = '42 .....nnnnnn\n43 .....nnnnnn\n44 .....nn..nn\n45 .....nn..uw\n46 ....uuu'; B = '42 .....nnnnnn\n43 .....nnnnnn\n44 .....nn..nn\n45 .....uu..nn\n46 .........uww'
T = '42 .....nnnnnn\n43 .....nnnnnn\n'
WALK = {'down': (A, A, LD0 := r6sets.LD, B, B, LD0),
        'right': (T + '44 ....nnn.nnn\n45 ...nnn...nnn\n46 ...ww....uuuu', T + '44 .....nnnnnn\n45 ....nn.nnn\n46 ....ww.uuuu', T + '44 .....nnnnnn\n45 .....nnn.ww\n46 .....uuuu',
                  T + '44 ....nnn.nnn\n45 ...nnn...nn\n46 ...uuu...www', T + '44 .....nnnnnn\n45 ....nnn.nn\n46 ....uuuu.ww', T + '44 .....nnnnnn\n45 .....nnnnn\n46 ....uuu.www')}
STEP = (1, 1, 0, 1, 1, 0, 0, 0); STEP_HEAD = (0, 1, 1, 0, 1, 1, 0, 0); STEP_LATE = (0, 0, 1, 0, 0, 1, 0, 0)
ARM = {'down': (0,) * 8, 'right': (-1, -1, 0, 1, 1, 0, 0, 0)}
ANKLE = {'down': ((0, -1), (0, -1), (0, 0), (0, 0), (0, 0), (0, 0)), 'right': ((-5, 0), (-4, 0), (0, -1), (0, 0), (0, 0), (0, 0))}
def make(k, f, l, chains_=True, walk=False):
    F = r6sets.make('e', f, 1); BR, HD_, LT_ = (STEP, STEP_HEAD, STEP_LATE) if walk else (r6sets.BR, r6sets.HD, LATE); s = blades(k, f, l); F.s = s
    if walk:
        L0 = F.l; legs = [px(t) for t in WALK[f]]; F.l = [({}, None, 'lrud', legs + legs[:2]), (L0[1][0], squeeze(BR, 36, 43), L0[1][2])]
        sway = lambda i, x, y: (x - ARM[f][i] * (y >= 39), y - BR[i])
        F.l += [(g, sway, ink) for g, _, ink in L0[2:-1]] + [(L0[-1][0], shift(HD_), L0[-1][2])]
    outer = set(s.h) | {q for q in s.b if min(abs(q[0] - a[0]) + abs(q[1] - a[1]) for a in s.h) < 4}
    lay_ = (merge(s.b, s.h), lever(set(s.b), outer, BR, LT_, s.d), 'lrud')
    if s.over: F.l.insert(len(F.l) - 1, lay_)
    else: F.l.insert(0, lay_)
    if s.back: F.l.insert(0, (s.back, shift(BR), 'lrud'))
    head = F.l.pop()
    if s.cloth: F.add(s.cloth, shift(BR), '')
    if s.front: F.add(s.front, shift(BR), 'lrud')
    if l == 3:
        if walk: c = [{(x + a, y + b): v for (x, y), v in CUFF[f].items()} for a, b in ANKLE[f]]; F.l.append(({}, None, 'lr', c + c[:2]))
        else: F.add(CUFF[f], still, 'lr')
    F.l.append(head)
    if chains_ and l > 1:
        for fr in chains(k, l, f, BR)[::-1]:
            F.l.insert(0, ({}, None, 'lrud', each(fr, False)))
            F.l.append(({}, None, 'lrud', each(fr, True)))
    return F
if __name__ == '__main__':
    for k in (sys.argv[1] if len(sys.argv) > 1 else 'abc'):
        for f in ('down', 'right'):
            for l in (1, 2, 3):
                glyph.save(make(k, f, l).frames(), 'r7_zombie', f'{k}_{f}_{l}')
                glyph.save(make(k, f, l, False).frames(), 'r7_zombie/body', f'{k}_{f}_{l}')   # him alone, without the chains
