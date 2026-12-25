"""detail: fire dust with one small thing more that grows with his age: choose(look) picks it, LOOKS says what each is.
every look only colours what is there or sets a thorn on it; poses, sizes, moves and effects are those of firedust.py"""
import firedust, red
from firedust import *
from red import *

LOOK = ['plain']; FLYING = [False]; is_ = lambda n: n in LOOK[0].split('+')
def choose(look): LOOK[0] = look
DARK = {'r': 'w', 'w': 'k', 'u': 'w'}; k = lambda v: v * K[0]; ky = lambda v: v * K[1]
def spine(p): return crv(p.trunk) + crv(p.neck)
def places(px, C, tones='rw'):
    """px of him on the curve C -> (how far along it in px, how far across it: -1 the back, 1 the belly)"""
    C = [(k(x), ky(y), r * K[2]) for x, y, r in C]; way = [0]; [way.append(way[-1] + math.hypot(b[0] - a[0], b[1] - a[1])) for a, b in zip(C, C[1:])]; o = {}
    for (x, y), c in px.items():
        if c not in tones: continue
        d, i = min((math.hypot(x - a, y - b) / max(r, .5), i) for i, (a, b, r) in enumerate(C))
        if d <= 1.05: (x0, y0, _), (x1, y1, _) = C[max(0, i - 2)], C[min(len(C) - 1, i + 2)]; n = math.hypot(x1 - x0, y1 - y0) or 1; o[x, y] = way[i], ((x1 - x0) * (y - C[i][1]) - (y1 - y0) * (x - C[i][0])) / n / max(C[i][2], .5), way[-1]
    return o
def bars(px, C, gap, wide, deep, first=2., flip=1):
    """burnt bars from the back down the flank, each a wedge that ends in a point, no two alike"""
    for (x, y), (at, across, long) in places(px, C).items():
        n = math.floor((at - first) / gap); u = (at - first) - n * gap - gap / 2 + 1.1 * across * flip; reach = deep + (noise(n, 3) - .5) * .7
        if at >= first and at < long - 1 and across * flip < reach and abs(u) < wide / 2 * (1 - (across * flip + 1) / (reach + 1.01)) + .35: px[x, y] = DARK[px[x, y]]
def crack(px, q, x, y, way, late=0.):
    """a seam in the hide with the fire behind it: way steps from x, y; it swells and dims as he breathes"""
    hot = q.hot if hasattr(q, 'hot') else wave(q.t, 6, late) + 2 * (q.lv == 3 and STAMP - 6 < q.t < STAMP + 30) + 2 * (q.lv == 2 and 48 < q.t < 90) + 2 * (q.lv == 1 and 10 < q.t < 34); x, y = round(k(x)), round(ky(y)); n = len(way)
    for i, step in enumerate(way):
        if px.get((x, y)) in tuple('rwuk'):
            px[x, y] = 's' if hot > .4 and 0 < i < n - 1 and i % 3 else 'o'; px[x, y] == 's' and HOT.add((x, y))
            for e in ((x + 1, y), (x - 1, y)):
                if px.get(e) == 'r': px[e] = 'w'
        dx, dy = {'d': (0, 1), 'r': (1, 1), 'l': (-1, 1), 'e': (1, 0), 'a': (-1, 0), 'u': (1, -1), 'v': (-1, -1)}[step]; x += dx; y += dy
def thorn(px, x, y, dx, dy, wide=1.6, at=None):
    """at: where on the picture it sits, else x y on his poses"""
    x, y = at or (k(x), ky(y)); g = K[2]; lay(px, mass_px([(x, y, wide * g), (x + dx * g * .5, y + dy * g * .5, wide * .6 * g), (x + dx * g, y + dy * g, .4)]))
def mass_px(P): old = K[:]; K[:] = 1, 1, 1; o = mass(P, 'suw', (-.2, -1)); K[:] = old; return o

plain_leg, plain_leaf, plain_wing, plain_stamped = red.leg, red.leaf, red.wing, red.stamped
def leg(px, P, q, foot, far=False, front=False, s=1):
    o = {}; plain_leg(o, P, q, foot, far, front, s)
    if is_('paws'):
        high = ky((5.5, 8.5, 12)[q.lv - 1]) - (2 if far else 0)
        for (x, y), c in list(o.items()):
            up = -y + 2.4 * noise(x, q.lv, 5) - 1.2
            if c in DARK and up < high: o[x, y] = DARK[c] if up < high - 1.5 or c == 'w' else 'w'
    if is_('bars') and not far:
        low, high = min(x for x, y in o), max(x for x, y in o); out = -1 if not front or P[0][0] < 0 else 1; gap = (6, 5.4, 5.8)[q.lv - 1]
        for (x, y), c in list(o.items()):
            n, u = divmod(-y - (4.5 if q.lv == 1 else 5), gap); edge = (x - low if out < 0 else high - x) / max(1, high - low)
            if c in 'rw' and 0 <= n < q.lv + (not front) and u + 2 * edge < 2.7 and edge < (.8, .62, .9)[int(n) % 3]: o[x, y] = DARK[c]
    px.update(o)
    if is_('spurs') and not far:
        if front: thorn(px, P[1][0] + (2 if P[0][0] > 0 else -2), P[1][1] + 1, (2, 3, 4.2)[q.lv - 1] * (1 if P[0][0] > 0 else -1), (-2, -3, -4)[q.lv - 1], (1.2, 1.4, 1.6)[q.lv - 1])
        else: thorn(px, P[2][0] - 1.5, P[2][1] - 2.5, -(2.5, 3.5, 5)[q.lv - 1], -(1.5, 2.2, 3)[q.lv - 1], (1.2, 1.4, 1.6)[q.lv - 1])
def leaf(a, b, wide, bow, tone, at):
    o = plain_leaf(a, b, wide, bow, tone, at)
    if is_('wicks') and not FLYING[0] and o and not (NOW[0].side and b[0] < -12 and b[1] > -20):
        x0, y0 = k(b[0]), ky(b[1]); lv = NOW[0].lv; reach = (4.6, 4.2, 5.6)[lv - 1]; beat = wave(NOW[0].t, 9, a[0] * .13)
        for (x, y), c in list(o.items()):
            d = math.hypot(x - x0, y - y0) + .8 * beat
            if d < reach: o[x, y] = ('oo', 'so', 'Ws')[lv - 1][d > reach * .38] if d < reach * .7 else 'o' if lv > 1 else 'r'
    return o
def wing(px, q, root, wrist, tips, wide, bow, far=False, s=1, turned=False):
    """wounds: one blade is torn off short; singed: the fire of 2 has begun at 1 and has eaten half the blades at 3"""
    FLYING[0] = True; hurt = is_('wounds') and not far and (q.side or s > 0); cut = (.7, .62, .5)[q.lv - 1] if hurt else 1
    tips = [mix(wrist, t, cut) if hurt and i == 1 else t for i, t in enumerate(tips)]; o = {}; plain_wing(o, q, root, wrist, tips, wide, bow, far, s, turned)
    if hurt:
        x, y = round(k(tips[1][0] * s)), round(ky(tips[1][1]))
        for a, b in ((0, 0), (1, 1), (-1, 1)):
            if o.get((x + a, y + b)) in ('r', 'w'): o[x + a, y + b] = 'u'
    if is_('singed') and q.lv != 2:
        reach = (5, 7.5)[q.lv > 1]
        for i, t in enumerate(tips):
            glow = 'o' if wave(q.t, 4, i * .3 + far * .2) > -.5 and not far else 'u'
            for (a, b), c in list(o.items()):
                d = math.hypot(a - k(t[0] * s), b - ky(t[1])) + 1.2 * noise(a // 3, i, 4)
                if c in 'rw' and d < reach: o[a, b] = glow if d > reach - (1.8, 1.7)[q.lv > 1] else 'w' if c == 'r' else 'k'
    px.update(o); FLYING[0] = False
def stamped(px, rows, x, y, lv, flip=False):
    g = {}; plain_stamped(g, rows, x, y, lv, flip); rows = rows.strip('\n').split('\n')
    if is_('mask'):
        side = NOW[0].side; eyes = [(x + i, y + j) for j, r in enumerate(rows) for i, c in enumerate(r) if c in 'eE']; X, Y = max(e[0] for e in eyes), max(e[1] for e in eyes)
        for (a, b), c in list(g.items()):
            if c not in 'rw' or (a, b) in eyes: continue
            near = min(abs(a - u) + 1.5 * abs(b - v) for u, v in eyes); band = side and lv > 1 and a <= X and b <= Y + 1 + (lv > 2) * 2 or side and lv > 2 and abs(b - Y) < 1.6 and a < X + 5 or not side and (lv > 1 and b <= Y and abs(a - x - (len(rows[0]) - 1) / 2) > (1.2 if lv == 2 else .6) or lv > 2 and b < Y + 6 and .6 < abs(a - x - (len(rows[0]) - 1) / 2) and near < 7)
            if near < (3.8 if lv == 1 else 2.6) or band: g[a, b] = DARK[c]
    if is_('wounds'):
        eyes = [(i, j) for j, r in enumerate(rows) for i, c in enumerate(r) if c in 'eE']; i, j = min(eyes) if not NOW[0].side else eyes[0]; i += 1
        for n in ((1, 2, 3) if lv == 1 else (-3, -2, 1, 2, 3)) + ((4,) if lv > 2 else ()):
            c = (x + i + (n > 0) + (n > 2) * (1 if NOW[0].side else 0) - (n < -2), y + j + n)
            if g.get(c) in ('r', 'w', 'k', 'u') and c[1] > y: g[c] = 's' if n not in (-3, 4) else 'u'
    px.update(g)
def rings(px, H, dx, dy, lv, s=1):
    """a ring round the horn for every age he has had"""
    C = [(k(x * s + dx), ky(y + dy), r * K[2]) for x, y, r in crv(H)]
    for u in ((.45,), (.3, .55), (.22, .4, .58, .74))[lv - 1]:
        i = round(u * (len(C) - 1)); (x, y, r), (x1, y1, _) = C[i], C[min(len(C) - 1, i + 2)]; n = math.hypot(x1 - x, y1 - y) or 1
        for m in range(-6, 7):
            c = round(x - (y1 - y) / n * m * .5), round(y + (x1 - x) / n * m * .5)
            if px.get(c) in ('s', 'u') and abs(m) * .5 <= r + .8: px[c] = 'w' if px[c] == 'u' else 'u'
red.leg, red.leaf, red.wing, red.stamped = leg, leaf, wing, stamped

def tail_(px, q, p):
    if is_('bars'): bars(px, p.tail, k(6.5), max(2.6, k(4)), 1.6, k(4))
    if is_('paws'):
        x0, y0 = k(p.tail[-1][0]), ky(p.tail[-1][1])
        for (x, y), c in list(px.items()):
            if c in DARK and math.hypot(x - x0, y - y0) < k((5, 8, 11)[q.lv - 1]): px[x, y] = DARK[c]
    if is_('spurs'):
        (x, y, _), (x1, y1, _) = p.tail[-1], p.tail[-2]; n = math.hypot(x - x1, y - y1) or 1; dx, dy = (x - x1) / n, (y - y1) / n; m = (3, 4.5, 6)[q.lv - 1]; thorn(px, x - dx, y - dy, dx * m, dy * m, (1.3, 1.6, 2)[q.lv - 1]); q.lv > 1 and thorn(px, x1 + dy, y1 - dx, (dy + dx * .4) * m * .8, (-dx + dy * .4) * m * .8, 1.4)
def body_side(px, q, p):
    C = spine(p); S = p.trunk[-1]
    if is_('bars'): bars(px, C, k(7), max(2.6, k(4.2)), (.2, .6, 1)[q.lv - 1], k(1))
    if is_('seams'):
        if q.lv > 1: crack(px, q, -9, -13, 'rdred'[:3 + q.lv], .3)
        if q.lv > 2: crack(px, q, -6, -10, 'eurd', .4); crack(px, q, p.neck[1][0] - 2, p.neck[1][1] - 2, 'drdrd', .6)
def arm_side(px, q, p):
    x, y, _ = p.trunk[-1]
    if is_('seams'): crack(px, q, x - 1, y + 1, ('drrdldd', 'drrdl', 'drrdldr')[q.lv - 1]); q.lv > 1 and crack(px, q, x + 1, y + 3, 'urd'[:q.lv], .1); q.lv > 2 and crack(px, q, x - 1, y + 10, 'dld', .5)
    if is_('wounds') and q.lv > 1:
        for i in range(q.lv):
            for n in range(4 + q.lv):
                c = round(k(x - 2.5 + i * 2.6)) + n // 2, round(ky(y + 2 + i * .8)) + n
                if px.get(c) in ('r', 'w'): px[c] = 'u' if n in (0, 3 + q.lv) else 's'
def wing_side(px, q, p):
    if is_('seams') and q.lv > 2: m = mix(p.root, p.wrist, .45); crack(px, q, m[0] - 1, m[1] - 1, 'erer', .8)
    if is_('bars') and q.lv > 1: bars(px, [(*p.root, 2.8), (*p.wrist, 1.9)], k(5.5), k(3.4), 1.2, k(2))
def head_side(px, q, p):
    if is_('spurs'): x, y = p.head; rings(px, p.horn, 0, -q.h, q.lv); q.lv > 1 and thorn(px, 0, 0, -(0, 3, 5)[q.lv - 1], (0, .8, .5)[q.lv - 1], 1.3, (round(k(x)) + 2, round(ky(y)) + 8))
def body_front(px, q, p):
    sx, sy, _ = p.sh; sy -= q.b
    if is_('seams'):
        crack(px, q, -sx - .5, sy + 1, ('drdldrd', 'drdld', 'drdlddr')[q.lv - 1]); crack(px, q, sx - 1, sy, 'drdl', .3)
        if q.lv > 2: crack(px, q, sx, sy + 7, 'dldr', .5); crack(px, q, -sx - 2, sy + 2, 'ldl', .1)
    if is_('wounds') and q.lv > 1:
        for i in range(q.lv):
            for n in range(3 + q.lv):
                c = round(k(-sx - 2 + i * 2.4)) + n // 2, round(ky(sy + i * .8)) + n
                if px.get(c) in ('r', 'w'): px[c] = 'u' if n in (0, 2 + q.lv) else 's'
def wing_front(px, q, p):
    if is_('bars') or is_('seams') and q.lv > 2:
        for s in (1, -1):
            a, b = (p.sh[0] * s, p.sh[1] - 2), (p.wrist[0] * s, p.wrist[1])
            if is_('bars'): bars(px, [(*a, 2.8), (*b, 1.9)], k(5.5), k(3.4), 1.2, k(3))
            else: m = mix(a, b, .5); crack(px, q, m[0] - 2, m[1], 'erer', .8)
def crest_front(px, q, p):
    if is_('spurs'): [rings(px, p.horn, 0, round(p.head) - q.h, q.lv, s) for s in (1, -1)]
def head_front(px, q, p):
    if is_('spurs') and q.lv > 1: y = round(p.head) - q.h; [thorn(px, 0, 0, s * (3, 4.5)[q.lv - 2], -1.5, 1.3, (s * (5, 6)[q.lv - 2], round(ky(y)) + 9)) for s in (1, -1)]
NOW = [None]; first = dict(AT)
def both(name, side, front):
    def go(px, q, p): name in first and first[name](px, q, p); f = side if q.side else front; f and f(px, q, p)
    return go
AT.update({n: both(n, a, b) for n, a, b in (('tail', tail_, None), ('body', body_side, body_front), ('arm', arm_side, None), ('wing', wing_side, wing_front), ('head', head_side, head_front), ('crest', None, crest_front))})
HOT = set(); plain_shade = red.shade
def shade(px, q):
    """he stands black in his storm, the fire in his seams does not go dark with him"""
    hot = [c for c in HOT if px.get(c) == 's']; plain_shade(px, q); px.update(dict.fromkeys(hot, 's'))
red.shade = shade
def body(px, q): NOW[0] = q; HOT.clear(); firedust.body(px, q)
from firedust import flat, under, over
LOOKS = ('plain', 'paws', 'seams', 'bars', 'wounds', 'mask', 'wicks', 'singed', 'spurs')
