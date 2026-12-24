# moth.py: round 2, The Moth: he wears its two wings, one folded over the other down his back, and the back learns to look. 2 a pale soft ruff; 3 two short wine wings, dusty edges,
# his own red cape under them; 4 the wings long and black, two lids shut on them, half open on a heavy; 5 torn, their hem pale, the ruff high, his scarf long, and on every blow they fly out behind him and stare.
# All cloth is drawn by hand at rest and bent as it moves (bend); a blow lays it out behind him (flung).
from him import *
from collections import deque
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); BIG = ('l3', 'heavy', 'heavy2')
def grid(text, x0=-10, y0=0): return {(x0 + x, y0 + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r.strip()) if c != '.'}
def rows_(text): return [r.strip() for r in text.strip('\n').split('\n')]
def mir(px): return {(-1 - x, y): c for (x, y), c in px.items()}
def clamp(v, a, b): return max(a, min(b, v))
# ---- the ruff, first row one above his neck row, first column x -10
RUFF = {
('down', 2): grid('''
...e............e...
...eerrrrrrrrrreu...
..eueerrrrrrueeuu...
..eeueeurrueeueuw...
..wueeueeueeueeuw...
...wuwueuueuwuuw....
......w.uw.w........''', y0=-1),
('down', 3): grid('''
...e............e...
...eerrrrrrrrrreu...
..euueerrrrueeuuu...
..wuweueurueuwuuw...
....w..w..w..w......''', y0=-1),
('down', 4): grid('''
..ee............e...
..eeerrrrrrrrrreeu..
.eeueerrrrrrueeueu..
.eueeueurrrueeueuuw.
.wueeueurrruueeueuw.
..wuwuw.rrr.wuwuuw..
....w...kr....w.....''', y0=-1),
('down', 5): grid('''
..ee............eu..
.eeeerrrrrrrrrreeuu.
.eeeeerrrrrrueeeuuu.
.eeueueurrrueueuuuw.
.ueuweuerrruuwueuuw.
..wu.wukrrkrwu.wuw..
...w...rrkkrr...w...
.......rrkkrr.......
.......rr..rr.......
.......r...kr.......
.......r............''', y0=-1),
('up', 2): grid('''
....rrrrrrrrrrrr....
...eeeeeeeeeeeuu....
..eeueeueeeueeuuuu..
..eueeueeueeueeuuw..
..wueuueuueueuuuuw..
...w.uw.wuw.wuw.w...
......w..w...w......''', y0=-1),
('up', 3): grid('''
....rrrrrrrrrrrr....
...eeeeeeeeeeeuu....
..eueeueeeueeueuuu..
..wuewuuewueuwuuuw..
....w..w..w..w.w....''', y0=-1),
('up', 4): grid('''
....rrrrrrrrrrrr....
..eeeeeeeeeeeeeeuu..
.eeueeueeeueeueeuuu.
.weuwueuweuuwueuwuw.
..w..uw..uw..uw..w..''', y0=-1),
('up', 5): grid('''
..eerrrrrrrrrrrreu..
.eeeeeeeeeeeeeeeeuu.
.eeeueeeueeeueeeuuu.
.ueuweuwuewueuwueuw.
..w..w..w...w...w...''', y0=-1),
('right', 2): grid('''
...ee...............
..eeeerrrr..........
..eueeueeu..........
..eeueeueu..........
..wueeuuuw..........
...wuwueuw..........
......w.w...........''', y0=-1),
('right', 3): grid('''
...ee...............
..eeeerrrr..........
..eueeueeur.........
..wuwueuwuw.........
....w..w.w..........''', y0=-1),
('right', 4): grid('''
..eee...............
.eeeeerrrr..........
.eueeueeurrr........
.eeueeueuurr........
.wueuueuuwr.........
..w.uw.uw...........''', y0=-1),
('right', 5): grid('''
..eee...............
.eeeeerrrr..........
.eeeeeeeurrr........
.eueeeeueurrr.......
.eueueuueurrr.......
.wuewuwuwrrrr.......
..wu.w.w.rr.........
...w.....rrr........
..........rr........
..........r.........''', y0=-1),
}
# ---- the two wings at rest, first row one under his neck row. from behind the right one lies over the left, its edge runs aslant; from the side one; from the front their edges
WING = {
('up', 3): grid('''
....wwwwwwwwwwww....
....wwwwwwwwwuww....
...wwwwwwwwwuwwww...
...wwuuwwwwwuwwuw...
...wuwwuuwwuwuuww...
...wwwwwwuwuwwwwuu..
..uuwwwwwuuwwwwuuu..
..uuuuuuu..uuuuuu...'''),
('up', 4): grid('''
....kkkkkkkkkkkk....
...kkkkkkkkkkkkkk...
...kkkkkkkkkwkkkk...
..ukkkkkkkkkwkkkku..
..ukkkkkkkkwkkkkku..
..ukkkkkkkkwkkkkku..
..uukkkkkkwkkkkkuu..
..wuuuukkwuukkuuuw..
...wwuuuuwwuuuuww...'''),
('up', 5): grid('''
....kkkkkkkkkkkk....
...kkkkkkkkkkkkkk...
..kkkkkkkkkkwkkkkk..
..ekkkkkkkkkwkkkku..
..ekkkkkkkkwkkkkku..
..ekkkkkkkkwkkkkku..
.eekkkkkkkwkkkkkkuu.
.ekkkkkkkkwkkkkkkku.
.eeekkkeekuekkkuuuu.
.e.eeeee..eeuuuu..u.
.e..ee......uu....u.'''),
('right', 3): grid('''
....wwwwwwwu........
....wwwwwwwu........
...wwwwwwwwu........
...wuuwwwwu.........
..wuwwuuwwu.........
..wwwwwwuu..........
..uwwwwuu...........
.uuuuuu.............
.eu.................'''),
('right', 4): grid('''
....kkkkkkku........
...kkkkkkkku........
...kkkkkkkku........
..ukkkkkkku.........
..ukkkkkkku.........
..ukkkkkkku.........
..uukkkkuu..........
..wuuuuuu...........
...wwww.............'''),
('right', 5): grid('''
....kkkkkkkkk.......
...kkkkkkkkkk.......
..kkkkkkkkkkk.......
..ekkkkkkkkk........
..ekkkkkkkkk........
.eekkkkkkkkk........
.ekkkkkkkkee........
eeekkeekkeu.........
ee.eee.eee..........
e...e...e...........'''),
('down', 3): grid('''
...wwwu......uwww...
...wwwu......uwww...
...wwwu......uwww...
...uwwu......uwwu...
...wuu........uuw...
..wwwu........uwww..
..uuu..........uuu..'''),
('down', 4): grid('''
...kkkkkk..kkkkkk...
...kkkkkk..kkkkkk...
..kkkkkkk..kkkkkkk..
..ukkkkk....kkkkku..
..ukkkkk....kkkkku..
..ukkkkk....kkkkku..
..uukkku....ukkkuu..
..wuuuu......uuuuw..'''),
('down', 5): grid('''
..kkkkkk....kkkkkk..
..kkkkkk....kkkkkk..
..kkkkkk....kkkkkk..
..ekkkkk....kkkkku..
..ekkkkk....kkkkku..
.eekkkkk....kkkkkuu.
.ekkkkkk....kkkkkku.
.eekekku....ukkukuu.
.e.eeuu......uuuu.u.
.e..e..........u..u.'''),
}
HOLD = 3                                             # rows under the ruff that never lift: there the wings are sewn on
# ---- the eyes, the left one (its inner end is the lower one), the other mirrored. shut, a crack, half, the stare
EYE = {4: [rows_('''
.uu.....
..wuuw..
...wwuu.
.....w..'''), rows_('''
.uu.....
.wwuuw..
..swwuu.
...kssu.'''), rows_('''
.uu.....
.wwuuu..
.sswwuu.
..skksw.
...sss..''')], 5: [rows_('''
.uu.....
..wuuw..
...wwuu.
.....w..'''), rows_('''
.uu.....
.wwuuu..
.sswwuu.
..skssu.
....ss..'''), rows_('''
.uu.....
ssuuuu..
.skkuuu.
.skksss.
..ssss..'''), rows_('''
.ss.....
sssss...
sskkss..
.skksss.
..sssss.
....ss..''')], 6: [rows_('''
.uu.....
..wuuuw.
...wwuuu
.....ww.'''), rows_('''
.uu.....
.wwuuuw.
.sswwuuu
..sskksu
....sss.'''), rows_('''
.ss.....
ssuuuu..
.sskkuuu
.ssskkss
..ssssss
....sss.'''), rows_('''
.ss.....
sssss...
ssskkss.
.sskkkss
.ssskkss
..ssssss
....sss.''')], 7: [rows_('''
..uu..
wuuuw.
uuww..
.w....'''), rows_('''
..uu..
wuuuww
uuwws.
.skss.
..ss..'''), rows_('''
...ss.
.uuuss
uukkss
sskks.
.ssss.
.sss..'''), rows_('''
...ss.
.sssss
sskkss
sskks.
ssskss
.ssss.
..ss..''')]}
EYEAT = {4: 2, 5: 2}                                 # the first row of the eyes on the wings
# ---- the wings thrown out behind him by a blow to the right: his back comes round to us. last column where they are sewn on (x -2), first row 4 over his neck row
FLUNG = {3: grid('''
.............uuuu...
.........uuuuwwwwuu.
......uuuwwwwwwwwwww
.....uwwwwwuuwwwwwww
......uwwuuwwuuwwwww
......uuwwwwwwwuuwww
........uuwwwwwwwwww
..........uuuwwwwwr.
.............uuurrr.
...............rrr..''', -21, -4), 4: grid('''
..uuu...............
.uukkuuuu...........
.ukkkkkkkuuuu.......
.uukkkkkkkkkkuuuu...
..ukkkkkkkkkkkkkkuu.
..ukkkkkkkkkkkkkkkkk
..uukkkkkkkkkkkkkkkk
...ukkkkkkkkkkkkkkkk
...uukkkkkkkkkkkkkk.
....uuwkkkkkkkkkkkr.
......uuwwkkkkkkrrr.
.........uuuuwwurr..
.............uurrr..''', -21, -4), 5: grid('''
.ee..e..............
.eekeeeee...........
..ekkkkkkeeee.......
.eekkkkkkkkkkeee....
..ekkkkkkkkkkkkkeeu.
.eekkkkkkkkkkkkkkkkk
eeekkkkkkkkkkkkkkkkk
..ekkkkkkkkkkkkkkkkk
.eekkkkkkkkkkkkkkkk.
..uukkkkkkkkkkkkkkr.
.uu.uukkkkkkkkkkkrrr
.u...uuukkkkkkwurrr.
.......uu.uuuwu.rrr.
..............rrr...''', -21, -4)}
FLUNGEYE = {4: (-19, -2, -11, -1), 5: (-19, -2, -10, -1)}      # first px of the two eyes on it

def seen_from(fr):                                   # the side of him a frame shows: in the spin and some casts not the way he faces
    if fr.act == 'roll' or fr.act in ('idle', 'walk', 'run'): return fr.dir
    e = [x for (x, y), c in fr.px.items() if c == 'W' and fr.part[x, y] == 'face']; n = sum(a == 'face' for a in fr.part.values()); mid = (fr.head[0] + fr.head[1]) / 2
    return ('up' if n < 4 else fr.dir) if not e else 'down' if max(e) - min(e) > 3 else 'right' if e[0] > mid else 'left'
def move_(h):                                         # once a frame: how far the hem lags, how high it flies, how wide it is blown, how far the eyes are open, how the ruff bobs
    m = h.mem
    if 'x' not in m: m.update(x=0., vx=0., lift=0., vl=0., flare=0., vf=0., eye=0., stare=0, bob=0., vb=0., whip=0., vw=0., open=0, till=0, at=None, hist=deque([0.] * 8, 8), dir=h.dir)
    if m['at'] == h.t: return m
    m['at'] = h.t; sp = min(3.6, math.hypot(h.vx, h.vy)); going = h.act in ('walk', 'run', 'roll'); hit = h.arc is not None
    if m['dir'] != h.dir: m['dir'] = h.dir; m['x'] *= -.2; m['vx'] = -1.6 if h.dir in ('right', 'down') else 1.6; m['vl'] += .12; m['hist'] = deque([m['x']] * 8, 8)
    aim = -clamp(h.vx, -3.6, 3.6) * (1.9 if not hit else .5) + math.sin(h.t * .07) * .5 + (1.9 * math.sin(h.i * 1.047 + .6) * min(1, sp / 2) if going and h.act != 'roll' and abs(h.vy) > abs(h.vx) else 0); m['vx'] = (m['vx'] + (aim - m['x']) * .16) * .74; m['x'] = clamp(m['x'] + m['vx'], -8, 8)
    aim = (sp / 3.6) * (.5 if abs(h.vx) > abs(h.vy) else .45 if h.vy < 0 else .6) * going * (1 + .3 * math.cos(h.i * 2.1)); m['vl'] = (m['vl'] + (aim - m['lift']) * .16) * .72; m['lift'] = clamp(m['lift'] + m['vl'], 0, 1)
    m['vf'] = (m['vf'] + (sp / 3.6 * .22 * going - m['flare']) * .18) * .72; m['flare'] = clamp(m['flare'] + m['vf'], -.15, .5)
    beat = -1 if going and h.act != 'roll' and h.i % 3 == 0 else .5 if going else 0; m['vb'] = (m['vb'] + (beat - m['bob']) * .3) * .7; m['bob'] = clamp(m['bob'] + m['vb'], -1.6, 1.6)
    aim = ((.8 if m.get('big') else .6), 1.35, 1.35, .9, .45)[h.ph] if hit else .64 + .07 * math.sin(h.i * 1.047) if h.act == 'run' and abs(h.vx) > abs(h.vy) else 0; m['vw'] = (m['vw'] + (aim - m['whip']) * (.46 if m.get('big') and h.ph in (1, 2) else .16 if m.get('big') and h.ph == 0 else .34 if hit else .24)) * .74; m['whip'] = clamp(m['whip'] + m['vw'], -.4, 1.25 if hit or m['whip'] > .76 else .76); m['stare'] = h.t >= m['open'] and h.t < m['till']
    m['eye'] = min(m.get('cap', 3), m['eye'] + m.get('fast', 1.2)) if m['stare'] else max(0, m['eye'] - .34); m['hist'].appendleft(m['x']); return m
def off(m, v, t, k=1.0): return m['hist'][round(v * 5)] * v ** 1.25 * k + math.sin(t * .5 - v * 4.2) * v * (.2 + .7 * m['lift'])
def bend(pic, m, t, ax, y0, k=1.0, lift=0., wide=0., pin=0):      # a drawn cloth hung from its first rows: the hem lags, rises (rows drawn together) and widens round pin
    H = max(y for _, y in pic); n = max(HOLD + 1, H - round(lift * (4 if k == 1 else 2.4))); out = {}; dx = {}
    for y in range(n + 1):
        v = max(0, y - HOLD + 1) / (n - HOLD + 1); r = y if y < HOLD else HOLD + round((y - HOLD) * (H - HOLD) / (n - HOLD)); d = round(off(m, v, t, k)); d = dx[y] = clamp(d, dx.get(y - 1, 0) - 1 - (k == 1), dx.get(y - 1, 0) + 1 + (k == 1)) if k == 1 else clamp(d, max(-2, dx.get(y - 1, 0) - 1), min(2, dx.get(y - 1, 0) + 1))
        for x in range(-34, 34):
            c = pic.get((round((x - d - pin) / (1 + wide * v)) + pin, r))
            if c: out[ax + x, y0 + y] = c
    return out, lambda x, r: (ax + x + dx[min(n, r)], y0 + r)
def eye_at(out, level, n, x, y, turn=False):         # an eye, whole, on the cloth: cut where the cloth ends
    for j, r in enumerate(EYE[level][n]):
        for i, c in enumerate(r.ljust(8, '.')[::-1 if turn else 1]):
            if c != '.' and (x + i, y + j) in out: out[x + i, y + j] = c
def opening(level, m): return min(len(EYE[level]) - 1, int(m['eye'] * (1 if level == 5 else .67) + .3))
def back_(level, m, t, ax, ny):
    out, to = bend(WING['up', level], m, t, ax, ny + 1, .8, m['lift'] + .5 * max(0, m['whip']), m['flare'] * .45 + .22 * max(0, m['whip']))
    if level > 3: n = opening(level, m); eye_at(out, level, n, *to(-8, EYEAT[level])); eye_at(out, level, n, *to(0, EYEAT[level]), True)
    return out
def side_(level, m, t, ax, ny): return bend(WING['right', level], m, t, ax, ny + 1, 1, m['lift'], clamp(m['flare'] - .3 * m['whip'], -.2, .6), 1)[0]
def front_(level, m, t, ax, ny):
    w = m['flare'] * .35 + .3 * max(0, m['whip']); return bend(WING['down', level], m, t, ax, ny + 1, .5, m['lift'] + .4 * max(0, m['whip']), w)[0]
def flung(level, m, t, ax, ny):                      # laid out behind him by the blow: it unfolds from the seam, its end comes later and sinks first
    q = clamp(m['whip'], .3, 1.05); late = clamp(1 - q, 0, 1); pic = FLUNG[level]; out = {}; sag = lambda d: round(late * (d / 19) ** 2 * 8 + math.sin(t * .6 - d * .3) * (.8 + 2.6 * late) * d / 19); tall = .72 + .28 * min(1, q)
    for d in range(round(20 * q)):
        s = -2 - round(d / q)
        for y in range(-6, 14):
            c = pic.get((s, round((y - 2) / tall) + 2))
            if c: out[ax - 2 - d, ny + y + sag(d)] = c
    if level > 3:
        n = min(opening(level, m), 3 if q > .7 else 1 if q > .5 else 0); a, b, c, e = FLUNGEYE[level]
        far = round((12 + (level == 5)) * q)
        for x, y, turn in ((a, b, False), (c, e, True)): d = far - (8 + (level == 5)) * turn; eye_at(out, (7 if turn else 6) if level == 5 else 4, n, ax - 2 - d - 4, ny + round((y - 2) * tall) + 2 + sag(d), turn and level == 4)
    return out
def ruff(level, V, m, ax, ny):                       # it sits on his shoulders; its outer tufts bob a px behind his step, a blow throws its loose back part out
    out = {}; b = m['bob']
    for (x, y), c in RUFF[V, level].items(): d = round(b * max(0, abs(x + .5 + 2 * (V == 'right')) - 4.5) / 4); out[x + ax, y + ny + d] = c
    if V == 'right' and level == 2 and m['whip'] > .3:
        for (x, y), c in list(out.items()):
            L = round(m['whip'] * (4.6, 2.2, 3.8, 1.6, 3)[y % 5] * clamp((ax - 3 - x) / 5, 0, 1))
            for k in range(1, 1 + L): out.setdefault((x - k, y - (k > 1)), 'w' if k == L and L > 1 else 'u' if k > 1 or y % 2 else 'e')
    return out
def under(fr, V, level):                             # him as he is; from behind, under long wings, his own cape ends higher and his boots are seen
    if V != 'up' or level < 4 or fr.act not in STRIPS: return dict(fr.px)
    px = {(x, y): c for (x, y), c in fr.px.items() if y < fr.feet - 3 or fr.part[x, y] not in ('cloth', 'ink')}; legs = frame(fr.act, 'down', fr.i) if fr.act in ('idle', 'walk', 'run') else None
    if legs is None: return dict(fr.px)
    d = fr.feet - legs.feet; px.update({(x, y + d): 'w' if c == 'u' else c for (x, y), c in legs.px.items() if y > legs.feet - 3 and c in 'uwk'}); return px
def keep(fr, V, ny):                                 # what no cloth may cover: face, hair, hands, and the ink round them
    top = {p for p, a in fr.part.items() if a in ('face', 'hair') and p[1] <= ny} if V != 'up' else {p for p, a in fr.part.items() if a in ('face', 'hair') and p[1] < ny - 2}; hand = {p for p, a in fr.part.items() if a == 'hand' and (V != 'up' or p[1] < ny)}
    q = top | hand; return q | {p for p, c in fr.px.items() if c == 'k' and any((p[0] + a, p[1] + b) in (top if p[1] < ny else hand) for a, b in N4)}
def flipped(fr):
    f = copy.copy(fr); f.px, f.part = mir(fr.px), mir(fr.part); f.head = (-1 - fr.head[1], -1 - fr.head[0], *fr.head[2:]); f.neck = (-1 - fr.neck[0], fr.neck[1]); f.hands = [(-1 - x, y) for x, y in fr.hands]; f.dir = 'right'; return f
def dress(h, fr, level):
    q = dress_(h, fr, level); mix = h.mem.get('mix')
    if mix:                                          # while a level comes over him: the new where mix(x, y) says so, else what he wore
        old = (dress_(h, fr, level - 1) if level > 2 else Look(dict(fr.px))).all(); q = Look({**{p: c for p, c in old.items() if not mix(*p)}, **{p: c for p, c in q.all().items() if mix(*p)}})
    if level > 3 and h.c.sc.night and h.mem['eye'] > .5:      # by night the eyes are a dull red of their own
        a = q.all(); q.glow = {p: 'r' if a.get((p[0], p[1] - 1)) != 's' else 'w' for p, c in a.items() if c == 's'}
    return q
def dress_(h, fr, level):
    m = move_(h); V = seen_from(fr)
    if fr.roll: return tumble(h, fr, level, m)
    left = V == 'left'
    if left: fr = flipped(fr); V = 'right'; m = {**m, 'hist': [-x for x in m['hist']]}
    ny = min(fr.neck[1], fr.head[2] + 11); ax = fr.head[0] + 6 if V == 'right' else round((fr.head[0] + fr.head[1] + 1) / 2); held = keep(fr, V, ny); behind = {}; body = under(fr, V, level); front = {}
    if level > 2:
        if V == 'up': front = back_(level, m, h.t, ax, ny)
        elif V == 'down': front = front_(level, m, h.t, ax, ny)
        elif m['whip'] > .32:
            behind = flung(level, m, h.t, ax, ny)
            if level > 3: gone = {p for p, a in fr.part.items() if a == 'cloth' and p[0] < ax - 3 and p[1] < ny + 7}; body = {p: c for p, c in body.items() if p not in gone and not (fr.part.get(p) == 'ink' and p[0] < ax - 2 and any((p[0] + a, p[1] + b) in gone for a, b in N4))}
        else: front = side_(level, m, h.t, ax, ny)
    front.update({p: c for p, c in ruff(level, V, m, ax, ny).items() if not behind or level == 2 or p[0] >= ax - 4 or p[1] < ny + 1 and p[0] >= ax - 7})
    front = {p: c for p, c in ink(front).items() if p not in held}
    if behind: behind = {p: c for p, c in ink(behind).items() if p not in body and p not in front}
    seen = {**behind, **body, **front}; behind.update({(x + a, y + b): 'k' for (x, y), c in seen.items() if c != 'k' for a, b in N4 if (x + a, y + b) not in seen})
    return Look(mir(body), mir(behind), mir(front)) if left else Look(body, behind, front)
TINY = {4: rows_("""
.wwww.
wwwwww
kwwwwk
.kkkk."""), 5: rows_("""
kkkk..
kskkk.
kskkkk
kskksk
.ksssk
..kkk.""")}
SPINE = {1: ((0, -10), (-4, -7), (-7, -3), (-9, 0)), 2: ((4, -11), (-1, -13), (-6, -10), (-9, -5)), 3: ((5, -3), (7, -8), (5, -14), (0, -18)), 4: ((0, -1), (4, -3), (7, -7), (8, -12)), 5: ((-3, -10), (-6, -6), (-9, -2), (-12, 0)), 6: ((-1, -10), (-5, -7), (-8, -3), (-10, 0)), 7: ((-1, -10), (-4, -7), (-7, -3), (-9, 0))}      # the roll to the right, frame by frame: his back from the nape to the hem
OVER = {'down': {1: (0, 16, 8, -14, 1), 2: (1, 16, 9, -10, 1), 3: (1, 18, 11, -9, 1), 4: (1, 18, 10, -7, 1), 5: (0, 20, 9, -5, 0), 6: (0, 20, 11, -6, 0), 7: (0, 18, 13, -7, 0)},      # to and from us: in front of him, wide, high, middle, upside down
    'up': {1: (0, 18, 11, -10, 0), 2: (0, 18, 11, -9, 0), 3: (0, 19, 10, -7, 0), 4: (0, 20, 9, -6, 0), 5: (0, 20, 9, -5, 1), 6: (0, 18, 11, -6, 1), 7: (1, 18, 11, -5, 0)}}
def tumble(h, fr, level, m):                         # the roll: cape and ruff go over with him, round his back from the nape to a hem that is flung; from the front the whole back comes by, both spots on it
    if fr.dir in OVER: return over_(h, fr, level, m)
    left = fr.dir == 'left'
    if left: fr = flipped(fr)
    S = SPINE[fr.i]; out = {}; fluff = {2: 2.6, 3: 2.8, 4: 3.1, 5: 3.5}[level]; end = {2: .3, 3: .84, 4: .92, 5: 1}[level]
    for x in range(-16, 13):
        for y in range(-23, 2):
            d, v, way = min((math.hypot(x - ax - (bx - ax) * q, y - ay - (by - ay) * q), (i + q) / 3, (x - ax) * (by - ay) - (y - ay) * (bx - ax)) for i, ((ax, ay), (bx, by)) in enumerate(zip(S, S[1:])) for q in [clamp(((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1)])
            if v < .3 and d <= fluff * (1.12 - .3 * noise2(x, y, 4)): out[x, y] = 'f'
            elif v < end and d <= lerp(2.6, 3.4, v) * (1 if v < end - .25 or level < 5 else .5 + .75 * noise2(round(d * (1 if way > 0 else -1)), 0, 2)):
                out[x, y] = 'r' if v > end - .1 and level < 4 else ('eu'[way < 0] if level == 5 else 'u') if d > 1.9 or v > end - .08 else 'k' if level > 3 else 'w'
    if level > 3:
        E = TINY[level]; ax, ay = S[1]; bx, by = S[2]; ex, ey = round(lerp(ax, bx, .55)) - 3, round(lerp(ay, by, .55)) - 2
        for j, r in enumerate(E):
            for i, c in enumerate(r):
                if c != '.' and out.get((ex + i, ey + j), 'f') != 'f': out[ex + i, ey + j] = c
    for (x, y), c in list(out.items()):
        if c == 'f': out[x, y] = 'w' if (x, y + 1) not in out or out.get((x, y + 1)) in 'wrk' else 'e' if ((x, y - 1) not in out or (x, y - 2) not in out or (x + y) % 3 == 0) and x <= S[0][0] + 2 else 'u'
    face = {p for p, a in fr.part.items() if a in ('face', 'hand')}; face |= {p for p, c in fr.px.items() if c == 'k' and any((p[0] + a, p[1] + b) in face for a, b in N4)}
    look = Look(dict(fr.px), {}, {p: c for p, c in ink(out).items() if p not in face}); return Look(mir(look.body), {}, mir(look.front)) if left else look
def over_(h, fr, level, m):
    before, W, H, cy, turned = OVER[fr.dir][fr.i]; calm = {**m, 'lift': 0, 'flare': 0, 'hist': [0] * 8, 'bob': 0, 'whip': 0, 'eye': 0}; pic = ruff(level, 'up', calm, 0, -11)
    if level > 2: pic = {**back_(level, calm, h.t, 0, -11), **pic}
    else: H = 5; cy += 3 if turned else -2
    if turned: pic = {p: {'r': 'w', 'e': 'u', 'u': 'w'}.get(c, c) for p, c in pic.items()}      # upside down it lies in the shade: a pale band there was a grin
    y0, y1 = min(y for _, y in pic), max(y for _, y in pic); out = {}
    for j in range(H):
        q = round(j / (H - 1) * (y1 - y0)); y = y1 - q if turned else y0 + q; k = W / 20 * (.8 if j in (0, H - 1) else 1)
        for x in range(-round(9 * k), round(9 * k)):
            c = pic.get((round(x / k), y))
            if c and cy - H // 2 + j < 2: out[x, cy - H // 2 + j] = c if before or c in 'uer' else 'w'
    shoe = {p for p, a in fr.part.items() if a == 'hand'}; shoe |= {p for p, c in fr.px.items() if c == 'k' and any((p[0] + a, p[1] + b) in shoe for a, b in N4)}; body = dict(fr.px); out = ink(out)
    return Look(body, {}, {p: c for p, c in out.items() if p not in shoe}) if before else Look(body, out)
# ---- the dust: small flat flakes that rock down, turn edge on and lie for a moment
FLAKES = [rows_(t) for t in ("""
eu.
uuw
.ww""", """
.uu
uww""", """
eu
.w""", """
uuuw
.ww.""")]
def flake(c, x, y, up, vx=0., vu=0., seed=0, wait=0):
    t0 = c.t + wait; p = random.Random(seed * 13 + t0 * 7); ph, w, wide, drop = p.uniform(0, 6), p.uniform(.15, .22), p.uniform(2.5, 4.5), p.uniform(.36, .52); F = FLAKES[p.randrange(4)]; out = lambda k: 1 - math.exp(-k / 6)
    at = lambda k: (x + vx * 6 * out(k) + (math.sin(ph + k * w) - math.sin(ph)) * wide * min(1, k / 9), up + vu * 6 * out(k) - drop * k * min(1, k / 10)); down = next((k for k in range(5, 200) if at(k)[1] <= 0), 200)
    def d(sc, t):
        k = t - t0
        if k < 0 or k > down + 14: return
        lies = k >= down; a, up_ = at(min(k, down)); edge = not lies and abs(math.cos(ph + k * w)) < .38; rows = F[-1:] if lies or edge else F
        sc.put(Cell({(i, j): 'w' if lies and (k > down + 7 or q == 'e') else q for j, r in enumerate(rows) for i, q in enumerate(r) if q != '.'}), a, y, lift=max(0, up_), shadow=False, z=-.4 if lies else 1)
    c.each.append(d)
def shed(c, h, level, n, way=0., up=0., spread=6, high=(4, 11)):      # n flakes off his ruff and cape, thrown his way or against it
    for i in range(n): q = noise2(i, h.t, 5); flake(c, h.x - 3 * h.f * (h.dir in ('left', 'right')) + (q - .5) * 2 * spread, h.y + 1 + i % 2, lerp(*high, noise2(i, h.t, 9)), way * (.5 + q), up * (.4 + .8 * noise2(i, h.t, 2)), i)
BREATH = [q.split('/') for q in ('.ee./eeeu/.uu.', '..ee./.eeeu/eeuu./.uu..', '..e.e./eeeeu./.eeuuu/..uu..', '.e..e./e.eu../..eu.u/.u..u.', 'e...u./..u.../....u.')]
def cloud(c, x, y, up, r, way, n=3):                 # dust beaten out of him: small breaths, one after the other, that drift off, sink and tear
    for i in range(n): breath(c, x + way * i * 5, y + (i % 2) * 2 - 1, up + (6, 2, 9, 4)[i % 4], way * (.6 + .45 * i), i * 2)
def breath(c, x, y, up, vx, wait):
    t0 = c.t + wait
    def d(sc, t):
        k = t - t0
        if 0 <= k < 13: sc.put(Cell({(a - 3, b - 1): q for b, r in enumerate(BREATH[(0, 1, 1, 2, 2, 2, 2, 3, 3, 3, 4, 4, 4)[k]]) for a, q in enumerate(r) if q != '.'}, True), x + vx * 7 * (1 - math.exp(-k / 6)), y, lift=max(0, up + 1.5 * math.sin(k / 3) - k * .45), shadow=False, z=-.2)
    c.each.append(d)
def live(c, h, level):
    m = move_(h)
    if h.act == 'idle' and (h.t + h.phase0 * 5) % {2: 74, 3: 58, 4: 46, 5: 27}[level] == 20: shed(c, h, level, 1)
    m['backed'] = m.get('backed', 0) + 1 if h.act == 'idle' and h.dir == 'up' else 0      # his back to us and quiet: the lids are not quite asleep
    if level > 3 and m['backed'] % 90 == 9: m['open'], m['till'], m['fast'], m['cap'] = h.t, h.t + (20 if level == 5 else 12), .3, 3 if level == 5 else 2.6
def step(c, h, level, run):
    m = h.mem; m['steps'] = m.get('steps', 0) + 1; every = {2: 4, 3: 3, 4: 3, 5: 2}[level]
    if (m['steps'] + level) % every == 0: shed(c, h, level, 2 if run and level == 5 else 1, -h.f * .25 * (h.dir in ('left', 'right')), .2 * run)
def rolled(c, h, level):
    m = move_(h); m['big'], m['cap'], m['fast'], m['open'], m['till'] = False, 3, 1.2, h.t, h.t + 13; shed(c, h, level, 1 + (level > 3), -h.f * .3, .5, 5, (3, 10))
    if level > 3: cloud(c, h.x - 5 * h.f, h.y - 1, 3, 2.8 if level == 4 else 3.2, -h.f * .5, 2)
def struck(c, h, level, move):                       # before a heavy the lids open slowly while he winds up; in a light one they snap open with the blow
    m = move_(h); big = move in BIG; wind = LIGHT[move][1] // 2; m['big'] = big; m['fast'] = .3 if big else 1.2; m['cap'] = 3 if big or level == 5 else 0; m['open'] = h.t + (1 if big else max(0, wind - 1)); m['till'] = h.t + wind + (17 if big else 13)
def landed(c, h, level, move, foe):                  # the blow beats the dust out of him: back over his shoulder in a light one, a dry breath past the foe in a heavy
    big = move in BIG; shed(c, h, level, min(3, level - 1 + big), -h.f * (.5 + .4 * big), .8 + .5 * big, 4, (7, 12)); m = move_(h); m['vl'] += .1 * big
    if big and level > 2: cloud(c, h.x - 13 * h.f, h.y - 1, 6, 2 + .35 * level, -h.f * .8, level - 2)
def gather(c, h, n, k, high=10):                     # dust comes in out of the air, round him and down on his shoulders
    for i in range(n):
        a0 = i * 2.4; q = clamp((k - i * .5) / 8, 0, 1)
        if 0 < q < 1: r = 21 * (1 - q) ** .8; a = a0 + q * 2.6; F = FLAKES[i % 3]; c.each.append(once(c, F, h.x + math.cos(a) * r, h.y + math.sin(a) * r * .5 + 1, high + 9 * (1 - q)))
def once(c, F, x, y, up):
    t0 = c.t
    def d(sc, t):
        if t - t0 < 1: sc.put(Cell({(i, j): q for j, r in enumerate(F) for i, q in enumerate(r) if q != '.'}), x, y, lift=up, shadow=False, z=1)
    return d
def opened(h, n, fast=.5, cap=3): m = move_(h); m['open'], m['till'], m['fast'], m['cap'] = h.t, h.t + n, fast, cap
def rise(c, h, level):                               # each time dust comes in and lies down on him; from 4 on the back wakes for a moment
    e = [-99]; x = h.x; h.arc = None; h.act = 'idle'
    if level == 2:                                   # it settles on his shoulders, from one side to the other; he shakes it off once, it stays
        h.dir = 'down'; h.set_level(2); h.mem['mix'] = lambda a, b: a < e[0]
        for k in range(12): gather(c, h, 9, k); e[0] = lerp(-12, 13, EASE['both'](max(0, k - 3) / 8)); yield
        h.mem.pop('mix')
        for k in range(8): h.x = x + (1, 1, -1, -1, 1, -1, 0, 0)[k]; k == 1 and shed(c, h, 2, 4, 0, .8, 9, (8, 11)); yield
    if level == 3:                                   # he turns his back: the bands run down the red out of the ruff, the hem kicks
        h.dir = 'up'; h.set_level(3); h.mem['mix'] = lambda a, b: b < e[0] + abs(a + .5) * .3
        for k in range(12): gather(c, h, 9, k, 8); e[0] = lerp(-12, 4, EASE['both'](max(0, k - 2) / 9)); yield
        h.mem.pop('mix'); move_(h)['vx'] = 4; shed(c, h, 3, 3, .3, .5, 8, (2, 5)); yield from h.stand(5); h.dir = 'left'; yield from h.stand(2)
    if level == 4:                                   # the brown closes from both sides to the seam; under it two lids: they part once, a crack, and shut
        h.dir = 'up'; h.set_level(4); h.mem['mix'] = lambda a, b: abs(a + .5) > e[0]
        for k in range(9): gather(c, h, 10, k + 2, 7); e[0] = lerp(12, -1, EASE['both'](k / 8)); yield
        h.mem.pop('mix'); opened(h, 6, .5, 1.9); yield from h.stand(9); move_(h)['vx'] = -4; shed(c, h, 4, 4, 0, .7, 9, (2, 8)); yield from h.stand(3)
    if level == 5:                                   # the lids open wide while the cloth goes dark round them; the dust is thrown off him all ways, the hem tears; they shut as he turns
        h.dir = 'up'; opened(h, 9, .4, 1.9); yield from h.stand(5); eye = 1.9; h.set_level(5); m = move_(h); m['eye'] = eye; opened(h, 12, .5); m['mix'] = lambda a, b: math.hypot(a + .5, (b + 5) * 1.2) < e[0]
        for k in range(5): e[0] = lerp(2, 19, k / 4); yield
        m.pop('mix'); m['vf'] = .9; m['vx'] = 3; [cloud(c, h.x + 12 * w + a, h.y + b, 1, 2.9, w * v, 2) for w, a, b, v in ((-1, 0, 2, .9), (1, 0, 2, .9), (-1, -2, -2, .6), (1, 2, -2, .6))]; [shed(c, h, 5, 4, w * .9, 1., 6, (3, 12)) for w in (-1, 1)]; c.stop = max(c.stop, 2); opened(h, 12); yield from h.stand(16); h.dir = 'left'; yield from h.stand(2)
    h.x = x
