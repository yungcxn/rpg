# body_colony.py: three new bodies for the Colony: cowl (a white pitcher plant, a dark thing in it), masks (a dark one under a long white face, then two, three), drift (a white
# float, the face looks out of it). drawn parts in parts/ (draw/<kind>.py); here they lean, step, reach, swing. right and down; up falls back to down
import functools, math, sys
import alien, scene, body
from scene import P, lerp, Cell, ink, tentacle
KINDS = ('cowl', 'masks', 'drift')
def group(n):
    for a, g in (('armR', 'armfar'), ('armfar', 'armfar'), ('arm', 'arm'), ('leaf', 'leaf'), ('neck', 'kin'), ('second', 'kin'), ('third', 'kin'), ('bud', 'hang'), ('thread', 'hang'), ('root0', 'hang'), ('root1', 'hang'), ('root2', 'hang'), ('root3', 'hang'), ('root', 'legs'), ('legs', 'legs'), ('face', 'head'), ('lid', 'head')):
        if n.startswith(a): return g
    return 'trunk'
for k in KINDS:
    for l in (1, 2, 3): alien.TONES[k, l] = dict(arm='bnn', leg='bnn', limb='bnn', tip='W', skin='Wyb')
    scene.REST[k] = P()
@functools.lru_cache(maxsize=None)
def drawn(kind, level, f): return alien.read(f'{alien.MINE}/parts/{kind}{level}_{"down" if f == "up" else f}.txt')
_picked, _cell, _arm = alien.picked, alien.cell, alien.arm
alien.picked = lambda kind, level, f: drawn(kind, level, f) if kind in KINDS else _picked(kind, level, f)
SH = dict(cowl=dict(right=((0, -16), (4, -15)), down=((-6, -17), (7, -17))), masks=dict(right=((-4, -20), (2, -20)), down=((-9, -20), (8, -20))), drift=dict(right=((2, -13), (6, -13)), down=((-5, -13), (5, -13))))
HIP = dict(cowl=-8, masks=-11, drift=0); BEND = dict(cowl=.8, masks=1, drift=.55)
def push(kind, p, f):                               # how far a px at height y has gone ahead and down with him
    k = p.lean * BEND[kind] if f == 'right' else 0; s = p.sink; h = HIP[kind]
    if kind == 'drift': return lambda y: (k * (-(y + 20) * .8 + 12), s)       # nothing holds it to the ground: all of it goes, its crown first
    return lambda y: (-(y - h) * k if y < h else 0, s if y < h else s * y / h)
def arm(kind, level, f, hand, which, p):
    if kind not in KINDS: return _arm(kind, level, f, hand, which, p)
    g = 'right' if f == 'right' else 'down'; a = SH[kind][g][which]; dx, dy = push(kind, p, f)(a[1]); a = (a[0] + dx, a[1] + dy); far = which and f == 'right'; L = dict(cowl=(16, 18, 18), masks=(20, 20, 20), drift=(14, 18, 20))[kind][level - 1]; h = alien.reach(a, hand, L); px = {}; T = 'nn' if far else 'bn'
    if f == 'up': a = (-a[0], a[1])
    d = math.dist(a, h) or 1; end = (math.floor(h[0] + .5), math.floor(h[1] + .5))
    if kind == 'drift':                             # no bones: an arm of the sea, thick where it comes out, frilled, curled at its end
        m = ((a[0] + h[0]) / 2 - 2, (a[1] + h[1]) / 2 + min(5, (L - d) * .5 + 1)); ux, uy = (h[0] - m[0]) / d, (h[1] - m[1]) / d
        px = tentacle([a, m, h, (h[0] + ux * 3 - uy * 2, h[1] + uy * 3 + ux * 2 - 2)], 2.6 + .3 * level, 1, T + 'n', 'W', edge=False); return ink(px), end
    m = max(L * .72, d * 1.03); e = alien.joint(a, h, m * .46, m * .54, p.elbow if f == 'right' else (1 if (which == 0) == (g == 'down') else -1)); w = (2.2 if kind == 'cowl' and level == 1 else 3.2) - .7 * far
    alien.line(px, a, e, w, T); alien.line(px, e, h, w - .3, T); q = math.dist(e, h) or 1; ux, uy = (h[0] - e[0]) / q, (h[1] - e[1]) / q; n = 2 + (level > 1)
    for i in (-1, 0, 1):                            # three long fingers, spread
        for r in range(1, n + 2): px[math.floor(h[0] + ux * r - uy * i * (.9 + .45 * r) + .5), math.floor(h[1] + uy * r + ux * i * (.9 + .45 * r) + .5)] = 'W' if r == n + 1 and level > 2 else T[i > 0]
    return ink(px), end
alien.arm = arm
def stepped(px, hip, feet, sink):                   # his drawn legs, sheared: each foot goes where it should, the hip stays on him
    out = {}; mid = sum(x for x, y in px if y > hip + 1) / max(1, len([1 for x, y in px if y > hip + 1]))
    for (x, y), c in sorted(px.items(), key=lambda q: -q[0][0]):
        k = max(0, min(1, (y - hip) / -hip)); fx, fy = feet[0 if x < mid else 1]; out[round(x + fx * k), round(y + fy * k + sink * (1 - k))] = c
    return out
def swung(px, at, deg, drag=0):                     # px turned about a root, each place asks what lies there: no holes
    deg = max(-34, min(34, deg)); d = round(drag)
    if abs(deg) < 1.5 and not d or not px: return px
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); r = round(max(math.dist(q, at) for q in px)) + abs(d) + 1; X, Y = round(at[0]), round(at[1]); out = {}
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            m = min(1, math.hypot(x, y) / 14); a = x - drag * m; v = px.get((round(X + a * c + y * s), round(Y - a * s + y * c)))
            if v: out[X + x, Y + y] = v
    return out
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    if kind not in KINDS: return _cell(kind, level, f, p, held, off, under, over)
    P_, B, L = drawn(kind, level, f); i = p.i % 8; go = push(kind, p, f); out = dict(under or {}); own = {}; hands = []; gone = set(); hang = p.hang.get('all') or {}; drag = max(-7, min(7, hang.get('drag', 0))); turn = hang.get('turn', 0); puff = hang.get('puff', 0); side = f == 'right'
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if hand is None: continue
        limb, at = alien.arm(kind, level, f, hand, which, p); g = dict(limb); g.update(thing(at) if thing else {}); hands.append((which, g)); gone.add('armfar' if which else 'arm')
        if kind == 'drift': gone.add('root0' if which else 'root1')
    behind = lambda w: f == 'up' or side and w == 1
    for w, g in hands:
        if behind(w): out.update(g)
    late = {}
    for n, q in sorted(P_.items(), key=lambda v: v[1]['z']):
        g = group(n)
        if n in p.hide or g in gone or n in gone: continue
        px = alien.piece(q, L, i); dx, dy = alien.shifted(P_, B, n, i)
        if g == 'legs':
            px = alien.moved(px, dx, dy); feet = p.feet or ((0, 0), (0, 0)); own.update(stepped(px, HIP[kind], feet, p.sink)); continue
        px = alien.moved(px, dx, dy)
        if g == 'leaf':                             # the strips of the lid, each about its own root, stiffer the shorter
            r = ((-7, -17) if side else (-8, -18)) if level < 3 else (0, -23) if side else (0, -24); s_ = 1 if side else (-1 if sum(x for x, _ in px) < 0 else 1); px = swung(px, r, turn * (.8 if side else .5) * s_, drag * (.7 if side else 0))
        if n == 'lid' and level < 3:                # its hook hangs free: the further out, the later it comes and the deeper it nods
            q = max(-3, min(4, turn * .16 + abs(drag) * .3)) + (0, 0, 0, 1, 1, 1, 0, 0)[(i + 6) % 8]; px = {(x, y + round(q * min(1, max(0, x - 2) / 15) ** 1.6)): c for (x, y), c in px.items()}
        if g == 'kin': r = (-7, -22) if n in ('neck2', 'second') or not side else (2, -14); r = (-r[0], r[1]) if n in ('neck3', 'third') and not side else r; px = swung(px, r, turn * ((.45 if r[0] < 0 else -.3) if side else (.4 if r[0] < 0 else -.4)), drag * .8)
        if side and n in ('neck3', 'third'): q = p.lean * 16; px = {(x + round(q if n == 'third' else q * max(0, min(1, (x + 2) / 12))), y): c for (x, y), c in px.items()}      # he bends over it: it goes ahead of his chin
        if g == 'hang': r = (sum(x for x, y in px if y < min(b for _, b in px) + 2) / max(1, len([1 for x, y in px if y < min(b for _, b in px) + 2])), min(y for _, y in px) - (8 if n.startswith('bud') else 0)); px = swung(px, r, -turn * .5, drag)
        if kind == 'drift' and puff and g == 'trunk':      # the float draws in and swells
            sx, sy = 1 + puff * .16, 1 - puff * .16; box = [min(x for x, _ in px), max(x for x, _ in px), min(y for _, y in px), max(y for _, y in px)]; w = {}
            for x in range(math.floor(box[0] * sx) - 1, math.ceil(box[1] * sx) + 2):
                for y in range(math.floor((box[2] + 16) * sy) - 17, math.ceil((box[3] + 16) * sy) - 14):
                    c = px.get((round(x / sx), round((y + 16) / sy - 16)))
                    if c: w[x, y] = c
            px = w
        h = p.head if g == 'head' or kind == 'drift' and g == 'trunk' else p.head if g == 'leaf' else (0, 0)
        if n == 'lid' and level == 1:               # one piece with the belly: its foot bends with it, its top goes with the head
            a, b = go(-22); m = lambda y: max(0, min(1, (-y - 15) / 14)); px = {(x + round(lerp(go(y)[0], a + h[0], m(y))), y + round(lerp(go(y)[1], b + h[1], m(y)))): c for (x, y), c in sorted(px.items())}
        elif g in ('head', 'leaf') and not (g == 'leaf' and abs(p.lean) < .01): a, b = go(-22); px = {(x + round(a + h[0]), y + round(b + h[1])): c for (x, y), c in px.items()}      # a face never shears
        elif kind == 'drift' and n in ('face', 'look'): a, b = go(-20); px = {(x + round(a + h[0]), y + round(b + h[1])): c for (x, y), c in px.items()}
        else: px = {(x + round(go(y)[0] + h[0]), y + round(go(y)[1] + h[1])): c for (x, y), c in px.items()}
        if g == 'head' and abs(p.tilt) > 3 and not (n == 'lid' and level == 1): px = scene.rot(Cell({(x, y + 17): c for (x, y), c in px.items()}), p.tilt).px; px = {(x, y - 17): c for (x, y), c in px.items()}
        (late if g in ('arm', 'armfar') and q['z'] > 6 else own).update(px)
    own.update(late); out.update(ink(own))
    for w, g in hands:
        if not behind(w): out.update(g)
    if over: out.update(over)
    return Cell(out, True)
alien.cell = cell
# ---- what the scenes ask of him (led_: ang back + ahead -, tilt, high) in the way of his own body, a spring back to rest
_init, _tick, _live, _go = scene.Alien.__init__, scene.Alien.tick, scene.Alien.live, scene.Alien.go
def init(s, *a, **k): _init(s, *a, **k); s.lead3 = [0.0, 0.0, 0.0]; s.vel3 = 0.0
def tick(s):
    if s.kind not in KINDS: _tick(s); return
    d = s.led_; s.led_ = None; _tick(s); a, tl, sk = s.lead3
    if d: b = d.get('ang', 0); s.vel3 = (b - a) * .7; s.lead3 = [a + s.vel3, lerp(tl, d.get('tilt', 0), .7), lerp(sk, 18 - d.get('high', 18), .6)]; return
    s.vel3 = (s.vel3 - .2 * a) * .72; s.lead3 = [a + s.vel3, tl * .6, sk * .6]
    if abs(a) < 1.2 and abs(s.vel3) < .5: s.lead3[0] = s.vel3 = 0.0
def live(s):
    p = _live(s)
    if s.kind not in KINDS: return p
    a, tl, sk = s.lead3; r = s.side_ == 'right'; p.i = s.c.t // (7 if s.kind == 'drift' else 6); ahead = max(0, -a); h = dict(p.hang.get('all') or {}); h['turn'] = h.get('turn', 0) + (-a * .6 if s.kind == 'masks' else a * .7)
    if s.kind == 'drift': h['puff'] = h.get('puff', 0) + max(-1, min(1, a / 26)); p.sink = p.sink + (-1.5 if s.calm else 0) * math.sin(s.c.t * .09)
    p.lean += -a / 95; p.sink += sk + ahead * .05 + (0 if r else abs(a) * .06); p.tilt += tl * dict(cowl=.9, masks=.8, drift=0)[s.kind] * r; p.head = (p.head[0] + ahead * dict(cowl=.13, masks=.07, drift=.05)[s.kind] * r, p.head[1] + (0 if r else ahead * .07)); p.hang = {**p.hang, 'all': h}
    if r and s.kind != 'drift' and not p.feet and abs(a) > 8: q = max(-6, min(6, -a * .16)); p.feet = ((-abs(q) * .6, 0), (abs(q) * .8, 0))      # he plants himself for it
    return p
def go(s, *a, **k):                                 # none of them raises sand: the grass bows under the float, roots and feet tear it up
    if s.kind not in KINDS: yield from _go(s, *a, **k); return
    G = _go(s, *a, **k); n = 0
    while True:
        s.c.dust = lambda *a, **k: None
        try: next(G)
        except StopIteration: return
        finally: del s.c.dust
        n += 1; n % (9 if s.kind == 'drift' else 6) == 4 and s.c.burst('turf', s.x - 5 * s.f, s.y, 0, 2 if s.kind == 'drift' else 4, .7 if s.kind == 'drift' else 1.1, 180 if s.f > 0 else 0, 70, lift=.8, shape='leaf', rest=12, glow=False); yield
scene.Alien.__init__, scene.Alien.tick, scene.Alien.live, scene.Alien.go = init, tick, live, go
def _cowl(s, n, q, k, run):                         # it pulls its roots out one after the other, the lid nods behind its step
    w = q * math.tau / (24 if run else 17); a, b = math.sin(w), math.cos(w); r = 5.5 if run else 3.6; return dict(sink=(1.4 if run else .4) * k + abs(b) * .9, lean=(.34 if run else .12) * k + .05 * a * k, head=((1.5 if run else .6) * k, .7 * abs(a) * k), feet=((-r * a, -3 * max(0, b)), (r * a, -3 * max(0, -b))), hang=dict(all=dict(turn=((10 if run else 4) + 5 * a) * k)))
def _masks(s, n, q, k, run):                        # bent low, long steps, the great face ahead, the others come after it
    w = q * math.tau / (30 if run else 20); a, b = math.sin(w), math.cos(w); r = 7.5 if run else 4.8; z = 7 * a; side = s.side_ == 'right'
    return dict(sink=(2.8 if run else .8) * k + abs(a) * 1.3, lean=(.4 if run else .14) * k, head=((2 if run else .8) * k, .8 * abs(a)), tilt=(-5 if run else 0) * k, near=((-2 + z, -7 - abs(z) * .25) if side else None), far=((2 - z, -7 - abs(z) * .25) if side else None), feet=((-r * a, -3.6 * max(0, b)), (r * a, -3.6 * max(0, -b))) if side else ((0, -3 * max(0, a)), (0, -3 * max(0, -a))), hang=dict(all=dict(turn=((-8 if run else -3) + 5 * b) * k)))
def _drift(s, n, q, k, run):                        # one pull of the float after another: it draws in and shoots ahead, swells and hangs
    w = q * math.tau / (34 if run else 24); a = math.sin(w); return dict(sink=-2 * k + 2.4 * math.sin(w - .9) * k, lean=((.36 if run else .14) + .1 * a) * k, hang=dict(all=dict(turn=(-(16 if run else 6) - 6 * a) * k, puff=-.9 * a * k)))
scene.GAIT.update(cowl=_cowl, masks=_masks, drift=_drift)
for k in KINDS: scene.LEAP[k] = lambda s, dx, v=(1, 0): sys.modules['body_metal'].leap(s, dx, v)
