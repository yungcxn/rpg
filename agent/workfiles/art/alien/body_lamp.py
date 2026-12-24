# body_lamp.py: the lamp fish (lampa the pitcher, lampb the sail, lampc the crown): the old drowned one in yellow and dark blue, lamps with a slit grown out of
# his skull. lamp1 lamp2 lamp3 are parts of their own: Pose(hide=('lamp1',)) and the empty place under it is drawn. AT: where each sits, px from his feet
import functools, math
import alien, scene, body
KINDS = ('lampa', 'lampb', 'lampc'); NOW = [0]; LOOP = 64
AT = {                                              # (kind, level, facing): the middle of lamp 1, 2, 3 at rest; place(me, i) where it is now
    ('lampa', 1, 'right'): ((-3, -27),), ('lampa', 2, 'right'): ((0, -27), (-8.5, -26.5)), ('lampa', 3, 'right'): ((-4, -28), (2.5, -24.5), (-11.5, -24.5)),
    ('lampa', 1, 'down'): ((-0.5, -27),), ('lampa', 2, 'down'): ((-2.5, -28), (6.5, -25.5)), ('lampa', 3, 'down'): ((-0.5, -28), (-7.5, -25.5), (6.5, -25.5)),
    ('lampb', 1, 'right'): ((-8, -25),), ('lampb', 2, 'right'): ((-3, -26), (-11.5, -23.5)), ('lampb', 3, 'right'): ((-4, -27), (4.5, -24.5), (-13.5, -21.5)),
    ('lampb', 1, 'down'): ((-0.5, -26),), ('lampb', 2, 'down'): ((-4, -26), (7.5, -22.5)), ('lampb', 3, 'down'): ((-0.5, -27), (-8.5, -24.5), (7.5, -24.5)),
    ('lampb', 1, 'up'): ((-0.5, -26),), ('lampb', 2, 'up'): ((3, -26), (-8.5, -22.5)), ('lampb', 3, 'up'): ((-0.5, -27), (7.5, -24.5), (-8.5, -24.5)),
    ('lampc', 1, 'right'): ((-2, -28),), ('lampc', 2, 'right'): ((0.5, -28.5), (-7.5, -28.5)), ('lampc', 3, 'right'): ((-3.5, -29.5), (3.5, -27.5), (-11.5, -27.5)),
    ('lampc', 1, 'down'): ((-0.5, -28),), ('lampc', 2, 'down'): ((-5.5, -28.5), (4.5, -28.5)), ('lampc', 3, 'down'): ((-0.5, -29), (-8.5, -27.5), (7.5, -27.5))}
for n in ('lamp1', 'lamp2', 'lamp3', 'sail', 'lids', 'horns'): alien.ROLE[n] = 'head'
alien.ROLE['glow'] = alien.ROLE['stripe'] = 'trunk'
for k in KINDS:
    for l in (1, 2, 3): alien.TONES[k, l] = dict(arm='sbn', leg='bnn', limb='sbn', tip='y', skin='sso')
    scene.GAIT[k], scene.LEAP[k] = scene.GAIT['deep'], scene.LEAP['deep']; scene.REST[k] = scene.P()
SHUT = dict(lamp1=(18, 19, 20, 21, 46, 47, 48), lamp2=(30, 31, 32, 33, 50, 51, 52), lamp3=(5, 6, 7, 8, 38, 39, 40)); OWN = (24, 25, 26, 27, 57, 58, 59)
LID = dict(lampa='bn', lampb='bn', lampc='bn')
def shutting(rows, far, lid):                       # far 1 half, 2 shut: a lid from above, a dark line where it ends
    n = len(rows); mid = n // 2 if far == 1 else n - 3; out = []
    for y, r in enumerate(rows):
        a, b = len(r) - len(r.lstrip('.k')), len(r.rstrip('.k')); out.append(''.join(c if c in '.k' and not a <= x < b or y in (0, n - 1) or y > mid else 'k' if y == mid and a <= x < b else lid[0 if x < len(r) * .6 else 1] for x, c in enumerate(r)))
    return out
def reaching(rows, t):                              # his mouth arms at rest: one after another reaches down a px and draws up again
    H, W = len(rows), len(rows[0]); out = [['.'] * W for _ in range(H + 1)]; m = 4
    for x in range(W):
        far = math.sin(t * math.tau / 32 - x // 3 * 1.9) > .25
        for y in range(H): out[y + (far and y > m)][x] = rows[y][x]
        if far: out[m + 1][x] = rows[m][x]
    return [''.join(r) for r in out]
_picked = alien.picked
def picked(kind, level, f):
    if kind not in KINDS: return _picked(kind, level, f)
    was = body.CTX['blink']; body.CTX['blink'] = False
    try: src = _picked(kind, level, f)
    finally: body.CTX['blink'] = was
    if src is None: return None
    P, B, L = src; P = dict(P); t = NOW[0] % LOOP
    for n, when in SHUT.items():
        if n in P and t in when: P[n] = {**P[n], 'rows': shutting(P[n]['rows'], 1 if t in (when[0], when[3], when[4], when[6]) else 2, LID[kind])}
    if f != 'up' and 'feelers' in P: P['feelers'] = {**P['feelers'], 'rows': reaching(P['feelers']['rows'], t)}
    if (was or t in OWN) and f != 'up': P['head'] = {**P['head'], 'rows': [r.replace('W', 'k') for r in P['head']['rows']]}
    return P, B, L
alien.picked = picked
_root = alien.root
alien.root = lambda n, px, f, kind: _root(n, px, f, 'deep' if kind in KINDS else kind)
_live = scene.Alien.live
def live(s):                                        # at rest a breath is 32 frames; his fins open and shut, his head sways
    p = _live(s)
    if s.kind not in KINDS: return p
    NOW[0] = s.c.t
    if s.calm:
        w = s.c.t * math.tau / 32; p.i = s.c.t // 4 % 8; p.phase = w; h = {k: dict(v) for k, v in p.hang.items()}
        for n, v in dict(fin=dict(turn=7 * math.sin(w - .6))).items(): q = h.setdefault(n, dict(h.get('all', {}))); q.update({k: q.get(k, 0) + x for k, x in v.items()})
        p.hang = h; p.head = (p.head[0] + math.sin(w / 2) * .7, p.head[1])
    return p
scene.Alien.live = live
# ---- lampb, the sail, moving: ribs that fold and open, lamps that are held by nothing and swim after him
from scene import P, Key, EASE, lerp, Cell, ink, tentacle
RIBS = {                                            # (level, facing): where they spring from, (degrees, 0 ahead, 90 up; length)
    (1, 'right'): ((-4, -18), ((50, 11), (76, 11.4), (102, 11.4), (127, 12), (150, 11.6), (174, 10.6), (199, 9.4))), (2, 'right'): ((-3, -18), ((30, 12), (54, 13.5), (78, 12.2), (102, 12.2), (125, 14), (146, 15), (166, 14.4), (186, 13), (206, 11))),
    (3, 'right'): ((-3, -18), ((15, 13), (38, 15), (62, 14.4), (86, 13.2), (108, 13.7), (130, 16.8), (150, 18), (172, 17), (194, 17), (216, 15))),
    (1, 'down'): ((-.5, -18), ((34, 13), (62, 12.4), (90, 11.4), (118, 12.4), (146, 13))), (2, 'down'): ((-.5, -18), ((9, 13), (32, 16), (61, 13.6), (90, 12.3), (119, 13.6), (148, 16), (171, 13))),
    (3, 'down'): ((-.5, -18), ((7, 15), (24, 17.5), (45, 17), (68, 14), (90, 13.3), (112, 14), (135, 17), (156, 17.5), (173, 15)))}
for l in (1, 2, 3): RIBS[l, 'up'] = RIBS[l, 'down']
def squeeze(f, o):                                  # from the front and behind it lies back away from the eye or down over his back: how wide, how high it is seen
    v = lerp(-.8, 1, o) if f == 'up' else lerp(.5, 1, o); return lerp(.62, 1, o), v if abs(v) > .16 else math.copysign(.16, v)
def leant(a, o): return lerp(226 + (a - 110) * .13, a, o)       # from the side it shuts as a fan does and lies down his back
@functools.lru_cache(maxsize=None)
def sail(level, f, o, z):
    """his sail as a part, o 1 open, 0 shut: ribs with bright tips, skin hollowed between them"""
    (cx, cy), rays = RIBS[level, f]; sx, sy = squeeze(f, o) if f != 'right' else (1, 1); rays = sorted((leant(a, o) if f == 'right' else a, m) for a, m in rays); px = {}
    for x in range(-28, 28):
        for y in range(-40, 0):
            dx, dy = (x - cx) / sx, (cy - y) / sy; d = math.hypot(dx, dy); a = math.degrees(math.atan2(dy, dx)); a = a + 360 if a < -90 else a
            for (p, m), (q, n) in zip(rays, rays[1:]):
                if p <= a <= q: t = (a - p) / max(.1, q - p); L = (m + (n - m) * t - .6) * (1 - .12 * math.sin(t * math.pi) ** .7); px.update({(x, y): '0' if d > L - 1.5 else '789'[max(0, min(2, int((d - 4) / (L - 3.9) * 3)))]} if d <= L else {})
    for j, (p, m) in enumerate(rays):
        if o < .34 and j % 2: continue           # shut, every second rib lies under its neighbour
        for i in range(12, int(m * 3) + 1):
            r = i / 3; x, y = cx + r * math.cos(math.radians(p)) * sx, cy - r * math.sin(math.radians(p)) * sy; px[math.floor(x + .5), math.floor(y + .5)] = ('u' if f == 'up' and r > 4.5 else 'n') if r < m - (5 if o > .34 else 3.4) else 's' if (x < cx + 1 if f != 'right' else p > 70) and (o > .34 or j < 2) else 'o' if o > .34 or j < 4 else 'u'
    if o < .9:                                      # no grass between two ribs that lie close
        for _ in (0, 1): px.update({q: 'n' for q in {(x + i, y + j) for x, y in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))} - set(px) if sum((q[0] + i, q[1] + j) in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 2})
    x0, y0, x1, y1 = min(x for x, _ in px), min(y for _, y in px), max(x for x, _ in px), max(y for _, y in px)
    return dict(x=x0 + 32, y=y0 + 46, rows=[''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)], z=z, on='head', move='lag', cover=0)
ST = {}                                             # what the actor being drawn is at: sail, sway, turn of the arms, flicker; empty for a bare cell
SEAT = dict(right=((-9, -23), (-13, -11), (-12, -17)))
def bow(y): a, ph = ST.get('sway', (0, 0)); return a * math.sin(ph + (y + 22) * .15) * min(1, max(0, -y - 6) / 12)     # water goes up through him: px a row of him is aside
def swayed(p, dx, whole=None):
    rows = p['rows'] + [p['rows'][-1]] * p['cover']; by = [round(dx if whole else bow(p['y'] - 46 + j)) for j in range(len(rows))]; lo, hi = min(by), max(by)
    return p if lo == hi == 0 else {**p, 'x': p['x'] + lo, 'cover': 0, 'rows': ['.' * (b - lo) + r + '.' * (hi - b) for r, b in zip(rows, by)]}
_lampb = alien.picked
def picked(kind, level, f):
    src = _lampb(kind, level, f)
    if kind != 'lampb' or src is None: return src
    P, B, L = src
    if f == 'up' and any(n in P and NOW[0] % LOOP in w for n, w in SHUT.items()): P = {n: {**p, 'rows': [r.replace('K', 'y').replace('y', 'b') for r in p['rows']]} if n in SHUT and NOW[0] % LOOP in SHUT[n] else p for n, p in P.items()}
    if not ST: return P, B, L
    ST['parts'] = P, B, L; P = {n: p for n, p in P.items() if n not in ('lamp1', 'lamp2', 'lamp3', 'lids')}; o = round(ST['open'] * 16) / 16
    if abs(o - 1) > .05: P['sail'] = sail(level, f, o, P['sail']['z'])
    if ST['sway'][0]: hb = bow(-22); P = {n: p if n == 'legs' or p['on'] in ('arm', 'armL') else swayed(p, hb, n == 'sail' or p['on'] == 'head' or n == 'head') for n, p in P.items()}
    return P, B, L
alien.picked = picked
def seat(s, i, p=None):                             # px in his own frame of a lamp's place on the sail as it is now
    p = p or s.p; f = s.side_; x, y = AT['lampb', s.level, f][i]; (cx, cy), _ = RIBS[s.level, f]; o = s.sail
    if f == 'right': a, b = SEAT['right'][i]; x, y = lerp(a, x, o), lerp(b, y, o)
    else: sx, sy = squeeze(f, o) if f == 'up' else (lerp(.85, 1, o), lerp(.85, 1, o)); x, y = cx + (x - cx) * sx, cy + (y - cy) * sy
    if s.fish: return s.fish(x, y)
    x, y = x + p.head[0] + bowing(s), y + p.head[1]
    if p.tilt: a = math.radians(p.tilt); u, v = x - 1, y + 17; x, y = u * math.cos(a) - v * math.sin(a) + 1, u * math.sin(a) + v * math.cos(a) - 17
    y += round(p.sink); return x - (y + 7) * (p.lean if f == 'right' else 0), y
def bowing(s): a, ph = s.sway; return a * math.sin(ph)
def place(me, i): return (me.loose[i][0] - me.x) * me.f, me.loose[i][1] - me.y + me.lift + me.hover      # px in his own frame of lamp i (0 1 2) right now
FLICK = (0, 2, 2, 0, 1, 2, 0, 2, 1, 0, 0, 2)
def lamps(s, p):                                    # his lamps where they hang in the water; a shut lid where one has left
    P, B, L = ST['parts']; i = p.i % 8; out = {}; f = s.side_
    for j in range(s.level - 1, -1, -1):
        n = f'lamp{j + 1}'; q = P[n]; h, w = len(q['rows']), max(map(len, q['rows'])); t = seat(s, j, p); beat = alien.shifted(P, B, n, i) if s.calm else (0, 0); x, y = place(s, j); vx, vy = s.loose[j][2] * s.f, s.loose[j][3]; gone = n in p.hide; ax, ay = AT['lampb', s.level, f][j]
        ox, oy = q['x'] - 32 - ax, q['y'] - 46 - ay   # its rows' corner from its middle
        lay = lambda rows, x, y: {(round(x + ox + beat[0]) + a, round(y + oy + beat[1]) + b): c for b, r in enumerate(rows) for a, c in enumerate(r) if c != '.'}
        if (gone or math.dist(t, (x, y)) > 5) and s.sail > .8 and not s.fish and 'lids' in P and 'lids' not in p.hide:
            l = P['lids']; X, Y = q['x'] - l['x'], q['y'] - l['y']; out.update(lay([r[X:X + w] for r in l['rows'][Y:Y + h]], *t))
        if gone: continue
        v = math.hypot(vx, vy)
        if v > 4.5 and not s.calm and math.dist(t, (x, y)) > 4:      # its light stays behind it in the water, torn to flecks
            r = min(15, v * 2.4)
            for m in range(round(r * 2)):
                d = 3 + m / 2; z = 2.3 * (1 - m / r / 2) ** .7; X, Y = x - vx / v * d, y - vy / v * d + 1.1 * math.sin(d * .55 + s.c.t * .9); q_ = -z
                while q_ <= z:
                    e = math.floor(X - vy / v * q_ + .5), math.floor(Y + vx / v * q_ + .5)
                    if scene.kept(e[0] + s.c.t, e[1], 1.25 - m / r / 2): out.setdefault(e, 'y' if abs(q_) < z * .5 and m < r else 'b')
                    q_ += .5
        rows = [''.join(L[c][i] if c in L else c for c in r) for r in q['rows']]
        if s.flick > 0: m = {1: dict(y='W', b='y'), 2: dict(W='b', y='n', b='n')}.get(FLICK[(s.flick + 5 * j) % 12], {}); rows = [''.join(m.get(c, c) for c in r) for r in rows]
        out.update(lay(rows, x, y))
    return out
_init = scene.Alien.__init__
def init(s, *a, **k): _init(s, *a, **k); s.sail, s.sailv, s.fold, s.sway, s.swayto, s.fish, s.flick, s.loose = 1.0, 0.0, None, (0, 0), None, None, 0, None; s.held_back = 1.0
scene.Alien.__init__ = init
_tick = scene.Alien.tick
def tick(s):
    _tick(s)
    if s.kind != 'lampb': return
    v = math.hypot(s.vx, s.vy); want = s.fold if s.fold is not None else 1 if v < .7 else max(0, .7 - v * .2); s.fold = None; s.flick -= 1
    s.sailv = s.sailv * .74 + (want - s.sail) * (.2 if want < s.sail else .1); s.sail = max(0, min(1.12, s.sail + s.sailv))
    if abs(s.sail - 1) < .03 and abs(s.sailv) < .02 and want == 1: s.sail, s.sailv = 1.0, 0.0
    a, ph = s.swayto or (0, s.sway[1]); s.swayto = None; a = lerp(s.sway[0], a, .3); s.sway = (a if a > .15 else 0, ph)
    follow(s, s.held_back); s.held_back = lerp(s.held_back, 1, .12)
def follow(s, stiff=1.0):
    T = [(s.x + s.f * q[0], s.y - s.lift - s.hover + q[1]) for q in (seat(s, i) for i in range(s.level))]
    if s.loose is None or math.dist(s.loose[0][:2], T[0]) > 60: s.loose = [[x, y, 0, 0] for x, y in T]
    for q, (x, y), k in zip(s.loose, T, (.24, .15, .19)):
        if math.dist(q[:2], (x, y)) < 1.6 and math.hypot(q[2], q[3]) < 1.2 and s.calm: q[:] = [x, y, 0, 0]; continue
        w = .64 - .3 * (1 - stiff); q[2] = q[2] * w + (x - q[0]) * k * stiff; q[3] = q[3] * w + (y - q[1]) * k * stiff; q[0] += q[2]; q[1] += q[3]
scene.Alien.tick = tick
_cell = scene.Alien.cell
def cell(s):
    if s.kind != 'lampb': return _cell(s)
    if s.loose is None: follow(s)
    p = s.live(); own = s.__dict__.get('live'); over = s.over; plain = not isinstance(s, body.Body); was = body.CTX['swing']; s.live = lambda: p; ST.update(open=s.sail, sway=s.sway)
    if plain: s.swung = [lerp(q, r, .45) for q, r in zip(s.__dict__.get('swung', (0, 0)), s.__dict__.pop('aim', None) or (0, 0))]; body.CTX['swing'] = tuple(s.swung)
    alien.picked('lampb', s.level, s.side_)      # sets ST['parts']
    if not s.fish: s.over = [lambda m: lamps(m, p), *over]
    try:
        q = _cell(s)
        if s.fish: px = s.fish.px() if isinstance(s.fish, Swim) else body.curled((q.flip() if s.f < 0 else q).px, s.fish); q = Cell({**ink(px), **lamps(s, p)}, True); q = q.flip() if s.f < 0 else q
        return q
    finally:
        s.over = over; ST.clear(); body.CTX['swing'] = was
        if own: s.live = own
        else: del s.live
scene.Alien.cell = cell
# ---- how he goes: as if water held him. a long slow step that hangs before it comes down, a bow of him that climbs from the hips into the sail
def _side(s, n, q, k, run):
    long = 46 if run else 27; w = q / long * math.tau; on = .3 if run else .54; a, b = (8, -9) if run else (6.4, -6.4); high = 5 if run else 3
    def foot(u):
        u %= 1
        if u < on: return lerp(a, b, u / on) * k, 0
        t = (u - on) / (1 - on); return (lerp(b, b - 4, EASE['out'](t / .35)) if run and t < .35 else lerp(b - 4 * run, a, EASE['both']((t - .35 * run) / (1 - .35 * run)))) * k, -high * math.sin(math.pi * t) ** .7 * k
    u = q / long; low = math.cos(2 * (w - on * math.pi)); s.fold = lerp(1, 0 if run else .62, k); s.swayto = ((1.5 if run else 1.2) * k, w - .6); s.aim = ((30 if run else 20) * math.sin(w + 2.6) * k + 9 * run, 0)
    return dict(sink=((-1.2 + 2.4 * low) if run else (.1 + 1.25 * low)) * k, lean=((.4 if run else .1) + .05 * math.sin(w * 2 - .8)) * k, head=(1.0 * math.sin(w * 2 - 2) * k, .5 * low * k), feet=(foot(u), foot(u + .5)), hang=dict(feelers=dict(wave=1.8, drag=-2.4 * k), fin=dict(turn=(16 if run else 9) * math.sin(w * 2) + 12 * run)), phase=w * 2)
def _front(s, n, q, k, run):
    long = 46 if run else 27; w = q / long * math.tau; g = 1 if s.dir == 'down' else -1; r = 3.2 if run else 2; on = .36 if run else .54
    def foot(u):
        u %= 1; t = (u - on) / (1 - on); return (lerp(r, -r, u / on) * g if u < on else lerp(-r, r, EASE['both'](t)) * g - (3.4 if run else 2.4) * math.sin(math.pi * t) ** .7) * k
    u = q / long; low = math.cos(2 * (w - on * math.pi)); s.fold = lerp(1, 0 if run else (.62 if g < 0 else .4), k); s.swayto = ((2.3 if run else 2.1) * k, w - 1.2); m = math.sin(w + .4) * k; o = (16 if run else 9) * k; h = 8 * math.sin(w * 2) * k
    s.aim = ((o + h + 5 * m), -(o - h + 5 * m)) if g > 0 else ((o + h + 5 * m), -(o - h + 5 * m)); return dict(sink=((-1 + 2 * low) if run else (.2 + 1.1 * low)) * k, head=(1.2 * math.sin(w - 1.7) * k, (1.4 if run and g > 0 else .3) * k), feet=((-3 + .8 * m, foot(u)), (3 + .8 * m, foot(u + .5))), hang=dict(feelers=dict(wave=1.9), fin=dict(turn=(12 if run else 8) * math.sin(w * 2))), phase=w * 2)
scene.GAIT['lampb'] = lambda s, *a: (_side if s.side_ == 'right' else _front)(s, *a)
def lost(s): return tuple(n for n in {*s.rest.hide, *s.p.hide} if n.startswith('lamp'))       # lamps that are out stay out
def swum(turn, wave, t, low=11.0, tall=1.0, late=.1):     # his px as he lies in the water: turn degrees, a wave of so many degrees that runs from his head out through his feet
    at = body.spined(lambda h: turn + wave * math.sin(t - (34 - h) * late) * (1.3 - h / 34)); c = at(0, -13); return lambda x, y: ((q := at(x, y))[0] - c[0], q[1] - c[1] - low)
def flat(c, amp, t, low=12.0): return lambda x, y: (x + amp * math.sin(t - (34 + y) * .17) * (1.2 + y / 34), (y + 13) * c - low)      # seen from the front or behind as he tips over: c 1 upright, 0 end on, -1 head down
WIDE = ((0, 1), (2, 3.2), (5, 4.4), (9, 4.5), (12, 3.2), (16, 3.6), (21, 3), (26, 2.2), (29, 1.9))      # px from his brow back along him, how thick there
def thick(u): return next((lerp(a[1], b[1], (u - a[0]) / (b[0] - a[0])) for a, b in zip(WIDE, WIDE[1:]) if u <= b[0]), 0)
class Swim:
    """him stretched out in the water: seen from the side, or from above (up, down the view). beat: where the stroke is, amp: how far his tail goes, pitch: degrees nose down, far: seen shorter, arms 0 laid back 1 spread"""
    def __init__(s, me, beat, amp, pitch=0, far=1.0, view='right', low=11, arms=0): s.l, s.beat, s.amp, s.far, s.view, s.low, s.arms = me.level, beat, amp, far, view, low, arms; s.a = math.radians(pitch); s.i = me.c.t
    def at(s, u, v):                                # u px back from his brow, v px to his belly (from above: to the right) -> px in his frame
        u, v = (16 - u) * s.far, v + s.amp * max(0, (u - 4) / 26) ** 1.25 * math.sin(s.beat - u * .15) + (.25 * s.amp * math.sin(s.beat + 1.4) if u < 12 else .25 * s.amp * math.sin(s.beat + 1.4) * max(0, 1 - (u - 12) / 8))
        if s.view == 'right': return u * math.cos(s.a) - v * math.sin(s.a), u * math.sin(s.a) + v * math.cos(s.a) - s.low
        return v, (-u if s.view == 'up' else u) - s.low - 2
    def __call__(s, x, y): j = min(2, max(0, round((-y - 11) / 6))); return s.at(9 + 4 * j, -5.5 if s.view == 'right' else 0)      # where his lamps belong
    def px(s):
        out, side, l = {}, s.view == 'right', s.l
        def put(u, v, c): x, y = s.at(u, v); out[math.floor(x + .5), math.floor(y + .5)] = c
        def body_(u0, u1, half, tone, mid=lambda u: 0):
            for i in range(round(u0 * 3), round(u1 * 3) + 1):
                u = i / 3; h = half(u); v = -h
                while v <= h: put(u, mid(u) + v, tone(u, v / max(.1, h))); v += .34
        lit = (lambda u, q: 's' if q < -.35 else 'b' if q < .3 else 'n') if side else (lambda u, q: 's' if q < -.62 else 'b' if q < .1 else 'n')
        for m in (1, -1):                           # his two feet are the fluke
            body_(27, 35, lambda u: 1.6 + .5 * (u > 31), (lambda u, q: ('b' if q < 0 else 'n') if u < 33.5 else 's' if m < 0 else 'n'), lambda u: m * (.6 + max(0, u - 28) * (.62 if not side else .5)))
        if not side:                                # both arms swept back as fins
            for m in (-1, 1):
                body_(14, 26 + l, lambda u: 1.7 - (u - 14) * .05, lambda u, q: 'y' if u > 24.5 + l else ('s' if m < 0 else 'o') if q * m > -.2 else 'b', lambda u: m * (4 + (u - 14) * (.12 + .5 * s.arms)))
                if l > 1: body_(18, 25, lambda u: (u - 17) * .5 * (1 if u < 24 else .6), lambda u, q: 's' if u > 24.4 and int(q * 3) % 2 else 'n' if round(q * 4) % 2 else 'b', lambda u: m * (6 + (u - 18) * (.45 + .4 * s.arms)))
        def skin(u, q):                             # yellow skull; from the side its lower front is the dark of his face
            if u >= 11.5: return lit(u, q)
            return ('s' if q < .2 else 'o') if not side else 'n' if q > (.12 if u < 6 else .5) else 's' if q < -.1 or u > 8 else 'o'
        body_(0, 29, thick, skin)
        n = 13 + 2 * l                              # the sail shut on his back: a long low fin, its ribs' ends free
        if side:
            body_(6, 8 + n, lambda u: 1.5 * math.sin(min(1, (u - 5) / 5) * math.pi / 2) + .2, lambda u, q: 's' if round(u) % 5 == 0 and q < .4 else 'b' if q < 0 else 'n', lambda u: -thick(min(u, 28)) - .7 - max(0, u - 17) * .22)
            for j in range(l + 1): body_(7 + n - 2 * j, 11 + n - 2.4 * j, lambda u: .5, lambda u, q: 's' if j == 0 else 'o', lambda u, j=j: -thick(min(u, 28)) - 1.6 - (u - 17) * .22 + 1.5 * j)
            for j in range(3 + (l > 2)):           # his mouth arms stream along his belly
                long = 8 + 2 * j + 3 * (l > 2); body_(6 + j, 6 + j + long, lambda u: .75, lambda u, q, j=j: 'bnb'[j % 3] if u < 5 + j + long else 's', lambda u, j=j: 4.6 - j * 1.1 + .8 * math.sin(s.i * .8 - u * .5 + j))
            body_(14, 25, lambda u: 1.8 - (u - 14) * .07, lambda u, q: 'y' if u > 23.6 else 's' if q < -.1 else 'b', lambda u: 1.6 + (u - 14) * (.12 + .5 * s.arms))
            if l > 1: body_(17, 24, lambda u: (u - 16) * .42, lambda u, q: 's' if u > 23.4 else 'n' if round(q * 4) % 2 else 'b', lambda u: 4 + (u - 17) * (.35 + .4 * s.arms))
        else:
            body_(5, 9 + n, lambda u: 1.7 * math.sin(min(1, (u - 4) / 5) * math.pi / 2) + .3 * l, lambda u, q: 's' if abs(q) < .3 else 'n' if round(u) % 4 else 'b')
            for m in (-1, 0, 1)[:: 1 if l > 1 else 2]: body_(8 + n, 11 + n, lambda u: .5, lambda u, q: 's' if m < 1 else 'o', lambda u, m=m: m * (.8 + (u - 8 - n) * .5))
        if side: [put(3.4 + i / 3, 1.5, 'W') for i in range(4)]
        return ink(out)
def _stroke(s, d, v):                               # one stroke of a fish, the sail shut to a fin; the lamps are left behind, hang there, come after him
    x0, y0, f = s.x, s.y, s.f; gone = lost(s); g = v[1]; H = lambda **k: P(hide=gone, **k); s.sailv = -.12
    for i in range(4):                              # he coils: hips back, head low, both feet hold
        t = EASE['out']((i + 1) / 4); s.fold = 0; s.calm = False; s.swayto = (1.6, 1.2 + i * .3); s.aim = (-26 * t, 0) if not g else (18 * t, -18 * t); s.p = H(sink=4 * t, lean=.24 * t, head=(1.5 * t, t), feet=((-5 * t - 2 * (1 - t), 0), (3, 0)) if not g else ((-3 - t, 0), (3 + t, 0)), hang=dict(fin=dict(turn=-18 * t), feelers=dict(far=1 - .15 * t))); yield
    s.c.dust(s.x - 3 * f, s.y, 7, f) if not g else None; body.turf_(s, 3); n = 11
    for i in range(n):
        t = (i + 1) / n; w = 1 - (1 - t) ** 2.3; s.x, s.y = x0 + d * v[0] * w * f, y0 + d * g * w; s.lift = 6 * math.sin(math.pi * t ** .75); s.fold = 0; s.held_back = .32; s.sail = min(s.sail, .06); s.shade = 9 + 3 * math.sin(math.pi * t); up = EASE['both'](max(0, (t - .72) / .28))
        s.aim = (34 * (1 - up), 0) if not g else (20 * (1 - up), -20 * (1 - up)); s.p = H(feet=((-2, 0), (1, 0)), hang=dict(fin=dict(turn=20 * math.cos(i * .8)), feelers=dict(drag=-2)), phase=i * .7)
        if not g: s.fish = swum((46, 0, 0, 0, 0, 0, 0, 0, 0, 40, 14)[i], 14, 1 + i * .3) if i in (0, 9, 10) else Swim(s, .4 + i * .8, 5.5 * (1 - t) ** .5, (-24, -16, -9, -3, 3, 9, 15, 24)[i - 1], arms=max(0, i - 6) * .4 + (i == 1) * .8)
        elif i in (0, 10): s.dir = 'down' if g > 0 else 'up'; s.fish = flat((.62, .7)[i > 0], 1.2, i)
        else: s.fish = Swim(s, .4 + i * .8, 5 * (1 - t) ** .5, 0, (.62, .9, 1.04, 1.06, 1.04, 1.02, .98, .86, .62)[i - 1], s.dir, arms=max(0, i - 6) * .35 + (i == 1) * .8)
        yield
    s.fish = None; s.lift = 0; s.shade = 9; s.dir = ('down' if g > 0 else 'up') if g else s.dir; s.c.dust(s.x, s.y, 5, -f) if not g else None; body.turf_(s, 1)
    for i in range(3): t = i / 3; s.fold = .1; s.swayto = (1.8, 2 - i * .5); s.aim = (18 * (1 - t), 0) if not g else (16, -16); s.p = H(sink=3.6 - .6 * i, lean=-.08 + .03 * i, head=(-1, 1 - .3 * i), feet=((5, 0), (-4, 0)) if not g else ((-4, 0), (4, 0)), hang=dict(fin=dict(turn=-14)), phase=i); yield
    yield from s.play(Key(s.rest, 5, how='both')); s.calm = True
scene.LEAP['lampb'] = lambda s, d, v=(1, 0): _stroke(s, d, v)
def shocked(s, way, kick=5): s.flash = 2; s.sail = min(s.sail, .25); s.sailv = -.1; s.flick = 22; [(q.__setitem__(2, q[2] + way * s.f * (kick - 2 * j)), q.__setitem__(3, q[3] - 2 - 1.5 * j)) for j, q in enumerate(s.loose or ())]     # the sail snaps shut, the lamps are knocked loose and flicker
_struck = scene.Alien.struck
def struck(s, way=-1, n=10):
    if s.kind != 'lampb': yield from _struck(s, way, n); return
    shocked(s, way); hid = lost(s); x = s.x
    for i in range(n):
        t = i / max(1, n - 1); w = math.exp(-t * 2.2); q = math.cos(t * 4.4) * w; s.calm = False; s.fold = .05 if i < n - 2 else None; s.swayto = (2.4 * w, .4 - t * 5); s.aim = (34 * q, 0) if s.side_ == 'right' else (26 * w, -26 * w); s.x = x + way * s.f * 7 * (1 - (1 - (i + 1) / n) ** 2.6)
        s.p = P(sink=3.2 * w * min(1, (i + 1) / 2), lean=-.3 * way * -q, head=(3 * way * q, 1.6 * w), feet=((-3 - 2 * w, 0), (3 + 2 * w, 0)), hang=dict(feelers=dict(wave=1.8, drag=-3 * way * q), fin=dict(turn=-24 * w)), phase=i * .6, hide=hid) if i < n - 1 else s.rest; yield
    s.p = s.rest; s.calm = True
scene.Alien.struck = struck
def take(s):                                        # the crab's blow: folds round it, the lamps knocked out over his back, he swings upright as weed does, the sail opens last
    body.bits(s.c, s.x + 6, s.y, 13, 'Wybn', 9); yield from struck(s, -1, 26)
def hurl(s):                                        # thrown: he turns over in the water, his lamps left where he was; he lies dark, they come after him one by one, and he rises to their light
    x, l = s.x, s.level; body.bits(s.c, x + 6, s.y, 15, 'Wybn', 12); shocked(s, 1, 2); s.flick = 60; s.calm = False; far = [list(q) for q in s.loose]
    def adrift(n, k):                               # they hang where they were struck off, then swim to him
        for j, q in enumerate(s.loose):
            home = (s.x + s.f * T[j][0], s.y - s.lift + T[j][1]); u = EASE['both'](max(0, min(1, (n - 16 - 6 * j) / 18))); a = (far[j][0] - 5 * min(1, n / 6) + 3 * j, far[j][1] - 3 + 1.5 * math.sin(n * .3 + j * 2)); p, r = lerp(a[0], home[0], u), lerp(a[1], home[1], u) - 7 * math.sin(u * math.pi); q[:] = [p, r, p - q[0], r - q[1]]
    T = [(-4 - 9 * j, -13 + 2 * j) for j in range(l)]; N = 0; step = lambda: (s.__dict__.__setitem__('fold', 0), adrift(N, 0))
    for i in range(18):
        t = (i + 1) / 18; s.x = x - 46 * (1 - (1 - t) ** 1.9); s.lift = 15 * math.sin(math.pi * t ** .66); s.sail = .05; s.fish = swum(-18 - 14 * i, 10, i * .6) if i < 2 else Swim(s, i * .7, 5 * (1 - t) + 1, lerp(246, 180, EASE['both']((i - 1) / 16)), low=lerp(12, 5, EASE['both'](t)), arms=.8); s.p = P(feet=((-3, 0), (3, -1)), hang=dict(fin=dict(turn=16 * math.sin(i * .8)), feelers=dict(wave=2)), phase=i * .5); s.aim = (40 * math.sin(i * .4), 0); step(); N += 1; yield
    s.lift = 0; body.aside(s, 'turf', 6, 1.2, 14); s.c.dust(s.x, s.y, 6, 1)
    for i in range(22): q = math.exp(-i * .25) * math.sin(i * 1.1); s.sail = .05; s.lift = max(0, 3 * math.sin(min(1, i / 6) * math.pi)); s.fish = Swim(s, i * .5, 1.2 + 3 * abs(q), 180 + 6 * q, low=4.6, arms=.5 + .5 * q); s.aim = (8 * q, 0); step(); N += 1; yield
    for i in range(16):                             # drawn up by them: the head first, the legs under him last
        u = EASE['both']((i + 1) / 16); s.sail = .05; s.lift = 5 * math.sin(u * math.pi); s.fish = Swim(s, 2 + i * .4, 3, lerp(180, 262, u * 1.5), low=lerp(4.6, 14, u * 1.5), arms=.5) if u < .55 else swum(lerp(-60, 0, u), 10 * math.sin(u * math.pi), 2.4, 13); T = [tuple(lerp(a, b, u) for a, b in zip(h, seat(s, j))) for j, h in enumerate([(-4 - 9 * j, -13 + 2 * j) for j in range(l)])]; s.aim = (-20 * math.sin(u * math.pi), 0); step(); N += 1; yield
    s.fish = None; s.lift = 0; s.flick = 8
    for i in range(8): q = math.exp(-i * .3); s.swayto = (2 * q, 1 - i * .5); s.p = P(sink=2.4 * q, feet=((-3 - 2 * q, 0), (3 + 2 * q, 0)), hang=dict(fin=dict(turn=10 * q))); yield
    s.p = s.rest; s.calm = True
body.TAKE['lampb'], body.HURL['lampb'] = take, hurl
