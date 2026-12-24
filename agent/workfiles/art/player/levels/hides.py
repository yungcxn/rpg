# hides.py: set Many Hides: a patch a level, each off another beast, sewn over the red with pale sinew. his right side and his left never look alike.
# each beast has its own edge and moves in its own way: 2 rust fur, guard hair in points, on his right shoulder; 3 a small spotted hide, short and smooth, on the left, red and coarse stitches between the two;
# 4 a black scaled skin slung over chest and back, its long tail loose at his right hip; 5 a dusty fleece low on both shoulders, and the hem hangs in torn strips. the red scarf lies on top of all.
from him import *
def grid(x0, y0, text): return {(x0 + x, y0 + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r.rstrip()) if c not in '. '}
def mir(px): return {(-1 - x, y): c for (x, y), c in px.items()}
# ---- drawn by hand where he stands at rest: 0,0 between his feet; the neck's first red row is -10 (up: -11). each side its own drawing; ~ is a seam: his red shows, a stitch over every third px
G = dict(
rust_down=grid(-9, -12, '''
...oou
..ouuuu
.oouuuuu~
.ouuuuuuw~
oouuwuuuw~
ouuuwuuwuu~
ouuwuuuwuuw~
.uuwuuuwuuw~
ouuwuuwuuuw~
uuwwuuuwuuw
.uw..uuw.uw
.....uw..w
'''),
rust_right=grid(-9, -12, '''
....ooo
..ooouuuo
.oouuuuuu~
.ouuuuuuuuw~
oouuwuuuwuuw~
ouuuwuuuwuuw~
ouuwuuuwuuuw~
.uuwuuuwuuuw~
ouuwuuwuuuww~
uuwwuuuwwuuw
.uw..uuw.uuw
.....uw...w
'''),
rust_left=grid(1, -12, '''
...ooo
..oouuuo
.~ouuuuuu
..~uuuuuuo
..~uuwuuu
...~uwuuuu
...~uuuwuuo
....~uuwuu
....~uw.uuw
....~w...w
'''),
rust_up=grid(-1, -12, '''
...oooooo
.~ooouuuuo
~oouuuuuuu
~ouuwuuuwu
~ouuwuuuwuu
.~uuwuuwuuu
.~uuuwuuwuu
.~ouuwuuwuu
..~uuwuuuwu
..~uww.uuww
..~uw...uw
...w
'''),
spot_down=grid(0, -11, '''
.....ss
...sswwu
..ssssswu
.sswwsssu
.ssswwssu
.wwsssswu
.uwssswwu
.ussswwsu
..uuss.uu
...uu
'''),
spot_right=grid(-1, -10, '''
...sss
..sssss
.sswwsss
.sswwssu
.ssssssu
.sswwsswu
.uswwsssu
..sssswwu
...uss.u
....u
'''),
spot_left=grid(-5, -11, '''
....sss
..sswwss
.sssswwsu
.swwsssuu
.swwsswwu
.ssssswwu
.uswwsssu
.uswwsswu
.uusssswu
..us.uuu
...u
'''),
spot_up=grid(-9, -12, '''
....sss
..sswwsu
.ssswwsu
.swwsssu
.swwsswwu
.ssssswwu
.uswwsssu
.uswwsswwu
.uussssuu
..uss.uu
...u
'''),
gap_down=grid(-3, -8, '''
.rrr
.rrr
err
.ee
rrre
.rrr
.er
.ree
'''),
gap_right=grid(-4, -9, '''
..rrr
.rrrr
.err
.ree
.rrre
.rrrr
.err
..ee
'''),
gap_left=grid(1, -10, '''
....r
..rrrr
.rrerr
.rrree
.rrrrre
..rrrr
.err
..ee
..rre
.rrr
..rr
'''),
gap_up=grid(-2, -11, '''
.rrr
.rrr
.rrr
err
.ee
.rre
.rrr
.rrr
err
.ee
.rre
'''),
fleece_down=grid(-9, -11, '''
..WWe........WWe
.WWeue......WWeue
WWeuWWe..WWeuWWeuu
WWeuWWeuWWeuWWeueu
Weu.Weu.Weu.Weu.Wu
Wu..Wu..Wu..Wu..uu
u...u....u..u...w
'''),
fleece_right=grid(-8, -11, '''
...WW
.WWeuW
WWeuWWeuWW
WWeuWWeuWWeu
Weu.Weu.Weueu
Wu..Wu..Wu.Wu
.u...u..u...u
'''),
fleece_left=grid(-5, -11, '''
.........WWe
......WWeuWWe
..WWeuWWeuWWeu
.WWeuWWeuWWeueu
.Weu.Weu.Weu.Weu
.Wu..Wu..Wu..Wuu
..u...u...u...uu
'''),
fleece_up=grid(-8, -12, '''
....WWe.....WW
..WWeuWWeuWWeue
.WWeuWWeuWWeuWeuu
WWeuWWeuWWeuWWeueu
Weu.Weu.Weu.Weu.uu
Wu..Wu..Wu..Wu..uu
.u...u..u...u...w
'''),
scarf_down=grid(-5, -10, '''
rrrrrrrwrr
.rrrrrrww
...rrw
'''),
scarf_right=grid(-5, -11, '''
rr
.rrrrrrw
..rrrrw
'''),
scarf_left=grid(-2, -11, '''
......r
rrrrrrr
.wrrrr
'''),
scarf_up=grid(-4, -12, '''
rrrrrrrr
.rrrrrw
'''),
)
BAND = dict(down=((6, -10), (-8, -5)), right=((3, -9), (-7, -6)), left=((-3, -9), (6, -6)), up=((-6, -11), (6, -6)))
SKIN = ('uuuu', 'sksk', 'kwkw', 'kkkk')         # a black skin, a lit upper edge, one row of pale scales, wine ones under it
def scale(v):
    (a, b), (c, d) = BAND[v]; n = abs(c - a); px = {}
    for i in range(n + 1):
        x, y = a + (1 if c > a else -1) * i, round(b + (d - b) * i / n)
        for j in range(4): px[x, y + j] = SKIN[j][i % 4]
    return px
for v in D4: G['scale_' + v] = scale(v)
WORN = {2: ('rust', 'scarf'), 3: ('rust', 'spot', 'gap', 'scarf'), 4: ('rust', 'spot', 'gap', 'scale', 'scarf'), 5: ('rust', 'spot', 'gap', 'fleece', 'scarf')}
LAG = dict(rust=(1, 1), spot=(.75, .8), gap=(0, .4), scale=(.3, .5), fleece=(.5, .9), scarf=(0, 0))   # how far each one swings aside and down
TAIL = {4: dict(down=(-7, -5), right=(-7, -5), left=(6, -5), up=(6, -5)), 5: dict(down=(-3, -7), right=(-4, -7), left=(5, -7), up=(2, -7))}
# the torn strips of level 5: name: (x, y at the hem, length in nodes, width, ramp dark mid light) a side
STRIP = dict(down=(('a', -7, -5, 4, 4, 'wuo'), ('c', 4, -5, 3, 3, 'krr'), ('d', 6, -5, 4, 4, 'spot')), right=(('a', -6, -5, 4, 4, 'wuo'), ('b', -2, -4, 3, 4, 'spot'), ('d', 2, -4, 3, 3, 'krr')),
    left=(('a', 6, -5, 4, 4, 'wuo'), ('b', 1, -4, 3, 3, 'krr'), ('d', -3, -4, 3, 4, 'spot')), up=(('a', 6, -5, 4, 4, 'wuo'), ('b', 1, -4, 3, 3, 'krr'), ('d', -7, -5, 4, 4, 'spot')))
def view(fr):                                        # the side he shows: the whirl turns through all four
    if fr.act != 'spin': return fr.dir
    o = ('right', 'down', 'left', 'up'); return o[(o.index(fr.dir) + fr.i) % 4]
def swing(h):                                        # his springs, once a frame: s aside, g down, f how fast he goes, o how far a blow throws the hides open
    m = h.mem
    if m.get('at') == h.t: return m
    m['at'] = h.t; y = h.y - h.lift; d = y - m.get('ly', y); d = d if abs(d) < 14 else 0; m['ly'] = y
    aim = -h.vx * .95 + (2.6 * h.f if h.arc and h.ph == 0 else 0); m['vs'] = (m.get('vs', 0) + (aim - m.get('s', 0)) * .34) * .72; m['s'] = max(-4.2, min(4.2, m.get('s', 0) + m['vs']))
    m['vg'] = (m.get('vg', 0) + (-d - h.vy * .5 - (1.6 if h.arc and h.ph in (1, 2) else 0) + m.pop('kick', 0) - m.get('g', 0)) * .4) * .7; m['g'] = max(-2.6, min(2, m.get('g', 0) + m['vg']))
    w = h.t - m.get('whip', -99); aim = m.get('hard', 1) if 0 <= w < 4 else 0; m['vo'] = (m.get('vo', 0) + (aim - m.get('o', 0)) * .42) * .7; m['o'] = max(-.25, min(1.5, m.get('o', 0) + m['vo']))
    m['f'] = m.get('f', 0) + (min(1, math.hypot(h.vx, h.vy) / 3) - m.get('f', 0)) * .3; return m
OUT = dict(down=dict(rust=-1, spot=1), up=dict(rust=1, spot=-1), right=dict(rust=-1, spot=-1), left=dict(rust=1, spot=1))     # the side each hide opens to
def hang(px, s, g, wave, t, ph, low, wide=0, cx=0):                # a patch on its shoulder: the upper third lies, below it the rows lag, wave and lift, none torn off
    if not px: return px
    Y = [y for _, y in px]; top, lo = min(Y) + 3, max(Y)
    if lo <= top: return px
    H = max(1, lo - top); k = max(.5, min(1 + g / H, (low - top + .5) / H)); R = {}; out = {}
    for (x, y), c in px.items(): R.setdefault(y, []).append((x, c))
    for y in range(min(Y), top + 1): out.update({(x, y): c for x, c in R.get(y, ())})
    for b in range(top + 1, min(round(low), round(top + H * k)) + 1):
        u = (b - top) / (H * k); y = min(lo, max(top, round(top + (b - top) / k))); dx = s * u ** 1.3 + wave * math.sin(t * .85 - u * 2.6 + ph) * u; row = R.get(y, ())
        if abs(wide) > .04 and row: xs = [x for x, _ in row]; a, z = min(xs), max(xs); c = dict(row); k_ = 1 + wide * u; mid = (a + z) / 2; row = [(x, c[min(z, max(a, round(mid + (x - mid) / k_)))]) for x in range(round(mid - (mid - a) * k_), round(mid + (z - mid) * k_) + 1) if min(z, max(a, round(mid + (x - mid) / k_))) in c]      # the notches between the locks stay open
        out.update({(x + round(dx), b): c for x, c in row})
    return out
def tail(h, name, x, y, oy, n, seg, wide, tone, blow=(0, 0), weight=.42, damp=.8, reach=12):
    C = h.mem.get(name) or h.mem.setdefault(name, Chain(n, seg, weight, damp=damp))
    if h.mem.get(name + '_t') != h.t: h.mem[name + '_t'] = h.t; C.tick(h.x + x, oy + y, h.t, blow, h.y + 1)
    reach += 3 if 0 <= h.t - h.mem.get('whip', -99) < 10 else 0
    for q in C.p: q[0] = max(h.x - reach, min(h.x + reach, q[0]))
    return {q: c for q, c in C.px(h.x, oy, wide, tone).items() if q[1] <= h.y - oy + 1}
def loose(h, v, ax, ay, oy, level, at=None):         # what hangs free: the skin's tail from level 4, the torn strips at 5. at(x, y): where the roll has their roots
    m = h.mem; whip = m.get('whip', -99); w = h.t - whip; back = {'right': -1, 'left': 1}.get(v, 0); push = -h.vx * .16 + back * .05; up = -h.vy * .12; out = {}
    fl = h.t - m.get('flick', -99); push += [.9, .9, -.7, -.7, .5][fl] if 0 <= fl < 5 else 0
    hard = m.get('hard', 1) if 0 <= w < 8 else 0; kick = (-1.5 if w < 4 else 1.1) * hard * (1 if back else .55); up -= (.75 if w < 4 else .25) * hard * (1 if back else .7); way = lambda x: -back if back else 1 if x < 0 else -1      # a blow cracks the ends out behind him, from the front out to both sides
    at = at or (lambda x, y: (x + ax, y + ay))
    def cloth(ramp): return lambda k, a: ramp[1] if k > .7 or a > .3 else ramp[2] if a < -.3 else ramp[0 if k > .4 else 1]
    def spots(k, a): return 'u' if a > .6 or k > .85 else 'w' if .3 < k < .62 and abs(a) < .5 else 's'
    for name, x, y, n, wide, ramp in ():
        i = 'abcd'.index(name); out.update(tail(h, name, *at(x, y), oy, n, 2.0, lambda k: wide - k * 1.6, spots if ramp == 'spot' else cloth(ramp), ((push + kick * way(x)) * (1 + .15 * i), up), .36 + .05 * i, .8))
    out = ink(out)
    if level > 3:
        lit = m.get('run', -99); n = 5
        def tone(k, a): i = round(k * (n - 1) * 2); return 'o' if abs(h.t - lit - 8 - i) < 1 and a <= 0 else 'k' if k > .88 else 's' if i % 3 == 1 and abs(a) < .4 else 'u' if a < -.4 and k < .7 else 'k'
        out.update(ink(tail(h, 'tail', *at(*TAIL[level][v]), oy, n, 2.0, lambda k: (3 if level < 5 else 4) - 1.8 * k, tone, ((push + kick * way(TAIL[level][v][0])) * 1.25, up), .4, .84)))
    return out
def dress(h, fr, level):
    v = view(fr); m = swing(h); oy = h.y - h.lift
    if fr.roll: return tumbled(h, fr, v, level, m, oy)
    return worn(h, fr, v, level, m, oy, fr.head[0] - {'down': -6, 'up': -5, 'left': -6, 'right': -6}[v], fr.head[2] + 20)
def worn(h, fr, v, level, m, oy, ax, ay):            # the hides on a man who is upright; ax, ay: where his feet's middle would be under this head
    m['up'] = m.get('up', 0) if m.get('upt') == h.t else lerp(m.get('up', 0), 0 if h.act in ('idle', 'hurt', 'plunge', 'carry') or fr.roll else 3, .5); m['upt'] = h.t; low = h.y - oy + 1 - ay - m['up']      # on his way the hems are drawn up: his boots are seen
    body, front = {q: 'w' if c == 'u' and fr.part[q] == 'tunic' else c for q, c in fr.px.items()}, {}      # his tunic lies in the shade of the hides
    seam = set(); sinew = set(); lit = m.get('run', -99)
    away = v in ('left', 'right') and wide_open(m) > .5      # flung open: what hangs low is out behind him, not on him too
    for n in WORN[level]:
        if away and n == 'gap': continue
        if n == ('fleece' if level > 4 else 'scarf'): front.update({(x - ax, y - ay): c for (x, y), c in loose(h, v, ax, ay, oy, level).items()}); seam.clear()
        g = G[f'{n}_{v}']; a, b = LAG[n]; a *= .3 if n == 'spot' and v == 'right' else 1; g = {q: c for q, c in g.items() if q[1] < (-4 if n == 'rust' else -3)} if away and n in ('rust', 'spot') else g; own = m.get('shrug_' + n, -99); w = h.t - own; more = 1.6 * math.sin(w * .8) * math.exp(-w * .16) if 0 <= w < 20 else 0
        q0 = g if n == 'gap' else ink(g); o = m['o'] * (n in ('rust', 'spot', 'fleece')); g_ = hang(g, m['s'] * a + OUT[v].get(n, 0) * o * (0 if n == 'spot' and v == 'right' else 2), m['g'] * b + more - max(0, o) * 2 + ((level - 3) * .9 if n in ('rust', 'spot') and level > 3 else 0), 1.1 * m['f'] * a, h.t, len(n) * 1.3, low, o * (.32 if n == 'fleece' else .18)); q0 = g_ if n == 'gap' else ink(g_)
        if n == 'fleece': q0 = {(x, y): 'w' if c == 'k' and (x - 1, y) in g_ and (x + 1, y) in g_ else c for (x, y), c in q0.items()}      # wine between the locks, ink only round them
        for q, c in q0.items():
            if q in seam and q not in g_: continue
            sinew.discard(q); n in ('gap', 'scale') and c == 'e' and sinew.add(q); seam.discard(q); front[q] = 'r' if c == '~' else c; c == '~' and seam.add(q)
        if n == 'scale' and 0 <= h.t - lit < 9: front.update({q: 'o' for q, c in g_.items() if c == 'u' and abs((q[0] - BAND[v][0][0]) * (1 if BAND[v][1][0] > BAND[v][0][0] else -1) - (h.t - lit) * 1.6) < 1.5})
    front = {(x + ax, y + ay): c for (x, y), c in front.items()}
    keep = lambda q, c: fr.part.get(q) not in (('face', 'hand', 'leg') if m['up'] > 1.5 else ('face', 'hand')) and not (fr.part.get(q) == 'hair' and (c == 'k' or q[1] < ay - 11))
    front = {q: c for q, c in front.items() if keep(q, c) and q[1] <= low + ay + 1}; behind = open_(h, v, m, level, ax, ay)
    q = shut(Look(body, behind, front)); q.glow = {(x + ax, y + ay): 'e' for x, y in sinew if q.front.get((x + ax, y + ay)) == 'e'}
    if h.c.sc.night: q.glow.update({z: 'e' for z, c in {**q.behind, **q.body, **q.front}.items() if c == 'W' and q.body.get(z) != 'W'})      # by night the fleece is pale, never blue
    return q                                         # and the pale sinew shows the seams
# the flaps a blow throws open: hide, side, root, angle at rest and wide open (0 straight out, 90 down), length. each its own tongue with grass between; the skin's tail cracks out in the middle
FLAPS = dict(right=(('spot', -1, -3, -6, 72, 30, 12), ('rust', -1, -2, -8, 70, 0, 14), ('fleece', -1, -3, -9, 66, -12, 10)), left=(('spot', 1, 2, -6, 72, 30, 12), ('rust', 1, 1, -8, 70, 0, 14), ('fleece', 1, 2, -9, 66, -12, 10)),
    down=(('rust', -1, -4, -7, 84, 10, 9.5), ('spot', 1, 3, -7, 84, 16, 9), ('fleece', -1, -5, -8, 70, 0, 6), ('fleece', 1, 4, -8, 70, 0, 6)), up=(('spot', -1, -4, -7, 84, 16, 9), ('rust', 1, 3, -7, 84, 10, 9.5), ('fleece', -1, -5, -8, 70, 0, 6), ('fleece', 1, 4, -8, 70, 0, 6)))
def wide_open(m): return min(1.1, max(0, m['o']) + max(0, m['f'] - .5) * 1.2)
def open_(h, v, m, level, ax, ay):                   # behind him: in a run and higher in a blow each hide swings up on its own, fur on top, the red inside under it, its end torn; the lower one later, and it falls back first
    A = wide_open(m); out = {}
    if h.act == 'roll': A = max(A, .9); ay = min(ay, 2)      # low out of the tumble they still stream behind him
    if A < .2: return out
    for i, (n, f, x0, y0, low, high, L) in enumerate(FLAPS[v]):
        if n == 'fleece' and level < 5: continue
        n = 'red' if n == 'spot' and level < 3 else n; k_ = A if n == 'rust' else A * .92; L *= (.45 + .55 * min(1, k_)) * (.86 + .05 * level); th = lerp(low, high, min(1.1, k_)); x, y, px = x0, y0, {}; N = round(L * 2)
        for j in range(N + 1):
            u = j / N; a = math.radians(th + 26 * u * (1 - 1.4 * max(0, min(1, m['vo'] * 2))) + math.sin(h.t * .9 - u * 3 + i * 2) * 16 * u); x += math.cos(a) * .5; y += math.sin(a) * .5; half = 1.1 + 1.4 * math.sin(math.pi * (.18 + .8 * u ** 1.3))
            for b in range(-round(half * 2), round(half * 2) + 1):
                k = b / 2 / half
                if u > (.8 if k < -.4 else 1 if k < .2 else .7 if k < .6 else .86): continue
                c = ('W' if k < -.6 and .15 < u < .7 else 'w' if k > .75 else 'u' if k > .3 or (j // 2 + b) % 5 == 0 else 'e') if n == 'fleece' else 'e' if n == 'rust' and level > 4 and u < .3 and k < .1 else ('w' if k > .8 else 'r') if k > .3 or n == 'red' else ('o' if k < -.8 and u < .7 else 'w' if j % 7 == 5 else 'u') if n == 'rust' else ('w' if j % 6 in (2, 3) and -.6 < k < .1 else 's')
                px[round(ax + x0 + f * (x - x0 - math.sin(a) * b / 2)), min(round(ay + y + math.cos(a) * b / 2), round(min(ay, 0) + 1 - m['up']))] = c
        out.update(ink(px))
    return out
def shut(q):                                         # ink round all he wears: an open coloured px of the dress becomes its own outline
    a = q.all()
    for d in (q.behind, q.front):
        for (x, y), c in list(d.items()):
            if c != 'k' and any((x + p, y + r) not in a for p, r in ((1, 0), (-1, 0), (0, 1), (0, -1))): d[x, y] = 'k'
    return q
# the roll: side frames where his head is up wear the hides as he stands; the others go round as a thick ragged bundle. frame -> (where his back points, half its arc, the radii at least)
TUMBLE = dict(right={2: (262, 88, 9, 7), 3: (352, 92, 8, 9), 4: (18, 88, 8, 7)}, down={1: (270, 105, 7, 6), 2: (270, 112, 7, 6), 3: (270, 118, 7, 6), 4: (270, 112, 7, 6), 5: (270, 180, 8, 5), 6: (270, 180, 8, 5), 7: (90, 110, 7, 6)},
    up={1: (270, 130, 8, 6), 2: (270, 130, 8, 6), 3: (270, 130, 8, 6), 4: (90, 130, 8, 6), 5: (90, 120, 8, 7), 6: (90, 150, 8, 6), 7: (90, 130, 8, 6)})
ROUND = {2: (('rust', 5), ('red', 4)), 3: (('rust', 5), ('red', 2), ('spot', 5)), 4: (('rust', 4), ('scale', 2), ('red', 2), ('spot', 4)), 5: (('fleece', 5), ('rust', 2), ('scale', 2), ('red', 1.6), ('spot', 2.4))}   # neck to hem, or his right to his left
def fur(n, i, d, lit):                               # one hide's px in the bundle: i px along his back, d px in from the rim, lit: the rim looks to the upper left
    if n == 'rust': return 'o' if d < 1 and lit else 'w' if (i + d) % 5 == 4 or d > 4 else 'u'
    if n == 'spot': return 'w' if i % 5 in (1, 2) and d % 5 in (1, 2) else 'u' if d > 3 or d < 1 and not lit else 's'
    if n == 'scale': return 's' if d == 1 and i % 3 == 0 else 'u' if d < 1 and lit else 'k'
    if n == 'fleece': return 'u' if (i + d // 2) % 4 == 3 or d > 3 or not lit and d < 1 else 'e' if (i + d // 2) % 4 == 2 else 'W'
    return 'e' if d % 3 == 1 else 'r'
def tumbled(h, fr, v, level, m, oy):
    f = -1 if v == 'left' else 1; V = 'right' if v == 'left' else v; flip = lambda px: {(-1 - x, y): c for (x, y), c in px.items()} if f < 0 else px; top = min(y for _, y in fr.px)
    if fr.i not in TUMBLE[V]: X = [x for (x, y), c in fr.px.items() if top + 3 <= y <= top + 8]; return worn(h, fr, v, level, m, oy, (min(X) + 7 if f > 0 else max(X) - 6), top + 21)
    px = flip(fr.px); part = flip(fr.part); a0, half, rx, ry = TUMBLE[V][fr.i]; X = [x for x, _ in px]; Y = [y for _, y in px]; rx, ry = max(rx, (max(X) - min(X)) / 2), max(ry, (max(Y) - min(Y)) / 2); cx, cy = (min(X) + max(X)) / 2, max(Y) - ry
    grow = (1.4, 1.9, 2.1, 2.6)[level - 2]; S = ROUND[level]; total = sum(n for _, n in S); wrap = {}; side = V == 'right'
    def which(t):                                    # t 0..1 along the bundle
        for n, w in S:
            t -= w / total
            if t < 0: return n
        return S[-1][0]
    for x in range(math.floor(cx - rx) - 5, math.ceil(cx + rx) + 6):
        for y in range(math.floor(cy - ry) - 5, 2):
            u, w = (x - cx) / rx, (y - cy) / ry; g = (math.degrees(math.atan2(w, u)) - a0 + 180) % 360 - 180; r = min(rx, ry); out = (math.hypot(u, w) - 1) * r; t = (1 - g / half) / 2 if side else (u * (1 if V == 'down' else -1) / 1.3 + 1) / 2; i = int((g + half) / 180 * math.pi * r + .5)
            n = which(t); tooth = i % 4 * (.55 if n in ('rust', 'spot') else .3) - .8; red = part.get((x, y)) == 'cloth'
            if part.get((x, y)) in ('face', 'hand') and (side or px[x, y] != 's') or abs(g) > half or out > grow * (1 - .55 * (abs(g) / half) ** 3) + tooth or not (red or out > (-1.5 if side else -2.6)): continue
            wrap[x, y] = fur(n, i, int(max(0, grow + tooth - out)), u + w < .2)
    g = math.radians(a0 - half * .7); root = (cx + math.cos(g) * rx) * f, min(-2, cy + math.sin(g) * ry); front = flip({q: c for q, c in ink(wrap).items() if q[1] < 2 and part.get(q) not in ('face', 'hand')})
    gap = {(x, y): 'w' for x in range(-8, 9) for y in range(-14, 0) if ((x - cx * f) / rx) ** 2 + ((y - cy) / ry) ** 2 < .8 and (x, y) not in fr.px}     # no grass seen through him
    behind = loose(h, v, 0, 0, oy, level, lambda x, y: (root[0] + (0 if side else x * .5), root[1])) if level > 3 else {}
    return shut(Look({q: 'u' if c == 's' and not side and (V, fr.i) != ('up', 5) else c for q, c in fr.px.items()}, {**gap, **behind}, front))     # his bare soles between the hides would be eyes
# ---- what comes off him: small drawn pieces with a dark side, they fly, lie and sink into the grass
BIT = dict(rust=('ou.\nouu\n.uww\n..k', '.oo\nouw\nuwk\nk..', 'o.u.\nouuw\n.wwk'), dust=('.e..\neeeu\n.uuk', 'ee.\neeu\n.uk\n.k.', '.ee\neeu\nku.'), sand=('ss.\nsww\n.uk', '.su\nssw\nwk.', 'sws\n.uuk'), scale=('uw.\nwwk\n.k.', '.uw\nuwk\nwk.', 'uww.\n.kwk'))
BIT = {k: [grid(-1, -2, q) for q in v] for k, v in BIT.items()}
def shed(c, kind, x, y, up, way, power=1.6, lift=1.3):
    a = math.radians(way + random.uniform(-10, 10)); fur_ = kind in ('rust', 'dust'); v = power * random.uniform(.8, 1.1); q = [x, y, max(1, up), math.cos(a) * v, math.sin(a) * v * .5, lift * random.uniform(.85, 1.15)]; t0, k0, lie = c.t, random.randrange(9), [None]; g, drag = (.32, .93) if fur_ else (.42, .98)
    def d(sc, t):
        if lie[0] is None:
            q[0] += q[3] + (math.sin((t - t0) * .35 + k0) * .35 if fur_ else 0); q[1] += q[4]; q[2] += q[5]; q[5] = (q[5] - g) * drag; q[3] *= drag; q[4] *= drag
            if q[2] <= 0: q[2] = 0; lie[0] = t
        px = BIT[kind][(k0 + ((lie[0] or t) - t0) // 4) % 3]; low = max(b for _, b in px); s = 0 if lie[0] is None else (t - lie[0]) * (low + 3) // 5; s = max(s, t - t0 - 13)
        if s <= low + 1: sc.put(Cell({(a, b - low + s): c_ for (a, b), c_ in px.items() if b + s <= low}), q[0], q[1], lift=q[2], shadow=False)
    c.each.append(d)
def pressed(c, x, y, r, life=30, torn=False):        # grass laid flat where hide drags or lands: uneven, two tones, it stands up again
    t0 = c.t; X, Y = round(x), round(y); R = math.ceil(r) + 2; px = {}
    for a in range(-R, R + 1):
        for b in range(-R, R + 1):
            q = math.hypot(a, b * 2.2) / r + (soft(a * 1.6 + X, b * 2.4 + Y, 11) - .45) * 1.7
            if q < 1: px[a, b] = 'g'
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: sc.flat(Cell({q: v for q, v in px.items() if noise2(q[0] + X, q[1] + Y, 4) > (k - .55) * 2.2}), X, Y)
    c.each.append(d)
BIG = ('l3', 'heavy', 'heavy2')
def live(c, h, level):                               # at rest every hide has its own habit: the fur shivers, the spotted one twitches, light runs down the scales into the tail, the fleece is shrugged back in place
    m = h.mem; k = (h.t + h.phase0 * 5) % 84
    if h.act != 'idle': return
    if k == 14: m['shrug_rust'] = h.t
    if k == 40 and level > 2: m['shrug_spot'] = h.t
    if k == 52 and level > 3: m['run'] = h.t
    if k == 60 and level > 3: m['flick'] = h.t
    if k == 20 and level > 4: m['shrug_fleece'] = h.t; m['kick'] = -1.2; shed(c, 'dust', h.x + 7 * (1 if h.dir != 'right' else -1), h.y + 1, 8, 0 if h.dir != 'right' else 180, .5, .5)
def step(c, h, level, run):
    m = h.mem; n = m['n'] = m.get('n', 0) + 1; f = h.f if h.dir in ('left', 'right') else 0; m['kick'] = m.get('kick', 0) - (1.5 if run else .8); back = (180 if f > 0 else 0) if f else 270 if h.dir == 'down' else 90
    if level > 3 and run and n % 2: pressed(c, h.x - 9 * f + (0 if f else 6 * (-1) ** (n // 2)), h.y + 1, 3.2, 22)
    if run and (n + 2 * level) % 7 == 2: shed(c, ('rust', 'rust', 'sand', 'rust', 'dust')[level - 1] if n % 4 else 'rust', h.x - 6 * f, h.y, 8, back, 1.1, .8)
def rolled(c, h, level):
    f = h.f; back = 180 if f > 0 else 0; h.mem['whip'] = h.t + 1; h.mem['hard'] = 1; shed(c, 'rust', h.x - 4 * f, h.y, 8, back, 1.3)
    if level > 4: shed(c, 'dust', h.x - 4 * f, h.y - 2, 10, back + 20, 1.5, 1.5)
    def on():
        for i in range(17):
            if level > 2 and i in (4, 8, 11): pressed(c, h.x, h.y + 1, 2.6 + .5 * level, 30)
            if i == 13: h.mem['kick'] = 2.2; h.mem['shrug_rust'] = h.t; h.mem['shrug_spot'] = h.t + 2; h.mem['shrug_fleece'] = h.t + 1; h.mem['run'] = h.t + 2      # up again: each hide falls back in place, one after the other
            yield
    c.go(on())
def struck(c, h, level, move):                       # the wind up lets all sink, the blow throws the hides open, the tail and the torn ends crack after it
    a = LIGHT[move][1] // 2; big = move in BIG; h.mem['kick'] = h.mem.get('kick', 0) + (2.4 if big else 1.2); h.mem['whip'] = h.t + a; h.mem['hard'] = (1.35 if big else .8) * (.8 + .06 * level)
    if level > 3 and big: h.mem['run'] = h.t
def landed(c, h, level, move, foe):                  # the shock runs through him: hide after hide jumps; what is loose flies off with the blow
    m = h.mem; big = move in BIG; f = h.f; way = 0 if f > 0 else 180; m['shrug_rust'] = h.t + 2; m['shrug_spot'] = h.t + 4; m['shrug_fleece'] = h.t + 3; m['kick'] = -2.4 if big else -1.2
    if not big: return level > 2 and move == 'l2' or shed(c, 'rust', h.x + 14 * f, h.y - 1, 5, way, 1.7, 1.4)
    if big:
        level < 5 and shed(c, 'rust' if level < 4 else 'sand', h.x + 13 * f, h.y + 1, 5, way + 14, 1.7, 1.5)
        if level > 3: shed(c, 'scale', h.x + 14 * f, h.y, 6, way - 12, 2.1, 1.6)
        if level > 4: shed(c, 'dust', h.x - 4 * f, h.y + 2, 12, way + 160, 1.2, 1.4); pressed(c, h.x + 2 * f, h.y + 1, 9, 36, True); c.jolt = max(c.jolt, 3)
# ---- the climb: each hide comes in its own way, lands with its own weight and is sewn on with a bone needle
def turned(px, ang):                                 # a drawn hide turned about its middle, no holes
    X = [x for x, _ in px]; Y = [y for _, y in px]; cx, cy = (min(X) + max(X)) / 2, (min(Y) + max(Y)) / 2; a = math.radians(ang); u, v = math.cos(a), math.sin(a); out = {}
    for x in range(-11, 12):
        for y in range(-11, 12):
            q = px.get((round(cx + x * u + y * v), round(cy - x * v + y * u)))
            if q: out[x, y] = 'u' if q == '~' else q
    return ink(out)
def through(k, *P):                                  # eased through points (k, ..)
    for a, b in zip(P, P[1:]):
        if k <= b[0]: q = EASE['both']((k - a[0]) / max(1e-6, b[0] - a[0])); return [lerp(x, y, q) for x, y in zip(a[1:], b[1:])]
    return list(P[-1][1:])
SKINS = dict(rust=grid(-5, -5, '''
.oo.....oo
..ouu.ouuo
..ouuuuuu
.ouuwuuwuu
.ouuuuuuuw
.uuwuuwuuw
..uuuuuuw
..uuw.uuuw
.uw.....uw
.w.......w
'''), spot=grid(-5, -5, '''
ss......ss
.sss..ssss
..sswwsss
..swwssws
.sssssswwu
.swwsssssu
..sswwssu
..sssswwu
.uss..ussu
uu......uu
'''), fleece=grid(-9, -5, '''
.eW..........eWe
eeeeWe....eeeeeee
eeueeeeWeeeeueeeeu
ueeueeueeeueeueeuu
.uueeueeueeeueeuu
.eeueeuueeueeuuee
eeu.ueeuueeuuw.uee
euw.ueu.uueu.w..uew
uw...uw..uw......uw
w.....w..u
'''))                                              # a hide off its beast, flat, its four legs hang
def arms(px, h, x, up):                              # his arms, drawn to what he holds at x, up, and no further than they reach: sleeve, then the bare hand
    d = math.hypot(x, up - 9); k_ = min(1, 13 / max(1, d)); x, up = x * k_, 9 + (up - 9) * k_
    for f in (-1, 1):
        a, b, e, g = 6 * f, -8, x + 5 * f, -up - 1
        for i in range(41):
            k = i / 40; u, v = lerp(a, e, k) + math.sin(k * math.pi) * 2 * f, lerp(b, g, k)
            for q in (0, 1): px[round(u) + q - (f < 0), round(v)] = 'o' if k > .8 else 'u' if q else 'w'
    return px
def reach(c, h, now):
    def d(sc, t):
        q = now()
        if q: sc.put(Cell(ink(arms({}, h, q[1], q[2] - 3))), h.x, h.y, shadow=False, z=2)
    d.stays = True; c.each.append(d)
def held(c, h, now):                                 # what flies about him: now() -> (px, x, up, before him) or None
    def d(sc, t):
        q = now()
        if q: sc.put(Cell(q[0]), h.x + q[1], h.y, lift=q[2], shadow=False, z=3 if q[3] else -1)
    d.stays = True; c.each.append(d)
def sew(c, h, P, n):                                 # the needle goes in and out along the seam P, its sinew behind it; n frames
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / n * (len(P) - 1)
        if k > len(P): return
        i = min(len(P) - 1, int(k)); j = min(len(P) - 1, i + 1); x, y = lerp(P[i][0], P[j][0], k - i), lerp(P[i][1], P[j][1], k - i); f = 1 if P[j][0] >= P[i][0] else -1; px = {}
        for (a, b), (e, g) in zip(P[max(0, i - 2):i + 1], P[max(0, i - 2) + 1:i + 1] + [(x, y)]):
            for m in range(7): px[round(lerp(a, e, m / 6)), round(lerp(b, g, m / 6))] = 'e'
        if k < len(P) - 1: px = {**ink({(round(x) + f * m, round(y) - m // 2): 's' if m else 'W' for m in range(4)}), **px}
        sc.put(Cell(px, True), h.x, h.y, lift=h.lift, shadow=False, z=4)
    d.stays = True; c.each.append(d)
def rise(c, h, level):
    h.dir, h.arc, h.act, h.i = 'down', None, 'idle', 0; st = [None]; held(c, h, lambda: st[0]); reach(c, h, lambda: st[0] if h.act == 'carry' and st[0] and h.dir == 'down' else None); m = lambda: h.mem
    if level == 2:                                   # a fur from the ground, swung round over his head and down on his right shoulder
        for i in range(21):
            if i < 10:
                x, up, a = through(i, (0, -13, 5, 10), (3, -15, 4, 30), (6, -12, 24, -90), (8, 0, 31, -190), (10, -4, 12, -350)); st[0] = (turned(SKINS['rust'], a), x, up, True); h.act, h.i = ('plunge', 1) if i < 3 else ('carry', 0)
                if i == 3: pressed(c, h.x - 14, h.y + 1, 5, 30); shed(c, 'rust', h.x - 14, h.y + 1, 5, 180, .9, 1.4)
            if i == 10: st[0] = None; h.set_level(2); h.act, h.i = 'plunge', 1; m()['kick'] = 2.6; m()['whip'] = h.t; m()['hard'] = .9; shed(c, 'rust', h.x - 9, h.y + 1, 9, 180, 1.2); shed(c, 'rust', h.x + 8, h.y + 1, 8, 0, 1); c.dust(h.x - 6, h.y, 4, 1)
            if i == 12: h.act = 'idle'; sew(c, h, [(-1, -10), (3, -9), (0, -7), (4, -6), (1, -4), (5, -3), (9, -9)], 7)
            if i == 19: m()['shrug_rust'] = h.t; m()['kick'] = -1.5
            yield
    elif level == 3:                                 # he turns into the spotted hide: it slaps flat on his back, three big stitches, he turns round with it
        for i in range(23):
            h.dir = 'right' if i < 3 else 'up' if i < 16 else 'left' if i < 19 else 'down'
            if i < 6:
                x, up, a = through(i, (0, 17, 3, 0), (2, 18, 6, 25), (4, 6, 25, 160), (6, -5, 13, 360)); st[0] = (turned(SKINS['spot'], a), x, up, True); h.act, h.i = ('hurt', 0) if i < 2 else ('carry', 0)
                if i == 1: pressed(c, h.x + 17, h.y + 1, 5, 30)
            if i == 6: st[0] = None; h.set_level(3); h.act, h.i = 'plunge', 1; m()['kick'] = 2; shed(c, 'sand', h.x - 9, h.y + 1, 9, 180, 1.2); c.dust(h.x, h.y, 5, 1)
            if i == 8: h.act = 'idle'; sew(c, h, [(-4, -10), (4, -9), (-4, -7), (4, -6), (-4, -4), (4, -3), (10, -10)], 8)
            if i == 17: m()['whip'] = h.t; m()['hard'] = .8
            if i == 20: m()['shrug_spot'] = m()['shrug_rust'] = h.t
            yield
    elif level == 4:                                 # the black skin comes out of the grass, winds up round him one and a half times and is pulled tight
        def coil(k, tight, front):
            px = {}; n = 230
            for j in range(n):
                u = k - j * .0042
                if u < 0: x, y, z = 14 - u * 46, math.sin(u * 30) * 1.2, 1
                else: a = .2 + u * math.tau * 1.55; x, y, z = math.cos(a) * lerp(14, 9, min(1, u * 1.6)) * tight, -u * 11 + math.sin(a) * 2.6, math.sin(a)
                if (z >= 0) != front: continue
                w = 2 if j < n - 60 else 1
                for b in range(-w, w + 1): px[round(x), round(y) + b] = ('w' if (j // 9) % 4 == 3 else 'u') if b == -w else 's' if b == 0 and (j // 7) % 3 == 0 else 'k'
            return ink(px)
        k = [0, 1.0]; held(c, h, lambda: (coil(k[0], k[1], False), 0, 0, False) if k[0] else None); held(c, h, lambda: (coil(k[0], k[1], True), 0, 0, True) if k[0] else None)
        for i in range(24):
            if i < 14: k[:] = [EASE['both']((i + 1) / 14) * .98 + .02, 1 if i < 11 else (1, .95, .8, .62)[i - 10]]; h.act, h.i = ('hurt', 0) if 4 <= i < 11 else ('plunge', 0) if i >= 11 else ('idle', 0)
            if i == 2: pressed(c, h.x + 20, h.y + 1, 5, 30)
            if i == 14: k[0] = 0; h.set_level(4); h.act, h.i = 'plunge', 1; m()['kick'] = 1.8; m()['whip'] = h.t + 1; m()['hard'] = 1.1; m()['run'] = h.t + 1; shed(c, 'scale', h.x + 9, h.y + 1, 8, 0, 1.4); shed(c, 'scale', h.x - 9, h.y + 1, 8, 180, 1.4); c.dust(h.x - 5, h.y, 4, 1); c.dust(h.x + 5, h.y, 4, -1); c.jolt = max(c.jolt, 2)
            if i == 17: h.act = 'idle'
            if i == 20: m()['flick'] = h.t; m()['shrug_spot'] = h.t
            yield
    else:                                            # he heaves the heavy fleece up, it comes down on him with all its weight, the old hides tear at the hem; he straightens under it
        for i in range(27):
            if i < 11:
                x, up = through(i, (0, 0, 2), (3, 0, 0), (6, 0, 25), (8, 0, 28), (11, 0, 11)); st[0] = (turned(SKINS['fleece'], (0, 0, 0, 0, -5, -8, -5, 3, 6, 3, 0)[i]), x, up + (1 if i < 4 else 0), True); h.act, h.i = ('plunge', 1) if i < 4 else ('carry', 0)
            if i == 11:
                st[0] = None; h.set_level(5); h.act, h.i = 'plunge', 1; m()['kick'] = 3; m()['whip'] = h.t; m()['hard'] = 1.4; c.jolt = max(c.jolt, 4); pressed(c, h.x, h.y + 1, 12, 40, True)
                for f in (-1, 1): c.dust(h.x + 6 * f, h.y, 7, -f); shed(c, 'dust', h.x + 9 * f, h.y + 1, 10, 0 if f > 0 else 180, 1.4, 1.6)
            if i == 16: h.act = 'idle'; m()['kick'] = -2
            if i == 20: m()['shrug_fleece'] = h.t; m()['run'] = h.t; m()['flick'] = h.t + 2
            yield
    st[0] = None; h.act = 'idle'
