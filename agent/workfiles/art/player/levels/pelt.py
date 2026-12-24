# pelt.py: set d, The Pelt: a hunter wears what he brought down. 2 a collar of its fur; 3 the hide over his left shoulder, a strap of teeth;
# 4 the whole skin over both shoulders, its sides drag on the grass, the red cape open between them; 5 the great pelt: the dead head pushed back on his crown, his hair under it, a mane of few big tufts that bristles.
from him import *
FUR = dict(zip('0123', 'kknu'))                      # ink, cleft, hide, guard hair: a cold black hide with rust tips, against his warm brown and red
def grid(ax, ay, text): return {(ax + x, ay + y): FUR.get(c, c) for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r.strip()) if c != '.'}
def mir(px): return {(-1 - x, y): c for (x, y), c in px.items()}
def at(px, dx, dy, sway=0, sag=0, tall=9):           # laid at a place; what hangs lags sway px aside and sag px down at its end, no row torn
    if not px: return {}
    lo = max(y for _, y in px); k = 1 + sag / tall; R = {}
    for (x, y), c in px.items(): R.setdefault(y, []).append((x, c))
    out = {(x + dx, y + dy): c for y in R if y <= 0 for x, c in R[y]}
    for Y in range(1, round(lo * k) + 1): y = max(1, min(lo, round(Y / k))); out.update({(x + dx + round(sway * Y / tall), Y + dy): c for x, c in R.get(y, ())})
    return out
# ---- drawn by hand, 0,0 = the middle of his neck in the first red row; right is mirrored for left, light and all
G = dict(
collar_down=grid(-8, -1, '''
.3............3.
332..........322
2332rrrrrrrr2332
12232rrrrrr22231
2122332rr2332212
.21.2232232212..
..1..12..21..1..'''),
collar_right=grid(-8, -2, '''
..3............
.332...........
233223rrrr.....
2233222rr233...
12223322233221.
.12122333221...
..1..122.21....'''),
collar_up=grid(-9, -2, '''
...3...........3...
..332.3..32..3322..
.332223322332223321
2233222233222332222
122332212232212221.
.12122332123321212.
..1..12..122..1....'''),
drape_down=grid(1, -2, '''
......3...
.....332.3
....33222.
...3322332
..33222233
..22233222
...1222332
...2332221
....223321
....1.221.
......1.1.'''),
drape_right=grid(-10, -3, '''
...33......
.33322.....
..33222....
3322222....
.2222222...
3222222....
12222222...
.1222222...
..122221...
...1.21....'''),
drape_up=grid(-10, 0, '''
.33222222....
332233222322.
2232223322221
1222322233221
.12233222221.
.1322233221..
..12122321...
..1.1.21.....'''),
drape_left=grid(-9, -2, '''
..33...........
.33222.........
332222322......
2233222332332..
12223322233222.
.1222233222231.
..122222332221.
..1332212232..
...122.1221....
....1...1......'''),
mantle_down=grid(-11, -2, '''
...3................3..
..333..............332.
.33222............2232.
3322222r........r222222
32222222rr.....r2222221
2222222121....1222222221
.222122.........221222.
.1221.21.......12.1221.
..12...............12..'''),
mantle_right=grid(-10, -3, '''
...33...........
.33322..........
..333222........
3322222rrrrr....
.2233222rrr233..
12222332222322..
.1222223322222..
..121222.33221..
...1.1.1..1.....'''),
skin_up=grid(-11, -1, '''
....33...........33...
..333223..333..332222.
.33222222332223322222.
2222212222222222212221
.2221.2221.2122221221.
.221...1...1..1....21.
..1.................1.'''),
brow_down=grid(-7, -17, '''
.....3333.....
...33222222...
..3322uu2222..
.3322uuuu2222.
.322uuuuuu221.
.222uuuuuu221.
.2W1uu00uu1W1.
.1W1.0uu0.1W1.
..W........W..'''),
brow_right=grid(-8, -15, '''
.....3333.........
...332222333......
..32222222223333..
.322222222222uuu..
.3222222222222uu0.
.22222222222uuuuu.
.2222222112.WkkW..
.222221.....W..W..
..2221............
...11.............'''),
brow_up=grid(-8, -15, '''
......333.......
....3322222.....
...332222222....
..33223222222...
.3322322212222..
.32223222122221.
3322222212222211
322.1221.12211..
12...21...11....'''))
def lock(px, x, y, ang, n, w=2.6, droop=0, dx=0, dy=0):       # one lock of the mane: broad at its root, a point at its end, lit from the upper left
    a = math.radians(ang); m = max(2, round(n * 2)); u, v = math.cos(a), math.sin(a)
    for i in range(m + 1):
        k = i / m; cx, cy = x + u * n * k + dx * k * k, y + v * n * k + (droop + dy) * k * k; r = w * (1 - k) ** .75 / 2
        for c in range(-math.ceil(r), math.ceil(r) + 1):
            if abs(c) > r + .2: continue
            X, Y = cx - v * c, cy + u * c; lit = (-v * c) * -.6 + (u * c) * -.8
            px[round(X), round(Y)] = FUR['3' if (lit > .2 or r < .8) and k > .25 else '1' if lit < -.7 and k < .6 else '2']
MANE = dict(                                         # x, y, way (0 right, 90 down), long, wide, droop; back to front: few and big
    down=[(-7, -2.5, 140, 4, 5, 1), (6, -2.5, 40, 4, 5, 1), (-6.5, -7, 146, 5, 6, .5), (5.5, -7, 34, 5, 6, .5), (-6, -11.5, 138, 5, 6.4, .5), (5, -11.5, 42, 5, 6.4, .5)],
    right=[(-6, -3, 158, 5.4, 6, 2), (-6, -8, 172, 5.8, 6.6, 1.5), (-5, -12, 196, 6, 6.6, 1.5)],
    up=[(-7, -3, 158, 4.4, 5, 1), (7, -3, 22, 4.4, 5, 1), (-6, -5, 122, 3.4, 5, 0), (-6, -9, 108, 6, 5.4, 0)])
def mane(v, sx=0, up=0, puff=0, t=0, wave=99):
    px = {}; rest = puff
    for i, (x, y, a, n, w, d) in enumerate(MANE[v]):
        puff = max(rest, .8 * math.exp(-((wave - i * 1.2 - 3) / 2.4) ** 2)); lock(px, x, y, a + (24 * puff if v == 'right' else 26 * puff * (1 if x < 0 else -1) if y > -9 or v == 'down' else 0), n * (1 + (.1 if y < -11 and v != 'right' else .3) * puff), w, d * (1 - puff), sx + math.sin(t * .13 + i * 1.7) * .7, up)
    return px
STRAP = dict(down=((-5, 2), (4, 7)), right=((2, 1), (-5, 6)), left=((2, 0), (-7, 5)), up=((7, 0), (-2, 7)))
def view(fr):                                        # the side he shows: the whirl turns through all four
    if fr.act != 'spin': return fr.dir
    o = ('right', 'down', 'left', 'up'); return o[(o.index(fr.dir) + fr.i) % 4]
def strap(v):                                        # teeth on a cord
    if not STRAP[v]: return {}
    (a, b), (c, d) = STRAP[v]; n = abs(c - a); px = {}
    for i in range(n + 1):
        x, y = a + (1 if c > a else -1) * i, round(b + (d - b) * i / n); px[x, y] = 'k'; px.setdefault((x, y + 1), 'W' if i % 2 else 'k')
        if i % 4 == 1: px[x, y + 2] = 'W'
    return px
def back_hide(px, part, ax, ay, reach):              # over the cape, wherever the frame has it: the far end stays red
    C = [q for q, a in part.items() if a == 'cloth' and q[1] >= ay]
    if not C: return {}
    ox, oy = ax - 2, ay; far = max(C, key=lambda q: math.hypot(q[0] - ox, q[1] - oy)); D = math.hypot(far[0] - ox, far[1] - oy) or 1; tx, ty = (far[0] - ox) / D, (far[1] - oy) / D; nx, ny = -ty, tx
    if nx > 0: nx, ny = -nx, -ny
    H = {q for q in C if (q[0] - ox) * tx + (q[1] - oy) * ty <= reach * D}; out = {}
    for x, y in H:
        s, p = (x - ox) * tx + (y - oy) * ty, (x - ox) * nx + (y - oy) * ny; out[x, y] = FUR['2']
    for x, y in H:
        q = (round(x + nx), round(y + ny))
        if q in H or part.get(q) not in (None, 'ink'): continue
        s = round((x - ox) * tx + (y - oy) * ty); e = (1, 2, 3)[s % 3]
        for k in range(1, e + 1): out.setdefault((round(x + nx * k + tx * (k // 2)), round(y + ny * k + ty * (k // 2))), FUR['3' if k == e and ny <= .2 else '2'])
    return out
def paw(h, name, wx, wy, oy, low, n=4, seg=1.1):      # a leg of the skin, empty and flat: it hangs from its root and swings; world px in, px round him out
    C = h.mem.get(name) or h.mem.setdefault(name, Chain(n, seg, .5, damp=.7)); C.tick(wx, wy, h.t, (-h.vx * .1, 0), low)
    a, b = C.p[-2], C.p[-1]; leg = C.px(h.x, oy, lambda k: 2, lambda k, c: FUR['3' if c < 0 else '2']); d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; ex, ey = b[0] - h.x, b[1] - oy
    for r in range(3):
        for c in (-1, 0, 1):
            if r < 2 or c: leg[round(ex + u * r + v * c), round(ey + v * r - u * c)] = 's' if r == 2 else FUR['3' if c == 1 and r == 0 and v > 0 else '2']
    return leg
def swing(h, ay):                                    # his springs: s aside, g down, puff the mane's bristling 0..1
    m = h.mem; y = h.y - h.lift + ay; ly = m.get('ly', y); d = y - ly if abs(y - ly) < 14 else 0; m['ly'] = y
    m['vs'] = (m.get('vs', 0) + (-h.vx * .75 - m.get('s', 0)) * .34) * .7; m['s'] = max(-3.4, min(3.4, m.get('s', 0) + m['vs']))
    m['vg'] = (m.get('vg', 0) + ((-d - h.vy * .45) - m.get('g', 0)) * .4) * .66; m['g'] = max(-2.4, min(2.4, m.get('g', 0) + m['vg']))
    m['puff'] = m.get('puff', 0) + ((1 if h.t < m.get('till', -1) else 0) - m.get('puff', 0)) * (.5 if h.t < m.get('till', -1) else .16); return m['s'], m['g'], m['puff']
TUMBLE = dict(right={1: (215, 1), 2: (275, 1), 3: (350, 1), 4: (20, 1), 5: (165, .8), 6: (200, .9), 7: (205, 1)},       # frame -> where his back points, how much of the hide is seen
    down={1: (270, 1), 2: (270, 1.5), 3: (270, 2), 4: (90, 1.1), 5: (90, .8), 6: (270, .8), 7: (270, .9)}, up={1: (270, .8), 2: (270, .9), 3: (270, .9), 4: (90, .9), 5: (90, 1.2), 6: (270, 1.3), 7: (270, 1.7)})
def tumbled(h, px, part, V, i, level):               # in the roll the hide goes round with him: a crust on his back, its locks thrown out behind the spin
    h.mem['slip'] = 1; a0, k = TUMBLE[V][i]; X = [x for x, _ in px]; Y = [y for _, y in px]; cx, cy, rx, ry = (min(X) + max(X)) / 2, (min(Y) + max(Y)) / 2, (max(X) - min(X)) / 2, (max(Y) - min(Y)) / 2
    half = min(180, (34, 58, 74, 92)[level - 2] * k); body = dict(px); out = {}; deep = (.36, .42, .5, .55)[level - 2] if k < 1.3 else (.45, .7, 2, 2)[level - 2]
    for (x, y), c in px.items():
        a = math.degrees(math.atan2((y - cy) / ry, (x - cx) / rx)); q = math.hypot((x - cx) / rx, (y - cy) / ry); away = abs((a - a0 + 180) % 360 - 180)
        if away < half and q > 1 - deep and c not in 'oseW' and part.get((x, y)) != 'face': body[x, y] = FUR['3' if (x * 2 + y) % 7 == 0 and (y - x) % 3 else '1' if q < 1.12 - deep else '2'] if c != 'k' or q < .8 else 'k'
    if V != 'right': body.update({q: 'u' if (q[0] + q[1]) % 5 else 'w' for q, c in px.items() if c == 's'})      # his bare soles in dark fur would be eyes
    n = max(2, round(half / 24)); L = (2.6, 3.4, 3.8, 4.4)[level - 2]; spin = 34 if V == 'right' else 0
    for j in range(n + 1):
        a = a0 - half + 2 * half * j / n; r = math.radians(a); lock(out, cx + math.cos(r) * (rx - 1), cy + math.sin(r) * (ry - 1), a - spin, L * (1 if j % 2 else .72), 4.8)
    legs = {}
    for e in {2: (), 3: (-1,), 4: (-1, 1), 5: (-1, 1)}[level]:
        a = math.radians(a0 + e * half * .7 - spin * 1.4); u, w = math.cos(a), math.sin(a); bx, by = cx + u * (rx - 1), cy + w * (ry - 1)
        for r in range(6):
            for c in (0, 1) if r < 4 else (-1, 0, 1): legs[round(bx + u * r - w * c), round(by + w * r + u * c)] = FUR['3' if c == 0 and r % 2 else '2'] if r < 5 else 's' if c else 'k'
    low = lambda q: {p: c for p, c in q.items() if p[1] <= 1}; head = {}
    if level > 4:                                    # the dead head hangs at his neck and is flung round after him
        if V == 'right': x, y, a = TRAIL[i]; head = {(x + p, y + q): c for (p, q), c in turned(G['brow_right'], a, 0, -11).items()}
        else: u = math.sin(math.radians(a0)); head = {(p + round(cx), round(cy + u * (ry - 1) + (q + 9) * -u)): c for (p, q), c in G['brow_up'].items()}
    return body, {**low(ink(head)), **low(ink(out)), **low(ink(legs))}, {}
TRAIL = {1: (-7, -18, -62), 2: (-1, -20, -8), 3: (9, -15, 72), 4: (8, -6, 140), 5: (-8, -8, 216), 6: (-8, -16, 284), 7: (-7, -18, 300)}
def flap(h, name, wx, wy, oy, back, reach=9, wide=6, claws=True):      # a side of the skin: broad at the shoulder, it hangs to the ground, lies on the grass behind him and drags; its hind paw at the end
    m = h.mem; v_up = h.dir == 'up'; C = m.get(name) or m.setdefault(name, Chain(5 if name == 'c' else 4, 2.5, .6, damp=.66)); w = h.t < m.get('whip', -1)
    C.tick(wx, wy, h.t, (back * (.5 if h.dir in ('left', 'right') else .1 if v_up else .2) - h.vx * .16 + (-h.f * 1.8 if w else 0), -h.vy * .1 - (1.6 if w else 0)), h.y - 2)
    for q in C.p: q[0] = max(h.x - reach, min(h.x + reach, q[0]))
    px = C.px(h.x, oy, lambda k: wide - 1.6 * k * k, lambda k, a: FUR['3' if a * (1 if back < 0 else -1) > .55 and k > .12 else '1' if a * (1 if back < 0 else -1) < -.6 else '2'])
    a, b = C.p[-2], C.p[-1]; d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; ex, ey = b[0] - h.x, b[1] - oy
    for c in (-1, 0, 1): px[round(ex + u + v * c), round(ey + v - u * c)] = FUR['2']
    for c in (-1, 1) if claws else (): px[round(ex + u * 2 + v * c), round(ey + v * 2 - u * c)] = 's'
    return {q: c for q, c in px.items() if q[1] <= h.y - oy + 1}
def dress(h, fr, level):
    q = worn(h, fr, level); a = q.all(); [q.front.__setitem__(p, 'k') for p, v in a.items() if v == 'W' and fr.px.get(p) != 'W' and any((p[0] + x, p[1] + y) not in a for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1)))]; [q.behind.setdefault((x + 1, y), 'k') for x, y in list(a) if (x + 1, y) not in a and all(n in a for n in ((x + 2, y), (x + 1, y - 1), (x + 1, y + 1)))]; return q      # a clear px shut in on four sides is ink
def worn(h, fr, level):
    v = view(fr); left = v == 'left'; V = 'right' if left else v
    px, part = (mir(fr.px), mir(fr.part)) if left else (fr.px, fr.part)
    ax, ay = {'right': fr.head[1] - 5, 'left': -6 - fr.head[0], 'up': fr.head[0] + 5, 'down': fr.head[0] + 6}[v], fr.head[2] + (9 if v == 'up' else 10)
    if fr.roll:
        swing(h, -10); [h.mem.pop(k, None) for k in 'abcde']; q = tumbled(h, px, part, V, fr.i, level); return Look(*(mir(p) if left else p for p in q))
    s, g, puff = swing(h, ay); sx = -s if left else s; body, behind, front = dict(px), {}, {}; oy = h.y - h.lift
    def lay(name, into=front, k=1): q = ink(G[name]); into.update(at(q, ax, ay, sx * k, min(g * k, 9 * ((fr.feet + 1 - ay) / max(y for _, y in q) - 1))))      # what hangs ends at the ground
    def teeth(): STRAP[v] and front.update({q: c for q, c in at(strap(v), ax, ay).items() if q in px or q in front})
    if V == 'right' and (level > 3 or level == 3 and not left): body.update(q := back_hide(px, part, ax, ay, .7 if level == 3 else .5)); behind.update(ink(q))
    if level < 4: lay('collar_' + V, k=.5)
    if level == 3 and v != 'left': teeth()
    if level == 3: lay('drape_' + v, behind if v == 'right' else front)
    if level == 3 and v == 'left': teeth()
    if level > 3: v == 'down' and teeth(); lay('skin_up' if v == 'up' else 'mantle_' + V, k=.5); V == 'right' and teeth()
    if level > 4: behind.update(ink(at(mane(V, sx * 1.2, g, puff, h.t, h.t - h.mem.get('shiver', -99)), ax, ay))); front.update(brow(h, V, fr, ax, ay, sx, g, puff))
    keep = lambda q: part.get(q) != 'hand' and (v == 'up' or part.get(q) != 'face' and not (q[1] < ay and part.get(q) and level < 5))
    front = {q: c for q, c in front.items() if keep(q)}
    if left: body, behind, front = mir(body), mir(behind), mir(front)
    bx = lambda x: h.x + (-1 - x - ax if left else x + ax); P = []; near = 'b' if left else 'a'; hang = {}
    if v == 'down': P = [('b', 5, 1)] if level == 3 else [('a', -7, 5), ('b', 7, 5)] if level > 3 else []
    elif V == 'right': P = [(near, 1, 2)] if level > 3 or level == 3 and left else []
    elif level == 3: P = [('b', -7, 5)]
    if level > 3:
        if V == 'right': behind.update({**ink(flap(h, 'c', bx(-6), oy + ay + 2, oy, 1 if left else -1)), **behind})
        else:
            for n, e in (('d', -1), ('e', 1)): q = ink(flap(h, n, h.x + ax + e * (7 if v == 'up' else 6), oy + ay + 4, oy, e, 10 if v == 'up' else 9, 6 if v == 'up' else 5, v == 'up')); behind.update({**q, **behind}) if v == 'down' else hang.update(q)
    if v == 'right' and level == 3: behind.update({**ink(paw(h, 'b', bx(3), oy + ay + 2, oy, h.y - 2)), **behind})
    if v == 'up' and level > 3: hang.update(front); front = {}
    for n, x, y in P: hang.update(ink(paw(h, n, bx(x), oy + ay + y, oy, h.y - 2)))
    front.update({q: c for q, c in hang.items() if fr.part.get(q) not in ('hand', 'face')}); return Look(body, behind, front)
def turned(px, ang, cx=0, cy=0):                     # a drawn part turned about cx, cy, no holes
    if not px: return {}
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); r = max(math.hypot(x - cx, y - cy) for x, y in px); out = {}; R = math.ceil(r) + 1
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            c = px.get((round(x * u + y * v + cx), round(-x * v + y * u + cy)))
            if c: out[x, y] = c
    return out
SLIP = {0: 1, 8: .45}
def brow(h, V, fr, ax, ay, sx, g, puff):             # the dead head lies on his crown; before a roll it slides to his neck, after it falls back over his hair
    m = h.mem; to = SLIP.get(fr.i, 1) if fr.act == 'roll' else 0; k = m['slip'] = lerp(m.get('slip', to), to, .5 if to else .34); q = G['brow_' + V]
    if k < .06: return at(ink(q), ax, ay)
    dx, dy, turn = {'right': (-6, 8, -70), 'down': (0, -2, 0), 'up': (0, 6, 0)}[V]
    if V == 'right': return ink({(x + ax + round(-1 + dx * k), y + ay + round(-12 + dy * k)): c for (x, y), c in turned(q, turn * k, -1, -12).items()})
    return ink({(x + ax, y + ay + round(dy * k)): c for (x, y), c in q.items()})
LUMP = dict(tuft=('uu.|unn|.nn', '.uu|unn|.n.', 'un.|unn|.nn'), lock=('.uu.|unnn|.nnn', 'uuu.|unnn|.nn.', '.uu|unn|unn|.n.'), tooth=('WW|Ws|.u', '.WW|sW.|u..', 'WWs|.u.'), clod=('.uw|uww|.n.', 'uu.|wwu|.n.', '.u.|uwn'), turf=('g.g|ggg|.wn', '.g.|ggg|.w.', 'gg.|.gw|.n.'))
LUMP = {n: [{(x, y): c for y, r in enumerate(t.split('|')) for x, c in enumerate(r) if c != '.'} for t in T] for n, T in LUMP.items()}
def shed(c, kind, x, y, up, n, power=1.2, way=None, wide=110, lift=1.2):     # small drawn pieces with a dark side: they fly, fall, lie and sink into the grass within 15 frames. fur sails, teeth and earth drop
    fur = kind in ('tuft', 'lock')
    for i in range(n):
        a = math.radians((way or 0) + ((i + .5) / n - .5) * (360 if way is None else wide) + random.uniform(-9, 9)); v = power * random.uniform(.65, 1.1)
        _piece(c, LUMP[kind], [x, y, max(1, up), math.cos(a) * v, math.sin(a) * v * .5, lift * random.uniform(.75, 1.25)], .2 if fur else .22, .97 if fur else 1, .12 if fur else 0)
def _piece(c, T, q, g, drag, sway):
    t0, k0, lie = c.t, random.randrange(9), [None]
    def d(sc, t):
        if lie[0] is None:
            q[0] += q[3] + math.sin((t - t0) * .4 + k0) * sway; q[1] += q[4]; q[2] += q[5]; q[5] = (q[5] - g) * drag; q[3] *= drag; q[4] *= drag
            if q[2] <= 0: q[2] = 0; lie[0] = t if q[5] > -1.3 else None; q[5] *= -.35; q[3] *= .5; q[4] *= .5
        px = T[(k0 + ((lie[0] or t) - t0) // 4) % len(T)]; low = max(b for _, b in px); s = 0 if lie[0] is None else (t - lie[0]) * (low + 1) // 15
        if s <= low: sc.put(Cell({(a, b - low + s): v for (a, b), v in px.items() if b + s <= low}), q[0], q[1], lift=q[2], shadow=False)
    c.each.append(d)
def hair(c, x, y, up, n, power=1.2, way=None, wide=360, long=False, lift=1.0): shed(c, 'lock' if long else 'tuft', x, y, up, n, power, way, wide, lift)
def pressed(c, x, y, r, life=26, torn=False):        # grass laid flat where the skin drags: an uneven patch, darker; torn: earth shows in its middle
    t0 = c.t; X, Y = round(x), round(y); px = {}; R = math.ceil(r) + 2
    for a in range(-R, R + 1):
        for b in range(-R, R + 1):
            q = math.hypot(a, b * 2.1) / r + (soft(a * 1.7 + X, b * 2.6 + Y, 3) - .42) * 1.9
            if q < 1: px[a, b] = 'w' if torn and q < .62 and soft(a * 1.5 + Y, b * 2.6 + X, 7) > .5 else 'g'
    def d(sc, t):
        k = (t - t0 - life * .6) / (life * .4)
        if k < 1: sc.flat(Cell({q: v for q, v in px.items() if noise2(q[0] + X, q[1] + Y, 9) > k}), X, Y)
    c.each.append(d)
def thump(c, x, y, size, torn=False):                # weight on the ground: dust and a few clods to both sides, none over him
    c.jolt = max(c.jolt, round(1 + 2 * size)); pressed(c, x, y + 1, 5 + 3 * size, 34, torn)
    for f in (-1, 1): c.dust(x + 5 * f, y, round(4 + 2 * size), f); shed(c, 'clod', x + 11 * f, y, 1, 1, .6 + .5 * size, 0 if f > 0 else 180, 60, 1.3); size > .7 and shed(c, 'turf', x + 12 * f, y + 2, 1, 1, .8 + .5 * size, 0 if f > 0 else 180, 50, 1.1)
def live(c, h, level):
    k = (h.t + h.phase0 * 3) % 64
    if k == 20 and level > 3: h.mem['shiver'] = h.t
    if k == 26 and (level > 2 or h.t % 128 < 64): hair(c, h.x + random.choice((-11, 11)), h.y + 1, 11, 1, .3, lift=.3)
    if level >= 3 and 40 <= k < 45 and h.act == 'idle' and h.dir in ('down', 'up'): h.over.append(glint(h, *((-3, -5) if h.dir == 'down' and level == 3 else (0, -3) if h.dir == 'down' else (2, -5)))) if level == 3 or h.dir == 'down' else None
def glint(h, x, y):                                  # one tooth catches the light
    t0 = h.t
    def d(sc, m):
        m.over.remove(d) if m.t > t0 else None
        px = {(0, 0): 'W'}; [px.update({(a, 0): 'W', (0, a): 'W'}) for a in ((-1, 1) if m.t % 5 not in (0, 4) else ())]; sc.put(Cell(px, True), m.x + x, m.y, lift=-y, shadow=False, z=2)
    return d
def step(c, h, level, run):
    f = h.f if h.dir in ('left', 'right') else 0; k = h.mem['steps'] = h.mem.get('steps', 0) + 1; bx, by = h.x - 6 * f, h.y + (0 if f else -3 if h.dir == 'down' else 2)
    if not run: return level > 3 and k % 2 and pressed(c, bx - 4 * f + (0 if f else 7 * (-1) ** (k // 2)), by + 1, 3.4, 22)
    back = (180 if f > 0 else 0) if f else 270 if h.dir == 'down' else 90
    if level > 3: pressed(c, bx - 5 * f + (0 if f else 8 * (-1) ** k), by + 1, 3.6 + (level > 4), 24)
    if k % (4 if level < 5 else 3) == 1: hair(c, bx, by, 9, 1, .9, back, 40, long=level > 4)
    if level > 3 and k % 3 == 2: shed(c, 'turf' if k % 2 else 'clod', bx - 3 * f + (0 if f else 8 * (-1) ** k), by + 1, 1, 1, 1.1, back, 50, 1.3)
def rolled(c, h, level):
    f = h.f; back = 180 if f > 0 else 0; hair(c, h.x - 4 * f, h.y, 8, (0, 1, 1, 2, 3)[level - 1], 1.2, back, 90, long=level > 3); h.mem['rolled'] = h.t
    if level > 2:
        def on():
            for i in range(12):
                if i == 6: shed(c, 'tooth' if level == 3 else 'turf', h.x, h.y + 1, 2, 1, 1.1, back, 60, 1.4)
                if level > 3 and i in (4, 7, 10): pressed(c, h.x, h.y + 1, 3.4 + .6 * (level > 4), 26)
                yield
            if level > 4: thump(c, h.x, h.y, .6); h.mem['till'] = h.t + 8
        c.go(on())
def struck(c, h, level, move): h.mem['till'] = h.t + (20 if move in ('l3', 'heavy', 'heavy2') else 10)
def landed(c, h, level, move, foe):                  # his blow throws what he wears: fur off the mane, teeth off the strap, on the contact frame, strung along the blade's way
    big = move in ('l3', 'heavy', 'heavy2'); f = h.f; way = 0 if f > 0 else 180; h.mem['whip'] = h.t + (5 if big else 3); L = 'lock' if level > 3 else 'tuft'
    fur, teeth = ((0, 1), (0, 0), (0, 1), (1, 2), (2, 3))[level - 1][big], ((0, 0), (0, 0), (1, 2), (1, 2), (1, 2))[level - 1][big]
    for i in range(fur): k = (i + .5) / fur; shed(c, L, h.x + (5 + 20 * k) * f, h.y - 3 + 5 * k, 13 - 5 * k + 3 * math.sin(k * math.pi), 1, 1.5 + 1.1 * k, way + (i - fur / 2) * 16 * f, 20, .9 + .4 * big)
    for i in range(teeth): k = (i + .5) / teeth; shed(c, 'tooth', h.x + (8 + 15 * k) * f, h.y + 2, 7 + 4 * k, 1, 1.9 + .8 * k, way + (i * 24 - 12) * f, 20, 1.3 + .5 * big)
    if level == 5 and big:
        c.jolt = max(c.jolt, 4); pressed(c, foe.x, h.y + 2, 9, 34, True)
        for i in range(2): shed(c, ('clod', 'turf')[i], foe.x + (4 * i - 3) * f, h.y + 3, 1, 1, 1.4 + .4 * i, way, 60, 1.6 + .3 * i)
def reach_(c, h, now):                                # his arms, drawn to where the hide is held: now() -> [(which shoulder, x, up)] or None. his hands never leave it
    def d(sc, t):
        q = now()
        if not q: return
        px = {}
        for e, x, up in q:
            x0, y0 = e * (6 if up > 13 and h.dir == 'down' else 4), -9 + (h.frame().head[2] + 20); x, y = x - h.x, -up; n = max(1, round(max(abs(x - x0), abs(y - y0))))
            for i in range(n + 1):
                k = i / n; a, b = round(lerp(x0, x, k)), round(lerp(y0, y, k) + 1.4 * math.sin(k * math.pi)); one = 'o' if i > n - 2 else 'w'
                for m, v in ((0, 'e' if one == 'o' else 'u'), (1, one)): px[(a, b + m) if abs(x - x0) > abs(y - y0) else (a + m, b)] = v
        sc.put(Cell(ink(px)), h.x, h.y, shadow=False, z=4)
    c.each.append(d)
class Hide:                                          # the hide loose in his hand: it hangs, drags on the grass, is flung; long 0..1 as it pays out from behind him
    def __init__(s, c, h, n, seg, wide, legs=(), claws=False): s.C, s.h, s.seg, s.wide, s.legs, s.claws, s.at, s.z, s.on, s.long, s.pull = Chain(n, seg, .55, damp=.8), h, seg, wide, legs, claws, None, 3, True, 1, 0; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on or not s.at: return
        h, C = s.h, s.C; C.seg = s.seg * s.long; C.tick(s.at[0], h.y - s.at[1], t, (s.pull, 0), h.y - 1); px = {}
        for k, e in s.legs:
            i = min(C.n - 2, int(k * (C.n - 1))); a, b = C.p[i], C.p[i + 1]; d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d
            for j in range(round((s.wide / 2 + 5) * min(1, s.long * 1.2))):
                for m in (0, 1): px[round(a[0] - h.x - v * e * j + u * (m + j * .4)), round(a[1] - h.y + u * e * j + v * (m + j * .4))] = 's' if s.claws and j > s.wide / 2 + 3 else FUR['3' if m == 0 else '2']
        px.update(C.px(h.x, h.y, lambda k: s.wide * (.55 + .45 * math.sin(min(1, k * 1.5 + .15) * math.pi * .62)) * (1 if k < .85 else .7) + (1.5 if int(k * 11) % 3 == 0 else 0), lambda k, a: FUR['1' if int(k * 14) % 5 == 0 and abs(a) < .5 else '3' if a > .6 or a < -.6 and int(k * 11) % 3 == 0 else '2']))
        sc.put(Cell(ink({q: v for q, v in px.items() if q[1] <= 1})), h.x, h.y, shadow=False, z=s.z)
def path(i, *P):                                     # eased through points (frame, x, up)
    for a, b in zip(P, P[1:]):
        if i <= b[0]: k = EASE['both'](max(0, i - a[0]) / (b[0] - a[0])); return lerp(a[1], b[1], k), lerp(a[2], b[2], k)
    return P[-1][1:]
SKIN = grid(-10, 0, '''
s..3................3..s
33.332.33..3..33.233.33.
.333223322112223322333..
...32222221122222223....
...32222321222322221....
....2222232222322221....
...322212322223122222...
..3322..222222212.2223..
.332......2222.....2222.
s.s........32......s.s..
...........2............''')
ROLLED = ink(grid(-4, -5, '''
..3333..
.322223.
32233222
22322221
.212212.'''))
COLLAR = ink(grid(-9, -3, '''
.3...33....33...3.
333233223322332333
322222222222222222
222122221222212221
.2..12...21..12.2.'''))
def rise(c, h, level):
    h.dir = 'down'; h.arc = None; x0 = h.x; H = [None]; reach_(c, h, lambda: H[0])
    if level == 2:                                   # a roll of black fur in both hands: up from his feet, shaken open, over his head, down on his shoulders
        st = [ROLLED, 0, 0, 3]; on = [True]
        def d(sc, t): on[0] and sc.put(Cell(st[0]), h.x + st[1], h.y, lift=st[2], shadow=False, z=st[3])
        c.each.append(d)
        for i in range(20):
            if i < 13:
                _, up = path(i, (0, 0, 0), (2, 0, 0), (6, 0, 7), (8, 0, 6), (11, 0, 20), (12, 0, 17)); w = 4 if i < 7 else 7 if i == 7 else 9; h.act, h.i = ('plunge', 1) if i < 3 else ('carry', 0); st[:] = [ROLLED if i < 7 else {q: v for q, v in COLLAR.items() if abs(q[0]) <= w}, 0, up, 3]; H[0] = [(-1, h.x - w, up + 1), (1, h.x + w - 1, up + 1)]
                if i == 8: hair(c, h.x, h.y + 1, 7, 2, 1, lift=.8)
            if i == 13: H[0] = None; on[0] = False; h.set_level(2); h.mem['vg'] = 2.4; h.act, h.i = 'long_lunge', 2; hair(c, h.x + 8, h.y + 1, 9, 1, .8, 0, 60); pressed(c, h.x, h.y + 1, 7, 24)
            if i == 16: h.act = 'idle'
            yield
    elif level == 3:                                 # he hauls the hide out by its edge, swings it up and round onto his left shoulder, then pulls the strap tight
        q = Hide(c, h, 6, 2.6, 8, ((.45, 1), (.75, -1)))
        for i in range(22):
            if i < 12:
                x, up = path(i, (0, 5, 3), (5, 11, 6), (7, 13, 8), (9, 9, 24), (11, 4, 22)); h.x = x0 - 4 * EASE['out'](min(1, i / 5)) + 4 * EASE['both'](max(0, i - 6) / 5); h.act, h.i = ('thrust', 1) if i < 7 else ('carry', 0); q.at = h.x + x, up; q.long = min(1, .25 + i / 6); H[0] = [(1, h.x + x, up)]
                if i in (1, 4): c.dust(h.x - 4, h.y, 4, -1)
            if i == 12: q.on = False; H[0] = None; h.set_level(3); h.mem['vg'] = 2.6; h.act, h.i = 'long_lunge', 2; thump(c, h.x, h.y, .3); hair(c, h.x + 7, h.y + 1, 12, 2, 1.1)
            if 14 <= i < 19: k = (i - 14) / 4; H[0] = [(-1, h.x + lerp(5, -5, k), lerp(9, 5, k))]; h.over.append(glint(h, round(lerp(2, -4, k)), round(lerp(-4, -6, k))))
            if i == 16: h.act = 'idle'
            if i == 19: H[0] = None
            yield
    elif level == 4:                                 # the whole skin: over his shoulder he drags it, three heavy pulls, turns under it and heaves it across his back
        q = Hide(c, h, 8, 3.3, 11, ((.25, 1), (.25, -1), (.8, 1), (.8, -1)), True); h.dir = 'right'; q.z = -1; q.pull = -.9; spread = [None]
        def d(sc, t):                                # both forepaws in his fists: the skin goes up behind him as wide as he is tall
            if spread[0]: k, up = spread[0]; sc.put(Cell(ink({(x, y): c for x in range(-13, 14) for y in range(0, 22) if (c := SKIN.get((round(x / 1.15), min(10, int(y / k))) if y / k < 11 else None))})), h.x, h.y, lift=up + 2, shadow=False, z=-1)
        c.each.append(d)
        for i in range(24):
            if i < 11:
                a = i / 11 * 3; h.x = x0 + 5 * (int(a) + EASE['out'](a % 1)) - 4; h.act, h.i = 'walk', int(a * 2) % 6; q.at = h.x - 3, 13 - (a % 1 < .5); q.long = min(1, .2 + i / 9); H[0] = [(.5, h.x - 3, 13 - (a % 1 < .5))]
                if i % 4 == 1: c.dust(h.x - 5, h.y, 4, 1); pressed(c, h.x - 18, h.y + 1, 5, 30)
            elif i < 17:
                j = i - 11; q.on = j < 1; h.dir = 'down'; up = (7, 9, 15, 22, 25, 20)[j]; h.x = lerp(x0 + 11, x0, EASE['both']((j + 1) / 6)); h.act, h.i = ('plunge', 1) if j < 2 else ('carry', 0); H[0] = [(-1, h.x - 7, up), (1, h.x + 6, up)]; spread[0] = (.35, .5, .8, 1.05, 1.1, .9)[j], up
            if i == 17: q.on = False; spread[0] = None; H[0] = None; h.x = x0; h.set_level(4); h.act, h.i = 'long_lunge', 1; h.mem['vg'] = 3; thump(c, h.x, h.y, .8); [hair(c, h.x + 9 * e, h.y + 1, 9, 1, 1.4, 90 - 90 * e, 40, long=True) for e in (-1, 1)]
            if i == 20: h.act, h.i = 'long_lunge', 2
            if i == 22: h.act = 'idle'; h.mem['shiver'] = h.t
            yield
    else:                                            # he pulls it up behind him by both edges and over his head: a mound of fur that lies still, heaves, and stands up with its mane on end
        live_ = [True]; k = [0.]
        def d(sc, t):
            if live_[0]: sc.put(Cell(mound(k[0], t)), h.x, h.y + 1, shadow=False, z=3 if k[0] > .84 else -1)
        c.each.append(d)
        for i in range(25):
            if i < 5: k[0] = (.3, .6, .95, 1.3, 1.55)[i]; up = 13 * k[0] - 1; H[0] = [(-1, h.x - 9, up), (1, h.x + 8, up)]; h.act, h.i = 'plunge' if i < 2 else 'carry', 1 if i < 2 else 0
            if k[0] > .84 and i < 5: k[0] = min(.84, k[0]) if i < 4 else 1.2; 
            if i == 5: H[0] = None; h.hidden = True; k[0] = 1.05; hair(c, h.x, h.y + 1, 8, 2, 1.2); c.dust(h.x - 6, h.y, 4, -1); c.dust(h.x + 6, h.y, 4, 1)
            if i > 5: k[0] = (.92, .96, 1)[min(2, i - 6)] if i < 12 else 1 + .22 * EASE['out'](min(1, (i - 11) / 3))
            if i in (9, 12): c.jolt = max(c.jolt, 2)
            if i == 14: live_[0] = False; h.hidden = False; h.set_level(5); h.act, h.i = 'long_lunge', 1; h.mem.update(till=h.t + 12, puff=1.); thump(c, h.x, h.y, 1.1, True); hair(c, h.x, h.y + 1, 18, 5, 2.6, long=True, lift=1.5)
            if i == 16: h.act = 'idle'
            if i == 24: h.mem['shiver'] = h.t
            yield
def mound(k, t):                                     # the great pelt with a man under it: locks laid row over row from its ridge down
    out = {}; w, hi = 10 + 1.5 * min(1, k), 13 * k; e = max(0, k - 1) * 10
    for i, a in enumerate(range(188, 360, 16)): r = math.radians(a); lock(out, math.cos(r) * (w - 1), math.sin(r) * (hi - 1), a + (20 if a > 270 else -20), 3.2 + (i % 2) * 1.4 + e, 4)
    for x in range(-12, 13):
        for y in range(-20, 1):
            if (x / w) ** 2 + (y / hi) ** 2 <= 1: out[x, y] = FUR['2']
    for r in range(1, 4):
        y = -hi * (1 - r / 3.6)
        for j in range(-2, 3): x = (j + (r % 2) * .5) * 4.6; abs(x) < w * math.sqrt(max(0, 1 - (y / hi) ** 2)) - 2 and lock(out, x, y, 90 + x * 5, 4.2, 3.4)
    [out.update({(x, 0): 's', (x, 1): 's'}) for x in (-9, -7, 7, 9)]; return ink({q: v for q, v in out.items() if q[1] <= 1})
# ---- the passives
HARE = [Cell(cut(x * 16, 49 * 16, 16, 16).px, True) for x in (33, 34)]
class Life:                                          # a foe's bar, its last third marked
    def __init__(s, foe, left): s.left = left; foe.over.append(s.draw)
    def draw(s, f): return {(x, -22 + y): 'k' if y in (0, 3) or x in (-7, 7) else 'W' if x == -2 else 'r' if x < -6 + 13 * s.left else 'n' for x in range(-7, 8) for y in range(4)}
def wiped(frames, at, n=4):                          # the second half pushes in over the last picture of the first, four frames, a light edge, never an empty one
    old = frames[at - 1]; w, h = old.size
    for k in range(n): x = round(w * (k + 1) / (n + 1)); o = old.copy(); o.paste(frames[at + k].crop((0, 0, x, h)), (0, 0)); o.paste(RGB['W'], (x, 0, x + 1, h)); frames[at + k] = o
    return frames
def clean(c, keep): c.pieces.clear(); c.bits.clear(); c.puffs.clear(); c.lies.clear(); del c.each[keep:]
def pan(c, v):                                       # the picture goes with him: ground, bushes, foes and all that hangs on them slide by
    c.run_ground(v, 0); c.still = [(q, x - v, y) for q, x, y in c.still]
    for a in c.acts:
        a.x -= v
        if isinstance(a, Man):
            a.last = a.last[0] - v, a.last[1]
            for C in a.mem.values():
                if isinstance(C, Chain): [p.__setitem__(0, p[0] - v) for p in C.p or ()]
BLOOD = [{(x, y): c for y, r in enumerate(t.split('|')) for x, c in enumerate(r) if c != '.'} for t in ('.rr.|rrrw|.ww.', 'rr..|rrw.|..rw', '.rr|rrw|.w.')]
def trail():
    c = Field(); S = sys.modules[__name__]; m = Man(c, S, 3, 44, 62); foe = Foe(c, 67, 62); bar = Life(foe, .62); T = []; far = [0]; cut_ = [0]
    for x, y in ((212, 34), (225, 30), (238, 35), (251, 31), (218, 96), (231, 92), (244, 97), (257, 93)): c.prop('bush', x, y)
    c.prop('dark', 240, 68); c.prop('bush', 226, 66); c.prop('bush', 255, 67); c.prop('rock', 214, 65)
    def d(sc, t):                                    # what it lost on the way: dull for the others, for him a gleam runs along it toward the foe
        for i, (x, y, t0) in enumerate(T):
            if t < t0: continue
            g = (t * .5 - i) % 7; px = dict(BLOOD[i % 3]); 
            if g < 2: px.update({q: 's' if g < 1 else 'o' for q in list(px)[:3]})
            sc.flat(Cell(px, True), x, y)
    c.each.append(d); keep = len(c.each)
    def flee():
        for _ in range(4): yield
        bar.left = .2; keys.say('under a third it runs, out of his sight'); foe.vx = foe.stunned = 0
        for x, y in ((130, 60), (172, 66), (204, 84), (234, 90)):
            while math.hypot(x - foe.x, y - foe.y) > 5.4:
                g = math.hypot(x - foe.x, y - foe.y); foe.x += (x - foe.x) / g * 5.4; foe.y += (y - foe.y) / g * 5.4; foe.dir = 'right'; foe.steps += 2; far[0] += 5.4
                if far[0] > (9, 15, 12)[len(T) % 3]: far[0] = 0; T.append((round(foe.x) - 6, round(foe.y) + (1, -2, 0, 2)[len(T) % 4], 10 ** 6))
                yield
        foe.hidden = True
    def follow(dx, dy, cam):
        m.toward(m.x + dx, m.y + dy); n = round(math.hypot(dx, dy) / 3.5); m.act, m.arc = 'run', None
        for k in range(n):
            pan(c, cam / n); m.x += dx / n; m.y += dy / n; m.i = k * 5 // 12 % 6; k * 5 % 36 < 5 and m.tell('step', True); k % 7 == 0 and c.dust(m.x - 5, m.y, 4, 1); yield
        m.act = 'idle'
    def go():
        keys.say('level 3: he wounds a foe'); yield from m.stand(6, 'right'); keys.tap('light'); c.go(flee()); yield from m.strike('l1', last=True, vx=1.1, stun=8); yield from m.stand(15)
        keys.say('its blood shows him the way')
        for i, q in enumerate(T): T[i] = (q[0], q[1], c.t + i // 2)
        yield from m.stand(6); keys.stick(1, 0); yield from follow(106, 4, 84); keys.stick(1, 1); yield from follow(27, 22, 4); keys.stick(); m.dir = 'right'; yield from m.stand(2)
        keys.tap('heavy'); keys.say('two ways: the right one'); n = 0
        for _ in m.strike('l3', foes=[], last=True):
            n += 1
            if n == 5: foe.over.clear(); foe.hidden = False; foe.x, foe.y = m.x + 24, m.y + 2; landed(c, m, 3, 'l3', foe); foe.wreck(1.8, 12, 0); foe.hidden = True; c.stop = 2; c.burst('leaf', foe.x, foe.y, 9, 6, 2, lift=1.6, shape='leaf', rest=8, glow=False)
            yield
        yield from m.stand(3)
        clean(c, keep); T.clear(); m.set_level(2); m.x, m.y = 40, 64; m.last = (36.5, 64); m.dir = 'right'; m.act = 'run'; cut_[0] = len(c.sc.frames); foe.over.append(bar.draw); foe.x, foe.y = 152, 92
        keys.say('without it: the same two ways'); keys.stick(1, 0); yield from follow(38, 2, 0); keys.stick()
        for q, n in (('up', 6), ('down', 6), ('right', 2)): yield from m.stand(n, q)
        keys.say('neither he nor you can know'); keys.stick(1, -1); yield from follow(26, -28, 0); keys.stick(); m.dir = 'right'; keys.tap('heavy'); n = 0
        for _ in m.strike('l3', foes=[], last=True):
            n += 1; n == 5 and c.burst('leaf', m.x + 24, m.y, 9, 6, 2, lift=1.6, shape='leaf', rest=8, glow=False)
            if n == 7: c.go(gone())
            yield
        yield from m.stand(200)
    def gone():                                      # it sat in the other one, and is away
        foe.hidden = False
        while True: foe.x += 3.4; foe.steps += 2; foe.dir = 'right'; yield
    f = c.film(go(), n=170); return wiped(f, cut_[0])
def hares(c, m):                                     # his stacks: a hare leaps out of the fallen foe and stays over his head
    H = []
    def d(sc, t):
        for i, (x, y, t0) in enumerate(H if m in c.acts else ()):
            k = min(1, (t - t0) / 12); u = 8 + 11 * (i - (len(H) - 1) / 2); q = EASE['both'](k); X, Y, up = lerp(x, m.x, q), lerp(y, m.y, q) , lerp(6, 34 + 0 * u, q) + 16 * math.sin(k * math.pi); X += (u - 8) * q
            sc.put(Cell(HARE[(t // (3 if k < 1 else 5)) % 2].px, True), X, Y, lift=up, shadow=False, z=8)
    c.each.append(d); return lambda foe: H.append((foe.x, foe.y, c.t))
def quick(g, on=True):                               # a quarter quicker: every fourth frame the move goes on by two
    for i, _ in enumerate(g):
        if on and i % 4 == 3: continue
        yield
def dash_to(m, x, k=1.0):                            # his run, k times the pace
    v = 3.5 * k; n = 0; m.dir = 'right'; m.act, m.arc = 'run', None
    while m.x + v < x:
        m.x += v; m.i = int(n * 5 * k) // 12 % 6; (n * 5) % 36 < 5 and m.tell('step', True); n % 7 == 0 and m.c.dust(m.x - 5, m.y, 4, 1); n += 1; yield
    m.x = x; m.act = 'idle'
def quicker():
    S = sys.modules[__name__]; c = Field(); cut_ = [0]; m = Man(c, S, 5, 24, 56); a, b = Foe(c, 48, 56), Foe(c, 138, 56); give = hares(c, m); keep = len(c.each); la, lb = Life(a, .25), Life(b, .25)
    def kill(m, foe, name, on, give=None):
        n = 0
        def one():
            nonlocal n
            for _ in m.strike(name, foes=[foe], vx=.6, last=True):
                n += 1
                if n == 4 + (name == 'l2'): foe.over.clear(); foe.wreck(1.6, 10, 0); foe.hidden = True; give and give(foe)
                yield
        yield from quick(one(), on)
    def go():
        keys.say('a foe near its end'); yield from m.stand(12, 'right'); keys.tap('light'); yield from kill(m, a, 'l1', False, give); keys.say('a kill gives him a stack of agility'); m.mem['shiver'] = m.t; yield from m.stand(14)
        keys.say('a quarter quicker, for four seconds'); keys.stick(1, 0); yield from dash_to(m, 114, 1.25); keys.stick(); keys.tap('light'); yield from kill(m, b, 'l2', True, give); keys.say('two stacks, three at most'); m.mem['shiver'] = m.t; yield from m.stand(12)
        clean(c, keep); c.acts.remove(m); keys.say('above with it, below without'); race(); cut_[0] = len(c.sc.frames)
        while True: yield
    def race():
        U, D = Man(c, S, 5, 20, 52), Man(c, S, 5, 20, 92); g = hares(c, U); c.me = U
        for M, y, on in ((U, 52, True), (D, 92, False)): F = [Foe(c, 42, y), Foe(c, 142, y)]; [Life(f, .25) for f in F]; c.go(lane(M, F, on, g if on else None))
    def lane(M, F, on, g):
        yield from M.stand(9, 'right'); keys.tap('light') if on else None; yield from kill(M, F[0], 'l1', False, g); yield from M.stand(3); keys.stick(1, 0) if on else None; yield from dash_to(M, 118, 1.25 if on else 1); keys.stick() if on else None
        keys.tap('light') if on else None; on and keys.say('he is there first, his blow falls first'); yield from kill(M, F[1], 'l2', on, g); yield from M.stand(200)
    f = c.film(go(), n=170); return wiped(f, cut_[0])
PASSIVES = {3: trail, 5: quicker}
