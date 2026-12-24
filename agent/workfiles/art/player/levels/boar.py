# boar.py: The Bristle. A boar's hide, short, stiff: straight bristles in rows, a saw for an outline, never soft fur.
# 2 a black bristle collar round the scarf; 3 a rust brown hide over shoulders and upper back; 4 the hide to the hem, a black crest down the spine, two short tusks clasp it;
# 5 the hide gone dark, the crest long from nape to hem, its tips dull red: it lies close by its weight, stands up row by row before a heavy, falls, rattles when he stands.
from him import *
TONE = dict(zip('0123', 'kwus'))                     # cleft, bristle, lit bristle, dry tip: black shows between them, so it is not his hair
def grid(ax, ay, text): return {(ax + x, ay + y): TONE.get(c, c) for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r) if c != '.'}
def mir(px): return {(-1 - x, y): c for (x, y), c in px.items()}
def moved(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
# 0,0 = the middle of his neck in the first red row; right is mirrored for left
G = dict(
hide2_down=grid(-8, -1, '''
.u............u.
uuw.rrrrrrrr.wuw
uwuu.rrrrrr.uuww
wuwuuu.rr.uuuwuw
uwuwuwuuuuwuwuww
k.uwkuwuwuwkuw.k
..k.k.wkwk.k.k..'''),
hide2_right=grid(-6, -2, '''
..u.......
uuuw.rrr..
.uwuurrru.
uuuwuuuuuw
uwuuwuuwuw
k.uwuwuwwk
..k.wkuk..
....k..k..'''),
hide2_up=grid(-8, -1, '''
...u...uu...u...
.uuu.uuwuuu.uuw.
uuwuuuwuuuwuuwuw
uwuuwuuwuuwuuwww
wuwuuwuuuwuuwuww
k.uwkuwuuwukwu.k
..k.k.kwwk.k.k..'''),
hide3_down=grid(-9, -1, '''
..2............2..
..120.rrrrrr.021..
.uu0120rrrr0210ww.
uuuu0012rr2100uuww
uukuuu0rrr0uuukuww
uuuukukrrrkuuuukww
uukuuukrrrkuukuwkw
ukuuwkkrrrkkuuwkww
wk.wk..krk..wk.kw.
.k......k.......k.'''),
hide3_right=grid(-7, -2, '''
.2..........
.1220.rrr...
..0112rrr0..
.uuu001101..
uuuuuu0001uw
uuuuuuuuuuuw
uuukuuuukuuw
uuukuukuukww
uuuuuukuwkw.
wwkukuwkwk..
.wkwkwk.....
..k..k......'''),
hide3_up=grid(-9, -2, '''
......2..2..2.....
...2.12.12.12..2..
..120110110110021.
..000000000000000.
.uuuuuuuuuuuuuuww.
uuuuuuuuuuuuuuuwww
uuukuuuuuuuukuuwww
uuukuukuuuukkuukkw
kuwkuwkukuwkuwkwk.
.k..k..k.k..k..k..'''),
hide4_down=grid(-9, -1, '''
...u..........u...
..uu.rrrrrrrr.uu..
.uuu0.rrrrrr.0uww.
uuuuu0......0uuuww
uuuuuu0....0uuuuww
uuuuuu0rrrr0uuuuww
uukuuu0rrrr0uuukww
uukuuk0rrrr0kuukww
uuuuuk0rrrr0kuuwww
ukuuuw.krrk.wukwkw
wkuwkw..kk..wkuwkw
.k.wk........kw.k.'''),
hide4_right=grid(-7, -1, '''
.....urrr...
....uurrrr..
...uuu0rr0..
..uuuuu00uw.
.uuuuuuuuuw.
.uuuuuuukuw.
uuukuuuukww.
uuukuuuuuww.
uuuuuuuuuww.
wukuuukuwkw.
.kwkukwkwk..
..k.k.k.....'''),
hide4_up=grid(-9, 0, '''
.....uuuuuuuu.....
...uuuuuuuuuuuw...
..uuuuuuuuuuuuuw..
.uuuuuuuuuuuuuuww.
.uuuuuuuuuuuuuuww.
uuukuuuuuuuuukuuww
uuukuuuuuuuuukuuww
uuuuuuuuuuuuuuuwww
wukuukuuuuukuukwkw
.kwkukwuukwkukwkw.
..rkrrrkkrrrkwwk..'''),
hide5_down=grid(-9, -1, '''
...u..........u...
..uuurrrrrrrruuu..
.uuuu0rrrrrr0uuww.
uuuuuu0rrrr0uuuuww
uuuuuu0....0uuuuww
uukuuuu0rr0uuuuwww
uukuuuu0rr0uuukwww
uuuuuuu0rr0uuukwww
uwuukuk0rr0kuuwwww
uwwukwk0rk0kwwwkww
wwkwuww0k0wwwwkwww
wwkwwkw...wwkwkwkw
.k.kw.k...k.wk.k..'''),
hide5_right=grid(-8, -1, '''
......urrr...
.....uurrrr..
....uuu0rr0..
...uuuuu00uw.
..uuuuuuuuuw.
..uukuuuuuww.
.uuukuuuxuww.
.uuuuuuxyuww.
.uwuuuxyukww.
uuwuukxuwkww.
uwwkuwuwwkww.
wwkwwwkwwwkw.
.k.kw.k.wk...'''),
hide5_up=grid(-9, 0, '''
.....uuuuuuuu.....
...uuuuuuuuuuuw...
..uuuuuuuuuuuuuw..
.uuuuuuuuuuuuuuww.
.uukuuuuuuuuuuxww.
uuukuuuuuuuuuxyuww
uuuuuuuuuuuuxyuwww
uwuuukuuuuuuxuuwww
uwwuukuuuuuuuuwkww
wwkwuuwwwwuuwwwkww
wwkwwwkwwkwwwkwkww
.krkwrkw.krwkrkkw.'''),
tusks4_down=grid(-4, 2, '''
s......s
us....su
.uskksu.'''),
tusks5_down=grid(-6, 1, '''
s..........s
ss........ss
uss......ssu
.ussu..ussu.
..uwk..kwu..'''),
tusks4_right=grid(1, 1, '''
..s
us.'''),
tusks5_right=grid(0, 1, '''
...s
..ss
usss
.uu.'''))
def bristles(rows, level, thick=False, tip='r', red=2, up=None, quiet=False): # x, y, way, long: a tuft each, broad at the root, one px at its end, the first lies lowest; up: how far each stands, then the gaps close to one dark crest; at 5 dark, one lit px, a dull red end
    px = {}; ray = lambda a: (math.cos(math.radians(a)), math.sin(math.radians(a))); fill = {}
    if up:
        for (x, y, a, n), (X, Y, A, N), r in zip(rows, rows[1:], up):
            if abs(A - a) > 70 or r < .12: continue
            for i in range(9):
                t = i / 8; u, v = ray(lerp(a, A, t)); l = lerp(n, N, t) * (.3 + .32 * min(1, r))
                for k in range(round(l * 2) + 1): fill[round(lerp(x, X, t) + u * k / 2), round(lerp(y, Y, t) + v * k / 2)] = 'w' if k > l * 1.3 and level > 4 else 'k'
        px.update(ink(fill))
    for j, (x, y, a, n) in enumerate(rows):
        u, v = ray(a); q = {}; m = max(2, round(n * 2)); d = red if not up else 1 + (up[min(j, len(up) - 1)] > .45) * (red - 1)
        line = []
        for i in range(m + 1):
            at = (round(x + u * n * i / m), round(y + v * n * i / m))
            if at not in line: line.append(at)
        L = len(line)
        for i, at in enumerate(line): q[at] = (tip if i >= L - d else 'u' if L > 4 and (i >= L - d - 3 and j // 2 % 2 if quiet else i >= L - d - 1 - 2 * (j % 2)) else 'w') if level > 4 else 'u' if i > L * .45 else 'w'
        for i, (X, Y) in enumerate(line[:max(1, L * 3 // 5)]):
            if (X, Y + 1) not in q: q[X, Y + 1] = 'w'
        px.update(ink(q))
    return px
def laid(px, s=0, g=0, f=0):                         # the stiff hide as it hangs: its hem lags s px aside and g px down, on a blow (f) its edges stand up; no row torn
    X = [x for x, _ in px]; Y = [y for _, y in px]; out = {}
    for y in range(min(Y) - 3, max(Y) + 4):
        k = max(0, min(1, y / 9))
        for x in range(min(X) - 5, max(X) + 6):
            u = x - s * k; w = abs(u + .5) / 8; c = px.get((round((u + .5) / (1 + .13 * f * min(1, w * 1.4)) - .5), round(y - g * k + 1.7 * f * w)))
            if c: out[x, y] = c
    return out
def spring(h, ay):                                   # s aside, g down of the hem; the crest's rows (0 the nape): R how far up, B how far bent, each a moment after the one above
    m = h.mem; y = h.y - h.lift + ay; ly = m.get('ly', y); d = y - ly if abs(y - ly) < 14 else 0; m['ly'] = y; side = h.dir in ('left', 'right'); t = h.t
    gait = 0 if h.act not in ('walk', 'run') else (1.3, .4, -1, 1.3, .4, -1)[h.i % 6] * (.8 if h.act == 'walk' else 1.7) if side else (1, 1, 0, -1, -1, 0)[h.i % 6] * (.9 if h.act == 'walk' else 1.5); hit = h.arc and h.ph in (2, 3)
    want = max(-3.2, min(3.2, gait - h.vx * .7 - (h.f * 2 if hit and side else 0)))
    m['vs'] = (m.get('vs', 0) + (want - m.get('s', 0)) * .36) * .68; m['s'] = max(-3.6, min(3.6, m.get('s', 0) + m['vs']))
    m['vg'] = (m.get('vg', 0) + (-d - abs(h.vx) * .3 - h.vy * .35 - m.get('g', 0)) * .4) * .66; m['g'] = max(-2, min(1.6, m.get('g', 0) + m['vg']))
    R, V, B, up = m.setdefault('R', [0.] * 5), m.setdefault('V', [0.] * 5), m.setdefault('B', [0.] * 5), m.get('up', (-99, -99, 0)); fo = m.get('force')
    for i in range(5):                               # up from the hem to the nape, down again from the nape to the hem
        on = up[0] + (4 - i) * m.get('beat', 1.4) <= t < up[1] + i * 2.4; a = up[2] if on else 0; r = t - m.get('rattle', -99) - i * 1.5
        if not on and 0 <= r < 15: a = .34 + .22 * math.sin(r * 2.1)
        if hit and level_of(h) > 3 and up[2] > .6: a *= .55
        V[i] = (V[i] + (a - R[i]) * (.55 if a > R[i] else .16)) * .6; R[i] = fo if fo is not None else max(-.1, min(1.12, R[i] + V[i]))
        prev = B[i - 1] if i else max(-1, min(1, abs(h.vx) * .22 + d * .3 + (.8 if hit else 0) + abs(gait) * .2 * (not side))); B[i] += (prev - B[i]) * .62
    beat = (1, .2, -1, 1, .2, -1)[h.i % 6] * (11 if h.act == 'walk' else 22) if side and h.act in ('walk', 'run') else 0; W = m.setdefault('W', [0.] * 5)
    for i in range(5): W[i] += ((W[i - 1] if i else beat) - W[i]) * .6     # each footfall runs through the crest from the nape to the hem
    m['f'] = m.get('f', 0) + ((1 if fo or up[0] <= t < up[1] else 0) * (fo or up[2]) - m.get('f', 0)) * .4
    return m['s'], m['g'], m['f'], R, B, W
def level_of(h): return h.level
CROWN = {('up', 4): (grid(-2, 0, '''
w..w
kwkk
kkkk
.kk.'''), grid(-3, 0, '''
u.u..u
wkwkkw
kkkwkk
.kkkk.'''), grid(-4, 0, '''
u..u...u
wu.w.u.w
wkwkkwkw
.kkwkkk.
..kkkk..''')), ('up', 5): (grid(-3, 0, '''
rkkwk.
wkwkkr
.kkkkw'''), grid(-4, 0, '''
r......r
wr.w..rw
.wkwkwkw
.kkwkkk.
..kkkk..'''), grid(-6, 0, '''
r..........r
wr...u....rw
.wk.wk.u.kw.
.kwkkwkwkwk.
..kwkkkkwk..
...kkkkkk...''')),
('down', 4): ({(0, 0): 'k'}, grid(-9, 0, '''
.u..............u.
.wku..........ukw.
kkwkk........kkwkk
kkkkk........kkkkk'''), grid(-9, 0, '''
...u..........u...
.u.w..........w.u.
.w.ku........uk.w.
kwkkw........wkkwk
kkwkk........kkwkk
kkkkk........kkkkk''')),
('down', 5): ({(0, 0): 'k'}, grid(-10, 0, '''
..r..............r..
r.w.r..........r.w.r
wkwkw..........wkwkw
.kwkkk........kkkwk.
.kkkkk........kkkkk.'''), grid(-10, 0, '''
....r..........r....
..r.w..........w.r..
..w.kr........rk.w..
r.kwkw........wkwk.r
wkwkkk........kkkwkw
.kwkkk........kkkwk.
.kkkkk........kkkkk.'''))}
SPINE = {4: [(-3, -1), (-4, 0), (-5, 1), (-6, 2), (-6, 3), (-6, 4), (-6, 5), (-7, 6)], 5: [(-2, -2), (-3, -1), (-4, 0), (-5, 1), (-6, 2), (-6, 3), (-6, 4), (-7, 5), (-7, 6), (-7, 7), (-8, 8), (-8, 9)]}     # the ridge's roots from the nape down, seen from the side
def hair(px, x, y, a, n, j, level, r):               # one bristle: a degrees above the level, to the right; at rest close and even, standing (r) every third is long; its end is lit, dull red at 5
    n *= lerp((1, .7, .85)[j % 3], (1, .7, .5)[j % 3], min(1, r)); u, v = math.cos(math.radians(a)), -math.sin(math.radians(a)); L = max(1, round(n)); red = level > 4 and j % 3 == 0
    for i in range(L * 2 + 1):
        k = i / 2; left = L - k; px[round(x + u * k), round(y + v * k)] = ('r' if red else 'u' if j % 3 == 0 else 'w') if left < (1 if n < 5 else 2) else 'u' if red and left < 3 and n > 5 else 'k' if j % 3 == 2 or left > n * .6 else 'w'
def crest(level, V, R, B, W):                        # one ridge, three px wide, bristles close, tips up; it stands from the nape down as a fan
    px = {}; at = lambda L, k: lerp(L[int(k)], L[min(4, int(k) + 1)], k % 1); big = level > 4
    if V == 'right':
        P = SPINE[level]; n = len(P)
        for j in reversed([i / 2 for i in range(n * 2 - 1)]):
            k = j / (n - 1); r, b, w = max(0, at(R, k * 4)), at(B, k * 4), at(W, k * 4); a = lerp(lerp(52, 40, k), lerp(76, 22, k), min(1, r)) - max(0, b) * (26 if r < .5 else 10) + w
            if j % 1: hair(px, *P[int(j)], 180 - a, lerp(2, (3, 4.6)[big] * (1 - .3 * k), r), 2, level, 0); continue
            j = int(j); hair(px, *P[j], 180 - a, lerp((2.6, 3.4)[big], (7.4, 9)[big], r) * (1 - .4 * k * min(1, r)), j, level, r)
    else:                                            # from behind a stack of crowns, the lower one over the one above; from the front one behind each shoulder
        n = (3, 4)[big] if V == 'up' else 1
        for j in range(n):
            r = at(R, j / max(1, n - 1) * 4); T = CROWN[V, level][(r > .22) + (r > .66)]; low_ = max(y for _, y in T); px.update(moved(T, round(at(B, j / max(1, n - 1) * 4) * .4), (j * 3 + 2 - big if V == 'up' else 2 - round(2.4 * max(0, r))) - low_))
    return px
TUMBLE = dict(right={1: 205, 2: 262, 3: 345, 4: 30, 5: 170, 6: 200, 7: 205}, down={1: 270, 2: 270, 3: 270, 4: 90, 5: 90, 6: 270, 7: 270}, up={1: 270, 2: 270, 3: 270, 4: 90, 5: 90, 6: 270, 7: 270})     # where his back points
def tumbled(px, part, V, i, level):              # in the roll the hide goes round with him: what was cape is hide, bristles stand off his back and trail behind the spin
    a0 = TUMBLE[V][i]; X = [x for x, _ in px]; Y = [y for _, y in px]; cx, cy, rx, ry = (min(X) + max(X)) / 2, (min(Y) + max(Y)) / 2, (max(X) - min(X)) / 2, (max(Y) - min(Y)) / 2; body, out = dict(px), {}
    half, n, L = ((38, 3, 3.4), (56, 4, 3.8), (66, 6, 4.4), (80, 6, 5.4))[level - 2]; half *= .7 if V == 'right' and i in (1, 6, 7) else 1; spin = 38 if V == 'right' else 0; tone = 'u' if level < 5 else 'w'
    for (x, y), c in px.items():
        a = math.degrees(math.atan2((y - cy) / ry, (x - cx) / rx)); away = abs((a - a0 + 180) % 360 - 180); q = math.hypot((x - cx) / rx, (y - cy) / ry)
        if level > 2 and c != 'k' and part.get((x, y)) != 'face' and c not in 'oseW' and (part.get((x, y)) == 'cloth' or away < half * .8 and q > (.8, .66, .5)[level - 3]): body[x, y] = 'k' if (x * 2 + y) % 5 == 0 or level > 3 and away < 16 else tone
        elif c == 's' and V != 'right': body[x, y] = 'u'
    rows = []
    for j in range(n):
        e = (j / (n - 1) - .5) * 2; a = a0 + e * half; r = math.radians(a); rows.append((cx + math.cos(r) * (rx - 1.5), cy + math.sin(r) * (ry - 1.5), a - spin, L * (1 - .35 * abs(e)) + (j % 2) * .8))
    return body, {q: c for q, c in bristles(rows, level, up=[.4] * n, red=1).items() if q[1] <= 1}, {}
ROUND = ('down', 'left', 'up', 'right')
def faces(fr): return ROUND[(ROUND.index(fr.dir) + fr.i) % 4] if fr.act == 'spin' else fr.dir     # in the spin his frames turn through all four sides
def worn(h, fr, level, S):
    face = faces(fr); left = face == 'left'; V = 'right' if left else face; px, part = (mir(fr.px), mir(fr.part)) if left else (fr.px, fr.part)
    if fr.roll: return Look(*(mir(p) if left else p for p in tumbled(px, part, V, fr.i, level)))
    ax, ay = {'right': fr.head[1] - 7 if not left else -8 - fr.head[0], 'up': fr.head[0] + 5, 'down': fr.head[0] + 6}[V] , fr.head[2] + (9 if V == 'up' else 10)
    s, g, f, R, B, W = S; s = -s if left else s; body, behind, front = dict(px), {}, {}; low = lambda q: {p: 'k' if p[1] == 1 else c for p, c in q.items() if p[1] <= 1}
    lay = lambda q, into: into.update(low(moved(q, ax, ay)))
    lay({q: 'r' if f > .4 and c in 'xy' else 'k' if c == 'x' else 'w' if c == 'y' else c for q, c in ink(laid(G[f'hide{level}_{V}'], s, g, f * (1.2 if level < 4 else .8))).items()}, front)
    top = moved(crest(level, V, R, B, W), ax + round(s * .3), ay) if level > 3 else {}; top = low({q: c for q, c in ink(top).items() if q in top or q not in front})
    (behind if V == 'down' else front).update(top)
    if V == 'right' and top:                         # no grass between the ridge, the hide and his head
        for _ in (0, 1): front.update({q: 'k' for q in {(x - 1, y) for x, y in front} if q not in front and q not in px and sum((q[0] + a, q[1] + b) in front or (q[0] + a, q[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 2})
    if level > 3 and V != 'up': lay(ink(moved(G[f'tusks{level}_{V}'], round(s * .4), 0)), front)
    hand = {q for q in px if part[q] == 'hand'}; hand |= {(x + a, y + b) for x, y in hand for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if part.get((x + a, y + b)) == 'ink'}
    if level > 2:                                    # his own cape is under the hide: where a blow throws it out it is hide too, only its edge still red
        for (x, y), c in px.items():
            if part[x, y] == 'cloth' and (x, y) not in front and (y > ay + 2 or V == 'right' and x < ax - 3) and (level > 3 or x < ax - 1 and y < ay + 6): body[x, y] = 'r' if px.get((x, y + 1), 'k') == 'k' else 'w' if c != 'r' else 'u'
    for q in [q for q in front if q in hand and V != 'up' or part.get(q) in ('hair', 'face') and (V != 'up' or q[1] < ay - 1 and (q not in top or q[1] < ay - 9)) and q[1] < ay + (V != 'up')]: del front[q]
    if V == 'down': front = {q: c for q, c in front.items() if q[1] >= ay or q not in px or q in hand}
    return Look(*(mir(p) if left else p for p in (body, behind, front)))
def dress(h, fr, level):
    S = spring(h, fr.head[2] + 10); mix = h.mem.get('mix'); new = worn(h, fr, level, S)
    if not mix: return new
    old = worn(h, fr, level - 1, S) if level > 2 else Look(dict(fr.px)); how, k = mix; ax, ay = fr.head[0] + 6, fr.head[2] + 10      # a level comes over him: from the nape down, or from the scarf outward
    on = lambda q: (q[1] - ay if how == 'down' else abs(q[0] - ax)) <= k
    return Look(*({**{q: c for q, c in a.items() if not on(q)}, **{q: c for q, c in b.items() if on(q)}} for a, b in ((old.body, new.body), (old.behind, new.behind), (old.front, new.front))))
# what falls: bristles, clods, turf: small, drawn, a dark side; they lie a moment and sink into the grass
def art(*T): return [{(x, y): c for y, r in enumerate(t.split('/')) for x, c in enumerate(r) if c != '.'} for t in T]
BITS = dict(bristle=art('uuw/.kk', '..u/.uk/wk.', 'uk/uk/wk', 'u../ku./.kw'), clod=art('uu./uww/.kk', '.uw/uwk/.k.', 'uw/uw/kk'), turf=art('lg./ggw/.wk', '.gl/wgg/.kw', 'gl/wg/kk'))
def shed(c, kind, x, y, up, n, power=1.2, way=0, wide=60, lift=1.3):
    for i in range(n):
        a = math.radians(way + ((i + .5) / n - .5) * wide + random.uniform(-8, 8)); v = power * random.uniform(.7, 1.1); _bit(c, BITS[kind], [x, y, max(1, up), math.cos(a) * v, math.sin(a) * v * .5, lift * random.uniform(.8, 1.2)])
def _bit(c, T, q):
    t0, k0, lie = c.t, random.randrange(4), [None]
    def d(sc, t):
        if lie[0] is None:
            q[0] += q[3]; q[1] += q[4]; q[2] += q[5]; q[5] -= .27; q[3] *= .98
            if q[2] <= 0: q[2] = 0; lie[0] = t if q[5] > -1.4 else None; q[5] *= -.35; q[3] *= .5; q[4] *= .5
        px = T[(k0 + ((lie[0] or t) - t0) // 3) % len(T)]; low = max(b for _, b in px); s = 0 if lie[0] is None else max(0, t - lie[0] - 3) * (low + 1) // 5
        if s <= low: sc.put(Cell({(a - 1, b - low + s): v for (a, b), v in px.items() if b + s <= low}), q[0], q[1], lift=q[2], shadow=False)
    c.each.append(d)
def torn(c, x, y, l, w, way=0, life=40, deep=True):    # the turf rooted up: a ragged furrow, earth in it, trodden grass at its rim
    X, Y, t0, px = round(x), round(y), c.t, {}; u, v = math.cos(math.radians(way)), math.sin(math.radians(way)) * .6
    for a in range(-math.ceil(l) - 2, math.ceil(l) + 3):
        for b in range(-math.ceil(l) - 2, math.ceil(l) + 3):
            p, q = a * u + b * v / .6, -a * v / .6 * .6 + b * u if abs(u) > .5 else a; r = math.hypot(p / l, q / w) + (soft(a * 1.3 + X, b * 1.9 + Y, 4) - .45) * 1.1
            if r < 1: px[a, b] = 'w' if deep and r < .55 else 'g'
    def d(sc, t):
        k = (t - t0 - life * .6) / (life * .4)
        if k < 1: sc.flat(Cell({q: c_ for q, c_ in px.items() if noise2(q[0] + X, q[1] + Y, 9) > k}), X, Y)
    c.each.append(d)
def stand_up(h, n, much, beat=1.0): h.mem['up'] = (h.t, h.t + n, much); h.mem['beat'] = beat

def live(c, h, level):
    if h.act != 'idle': h.mem['calm'] = h.t; return
    k = (h.t + h.phase0 * 5 - 12) % 74
    if h.t - h.mem.get('calm', -99) < 16 or h.t < h.mem.get('up', (0, 0))[1] + 12: return
    if k == 0:
        if level > 3: h.mem['rattle'] = h.t
        else: stand_up(h, 6, .7)
    if k == 9 and level != 3: shed(c, 'bristle', h.x + (-8 * h.f if h.dir in ('left', 'right') else random.choice((-9, 9))), h.y + 1, 9, 1, .35, 90, 180, .8)
def step(c, h, level, run):
    side = h.dir in ('left', 'right'); f = h.f if side else 0; k = h.mem['steps'] = h.mem.get('steps', 0) + 1; back = (180 if f > 0 else 0) if side else 270 if h.dir == 'down' else 90
    x, y = h.x - 5 * f + (0 if side else 4 * (-1) ** k), h.y + (1 if side else -2 if h.dir == 'down' else 2)
    if not run: return level > 4 and torn(c, x, y, 3.4, 1.8, 0, 26, False)
    if level > 3: torn(c, x - 2 * f, y, (4, 5.4)[level - 4], (1.8, 2.4)[level - 4], 0 if side else 90, 30, level > 4)
    if level > 2 and k % (0, 0, 0, 6, 5, 4)[level] == 1: shed(c, 'turf' if k % 8 == 1 else 'clod', x - 3 * f, y, 1, 1, 1.2, back, 40, 1.5)
    if k % 12 == 3: shed(c, 'bristle', h.x - 7 * f, h.y, 9, 1, .8, back, 40, .8)
def rolled(c, h, level):
    f = h.f; back = 180 if f > 0 else 0; shed(c, 'bristle', h.x - 4 * f, h.y, 9, 1, 1.1, back, 80, 1.3)
    stand_up(h, 16, (.6, .7, .8, .9)[level - 2], 0)           # out of the roll the ridge still stands and lies down from the nape on
    def on():
        for i in range(14):
            if level > 3 and i in (4, 8, 11): torn(c, h.x, h.y + 1, 4 + (level > 4), 2.2, 0, 34, level > 4)
            if level > 2 and i == 7: shed(c, 'turf', h.x - 3 * f, h.y + 1, 2, 1, 1.2, back, 60, 1.6)
            yield

    c.go(on())
def struck(c, h, level, move):
    big = move in ('heavy', 'heavy2'); a, b = LIGHT[move][1:3]; stand_up(h, (a + b) // 2 + (3 if big else 1), 1.05 if big else .8 if move == 'l3' else .42, .7 if big else .3)
    if big and level > 3:
        def dig():
            for i in range(a // 2):
                if i == a // 2 - 2 and move == 'heavy': torn(c, h.x - 5 * h.f, h.y + 1, 4 + (level > 4) * 1.5, 2.2, 0, 36)       # he digs in
                yield
        c.go(dig())
def landed(c, h, level, move, foe):
    big = move in ('l3', 'heavy', 'heavy2'); f = h.f; way = 0 if f > 0 else 180; h.mem['s'] = h.mem.get('s', 0) - (1.2 if big else .5)
    if big: shed(c, 'bristle', h.x - 6 * f, h.y, 12, 1, 1.7, 180 - way, 70, 1.5)
    if big and level > 2: shed(c, 'clod', foe.x - 2 * f, h.y + 2, 2, 1, 1.5, way, 40, 1.7); level > 3 and shed(c, 'turf', foe.x + 2 * f, h.y + 3, 2, 1, 1.9, way, 50, 1.9)
    if big and level > 3: torn(c, h.x + 17 * f, h.y + 3, (9, 13)[level - 4], (2.2, 3.4)[level - 4], 0, 32); c.jolt = max(c.jolt, level - 2)
def over_him(h, cell, dx, up, z=3): sc_ = lambda sc, m: (m.over.remove(sc_), sc.put(cell, m.x + dx, m.y, lift=up, shadow=False, z=z)); h.over.append(sc_)
def pose(h, act, i, dir): h.act, h.i, h.dir = act, i, dir
def rise(c, h, level):
    m = {}; h.set_level(level); m = h.mem
    if level == 2:                                   # bristles push out from under his scarf, from the throat outward; they stand, then lie
        for i in range(18):
            pose(h, 'chop' if 1 <= i < 6 else 'idle', 1, 'down'); m['mix'] = ('out', max(-1, (i - 3) * 1.5)); i == 5 and stand_up(h, 8, 1.2)
            if i in (6, 8, 10): shed(c, 'bristle', h.x + (-6, 6, 0)[i // 2 - 3], h.y + 2, 8, 1, .8, (180, 0, 90)[i // 2 - 3], 20, 1.2)
            yield
    elif level == 3:                                 # he swings the hide up from his side, round behind his head, and it falls on his shoulders
        hide = Cell(ink({(x, y - 4): v for (x, y), v in G['hide3_up'].items()})); m['mix'] = ('down', -40)
        for i in range(20):
            pose(h, 'chop', 0, 'down') if i < 8 else pose(h, 'chop', 2, 'down') if i < 12 else pose(h, 'idle', 0, 'down')
            if i < 9: k = EASE['both'](i / 8); q = rot(hide, 70 * (1 - k) ** 1.5); over_him(h, q, lerp(14, 0, k), 2 + 15 * math.sin(k * math.pi * .7), -.6)
            if i == 9: m['mix'] = None; stand_up(h, 5, 1.3); m['vg'] = 2.2; c.jolt = 2; c.dust(h.x - 7, h.y, 4, -1); c.dust(h.x + 7, h.y, 4, 1); shed(c, 'bristle', h.x, h.y + 2, 9, 2, 1.2, 90, 200, 1.4)
            yield
    elif level == 4:                                 # he turns his back: the black crest breaks through the hide row by row; then the tusks
        for i in range(22):
            pose(h, 'idle', 0, 'right' if i < 2 or 15 <= i < 17 else 'up' if i < 15 else 'down'); m['mix'] = ('down', -3 + (i - 3) * 1.7) if i < 11 else None; i == 3 and stand_up(h, 10, 1.1, .5)
            if i in (6, 9): shed(c, 'bristle', h.x + (7 if i == 6 else -7), h.y + 2, 8, 1, 1, 0 if i == 6 else 180, 30, 1.4)
            if i == 17: stand_up(h, 4, .9, .3); m['vg'] = 1.6
            yield
    else:                                            # from the side: the hide goes dark down his back, the crest stands row by row, higher than ever; he stamps, it falls and rattles
        for i in range(22):
            pose(h, 'chop' if 13 <= i < 17 else 'idle', 2 if i >= 13 else 0, 'right' if i < 19 else 'down'); m['mix'] = ('down', -4 + (i - 2) * 2) if i < 10 else None; i == 3 and stand_up(h, 10, 1.12, 1.3)
            if i == 13: c.jolt = 4; torn(c, h.x, h.y + 1, 12, 3.2, 0, 44); [shed(c, k, h.x + 8 * e, h.y + 2, 1, 1, 1.4, 0 if e > 0 else 180, 40, 1.8) for e in (-1, 1) for k in ('clod', 'turf')]; c.dust(h.x - 8, h.y, 5, -1); c.dust(h.x + 8, h.y, 5, 1); shed(c, 'bristle', h.x - 7, h.y, 10, 2, 1.2, 180, 60, 1.6)
            yield
        m['rattle'] = h.t
    h.act, h.i, h.dir = 'idle', 0, 'down'
