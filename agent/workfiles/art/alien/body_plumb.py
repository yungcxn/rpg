# body_plumb.py: three ideas for Plumb's levels 2 and 3, each on the picked greyc px for px: greyd (He Comes Apart), greye (His Down Is Elsewhere: his cape falls to the stone),
# greyf (The Dark Moon). all: rings of grit turn round every splinter. level 1 is his as it was
import copy, math
import alien, scene, body, body_levels as bl
from scene import lerp, Cell, ink, soft
from body_levels import Ring, SEAT, GROUP, look, NOW
KINDS = ('greyd', 'greye', 'greyf'); bl.SPLINTERED.update(KINDS)
for k in KINDS:
    bl.BASE[k] = 'grey'; scene.GAIT[k], scene.LEAP[k] = scene.GAIT['grey'], scene.LEAP['grey']; bl.OWN[k, 3] = dict(tip='w')
    for l in (1, 2, 3): alien.TONES[k, l] = alien.TONES['grey', l]
sind, cosd = lambda a: math.sin(math.radians(a)), lambda a: math.cos(math.radians(a))
def moon(P, f):                                     # greyf 3: his skull has gone dark and round, a crack runs over it, light in the crack
    P = dict(P); h = dict(P['head']); rows = [list(r.ljust(17, '.')) for r in h['rows']]; T = dict(W='b', y='n', n='k', k='k')
    if f == 'right': C, R, at = (30.5, 24), 7.4, (20, 15)
    else: C, R, at = (31.5, 24), 6.8, (20, 15)
    px = {}
    for x in range(20, 44):
        for y in range(12, 36):
            dx, dy = x - C[0], (y - C[1]) * (1 if y < C[1] else .92)
            if math.hypot(dx, dy) > R: continue
            l = dx * .55 + dy * .8; px[x, y] = 'b' if l < -R * .62 else 'n' if l < R * .35 else 'k'
    pits = ((-4, 1, 1), (-1, -4, 1), (3, 3, 0)) if f == 'right' else ((-4, -2, 1), (4, 1, 1), (-1, 4, 0))
    for a, b, r in pits: [px.__setitem__((round(C[0] + a + i), round(C[1] + b + j)), 'k' if j < 1 else 'b') for i in range(r + 1) for j in range(2) if (round(C[0] + a + i), round(C[1] + b + j)) in px]
    crack = ((-2, -8), (-1, -6), (-2, -5), (0, -3), (-1, -2), (1, 0), (1, 1), (3, 3), (2, 4), (4, 6)) if f != 'up' else ((2, -8), (1, -5), (3, -3), (1, -1), (2, 2), (0, 4), (1, 6))
    for (a, b), (c, d) in zip(crack, crack[1:]):
        for i in range(5): q = (round(C[0] + lerp(a, c, i / 4)), round(C[1] + lerp(b, d, i / 4))); q in px and px.__setitem__(q, '8' if -4 < b < 4 else '9')
    if f == 'right': eyes = ((34, 24, 3, 1), (33, 25, 4, 1))
    elif f == 'down': eyes = ((27, 24, 3, 1), (28, 25, 2, 1), (34, 24, 3, 1), (34, 25, 2, 1))
    else: eyes = ()
    for x, y, w, n in eyes: [px.__setitem__((x + i, y), 'e') for i in range(w) if (x + i, y) in px]
    x0, y0, x1, y1 = min(x for x, _ in px), min(y for _, y in px), max(x for x, _ in px), max(y for _, y in px); h.update(x=x0, y=y0 - 4, cover=0, rows=[''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)]); P['head'] = h; P.pop('chin', None); P.pop('gapn', None); return P
_got = body._picked
def got(kind, level, f):
    k = look(kind)
    if k not in KINDS: return _got(kind, level, f)
    P, B, L = _got('greyc', level, f)
    if k == 'greyf' and level == 3: P, L = moon(P, f), {**L, '8': 'eeWeeeWe', '9': 'ieeiiiei'}
    return P, B, L
def _plain(kind, level, f):                          # look() must not turn greyc into what is worn just now
    worn = dict(bl.WEAR); bl.WEAR.clear()
    try: return got_(kind, level, f)
    finally: bl.WEAR.update(worn)
got_ = _got; _got = _plain; body._picked = got
# ---- what is new in motion
SET = dict(arm='arm', armL='armL', armR='armR', hide='arms', head='head', chin='head', feelers='cape', body='trunk', gapn='trunk', legs='legs', shin='legs', shins='legs', hips='legs')
def group(n): return SET.get(n) or ('legs' if n.startswith('g-legs') else 'shard' if n.startswith('g-shard') else 'trunk')
HOME = {2: dict(right=dict(head=(1, -7), cape=(-2, -1), arm=(9, 1)), down=dict(head=(0, -7), armL=(-7, 2), armR=(7, 2))), 3: dict(right=dict(head=(2, -11), trunk=(0, -4), cape=(-4, -5), arm=(7, -3), legs=(-2, 2)), down=dict(head=(0, -10), trunk=(0, -4), cape=(0, -4), armL=(-6, -3), armR=(6, -3), legs=(0, 2)))}
PULL = dict(head=(.34, .5), trunk=(.5, .5), cape=(.2, .5), arm=(.26, .5), armL=(.26, .5), armR=(.22, .5), legs=(.16, .5))
class Grit(Ring):
    """the splinters as picked, and round each of them grit in rings, faster while he moves"""
    def start(s): super().start(); s.spin = 0.0; s.off = {}; s.trail_ = []
    def move(s):
        turned = s.Q is not None and s.side != s.me.side_; super().move(); me = s.me; s.calm_ = 5 if turned else max(0, getattr(s, 'calm_', 0) - 1); s.spin += 4 + min(8, s.fast * 2.5) + (8 if s.away or s.hurt < 14 else 0)
        if s.calm_: [q.update(way=[(q['x'], q['y'])]) for q in s.Q]      # as he turns they change places: no streak, it stood as a flat brown patch
        H = HOME[me.level]['right' if me.side_ == 'right' else 'down']
        for g, (k, c) in PULL.items():              # each piece of him comes after him by itself, the head first, the legs last
            hx, hy = H.get(g, (0, 0)); q = s.off.setdefault(g, [hx, hy, 0.0, 0.0]); loose = me.level > 2 or g[:3] == 'arm' or g == 'head'
            if not loose: q[:] = [0, 0, 0, 0]; continue
            if s.hurt == 0: j = list(PULL).index(g); q[2] += (-3.2, -1.4, -2.2, 2.6, 2.6, -2.6, -4)[j] * (1 if s.way * me.f > 0 else -1); q[3] += (-3, .6, -1, 1.6, 1.6, 2, 2.4)[j]
            hy += math.sin(me.c.t * .1 + len(g) * 1.7) * (.9 if me.level > 2 else .6); q[2] = (q[2] + (hx - q[0]) * k) * c - s.vx * (.5 - k) * .5; q[3] = (q[3] + (hy - q[1]) * k) * c + (s.up * (.5 - k) * .5); q[0] = max(hx - 9, min(hx + 7, q[0] + q[2])); q[1] = max(hy - 7, min(hy + 7, q[1] + q[3]))
    def rings(s, sc, front):
        me = s.me; t = me.c.t; L = me.level
        for j, q in enumerate(s.Q):
            if f'g-shard{GROUP[L, me.side_][j]}' in me.p.hide: continue
            _, _, _, n, w = SEAT[L, me.side_][j]; X, Y = math.floor(q['x']), math.floor(q['y']); a = q['a']; u, v = cosd(a), -sind(a)
            if s.look == 'greyf' and L > 2: continue      # there they ride in his own rings
            R = 4.6 + n * .16; px = {}; way = 1 if j % 2 else -1; b0 = s.spin * way + j * 80      # one arc across the needle, seen aslant, in the violet of his light: never the splinter's own colours
            for i in range(0, 200, 5):
                b = b0 - i * way; d = sind(b)
                if (d > 0) != front: continue
                r = R * cosd(b); e = R * .4 * d; x, y = u * e - v * r, v * e + u * r; px[round(x), round(y)] = ('e' if i < 40 else 'i' if i < 110 else 'p') if front else ('p' if i < 90 else 'w')
            if px: sc.put(Cell(px, True), X, me.y, lift=me.y - Y, shadow=False, z=me.z + (1.5 if front else -1.6))
        if t % (7, 4)[L - 2] == 0 and s.fast > .8 or t % 23 == 0: q = s.Q[t // 3 % len(s.Q)]; me.c.bit(q['x'], me.y, me.y - q['y'], -me.vx * .1, 0, 0, .05, 14, 'su' if t % 2 else 'uw', shape='dot', glow=False)
    def draw(s, sc):
        if s.me.hidden or s.Q is None: return
        s.rings(sc, False); super().draw(sc); s.rings(sc, True)
class Apart(Grit): pass
class Aloft(Grit): pass
class Moon(Grit):
    """level 3: the splinters have no seat, they ride round his skull in the two rings of it"""
    def seat(s, j):
        me = s.me
        if me.level < 3: return super().seat(j)
        x, y, a = ride(j, me.c.t, me.side_ == 'right', len(SEAT[me.level, me.side_])); F = me.f; k = me.p.lean if me.side_ == 'right' else 0; x += k * 14; return me.x + (x if F > 0 else -1 - x), me.y + y - me.lift - me.hover, a if F > 0 else 180 - a
    def move(s):
        if s.me.level > 2: s.on = True
        super().move()
        if s.me.level > 2:
            s.on = True
            for j, q in enumerate(s.Q): q['front'] = False
bl.PICKS.update(greyd=Apart, greye=Aloft, greyf=Moon)
TILT = ((-13, 18, 5), (17, 15, 4.4))               # the two rings about his skull: how they lie, half their length and depth
def hoop(ring, b, f): a, R, r = TILT[ring]; a = a if f else a * .8; x, y = R * cosd(b), r * sind(b); return x * cosd(a) - y * sind(a) + (-1 if f else -.5), x * sind(a) + y * cosd(a) - 19
def ride(j, t, f, n):
    ring = j % 2; b = t * (2.6 if ring == 0 else -2.1) + j * 360 / n; x, y = hoop(ring, b, f); X, Y = hoop(ring, b + (12 if ring == 0 else -12), f); return x, y, math.degrees(math.atan2(-(Y - y), X - x))
def band(ring, t, f, front, small=False):            # a ring of broken rock seen aslant: four torn pieces of a flat band, two px thick, near ones lit, far ones dark, all with an edge
    px = {}; k = .8 if small else 1; way = 2.0 if ring == 0 else -1.6
    for a, n in ((0, 74), (92, 52), (166, 88), (276, 60)):
        for i in range(0, n, 3):
            b = a + i + t * way
            if (sind(b) > 0) != front: continue
            x, y = hoop(ring, b, f); x, y = (x * k, (y + 19) * k - 17) if small else (x, y); X, Y = round(x), round(y); e = min(i, n - i); c = ('W' if i < n * .3 else 's' if i < n * .7 else 'u') if front else 'u' if i < n * .4 else 'w'
            if px.get((X, Y)) != 'W': px[X, Y] = c
            if e > 7: px.setdefault((X, Y + 1), 'u' if front else 'w')
    return ink(px)
def strands(level, f, t, to, drag, lean):            # greye: his cape. each strand leaves his shoulder as cloth does, then falls toward the stone
    px = {}; N = 5 if level == 2 else 7; side = f == 'right'; gx, gy = to; d = math.hypot(gx, gy) or 1; gx, gy = gx / d, gy / d
    for j in range(N) if side else [*range(N), *range(-N, 0)]:
        m = 1 if side or j >= 0 else -1; i = j if j >= 0 else -1 - j; z = i / (N - 1); L = (15, 24)[level - 2] * (1 - .36 * abs(z - .4)); r = (-5 + 1.5 * z, -15 - 2 * z) if side else (-m * (3 + 2.6 * z), -16 + 1.5 * z); a = (-1.0, .75 - .9 * z) if side else (-m * (.7 + .5 * z), .7 - .5 * z)
        if level == 3: a = (a[0] * .8, a[1] - .7)
        w = [r]; x, y = r; vx, vy = a
        for s in range(6):
            k = (s + 1) / 6; g = k ** 1.2 * (1.0 if level == 2 else 1.7); vx, vy = vx + gx * g * .55, vy + gy * g * .55; q = math.hypot(vx, vy) or 1; vx, vy = vx / q, vy / q; sw = math.sin(t * .13 - s * .9 + i * 1.4) * (.35 + .5 * k); x += vx * L / 6 - vy * sw + drag * .16 * k - lean * 1.4 * k; y += vy * L / 6 + vx * sw; w.append((x, y))
        px.update(alien.tentacle(w, 3.6 if level == 2 else 4, 1, 'ppw' if (i + (m < 0)) % 2 else 'pww', 'i' if level == 3 and i % 2 else 'w', edge=False))
    return ink(px)
def cut(px, a, b, t):                                # an arm that is held out: its middle is gone, light stands in it
    d = math.dist(a, b) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; out = {}
    for (x, y), c in px.items():
        k = ((x - a[0]) * u + (y - a[1]) * v) / d; s = abs((x - a[0]) * v - (y - a[1]) * u)
        if .3 < k < .58 and s < 6: continue
        out[x, y] = c
    for i in range(round(d * .28)): q = d * .3 + i + .5; out.setdefault((round(a[0] + u * q), round(a[1] + v * q + math.sin(i * 1.7 + t * .5) * .8)), 'eei'[(i + t // 2) % 3])
    return out
def light(A, B, t, all_, w=2):                       # what holds two pieces of him: a flicker of violet in the gap
    out = {}; d = max(1, math.dist(A, B))
    for i in range(round(d * 2) + 1):
        k = i / (d * 2); x, y = lerp(A[0], B[0], k), lerp(A[1], B[1], k)
        for j in range(-w, w + 1):
            if soft(x * 1.3 + j * 2 + t * .37, y * 1.9 - t * .23, 6) < .34 + .13 * abs(j): continue
            q = round(x + j + math.sin(y + t * .3) * .6), round(y)
            if q not in all_: out[q] = 'e' if abs(j) < 1 else 'i' if abs(j) < 2 else 'p'
    return out
_cell = alien.cell
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    k = look(kind)
    if k not in KINDS or level == 1: return _cell(kind, level, f, p, held, off, under, over)
    me = NOW[0]; nu = me and getattr(me, 'nu', None); t = me.c.t if me else p.i * 6; side = f == 'right'; names = list(body._picked(kind, level, f)[0])
    if k == 'greye':                                # the cape is his, the weight in it the stone's
        st = getattr(me, 'st', None); to = (0, -30)
        if st and not st.hidden: to = ((st.x - me.x) * me.f + 4, -(st.up - me.lift - me.hover) + 16); far = math.hypot(*to); to = (to[0], to[1] - 10) if level == 2 and far < 30 else to
        q = copy.copy(p); q.hide = (*p.hide, 'feelers'); c = strands(level, f, t, to, (nu.vx * -3 if nu and side else 0), p.lean) if 'feelers' not in p.hide else {}; c = {(x + round(-(y + 7) * p.lean * .6) if side else x, y + round(p.sink)): v for (x, y), v in c.items()}
        return _cell(kind, level, f, q, held, off, {**(under or {}), **c} if f != 'up' else under, over if f != 'up' else {**c, **(over or {})})
    if k == 'greyf':
        n = 1 if level == 2 else 2; dx = round(22 * p.lean) if side else 0; dx += round(p.head[0]); dy = round(p.sink + p.head[1]); mv = lambda g: {(x + dx, y + dy): c for (x, y), c in g.items()}; a, b = {}, {}
        for r in range(n): a.update(mv(band(r, t, side, False, level == 2))); b.update(mv(band(r, t, side, True, level == 2)))
        return _cell(kind, level, f, p, held, off, {**(under or {}), **a}, {**b, **(over or {})})
    H = HOME[level]['right' if side else 'down']; O = lambda g: tuple(nu.off[g][:2]) if nu and g in nu.off else H.get(g, (0, 0)); T = {}
    for g in ('cape', 'legs', 'trunk', 'head', 'shard', 'arm'):
        mine = [n for n in names if (group(n) if group(n) not in ('arms', 'armL', 'armR') else 'arm') == g]; q = copy.copy(p); q.hide = tuple({*p.hide, *(n for n in names if n not in mine)}); hands = g == 'arm'
        if not hands: q.near = q.far = None
        px = _cell(kind, level, f, q, held if hands else None, off if hands else None).px
        if g != 'legs': q.feet = None
        if hands:
            if p.near or p.far:
                for w, h in ((0, p.near), (1, p.far)):
                    if h: limb, at = alien.arm(kind, level, f, h, w, p); a0 = {'right': ((0, -14), (4, -14))}.get(f, ((-6, -14), (6, -14)))[w]; px = cut(px, (a0[0] - p.lean * 8 * -1, a0[1] + p.sink), at, t)
                x, y = (O('trunk') if level > 2 else (0, 0)); T[g] = {(a + round(x), b + round(y * .5)): c for (a, b), c in px.items()}
            elif side: x, y = O('arm'); T[g] = {(a + round(x), b + round(y)): c for (a, b), c in px.items()}
            else: l, r = O('armL'), O('armR'); T[g] = {(a + round((l if a < 0 else r)[0]), b + round((l if a < 0 else r)[1])): c for (a, b), c in px.items()}
            continue
        x, y = (0, 0) if g == 'shard' else O(g); T[g] = {(a + round(x), b + round(y)): c for (a, b), c in px.items()}
    all_ = {}; [all_.update(T[g]) for g in (('cape', 'legs', 'trunk', 'head', 'shard', 'arm') if f != 'up' else ('arm', 'legs', 'trunk', 'cape', 'head', 'shard'))]; glow = {}
    mid = lambda g, top: (lambda L: (sum(x for x, _ in L) / len(L), L[0][1]))([(x, y) for x, y in T[g] if y == (min if top else max)(b for _, b in T[g])]) if T.get(g) else None
    if True:
        for a, b, w in (('head', 'trunk', 3 if level == 2 else 2), ('trunk', 'legs', 2))[:level - 1]:
            A, B = mid(a, False), mid(b, True)
            if A and B: glow.update(light((A[0], A[1] - 2), (B[0], B[1] + 2), t, all_, w))
    if not p.near and T.get('arm') and T.get('trunk'):
        for s_ in ((1,) if side else (-1, 1)):
            L = [(x, y) for x, y in T['arm'] if side or (x < 0) == (s_ < 0)]; M = [(x, y) for x, y in T['trunk']]
            if L and M: y = sum(b for _, b in L) / len(L); B = ((min if s_ > 0 else max)(a for a, _ in L), y - 1); A = ((max if s_ > 0 else min)(a for a, b in M if abs(b - y) < 4) if any(abs(b - y) < 4 for _, b in M) else 0, y - 1); glow.update(light(A, B, t, all_, 1))
    out = {**(under or {}), **glow, **all_, **(over or {})}; return Cell(out, True)
alien.cell = cell
_hand = scene.Alien.hand
def hand(s, which=0):                               # the thread is held where the hand has gone
    x, y = _hand(s, which); nu = getattr(s, 'nu', None)
    if look(s.kind) == 'greyd' and s.level > 1 and nu and not (s.p.near or s.p.far) and nu.off: g = 'arm' if s.side_ == 'right' else ('armL', 'armR')[which]; return x + nu.off[g][0], y + nu.off[g][1]
    return x, y
scene.Alien.hand = hand
