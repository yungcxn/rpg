# body_lamp.py: the lamp fish (lampa the pitcher, lampb the sail, lampc the crown): the old drowned one in yellow and dark blue, lamps with a slit grown out of
# his skull. lamp1 lamp2 lamp3 are parts of their own: Pose(hide=('lamp1',)) and the empty place under it is drawn. AT: where each sits, px from his feet
import functools, math
import alien, scene, body
KINDS = ('lampa', 'lampb', 'lampc'); NOW = [0]; LOOP = 64
AT = {                                              # (kind, level, facing): the middle of lamp 1, 2, 3 at rest; place(me, i) where it is now
    ('lampa', 1, 'right'): ((-3, -27),), ('lampa', 2, 'right'): ((0, -27), (-8.5, -26.5)), ('lampa', 3, 'right'): ((-4, -28), (2.5, -24.5), (-11.5, -24.5)),
    ('lampa', 1, 'down'): ((-0.5, -27),), ('lampa', 2, 'down'): ((0, -26.5), (8.5, -24.5)), ('lampa', 3, 'down'): ((-0.5, -28), (-7.5, -25.5), (6.5, -25.5)),
    ('lampb', 1, 'right'): ((-8, -25),), ('lampb', 2, 'right'): ((-3, -26), (-11.5, -23.5)), ('lampb', 3, 'right'): ((-4, -27), (4.5, -24.5), (-13.5, -21.5)),
    ('lampb', 1, 'down'): ((-0.5, -26),), ('lampb', 2, 'down'): ((-4, -26), (7.5, -22.5)), ('lampb', 3, 'down'): ((-0.5, -27), (-8.5, -24.5), (7.5, -24.5)),
    ('lampb', 1, 'up'): ((-0.5, -26),), ('lampb', 2, 'up'): ((3, -26), (-8.5, -22.5)), ('lampb', 3, 'up'): ((-0.5, -27), (7.5, -24.5), (-8.5, -24.5)),
    ('lampc', 1, 'right'): ((-2, -28),), ('lampc', 2, 'right'): ((0.5, -28.5), (-7.5, -28.5)), ('lampc', 3, 'right'): ((-3.5, -29.5), (3.5, -27.5), (-11.5, -27.5)),
    ('lampc', 1, 'down'): ((-0.5, -28),), ('lampc', 2, 'down'): ((-5.5, -28.5), (4.5, -28.5)), ('lampc', 3, 'down'): ((-0.5, -29), (-8.5, -27.5), (7.5, -27.5))}
for k in ('lampa', 'lampc'):
    for l in (1, 2, 3): AT[k, l, 'up'] = tuple((-1 - x, y) for x, y in AT[k, l, 'down'])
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
    (3, 'right'): ((-3, -18), ((22, 12.4), (52, 14), (82, 12.8), (110, 13.6), (136, 16.6), (162, 17), (188, 16), (212, 14))),
    (1, 'down'): ((-.5, -18), ((34, 13), (62, 12.4), (90, 11.4), (118, 12.4), (146, 13))), (2, 'down'): ((-.5, -18), ((9, 13), (32, 16), (61, 13.6), (90, 12.3), (119, 13.6), (148, 16), (171, 13))),
    (3, 'down'): ((-.5, -18), ((3, 13.4), (31, 17.6), (61, 16), (90, 14.6), (119, 16), (149, 17.6), (177, 13.4)))}
for l in (1, 2, 3): RIBS[l, 'up'] = RIBS[l, 'down']
def bent(a, b, c): return lambda u: tuple((1 - u) ** 2 * p + 2 * u * (1 - u) * q + u * u * r for p, q, r in zip(a, b, c))      # a rib: from a to c, drawn aside by b
def web(ribs, skin, bone, hollow=.12, fine=90):     # skin between ribs that may bend: skin(j, u, t), bone(j, u) -> letter; every rib is a fn(0 to 1) -> px
    px = {}; at = lambda x, y: (math.floor(x + .5), math.floor(y + .5))
    for j, (a, b) in enumerate(zip(ribs, ribs[1:])):
        for i in range(fine):
            u = i / fine; p, q = a(u), b(u)
            for k in range(1, 12):
                t = k / 12
                if u <= 1 - hollow * math.sin(t * math.pi) ** .7: px[at(lerp(p[0], q[0], t), lerp(p[1], q[1], t))] = skin(j, u, t)
    for j in range(len(ribs))[::-1]: px.update({at(*ribs[j](i / fine)): c for i in range(fine + 1) if (c := bone(j, i / fine))})
    return px
def side_ribs(level, o):                            # from the side: a fan that shuts to a long crest swept back off his crown
    (cx, cy), rays = RIBS[level, 'right']; rays = sorted(rays); K = (len(rays) - 1) // 2; out = []; o = min(1, o)
    for j, (a, m) in enumerate(rays):
        t = j // 2 / K; w = lerp(208 + 30 * t, a, o); q = lerp((15.5 + 2.4 * level) * (1 - .5 * t), m, o); x, y = lerp(-1.5 - 4 * t, cx, o), lerp(-23.5 + 2.6 * t, cy, o); u, v = math.cos(math.radians(w)), math.sin(math.radians(w)); h = lerp(1.6 - 1.4 * t, 0, o) * 1.6
        out.append(bent((x, y), (x + u * q / 2 + v * h, y - v * q / 2 - abs(u) * h), (x + u * q, y - v * q)))
    return out
def blown_sail(level, k):                           # a blow from the side: the sail is torn apart in three tongues that stream off him, dark, only the ends of the ribs lit; k: how they flap
    px = {}
    for g, (a, m) in enumerate(((128, 13), (163, 16), (203, 14.5))):
        a += 7 * math.sin(k * 1.3 + g * 1.9); m += level; R = []; x, y = -3 - g * .6, -21 + 2.4 * g
        for z in (-1, 1): w = math.radians(a + z * (11 if g != 1 else 8)); n = m * (1 if z > 0 else .74); c = math.radians(a + z * 16); R.append(bent((x, y), (x + math.cos(c) * n * .5, y - math.sin(c) * n * .5 + 1.5 * math.sin(k + g)), (x + math.cos(w) * n, y - math.sin(w) * n)))
        px.update(ink(web(R, lambda j, u, t: 'b' if u > .45 and t < .6 else 'n', lambda j, u, g=g: ('s' if g < 2 else 'o') if u > .8 else 'n', .5)))
    return px
CALM = dict(skin=lambda j, u, t: '0' if u > .9 and abs(t - .5) < .3 else 'b' if u > .56 else 'n', hollow=.17)      # level 3: one dark mass, only the ribs' ends lit, so that the lamps are what one looks at
def side_sail(level, o):
    R = side_ribs(level, o); n = len(R); tight = o < .5
    if level == 3 and not tight: return web(R, CALM['skin'], lambda j, u: None if u < .5 else 'n' if u < .82 else 's' if j > 1 else 'o', CALM['hollow'])
    skin = (lambda j, u, t: 'b' if j < n * .6 else 'n') if tight else lambda j, u, t: '0' if u > .88 else 'n' if u < .3 else '789'[min(2, int((u - .3) * 5.2))]
    return web(R, skin, lambda j, u: ('s' if j < 2 else 'n') if tight and .12 < u < .68 else None if u < .2 else ('s' if j < n * .55 else 'n' if u < .84 else 'o') if tight else 'n' if u < .6 else 's' if j > 0 else 'o', lerp(.3, .12, o))
SWEPT_DOWN = {5: ((-16, 13), (20, 16), (118, 7), (160, 17), (197, 12)), 7: ((-22, 12), (4, 16), (30, 17), (118, 7.5), (150, 18), (177, 17), (203, 11))}
SWEPT = {5: ((-58, 11), (-8, 14.5), (112, 9), (186, 15.5), (234, 12)), 7: ((-62, 11), (-34, 15), (2, 14.5), (112, 10), (176, 16.5), (210, 16), (238, 11.5))}
def back_sail(level, o, front=False):
    """from behind: open it stands up round his skull; shut it parts into two wings swept back over his shoulders, as a ray swims; one rib stays up on the skull"""
    (cx, cy), rays = RIBS[level, 'up']; rays = sorted(rays); n = len(rays); o = max(0, min(1.12, o)); R = []; c = (n - 1) // 2; e = EASE['both'](min(1, o))
    for j, ((a, m), (b, w)) in enumerate(zip(rays, (SWEPT_DOWN if front else SWEPT)[n])):
        d = lerp(b, a, e); r = lerp(w * (.82 + .06 * level), m, e); q = (c - j) / c; x0, y0 = cx + q * 3 * (1 - e), lerp(-19 - (j == c) * (6 if front else 4), cy, e); u, v = math.cos(math.radians(d)), math.sin(math.radians(d)); h = (1 - e) * (7.5 if abs(j - c) == 1 else 3 if j != c else 0)
        R.append(bent((x0, y0), (x0 + u * r / 2, y0 - v * r / 2 - h), (x0 + u * r, y0 - v * r)))
    if o > .5:
        if front: return web(R, CALM['skin'] if level == 3 else lambda j, u, t: '0' if u > .88 else '789'[max(0, min(2, int((u - .25) * 4)))], lambda j, u: 'n' if u < .6 else 's' if j >= c else 'o', CALM['hollow'])
        if level == 3: return web(R, CALM['skin'], lambda j, u: 'u' if u < .5 else 'n' if u < .8 else 's' if j >= c else 'o', CALM['hollow'])
        return web(R, lambda j, u, t: '0' if u > .88 else '789'[max(0, min(2, int((u - .25) * 4)))], lambda j, u: 'u' if .3 < u < .66 else 'n' if u <= .3 else 's' if j >= c else 'o')
    skin, bone = (lambda j, u, t: 'n' if u < .34 or j < c and u < .6 else 'b'), lambda j, u: 'n' if u < .5 else 's' if j >= c else 'o'
    return {**web(R[c - 1:c + 2], lambda j, u, t: 'n', lambda j, u: None if j != 1 or u < .2 else 's' if u > .4 else 'n', .95), **web(R[:c], skin, bone, .3), **web(R[c + 1:], lambda j, u, t: skin(j + c + 1, u, t), lambda j, u: bone(j + c + 1, u), .3)}      # between crest and wing his skull is bare
def laid_(px, o, z, f):                             # px as a part
    if o < .9:                                      # no grass between two ribs that lie close
        for _ in (0, 1): px.update({q: 'n' for q in {(x + i, y + j) for x, y in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))} - set(px) if sum((q[0] + i, q[1] + j) in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 2})
    if o < .5 and f != 'down': px.update({q: 'k' for q in {(x + i, y + j) for x, y in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))} - set(px)}); z = 7      # shut it lies on him: an edge of its own
    x0, y0, x1, y1 = min(x for x, _ in px), min(y for _, y in px), max(x for x, _ in px), max(y for _, y in px)
    return dict(x=x0 + 32, y=y0 + 46, rows=[''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)], z=z, on='head', move='lag', cover=0)
@functools.lru_cache(maxsize=None)
def sail(level, f, o, z, blown=None):
    """his sail as a part, o 1 open, 0 shut: open, ribs with bright tips and skin hollowed between them; shut, the ribs lie together in pairs, a pleat between each two"""
    if blown is not None: return dict(laid_(blown_sail(level, blown), 1, z, f))
    if f == 'down': return laid_(back_sail(level, o, True), o, z, f)      # towards us too it shuts to two swept wings, never to a row of spikes over his head
    return laid_((side_sail if f == 'right' else back_sail)(level, o), o, z, f)
ST = {}                                             # what the actor being drawn is at: sail, sway, turn of the arms, flicker; empty for a bare cell
WAKE = ((-15, -25), (-20, -18.5), (-27, -16))      # and where they stream when he runs
SEAT = dict(right=((-9, -25), (-15, -19), (-16, -11)), down1=((9, -25),), down2=((-12, -25), (11, -26)), down3=((5, -29), (-14, -25), (15, -24)), up1=((15, -21),), up2=((14, -25), (18, -17)), up3=((13, -27), (18.5, -21), (16, -13)))      # where his lamps sit on the shut sail
def bow(y): a, ph = ST.get('sway', (0, 0)); return a * math.sin(ph + (y + 22) * .15) * min(1, max(0, -y - 6) / 12)     # water goes up through him: px a row of him is aside
def swayed(p, dx, whole=None):
    rows = p['rows'] + [p['rows'][-1]] * p['cover']; by = [round(dx if whole else bow(p['y'] - 46 + j)) for j in range(len(rows))]; lo, hi = min(by), max(by)
    return p if lo == hi == 0 else {**p, 'x': p['x'] + lo, 'cover': 0, 'rows': ['.' * (b - lo) + r + '.' * (hi - b) for r, b in zip(rows, by)]}
def combed(p, v, phase, side):                      # his mouth arms trail row by row, so that none of them tears or crosses another
    rows = p['rows']; n = max(4, round(len(rows) * v.get('far', 1))); rows = [rows[min(len(rows) - 1, y * len(rows) // n)] for y in range(n)]; d = max(-5, min(5, v.get('drag', 0))) * side; by = [0]
    for y in range(1, n): k = (y / (n - 1)) ** 1.3; want = round(d * k + .5 * v.get('wave', 0) * k * math.sin(phase - k * 3.5)); by.append(max(by[-1] - 1, min(by[-1] + 1, want)))
    lo, hi = min(by), max(by); return {**p, 'x': p['x'] + lo, 'cover': 0, 'rows': ['.' * (b - lo) + r + '.' * (hi - b) for r, b in zip(rows, by)]}
_lampb = alien.picked
def picked(kind, level, f):
    src = _lampb(kind, level, f)
    if kind != 'lampb' or src is None: return src
    P, B, L = src
    if f == 'up' and any(n in P and NOW[0] % LOOP in w for n, w in SHUT.items()): P = {n: {**p, 'rows': [r.replace('K', 'y').replace('y', 'b') for r in p['rows']]} if n in SHUT and NOW[0] % LOOP in SHUT[n] else p for n, p in P.items()}
    if not ST: return P, B, L
    ST['parts'] = P, B, L; P = {n: p for n, p in P.items() if n not in ('lamp1', 'lamp2', 'lamp3', 'lids')}; o = round(ST['open'] * 16) / 16
    if ST['feel'][0] and f != 'up': P['feelers'] = combed(P['feelers'], *ST['feel'], f == 'right')
    if abs(o - 1) > .05: P['sail'] = sail(level, f, o, P['sail']['z'], ST.get('blown'))
    if ST['sway'][0]: hb = bow(-22); P = {n: p if n == 'legs' or p['on'] in ('arm', 'armL') else swayed(p, hb, n == 'sail' or p['on'] == 'head' or n == 'head') for n, p in P.items()}
    return P, B, L
alien.picked = picked
def seat(s, i, p=None):                             # px in his own frame of a lamp's place on the sail as it is now
    p = p or s.p; f = s.side_; o = min(1, s.sail); x, y = (lerp(a, b, o) for a, b in zip([lerp(q, r, s.wake) for q, r in zip(SEAT['right'][i], WAKE[i])] if f == 'right' else SEAT[f'{f}{s.level}'][i], AT['lampb', s.level, f][i]))
    if s.fish: return s.fish(x, y)
    if f == 'right' and s.flick > 0 and s.sail < .66: x, y = ((-15, -35), (-28, -27), (-26, -9))[i]      # blown off behind the torn sail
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
        if v > 4.5 and not s.calm and (s.fish or math.dist(t, (x, y)) > 4):      # its light stays behind it in the water, torn to flecks
            r = min(15 if s.side_ != 'up' else 7, v * 2.4)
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
def init(s, *a, **k): _init(s, *a, **k); s.sail, s.sailv, s.fold, s.sway, s.swayto, s.fish, s.flick, s.loose = 1.0, 0.0, None, (0, 0), None, None, 0, None; s.held_back = 1.0; s.wake = 0.0
scene.Alien.__init__ = init
_tick = scene.Alien.tick
def tick(s):
    _tick(s)
    if s.kind != 'lampb': return
    v = math.hypot(s.vx, s.vy); want = s.fold if s.fold is not None else 1 if v < .7 else max(0, .7 - v * .2); s.fold = None; s.flick -= 1
    s.sailv = s.sailv * .74 + (want - s.sail) * (.2 if want < s.sail else .1); s.sail = max(0, min(1.12, s.sail + s.sailv))
    if abs(s.sail - 1) < .03 and abs(s.sailv) < .02 and want == 1: s.sail, s.sailv = 1.0, 0.0
    a, ph = s.swayto or (0, s.sway[1]); s.swayto = None; a = lerp(s.sway[0], a, .3); s.sway = (a if a > .15 else 0, ph)
    s.wake = lerp(s.wake, s.flash <= 0 and v > 1.2 and s.vx * s.f > 0, .2)
    if not s.fish: follow(s, s.held_back)
    s.held_back = lerp(s.held_back, 1, .12)
def follow(s, stiff=1.0):
    T = [(s.x + s.f * q[0], s.y - s.lift - s.hover + q[1]) for q in (seat(s, i) for i in range(s.level))]
    if s.loose is None or math.dist(s.loose[0][:2], T[0]) > 60: s.loose = [[x, y, 0, 0] for x, y in T]
    for q, (x, y), k in zip(s.loose, T, (.24, .15, .19)):
        if math.dist(q[:2], (x, y)) < 1.6 and math.hypot(q[2], q[3]) < 1.2 and s.calm: q[:] = [x, y, 0, 0]; continue
        w = .64 - .3 * (1 - stiff); q[2] = q[2] * w + (x - q[0]) * k * stiff; q[3] = q[3] * w + (y - q[1]) * k * stiff; q[0] += q[2]; q[1] += q[3]
        if s.side_ == 'right' and not s.calm and s.sail < .6 and s.lift < 1: q[1] += (y + 1.6 * math.sin(s.c.t * .35 + k * 30) - q[1]) * .5      # running: a string of lights in his wake, they do not hop with him
        if s.side_ == 'up' and not s.calm: q[0] += (x - q[0]) * .75 * (1 - min(1, s.sail)); q[1] = min(q[1], s.y - s.lift - 12) if s.sail < .5 else q[1]      # from behind they come along at his side, never under him
scene.Alien.tick = tick
_cell = scene.Alien.cell
def cell(s):
    if s.kind != 'lampb': return _cell(s)
    if s.loose is None: follow(s)
    p = s.live(); own = s.__dict__.get('live'); over = s.over; plain = not isinstance(s, body.Body); was = body.CTX['swing']; s.live = lambda: p; v = p.hang.get('feelers', p.hang.get('all', {})); p.hang = {**p.hang, 'feelers': {}}; v = v if any(abs(v.get(k, 0) - (k == 'far')) > .1 for k in ('drag', 'wave', 'far') if k in v) else {}; ST.update(blown=s.flick % 12 // 2 if s.side_ == 'right' and s.flick > 0 and s.sail < .66 and not s.fish else None, open=s.sail, sway=s.sway, feel=(v, p.phase))
    if plain: s.swung = [lerp(q, r, .45) for q, r in zip(s.__dict__.get('swung', (0, 0)), s.__dict__.pop('aim', None) or (0, 0))]; body.CTX['swing'] = tuple(s.swung)
    alien.picked('lampb', s.level, s.side_)      # sets ST['parts']
    if not s.fish: s.over = [lambda m: lamps(m, p), *over]
    try:
        q = _cell(s)
        if s.fish: px = s.fish.draw((q.flip() if s.f < 0 else q).px); q = Cell({**ink(px), **lamps(s, p)}, True); q = q.flip() if s.f < 0 else q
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
    u = q / long; low = math.cos(2 * (w - on * math.pi)); s.fold = lerp(1, .3 + .08 * math.sin(2 * w - 1.2) if run else .88 + .09 * math.sin(2 * w - 1.2), k); s.swayto = ((1.5 if run else 1.2) * k, w - .6); s.aim = ((30 if run else 20) * math.sin(w + 2.6) * k + 9 * run, 0)
    return dict(sink=((-2 + 1.6 * low) if run else (.1 + 1.25 * low)) * k, lean=((.2 if run else .1) + .05 * math.sin(w * 2 - .8)) * k, head=(1.0 * math.sin(w * 2 - 2) * k, .5 * low * k), feet=(foot(u), foot(u + .5)), hang=dict(feelers=dict(wave=1.8, drag=-2.4 * k), fin=dict(turn=(16 if run else 9) * math.sin(w * 2) + 12 * run)), phase=w * 2)
def _front(s, n, q, k, run):
    long = 46 if run else 27; w = q / long * math.tau; g = 1 if s.dir == 'down' else -1; r = 3.2 if run else 2; on = .36 if run else .54
    def foot(u):
        u %= 1; t = (u - on) / (1 - on); return (lerp(r, -r, u / on) * g if u < on else lerp(-r, r, EASE['both'](t)) * g - (3.4 if run else 2.4) * math.sin(math.pi * t) ** .7) * k
    u = q / long; low = math.cos(2 * (w - on * math.pi)); s.fold = lerp(1, 0 if run else (.8 if g > 0 else .9) + .1 * math.sin(2 * w - 1.2), k); s.swayto = ((2.3 if run else 2.1) * k, w - 1.2); m = math.sin(w + .4) * k; o = (16 if run else 9) * k; h = 8 * math.sin(w * 2) * k
    s.aim = ((o + h + 5 * m), -(o - h + 5 * m)) if g > 0 else ((o + h + 5 * m), -(o - h + 5 * m)); return dict(sink=((-1 + 2 * low) if run else (.2 + 1.1 * low)) * k, head=(1.2 * math.sin(w - 1.7) * k, (1.4 if run and g > 0 else .3) * k), feet=((-3 - 1.5 * run * k + .8 * m, foot(u)), (3 + 1.5 * run * k + .8 * m, foot(u + .5))), hang=dict(feelers=dict(wave=1.9), fin=dict(turn=(12 if run else 8) * math.sin(w * 2))), phase=w * 2)
scene.GAIT['lampb'] = lambda s, *a: (_side if s.side_ == 'right' else _front)(s, *a)
def lost(s): return tuple(n for n in {*s.rest.hide, *s.p.hide} if n.startswith('lamp'))       # lamps that are out stay out
def _stroke(s, d, v):                               # the sail throws him: it spreads, snaps shut, he shoots off long and thin under his crest; open again it holds him in the air. the lamps are left behind, hang there, come after him
    x0, y0, f, g = s.x, s.y, s.f, v[1]; gone = lost(s); H = lambda **k: P(hide=gone, **k); n = 11
    for i in range(4):                              # he draws the sail up wide and sinks under it
        t = EASE['out']((i + 1) / 4); s.calm = False; s.fold = 1.12; s.sail = min(1.12, s.sail + .05); s.swayto = (1.4, 1.2 + i * .3); s.aim = (24 * t, 0) if not g else (20 * t, -20 * t)
        s.p = H(sink=4 * t, lean=-.12 * t, head=(-1.5 * t, t), feet=((-3 - 2 * t, 0), (3, 0)) if not g else ((-3 - t, 0), (3 + t, 0)), hang=dict(fin=dict(turn=-18 * t), feelers=dict(far=1 - .1 * t))); yield
    s.c.dust(s.x - 3 * f, s.y, 7, f) if not g else None; body.turf_(s, 3)
    for i in range(n):
        t = (i + 1) / n; w = 1 - (1 - t) ** 2.1; s.x, s.y = x0 + d * v[0] * w * f, y0 + d * g * w; s.lift = 7 * math.sin(math.pi * t ** .75); s.held_back = .32 if not g else .55; s.shade = 9 + 2 * math.sin(math.pi * t); e = min(1, (i + 1) / 2) * (1 - EASE['both'](max(0, min(1, (t - .6) / .3)))); b = max(0, (t - .72) / .28)
        s.fold = s.sail = (.62, .42, .32, .27, .24, .24, .27, .36, .62, .94, 1.1)[i] if not g else ((.62, .36, .16, .04, 0, .06, .16, .34, .62, .94, 1.1) if g < 0 else (.5, .16, 0, 0, 0, 0, 0, .3, .62, .94, 1.1))[i]; s.sailv = 0; k = math.sin(i * 1.5) * e      # e he is long, b he brakes, k his legs kick once and again
        if not g: s.aim = (46 * e - 20 * b, 0); s.p = H(sink=-1.5 * e + b, lean=.62 * e - .16 * b, head=(2 * e - b, 1.4 * e), feet=((-9 * e + 5 * b - 2, -4 * e - 1.6 * k - b), (-11 * e + 8 * b + 3, -5 * e + 1.6 * k - 2 * b)), hang=dict(fin=dict(turn=14 * e + 8 * k - 20 * b), feelers=dict(drag=-3.4 * e + 2 * b, wave=1.4)), phase=i * .9)
        elif g < 0: s.aim = (52 * e + 26 * b, -30 * e - 26 * b); s.p = H(sink=-2 * e, head=(.6 * k, -1.2 * e), feet=((-3 - 3.4 * e, 1.6 * e + 1.4 * k), (3 + 2.6 * e, -3.4 * e - 1.4 * k)), hang=dict(fin=dict(turn=-16 * e + 14 * b)), phase=i * .9)
        else: s.aim = (30 * e + 26 * b, -30 * e - 26 * b); s.p = H(sink=1.5 * e, head=(.6 * k, 2.4 * e - b), feet=((-3 + 1.2 * e, -4.5 * e + k), (3 - 1.2 * e, -4.5 * e - k)), hang=dict(fin=dict(turn=18 * e - 10 * b), feelers=dict(far=1 - .2 * e, wave=1.2)), phase=i * .9)
        yield
    s.lift = 0; s.shade = 9; s.c.dust(s.x, s.y, 5, -f) if not g else None; body.turf_(s, 1)
    for i in range(3): s.fold = 1.1; s.swayto = (1.8, 2 - i * .5); s.aim = (-14 + 6 * i, 0) if not g else (18, -18); s.p = H(sink=3.6 - .7 * i, lean=-.1 + .04 * i, head=(1 - .4 * i, 1.4 - .4 * i), feet=((5, 0), (-4, 0)) if not g else ((-4, 0), (4, 0)), hang=dict(fin=dict(turn=-14), feelers=dict(drag=1.6 - .6 * i)), phase=i); yield
    yield from s.play(Key(s.rest, 5, how='both')); s.calm = True
scene.LEAP['lampb'] = lambda s, d, v=(1, 0): _stroke(s, d, v)
def shocked(s, way, kick=5): s.flash = 2; s.sail = min(s.sail, .34); s.sailv = -.1; s.flick = 22; [(q.__setitem__(2, q[2] + way * s.f * (kick - 2 * j)), q.__setitem__(3, q[3] - 2 - 1.5 * j)) for j, q in enumerate(s.loose or ())]     # the sail snaps shut, the lamps are knocked loose and flicker
_struck = scene.Alien.struck
def struck(s, way=-1, n=10):
    if s.kind != 'lampb': yield from _struck(s, way, n); return
    shocked(s, way); hid = lost(s); x = s.x
    for i in range(n):
        t = i / max(1, n - 1); w = math.exp(-t * 2.2); q = math.cos(t * 4.4) * w; s.calm = False; s.fold = .26 if i < n * .32 else None; s.swayto = (2.4 * w, .4 - t * 5); s.aim = (34 * q, 0) if s.side_ == 'right' else (26 * w, -26 * w); s.x = x + way * s.f * 7 * (1 - (1 - (i + 1) / n) ** 2.6)
        s.p = P(sink=3.2 * w * min(1, (i + 1) / 2), lean=-.3 * way * -q, head=(3 * way * q, 1.6 * w), feet=((-3 - 2 * w, 0), (3 + 2 * w, 0)), hang=dict(feelers=dict(wave=1.8, drag=-3 * way * q), fin=dict(turn=-24 * w)), phase=i * .6, hide=hid) if i < n - 1 else s.rest; yield
    s.p = s.rest; s.calm = True
scene.Alien.struck = struck
def take(s, way=-1):                                # the crab's blow: folds round it, the lamps knocked out over his back, he swings upright as weed does, the sail opens last
    body.bits(s.c, s.x - way * 6 * s.f, s.y, 13, 'Wybn', 9); yield from struck(s, way, 26)
# ---- thrown: the sail shuts down over all of him from the crown to the grass, ribs outside, one white eye between two of them. it opens, and he comes up out of it
FRAY = (.92, .7, 1.14, .8, 1.24, .62, 1.02, .76, 1.16)
class Hood:
    """him folded up in his own sail. o 0 shut to 1 the open sail behind him, wide: how far its hem stands out, tall: how high it is, turn: degrees he is turned over in the air"""
    def __init__(s, me, o=0.0, wide=1.0, tall=1.0, turn=0, torn=0.0): s.torn = torn; s.me, s.l, s.o, s.wide, s.tall, s.turn, s.t = me, me.level, o, wide, tall, math.radians(turn), me.c.t; s.h = (15 + s.l) * tall
    def bend(s, x, y): c, q = math.cos(s.turn), math.sin(s.turn); m = -9 if abs(s.turn) > .8 else -9 * abs(s.turn) / .8; return x * c - (y - m) * q, x * q + (y - m) * c + m
    def ribs(s):                                    # left ones swing out and up by the left, right ones by the right; the outer ones go first
        (cx, cy), rays = RIBS[s.l, 'right']; rays = sorted(rays)[::-1]; n = len(rays); out = []; cy += s.me.p.sink + s.me.p.head[1]; cx += s.me.p.head[0]
        for j, (a, m) in enumerate(rays):
            left = a > 95; q = -1 + 2 * j / (n - 1); k = round((q + 1) * 2.5) / 2.5 - 1; o = EASE['both'](max(0, min(1, s.o * 1.5 - .5 * (1 - abs(q))))); x0, y0 = .5 + k * 2.5, -s.h + abs(k) * 1.5; ex, ey = k * (8.6 + .8 * s.l) * s.wide - x0, -y0 + .5 - 1.6 * k * k; w = math.degrees(math.atan2(-ey, ex)); w = w + 360 if left else w
            w = math.radians(lerp(w, a, o)); r = lerp(math.hypot(ex, ey), m, o); x, y = lerp(x0, cx, o), lerp(y0, cy, o); u, v = math.cos(w), math.sin(w); h = 3.4 * k * (1 - o)
            if s.torn: r *= lerp(1, FRAY[j % 9], s.torn); w += s.torn * .16 * math.sin(j * 2.3 + s.t * .5); y -= 3.4 * s.torn; x *= 1 - .7 * s.torn; u, v = math.cos(w), math.sin(w)
            out.append(lambda t, f=bent((x, y), (x + u * r / 2 + h, y - v * r / 2 - abs(h) * .5), (x + u * r, y - v * r)): s.bend(*f(t)))
        return out, next(j for j, (a, _) in enumerate(rays) if a <= 95)
    def web(s):
        R, mid = s.ribs(); n = len(R); wide = s.o > .55
        skin = lambda j, u, t: 'n' if u < (.3 if wide else .12) else '0' if wide and u > .88 else 'b' if wide or (j < n * .55 and t < .7) else 'n'
        bone = lambda j, u: ('n' if u < .6 else 's' if j < n - 2 else 'o') if wide else None if u < .1 else ('s' if u > .3 else 'n') if j < n * .5 else ('o' if u > .62 else 'b' if u > .3 else 'n')
        parts = [R] if s.o < .12 or wide else [R[:mid], R[mid:]]; px = {}      # as it opens it parts before him
        for i, q in enumerate(parts): px.update(web(q, lambda j, u, t, d=i * mid: skin(j + d, u, t), lambda j, u, d=i * mid: bone(j + d, u), .12 if wide else .14, 70))
        return {q: 'y' if c == '0' and (q[0] + s.t) % 5 == 0 else 'b' if c == '0' else c for q, c in px.items()}
    def __call__(s, x, y): return s.bend(x, y)
    def flung(s, px):                               # in the air: the ribs lie over his head, no two of a length, two hang loose from it and an arm trails
        at = lambda x, y: tuple(math.floor(v + .5) for v in s.bend(x, y)); q = 1.6 * math.sin(s.t * .8); arm, rib = {}, {}
        skull = {at(i / 3 + .5, j / 3 - s.h + 3.5): 'o' if i > 4 else 's' for i in range(-14, 15) for j in range(-12, 14) if (i / 14) ** 2 + (j / 13) ** 2 <= 1}; skull.update({at(2.5 + i / 2, 5 - s.h + i * .15): 'W' for i in range(4)})
        for x, d, m in ((-3, -9, 7), (2.5, 8.5, 9.5)):
            f = bent(s.bend(x, -s.h + 2), s.bend(x + d * .8, -s.h), s.bend(x + d, -s.h + m + q)); rib.update({tuple(math.floor(v + .5) for v in f(i / 40)): 's' if i > 31 else 'n' for i in range(41)})
        h = s.bend(6, 1 - q); arm.update(tentacle([s.bend(3, -8), s.bend(10, -6 + q), h], 2.8, 1.3, 'bbn', edge=False)); c, v = math.cos(s.turn), math.sin(s.turn)
        for j in (-1, 0, 1): 
            for k in (1, 2, 3, 4): x, y = j * k * .95 - k * .4, k * 1.1 - abs(j) * .5; arm[math.floor(h[0] + x * c - y * v + .5), math.floor(h[1] + x * v + y * c + .5)] = 's' if k > 3 else 'b'
        return {**ink(arm), **ink(rib), **ink({**skull, **{q: c for q, c in px.items() if q not in skull or c in 'so'}})}
    def draw(s, own):                               # own: his px, crouched, without sail and lamps
        px = ink(s.web())
        if s.torn > .3: return s.flung(px)
        if s.o > .5: return {**px, **own}
        if s.o >= .12: return {**own, **px, **{q: c for q, c in own.items() if q[1] < -s.h + 6}}
        at = lambda x, y: tuple(math.floor(v + .5) for v in s.bend(x, y)); cap = {}
        for i in range(-20, 21):
            for j in range(-22, 5):
                x, y = i / 3, j / 3
                if (x / 4.4) ** 2 + (y / 4) ** 2 <= 1 and y < 1.6 - abs(x) * .5: cap[at(x + .4, y - s.h + 2)] = 'o' if x > 1 + y * .3 else 's'
        eye = {at(x / 2 + 3.4, y / 2 - s.h + 7.5): 'n' for x in range(-5, 6) for y in range(-3, 4) if abs(x) + abs(y) < 7}; eye.update({at(3 + x / 2, .22 * x - s.h + 7): 'W' for x in range(5)}) if s.t % 34 > 3 else None
        arms = {}
        for j in range(3): q = math.sin(s.t * .3 + j * 1.9); arms.update(tentacle([s.bend(5 + j, -2), s.bend(9 * s.wide + 1.2 * j, -.5 - j), s.bend(10.5 * s.wide + 1.6 * j + q, -2.5 - 2 * j - q)], 1.8, 1, 'bn', 's'))
        return {**arms, **px, **eye, **ink(cap)}
def hurl(s, way=-1):
    if s.side_ != 'right': s.dir = 'right'          # his hood is drawn from the side
    x, l, f = s.x, s.level, s.f; body.bits(s.c, x + 6 * f, s.y, 15, 'Wybn', 12); hid = lost(s); shocked(s, -way, 2); s.flick = 40; s.calm = False; far = [list(q) for q in s.loose]; N = [0]; T = ((0, -13 - l), (-5.5, -7.5), (7, -6.5)); H = [0.0]
    crouch = lambda k=1.0, **q: P(sink=6.5 * k, head=(k, 2 * k), feet=((-2 - k, 0), (3 + k, 0)), hide=(*hid, 'sail', 'lids'), hang=dict(feelers=dict(far=1 - .3 * k), fin=dict(turn=-20 * k)), **q)
    def adrift(at):                                 # they hang where they were struck off, then swim to him one by one and sit down on him
        N[0] += 1; n = N[0]
        for j, q in enumerate(s.loose):
            u = EASE['both'](max(0, min(1, (n - 15 - 6 * j) / 14))); h = at(j); home = (s.x + f * h[0], s.y - s.lift + h[1]); a = far[j][0] + way * f * 6 * min(1, n / 5) + 4 * j, far[j][1] - 3 + 1.5 * math.sin(n * .3 + j * 2); p, r = lerp(a[0], home[0], u), lerp(a[1], home[1], u) - 6 * math.sin(u * math.pi); q[:] = [p, r, (p - q[0]) * (u < 1), (r - q[1]) * (u < 1)]
            if u == 1 and n == 29 + 6 * j: H[0] = 1.0      # its weight: he gives under it
    on = lambda j: s.fish.bend(T[j][0], T[j][1] * s.fish.tall) if s.fish else seat(s, j)
    for i in range(2): s.fold = 0; s.x = x + way * f * 3 * (i + 1); s.p = P(sink=2 + 2 * i, lean=.2, head=(2, 1.5), feet=((-3, 0), (3, 0)), hide=hid, hang=dict(fin=dict(turn=-20))); adrift(on); yield
    n = 15
    for i in range(n):                              # shut while he flies, over backwards once
        t = (i + 1) / n; s.fold = 0; s.sail = 0; s.x = x + way * f * (6 + 40 * (1 - (1 - t) ** 1.7)); s.lift = 17 * math.sin(math.pi * t ** .7); s.p = crouch(); s.shade = 8; s.fish = Hood(s, (.5, .25)[i] if i < 2 else 0, lerp(.62, .9, t), 1.08, 0 if i < 2 else way * lerp(20, 338, (i - 1) / (n - 2)), max(0, min(1, (i - 1) / 2, (n - 1 - i) / 3))); adrift(on); yield
    s.lift = 0; body.aside(s, 'turf', 7, 1.4, 12); s.c.dust(s.x, s.y, 7, 1); s.c.thud(s.x, s.y, .4); x1 = s.x
    for i in range(27):                             # the ribs' ends take hold of the grass; he sinks under it, breathes, the lamps come and sit down on him
        q = math.exp(-i * .3); H[0] *= .7; s.fold = 0; s.sail = 0; s.x = x1 + way * f * 9 * (1 - math.exp(-i * .28)); b = .03 * math.sin(i * .42); k = math.exp(-i * .22) * math.cos(i * .75); s.fish = Hood(s, 0, 1 + .3 * k - b + .1 * H[0], .95 - .24 * k + b - .1 * H[0], -way * 22 * q * math.cos(i * .5)); adrift(on)
        if i in (2, 5): s.c.dust(s.x, s.y, 4, 1)
        yield
    m = 15; s.flick = 14
    for i in range(m):                              # the outer ribs let go first, the hood parts before him, swings up behind him, and he stands in it
        t = (i + 1) / m; s.fold = s.sail = 0; k = 1 - EASE['both'](max(0, (t - .25) / .75)); s.p = crouch(k); s.fish = Hood(s, .08 + .92 * t); g = EASE['both'](t)
        adrift(lambda j: tuple(lerp(a, b, g) for a, b in zip(T[j], (AT['lampb', l, 'right'][j][0] + s.p.head[0], AT['lampb', l, 'right'][j][1] + s.p.head[1] + round(s.p.sink))))); yield
    s.fish = None; s.sail, s.sailv = 1.1, .02
    for i in range(8): q = math.exp(-i * .3); s.fold = 1; s.swayto = (1.6 * q, 1 - i * .5); s.p = P(sink=1.6 * q * (i > 0), hide=hid, hang=dict(fin=dict(turn=10 * q))); yield
    s.p = s.rest; s.calm = True
body.TAKE['lampb'], body.HURL['lampb'] = take, hurl
