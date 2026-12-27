# morph_sewn.py: ideas c of the page pirate-morph: sewn_whole (the change), boarding (the dash), one_shot (the gate)
from morph_kit import *
from moves import after
from PIL import Image
P = Pose
class Two(Both):
    """Both, who also faces us or away: view 'right' 'down' 'up' for the pirate; the man's facing is the third of .man"""
    view = 'right'
    tilt = 0                                         # his front goes up so many px a px, the coat behind streams level
    phase = 0                                        # his breath counted from here: a clip ends on the frame it began with
    def live(s):
        p = super().live()
        if s.calm: p.i = (s.c.t - s.phase) // 6
        return p
    def lifted(s, x): return round(x * s.tilt) if x > -9 else round(-9 * s.tilt - (x + 9) * .16)
    def grip(s): h = s.hand(); return h[0], h[1] - s.lifted(h[0])
    def cell(s):
        if s.man or s.view == 'right':
            q = super().cell()
            return Cell({(x, y - s.lifted(x)): v for (x, y), v in q.px.items()}, q.glow) if s.tilt else q
        h = (lambda at: s.weapon(at, s.ang)) if s.weapon else None; q = cell(s.view, s.look, s.hat, s.live(), h, None)
        return Cell({p: n for p, v in q.px.items() for n in [s.clip(*p, v)] if n}, q.glow) if s.clip else q
# ---- the cloth: black outside, gold hem, red inside. a body under it is a height map lit from the upper left
MAN_ = ((-25, 0), (-24, 4), (-22, 7.5), (-18, 9.5), (-14, 8.8), (-11, 7.6), (-9, 9.6), (-5, 9.4), (-2, 10.5), (1, 12), (2, 11))
HIM_ = ((-29, 0), (-28, 5), (-26, 9), (-24, 13.5), (-21, 12), (-17, 9), (-13, 9), (-11, 12), (-6, 12.5), (-2, 12), (1, 13), (2, 12))
def width(keys_, y):
    for (a, p), (b, q) in zip(keys_, keys_[1:]):
        if a <= y <= b: return lerp(p, q, EASE['both']((y - a) / (b - a)))
    return 0
STITCH = (-2, -5, -8, -11, -14, -17)                 # where the six stitches sit, the feet's first
def sack(k=0, press=(), sewn=0, cut=99, sway=0, sink=0, face=0, squeeze=0, hem=True, seam=True, t=0):
    """k 0 the man's shape, 1 the captain's; press (x0, y0, x1, y1, r0, r1, hand) a limb that pushes from inside, thick to thin, a hand has fingers; sewn stitches, the last one tight by squeeze;
    sway px the top goes aside; sink px the head goes down; face (x, y, open) or 0"""
    z = {}; top = lerp(-25, -29, k)
    def H(x, y):
        yy = y - sink * max(0, min(1, -y / 18)); q = lerp(width(MAN_, yy * -25 / top if yy < 0 else yy), width(HIM_, yy * -29 / top if yy < 0 else yy), k); cx = sway * (y / -22) ** 2 if y < 0 else 0
        for i in range(sewn): q -= squeeze * 2.2 * math.exp(-((y - STITCH[i]) / 1.8) ** 2) if i == sewn - 1 else .5 * math.exp(-((y - STITCH[i]) / 1.2) ** 2)
        h = 7.5 * math.sqrt(max(0, 1 - ((x - cx) / q) ** 2)) if q > .5 and abs(x - cx) < q else 0
        for x0, y0, x1, y1, r0, r1, hand in press:
            L = math.hypot(x1 - x0, y1 - y0); u = max(0, min(1, ((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / L / L)); r = lerp(r0, r1, u); d = math.hypot(x - lerp(x0, x1, u), y - lerp(y0, y1, u)) / r
            if d < 1: h = max(h, (h * .75 if h else 0) + (2 + 3.4 * u) * math.sqrt(1 - d * d) + (1.1 * math.cos((y - y1) * 2.6) if hand and u > .8 else 0))
        if h <= 0: return 0
        for i in range(sewn):                        # folds run from every stitch to both sides, up and down in turn
            for sd in (-1, 1): a = (.42, -.12, .2)[(i + (sd > 0)) % 3]; e = y - STITCH[i] - abs(x) * a; h -= 1.5 * math.exp(-e * e / .5) * max(0, 1 - abs(x) / 9) if x * sd > 0 else 0
        if y > -7: h += .9 * math.sin(x * 1.15 + 1) * (y + 7) / 8
        return h + .55 * math.sin(x * .5 + y * .55 + 2)
    out_ = {}
    for y in range(-32, 4):
        for x in range(-22, 23):
            h = H(x, y)
            if h <= .4: continue
            dx, dy = (H(x + 1, y) or h - 2.5) - (H(x - 1, y) or h - 2.5), (H(x, y + 1) or h - 2) - (H(x, y - 1) or h - 2.5); l = (dx * .62 + dy * .6 + 1.1) / math.sqrt(dx * dx + dy * dy + 4)
            out_[x, y] = 'b' if l > .97 else 'n' if l > .62 else 'k'
    if hem:
        low = {}
        for x, y in out_: low[x] = max(low.get(x, -99), y)
        for x, y in low.items():
            if y > -3: out_[x, y] = 's' if (x + 40) % 5 else 'o'
    if face:
        fx, fy, op = face
        for y, r in enumerate(('.bbbbb.', 'bkkbkkn', 'bkkbkkn', '.nbbnn.', '..nbn..') + (('.bkkkn.', '.bkkkn.', '.bkkkn.') if op > .6 else ('.bkkkn.',) if op > .2 else ()) + ('..bnn..',)):
            for x, c in enumerate(r):
                if c != '.' and (fx + x - 3, fy + y) in out_: out_[fx + x - 3, fy + y] = c
    if seam:
        for y in range(-23, 2):
            q = (round(sway * (y / -22) ** 2) if y < 0 else 0, y)
            if q in out_ and not face or y > -10 and q in out_: out_[q] = 'k'
    return out_
def stitches(n, sway=0, frm=0):
    px = {}
    for i in range(frm, n):
        y = STITCH[i]; cx = round(sway * (y / -22) ** 2); s = 1 if i % 2 else -1
        for a, b in ((-3, 1), (-2, 1), (-1, 0), (0, 0), (1, 0), (2, -1), (3, -1)): px[cx + a * s, y + b] = 's'; px.setdefault((cx + a * s, y + b + 1), 'k')
    return px
def needle(x, y, ang, l=10):                         # its point at x, y
    a = math.radians(ang); px = {}
    for i in range(l * 2): u = i / 2; px[round(x - math.cos(a) * u), round(y - math.sin(a) * u)] = 'W' if u < l - 3 else 'y'
    e = (round(x - math.cos(a) * (l - 2)), round(y - math.sin(a) * (l - 2))); return px, (x - math.cos(a) * (l - 1), y - math.sin(a) * (l - 1))
def thread(a, b, sag=4, wig=0, t=0):
    n = max(2, round(math.hypot(b[0] - a[0], b[1] - a[1]) * 1.5)); return {(round(lerp(a[0], b[0], i / n) + math.sin(i / n * 7 + t) * wig * math.sin(math.pi * i / n)), round(lerp(a[1], b[1], i / n) + math.sin(math.pi * i / n) * sag)): 's' for i in range(n + 1)}
def lying(k, t=0, r=(19, 7)):                        # the cloth flat on the grass, k how wide: four corners, folds, its hem
    px = {}; a, b = r[0] * k, r[1] * k
    if k < .1: return px
    for x in range(-26, 27):
        for y in range(-10, 11):
            an = math.atan2(y / b, x / a); d = math.hypot(x / a, y / b) / (.86 + .2 * abs(math.cos(an * 2 + .5)) + .05 * math.sin(an * 7))
            if d < 1: px[x, y] = 's' if d > .84 else 'n' if math.sin(an * 9 + d * 4) > .55 and d > .25 else 'k'
    return ink(px)
def panel(H, w, open_=3, t=0, back=False):           # the cloth standing round him: the front black, the back one shows its red inside
    px = {}
    for x in range(-round(w), round(w) + 1):
        u = x / w; top = -H * (.72 + .28 * abs(u) ** 1.5) + math.sin(x * .9 + t) * 1.1 + (open_ * (1 - abs(u)) if not back else -2 - 3 * (1 - abs(u))); low = 3 - 3.4 * u * u if not back else 0
        for y in range(round(top), round(low) + 1):
            f = math.sin(x * .95 + y * .12 + t * .3); px[x, y] = 's' if y - round(top) < 1.5 else ('w' if f > .35 or y > -4 else 'r') if back else 'b' if f > .86 and u < .3 else 'n' if f > .25 else 'k'
    return px
def wings(a, t=0, k=1.0, drop=0):                    # the cloth thrown open: a 0 shut on the seam, 1 wide; torn to rags below, red inside, black where it turns over
    px = {}
    for s in (-1, 1):
        sx, sy = 6 * s, -14; L = (8 + 15 * a) * k; last = None
        for i in range(0, 80):
            u = i / 79; x = round(sx + s * u * L * (.35 + .65 * a))
            if x == last: continue
            last = x; j = abs(x) + (3 if s > 0 else 0); up = (10 * math.sin(u * 1.75) - 3 * u) * a - 4 * (1 - a) * (1 - u); top = sy - up + drop * u + noise2(j, 1, 4) * 1.4; tear = (0, 1, 3, 1, 0, 2, 4, 2, 0)[j * 5 // 9 % 9] * a; low = sy + (18 - 9 * u * a) * k + drop * u - tear + (1.5 * math.sin(j * .7 + t) if a > .3 else 0)
            for y in range(round(top), round(low) + 1):
                f = math.sin(u * 7 + (y - top) * .1 * (1 - u) + t * .5); px[x, y] = 'n' if y - round(top) < 2 - (u < .15) else 's' if round(low) - y < 1 or u > .95 else 'w' if f > .62 else 'r'
    return px
def slit(px, y1, w, inside='r'):                     # the cut down the seam to y1, w px wide at its top
    ys = [y for x, y in px if abs(x) < 2]; y0 = min(ys)
    for y in range(y0, round(y1) + 1):
        h = w * max(0, (y1 - y) / max(1, y1 - y0)) ** .6
        for x in range(-round(h) - 1, round(h) + 2):
            if (x, y) in px: px[x, y] = 'r' if abs(x) > h - 1 else 'w' if abs(x) > h - 2.4 else 'k'
    return px
def cutter(y, l=9):                                  # the blade out through the cloth, seen from its edge: point towards us and down
    px = {}
    if l < 5: return {(x, y + b): 'W' if not x else 'y' for x, b in ((0, -4), (0, -3), (1, -3), (0, -2), (1, -2), (0, -1), (1, -1), (0, 0))}
    for i in range(l):
        for x in range(-1, 2) if i < l - 3 else (0,): px[x, y - l + 1 + i] = 'W' if x < 1 else 'y'
    return px
def shade(px, r): px.update({(x, y): 'g' for x in range(-r, r + 1) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.8) ** 2 <= 1}); return px
ARMS = (((-6, -8, -14, -7, 6, 2.2, 0),), ((-6, -8, -15, -9, 6, 2.4, 0), (3, -3, 8, -1, 4, 3, 0)), ((6, -10, 14, -15, 5, 3, 1),), ((6, -10, 15, -16, 5, 3, 1), (-6, -8, -12, -5, 5, 2.4, 0)), ((-6, -10, -14, -15, 5, 3, 1), (6, -8, 13, -6, 5, 2.4, 0)), ((-6, -8, -12, -9, 5, 2.6, 0),))
def _sewn(level):
    def s(c, me):
        me.view = 'down'; pin = me.pin                 # pin: how many frames the needle stands in the turf, 0 it does not
        def lay_(px, raw=False): me.over_.append((px if raw else ink(px), 0, 0))
        def bag(st=0, tight=0, nd=None, sag=4, gone=0, open_=None, blade=None, **k):  # one frame of him in the cloth; nd (x, y, angle) the needle on its thread
            me.hidden = True; me.under_.append((shade({}, 14), 0, 0)); px = sack(sewn=st, squeeze=tight, t=c.t, **k)
            if open_: slit(px, *open_)
            px = ink(px); q = stitches(st, k.get('sway', 0)); px.update({p: v for p, v in q.items() if not open_ or p[1] > open_[0]}); lay_(px, True)
            if blade is not None: lay_(cutter(*blade))
            if nd: q, eye = needle(*nd); y0 = STITCH[max(0, st - 1)]; lay_(thread((3 if st % 2 else -3, y0) if st else (0, 1), eye, sag, .8, c.t), True); lay_(ink(q), True)
        def snips(y, n=3): [c.bit(me.x + random.uniform(-2, 2), me.y + 1, -y, random.choice((-1, 1)) * random.uniform(.8, 2.2), .1, random.uniform(.6, 1.6), .3, 11, 'ss', 0, shape='dot', rest=3) for _ in range(n)]
        def as_man(n, mv='idle', i=None):
            me.hidden = False
            for _ in range(n): me.man = (mv, c.t // 16 % 2 if i is None else i, 'down'); yield
        yield from as_man(REST)
        for i in range(8):                           # the cloth comes up round him
            me.man = ('hurt', 0, 'down') if i > 2 else ('lift', 0, 'down'); H = (0, 0, 5, 12, 21, 28, 30, 27)[i]; w = (0, 0, 17, 16, 15, 14, 12, 10)[i]; me.under_.append((lying((.45, .85, 1, .8, .5, 0, 0, 0)[i]), 0, 1))
            if H: me.back_ = ink(panel(H, w, t=i, back=True)); lay_(panel(H * .92, w, (3, 3, 3, 4, 5, 4, 2, 0)[i], t=i))
            yield
        me.back_ = None; faces = (0, 0, (-1, -21, .1), (-1, -21, .5), (0, -21, 1), (0, -21, 1), (0, -21, 1), (1, -20, .5)); n = 0; sd = 1
        for i, m in enumerate((4, 3, 2, 2, 1, 1)):   # shut tight: he fights, the needle runs up, a stitch a time and faster
            for j in range(m):
                u = (j + 1) / m; r = 17 - 1.6 * i; y = STITCH[i]
                if m == 1: nd = (-sd * 13, y - 4, 197 if sd > 0 else -17)
                elif u < .5: nd = (sd * lerp(r, 5, u * 2), y - 6 * (1 - u * 2), 160 if sd > 0 else 20)
                elif u == .5: nd = (sd * 1, y, 165 if sd > 0 else 15)
                else: v = EASE['out']((u - .5) * 2); nd = (-sd * lerp(8, r + 3, v), y - 1 - 7 * v, 200 if sd > 0 else -20)
                bag(i + (u > .5), u > .5, nd, 5 * (1 - u), press=ARMS[(n // 2) % 6], face=faces[min(7, n // 2 + 1)] if n > 3 else 0, sway=(-1, 1, 2, 0, -2, -1)[(n // 2) % 6]); n += 1; yield
            sd = -sd
        for i in range(4): bag(6, 0, ((15, -8, 60), (18, 0, 85), (19, 3, 92), (19, 3, 90))[i], 3, sway=(1, 2, 2, 2)[i], sink=(1, 3, 4, 4)[i]); yield
        pin[0] = 1
        for i in range(2): bag(6, k=(.55, 1.12)[i], face=0); yield
        for i in range(4):                           # the blade comes out at the brow and goes down
            y = (-18, -16, -8, 1)[i]; bag(6, k=1, blade=(y, (4, 9, 9, 9)[i]), open_=(y - 7, (0, 1.6, 4, 7)[i]) if i else None); snips(y, 0 if i < 1 else 5); lay_({(x, -15): 'W' for x in (-5, -4, 4, 5)}, True) if i == 3 else None; c.stop = max(c.stop, 1 if i == 0 else 0); yield
        me.man = None; me.hidden = False; c.jolt = 2
        for j in range(8): q = -1 if j % 2 else 1; c.bit(me.x + q * random.uniform(11, 17), me.y - 1, random.uniform(12, 24), q * random.uniform(.6, 2.2), .1, random.uniform(.6, 1.8), .2, 22, 'nnk', 0, shape='shard', drag=.95, rest=7, glow=False)
        for i in range(6):
            me.back_ = ink(wings((.5, 1, 1.08, .8, .45, .2)[i], i, (1, 1, 1, .95, .85, .75)[i], (0, -2, 0, 5, 7, 6)[i])); me.calm = False; me.p = (P(near=(-13, -13), far=(13, -13), sink=1), P(near=(-15, -17), far=(15, -17), plait=2), P(near=(-15, -16), far=(15, -16), plait=1), P(near=(-14, -11), far=(14, -11), sink=1, plait=-2), P(near=(-12, -5), far=(12, -5), sink=2, head=(0, 1), plait=-1), P(sink=1.4, head=(0, 1)))[i]; yield
        me.back_ = None; yield from me.stand(STAY - 6)
        for i in range(2): me.p = P(near=(-13, -12), far=(13, -12), sink=1, head=(0, 1)); me.calm = False; pin[0] = 40 + i; yield
        pin[0] = 0
        for i in range(3): me.p = (P(near=(-14, -15), far=(14, -15)), P(near=(-9, -9), far=(9, -9), sink=1, head=(0, 1)), P(near=(-5, -8), far=(5, -8), sink=2, head=(0, 2)))[i]; w = wings((.5, .75, .3)[i], i); me.back_ = ink(w) if i < 2 else None; lay_({q: v for q, v in panel(22, 13, 9, i).items() if q[1] > -14 or abs(q[0]) > 5}) if i == 2 else None; yield
        me.back_ = None
        for i in range(2): bag((3, 6)[i], 1, ((13, -11, -35), (-12, -24, 215))[i], 2, k=1); yield
        for i in range(4): bag(6, 0, (-14 - i, -23 + i * 2, 215 + 25 * i), 2, k=(1, .75, .3, 0)[i], sink=(0, 0, 1, 2)[i]); yield
        me.man = ('hurt', 0, 'down')
        for i in range(6): bag(5 - i, 0, ((15, -14, -10), (-17, -10, 190), (17, -7, 5), (-18, -4, 180), (18, -1, 15), (19, 3, 60))[i], 3 + i, sink=2, open_=(STITCH[max(0, 5 - i)] + 1, 1 + i * .5)); snips(STITCH[5 - i], 2); yield
        me.hidden = False
        for i in range(9):
            H = (23, 18, 9, 4, 0, 0, 0, 0, 0)[i]; me.back_ = ink(panel(H, 12 + i, t=i, back=True)) if H else None; me.under_.append((lying((.6, .8, 1, 1.05, 1, .9, .7, .45, .2)[i]), 0, 1)); lay_(panel(H * .8, 12 + i, 6, t=i)) if H else None; me.man = ('hurt', 0, 'down') if i < 6 else ('idle', 0, 'down'); yield
        yield from as_man(REST, i=0)
    c = Stage(128, 84); me = Two(c, 64, 62, 'tricorn', level, ('idle', 0, 'down')); me.back_ = None
    def stuck(sc, t):                                # the needle waits in the turf beside him, its thread curled round it; it shivers, then it is wanted again
        if not me.pin[0]: return
        me.pin[0] += 1; k = me.pin[0]; a = 90 + (12 * math.sin(k * 1.9) * math.exp(-k / 5) if k < 30 else 9 * (k % 2 * 2 - 1)); q, eye = needle(0, 1, a, 10); px = ink({p: v for p, v in q.items() if p[1] < 1})
        curl = {(round(eye[0] + 5 * u * 1.2 * math.cos(u * 4.5)), round(eye[1] + u * (1 - eye[1]) + math.sin(u * 9) * 1.2)): 's' for u in [i / 24 for i in range(25)]}
        sc.put(Cell({**curl, **px}, True), me.x + 19, me.y + 2, shadow=False, z=1); sc.flat(Cell({(x, y): 'g' for x in range(0, 6) for y in (0, 1)}, True), me.x + 19, me.y + 2)
    me.pin = [0]; c.each.append(stuck)
    c.each.append(lambda sc, t: sc.put(Cell(me.back_, True), me.x, me.y, shadow=False, z=-1) if me.back_ else None)
    return c.film(s(c, me), n=101)
# ---- the rope out of the sky
def rope(a, b, bow=0, tail=9, swing_=0, wide=1):     # laid hemp from the hand a up to b, bowed; its end hangs below the hand with a knot
    px = {}; d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
    def at(u): o = bow * math.sin(math.pi * u); return lerp(a[0], b[0], u) + nx * o, lerp(a[1], b[1], u) + ny * o
    n = round(d * 2)
    for i in range(n + 1): x, y = at(i / n); c = 's' if (i // 2) % 3 else 'u'; px[round(x), round(y)] = c; px[round(x) + 1, round(y)] = 'u' if c == 's' else 'w'
    for i in range(tail * 2): u = i / 2; x, y = a[0] + swing_ * (u / tail) ** 1.5 * tail * .5, a[1] + u; c = 's' if i // 2 % 3 else 'u'; px[round(x), round(y)] = c; px[round(x) + 1, round(y)] = 'u'
    x, y = a[0] + swing_ * tail * .5, a[1] + tail
    for u, v, c in ((-1, 0, 's'), (0, 0, 's'), (1, 0, 'u'), (2, 0, 'u'), (-1, 1, 's'), (0, 1, 'u'), (1, 1, 'u'), (2, 1, 'w'), (0, 2, 'u'), (1, 2, 'w')): px[round(x) + u, round(y) + v] = c
    return px
def _boarding(level):
    def s(c, me):
        me.man = None; me.rest = P(feet=((4, 0), (-4, 0))); me.rope = None
        def d(sc, t):
            if not me.rope: return
            (hx, hy), (bx, by), bow, sw, held = me.rope; sc.put(Cell({(x, y - me.y): v for (x, y), v in ink(rope((hx, hy), (bx, by), bow, 5, sw)).items() if y > -3}, True), 0, me.y, shadow=False, z=.7)
            if held: h = me.grip(); f = {(x, y): v for x, y, v in ((-1, -1, 'o'), (0, -1, 'o'), (-1, 0, 'o'), (0, 0, 'o'), (1, 0, 'u'), (-1, 1, 'u'), (0, 1, 'u'))}; sc.put(Cell(ink(f), True), me.x + h[0], me.y, lift=me.lift - h[1], shadow=False, z=.9)
            m = (by - hy) or 1; e = hx + (bx - hx) * .25; sc.flat(Cell({(x, y): 'g' for x in range(round(min(hx, e)) - 1, round(max(hx, e)) + 2) for y in (0, 1)}, True), 0, me.y + 1)
        c.each.append(d)
        def fly(dx, poses, lifts, pivot, ease_):
            x0, y = me.x, me.y; px_ = x0 + dx / 2 + pivot[0]; top = lambda: (px_, y - pivot[1]); sg = 1 if dx > 0 else -1; me.calm = False
            me.p = P(sink=2.5, near=(8, -15), feet=((4, 0), (-6, 0)), lean=-.05 * sg); h = (me.x + 13, y - 34); me.rope = (h, top(), 6 * sg, .5, False); yield
            me.p = P(near=(9, -18), feet=((3, 0), (-5, 0)), plait=1); me.lift = 1; hd = me.hand(); me.rope = ((me.x + hd[0], y + hd[1] - me.lift), top(), 3 * sg, .3, True); yield
            c.burst('turf', x0 - 4 * sg, y, 1, 5, 1.8, 180 if sg > 0 else 0, 80, lift=1.4, shape='leaf', glow=False, life=16); n = len(lifts); x0 = me.x
            for i in range(n):
                k = ease_((i + 1) / n); me.p = poses[min(len(poses) - 1, i * len(poses) // n)]; me.x = x0 + (dx - 4 * sg) * k; me.lift = lifts[i]; me.tilt = (.1, .2, .26, .24, .1)[min(4, i * 5 // n)] * (1 if sg > 0 else .7); me.pl = me.plv = -.8 * sg; hd = me.grip(); me.rope = ((me.x + hd[0], y + hd[1] - me.lift), top(), -3 * sg * math.sin(math.pi * k), -sg * (1 - k * 1.6), True)
                if me.lift < 6 and i % 2: c.burst('turf', me.x + 8 * sg, y + 1, 1, 3, 1.4, 180 if sg > 0 else 0, 60, lift=1.2, shape='leaf', glow=False, life=14)
                yield
            r = me.rope[0]; me.tilt = 0; G_ = ((7, 6), (15, 16), (22, 30), (27, 46), (30, 64)) if sg > 0 else ((-3, 9), (3, 20), (12, 33), (20, 48), (26, 66))
            def off():
                for i, (a, b) in enumerate(G_): me.rope = ((r[0] + a * sg, r[1] - b), (px_ + 3 * i * sg, y - pivot[1] - 10 * i), -4 * sg, .8 * sg, False); yield
                me.rope = None
            c.go(off())
            for i in range(2): me.p = P(sink=0, lean=-.12 * sg, near=(7, -14), far=(-8, -12), feet=((6, 0), (0, -1)), tail=6, plait=-2 * sg); me.x += 2 * sg; me.lift *= .45; yield
            me.lift = 0; c.jolt = max(c.jolt, 2); [c.burst('turf', me.x + q * 11, y, 1, 4, 1.8, 0 if q > 0 else 180, 90, lift=1.6, shape='leaf', glow=False, life=14, rest=2) for q in (-1, 1)]; [c.burst('dirt', me.x + q * 10, y, 1, 3, 1.6, 0 if q > 0 else 180, 60, lift=1.3, shape='chip', glow=False, life=12, rest=2) for q in (-1, 1)]
            L = P(sink=4.5, lean=.18 * sg, head=(0, 1), near=(8, -5), far=(-8, -7), feet=((7, 0), (-6, 0)), tail=3 if sg > 0 else 0); yield from me.play(Key(L, 1), Key(L, 2)); yield from me.play(Key(P(sink=1, near=(6, -15), feet=((5, 0), (-5, 0))), 3, how='both'), Key(P(sink=1.4, head=(0, 1), near=(6, -14), feet=((5, 0), (-5, 0))), 2)); me.phase = c.t + 4; yield from me.settle(4)
        yield from me.stand(8)
        F1 = [P(lean=-.2, near=(9, -18), feet=((7, -1), (0, -1)), tail=7), P(lean=-.4, near=(7, -19), far=(-9, -14), feet=((12, -3), (5, 0)), tail=16), P(lean=-.45, near=(6, -19), far=(-10, -15), feet=((13, -4), (7, -1)), tail=19), P(lean=-.45, near=(6, -19), far=(-10, -15), feet=((13, -5), (8, -1)), tail=17), P(lean=-.3, near=(7, -19), far=(-9, -13), feet=((11, -3), (4, -1)), tail=11)]
        yield from fly(60, F1, (5, 7, 7, 6, 5, 5, 6, 8, 11), (4, 105), lambda k: lerp(k, EASE['both'](k), .45))
        yield from me.stand(8)
        F2 = [P(lean=0, near=(9, -18), feet=((6, -1), (1, -1))), P(lean=-.2, near=(8, -18), far=(-9, -12), feet=((10, -1), (5, -3))), P(lean=-.3, near=(8, -18), far=(-10, -13), feet=((12, -2), (7, -4))), P(lean=-.3, near=(8, -18), far=(-9, -12), feet=((11, -2), (6, -4))), P(lean=-.1, near=(9, -18), feet=((6, -2), (0, -2)))]
        yield from fly(-60, F2, (5, 7, 7, 6, 5, 5, 6, 8, 10), (6, 170), lambda k: lerp(k, EASE['both'](k), .45))
        yield from me.stand(8)
    c = Stage(176, 100); me = Two(c, 56, 74, 'tricorn', level); return c.film(s(c, me), n=74)
# ---- the gate
def chain(pts):                                      # old iron: links flat and on edge in turn along pts, 3.6 px each
    way = [pts[0]]; left = 3.6
    for a, b in zip(pts, pts[1:]):
        d = math.hypot(b[0] - a[0], b[1] - a[1]); u = 0
        while d - u >= left: u += left; way.append((lerp(a[0], b[0], u / d), lerp(a[1], b[1], u / d))); left = 3.6
        left -= d - u
    under, top = {}, {}
    for i, (x, y) in enumerate(way):
        q, r = way[max(0, i - 1)], way[min(len(way) - 1, i + 1)]; a = math.degrees(math.atan2(r[1] - q[1], r[0] - q[0])); at = (round(x), round(y)); old = i % 7 == 3
        if i % 2 == 0: top.update(shape(lambda u, v: None if (u / 3.1) ** 2 + (v / 2) ** 2 > 1 else 'k' if abs(u) < 1.2 and abs(v) < .7 else ('s' if old else 'o') if v < .3 else 'u', a, (5, 3), at))
        else: under.update(shape(lambda u, v: 'w' if abs(u) <= 2.5 and abs(v) <= .8 else None, a, (5, 3), at))
    return ink({**under, **top})
def sagged(a, b, s, floor=52): return [(lerp(a[0], b[0], i / 12), min(floor + math.sin(i * 1.4) * 1.2, lerp(a[1], b[1], i / 12) + s * 4 * (i / 12) * (1 - i / 12))) for i in range(13)]
def lock(ang=0, open_=False):                        # a great padlock, rusted; 0, 0 the top of its shackle
    def fn(u, v):                                    # v along down
        if 6 <= v <= 16 and abs(u) <= 6 - (v > 15) - (v < 7):
            if abs(u) <= 1 and 9 <= v <= 13 and (v < 11 or abs(u) < 1): return 'k'
            return 'o' if v < 8 or u < -4 else 'w' if u > 3 or v > 14 else 'u'
        o = 2 if open_ else 0; r = math.hypot(u, min(0, v - 4 + o))
        if -1 + 0 <= v + o <= 6 and 2.4 <= r <= 4.4 and not (open_ and u > 0 and v > 1): return 'y' if u < 0 else 'b'
    return ink(shape(fn, ang, (18, 18)))
LT, RT, RM, LB, R0 = (66, 28), (110, 25), (110, 38), (66, 42), (123, 31); HANG = (146, 31)
def ring(x, y): return ink({(x + a, y + b): v for a, b, v in ((-1, -2, 'y'), (0, -2, 'y'), (1, -2, 'b'), (-2, -1, 'y'), (2, -1, 'b'), (-2, 0, 'y'), (2, 0, 'n'), (-2, 1, 'b'), (2, 1, 'n'), (-1, 2, 'b'), (0, 2, 'n'), (1, 2, 'n'))})
def _shot(level):
    c = Stage(176, 100); im = Image.open(f'{ROOT}/agent/workfiles/art/picks/world-wall-dunes.png').convert('RGB'); K = stage.RGB; g = c.sc.ground
    for x in range(176):
        if 68 <= x <= 108: continue
        g.paste(im.crop((x % 48, 68, x % 48 + 1, 96)), (x, 20))
        for y in range(48, 51): g.putpixel((x, y), K['k'] if y == 48 else K['g'])
    for y in range(0, 49):
        for x, v in ((67, 'k'), (68, 'k'), (69, 'g'), (70, 'g'), (71, 'g'), (72, 'g' if y % 3 else 'l'), (108, 'k'), (109, 'k')): g.putpixel((x, y), K[v])
    for x in range(132, 162):                        # the hollow in the wall behind the bars
        for y in range(24, 57): g.putpixel((x, y), K['n' if y > 48 or x > 158 else 'k'])
    me = Two(c, 88, 86, 'tricorn', level, ('idle', 0, 'up')); G = type('G', (), {})(); G.sag = [2, 2, 2]; G.shake = 0; G.end = 0; G.free = None; G.lock = [146, 52, 21, 0, False]; G.wipe = 0; G.heap = 0
    def draw(sc, t):                                 # G.end: how many rings the chain has run out of; G.free (length, angle) of what hangs from the next
        j = lambda i: math.sin(t * 2.6 + i * 2) * G.shake; Y = 49; at = lambda px: Cell({(x, y - Y): v for (x, y), v in px.items()}, True); P_ = [LB, RM, LT, RT, R0, HANG]; put = lambda px, z=0: sc.put(at(px), 0, Y, shadow=False, z=z)
        for i, sg in enumerate(G.sag):
            if i < 3 - G.end + (G.end == 1) or G.end == 0: put(chain(sagged(P_[i], P_[i + 1], sg + j(i))), .1 * i)
        if G.end == 0: put(chain([RT, R0])); put(chain([R0, (G.lock[0], G.lock[1] - G.lock[2])]), 1)
        if G.heap:                                   # what has run out lies across the way in coils
            pts = [(LB[0], LB[1]), (67, 50)] + [(68 + i * 1.7, 52 + 1.8 * math.sin(i * .62) + (0 if i < 13 else (i - 12) * .8)) for i in range(round(18 * G.heap))]; sc.flat(at(chain(pts)), 0, Y)
        if G.free: a, r, an = G.free; put(chain([(a[0] + math.cos(math.radians(an)) * r * i / 6, min(52, a[1] + math.sin(math.radians(an)) * r * i / 6)) for i in range(7)]), .4) if r > 3 else None
        for q in P_[:-1]: put(ring(*q), .6)
        x, y, up, a, op = G.lock; sc.put(Cell(lock(a, op), True), x, y, lift=up, shadow=up < 8, z=0)
        bars = {}
        for x in (130, 140, 152, 162):
            for y in range(28, 58): bars[x, y] = 'y'; bars[x + 1, y] = 'b'
        for x in range(129, 165):
            for y, v in ((27, 'y'), (28, 'b'), (56, 'b'), (57, 'n')): bars[x, y] = v
        sc.put(Cell({(x, y - 58): v for (x, y), v in ink(bars).items()}, True), 0, 58, shadow=False)
        if G.wipe: sc.over(Cell({(x, y): 'k' for y in range(100) for x in range(176) if (0 <= x + y * .3 < G.wipe * 210 if G.wipe > 0 else x + y * .3 > (1 + G.wipe) * 210)}, True), 0, 0)
    c.each.append(draw)
    def wiped(a, b, n):
        for i in range(n): G.wipe = lerp(a, b, (i + 1) / n); yield
        if b < 0: G.wipe = 0
    def walk_man(x, y, f, n, mv='move'):
        x0, y0 = me.x, me.y
        for i in range(n): me.man = (mv, i // 2 % 6, f); me.x, me.y = lerp(x0, x, (i + 1) / n), lerp(y0, y, (i + 1) / n); yield
    def still(m, n):
        me.man = m
        for _ in range(n): yield
    def rattle(a, n):
        for i in range(n): G.shake = a * (1 - (i + 1) / n); yield
    def s():
        yield from still(('idle', 0, 'up'), 3); yield from walk_man(88, 58, 'up', 11)
        yield from still(('held', 0, 'up'), 2); me.man = ('held', 2, 'up'); me.y = 53; c.go(rattle(3, 12)); c.burst('spark', 88, 50, 12, 5, 1.6, 90, 160, life=10); yield; yield
        for i in range(3): me.man = ('hurt', 0, 'up'); me.y += 1.6; yield
        yield from still(('idle', 0, 'up'), 2); yield from walk_man(117, 60, 'right', 9); yield from still(('idle', 0, 'right'), 3); yield from still(('held', 0, 'right'), 2); me.x += 2; yield from still(('held', 2, 'right'), 4); me.x -= 2; yield from still(('hurt', 0, 'right'), 4); c.go(after(4, wiped(0, 1, 4))); yield from walk_man(82, 66, 'left', 9)
        me.man = None; me.view = 'right'; me.x, me.y = 16, 54; c.go(wiped(-1, -.001, 4)); yield from me.go(16, 2.2); yield from me.stand(3)
        gun = lambda at, a: moves.pistol(at, a); me.ang2 = 60; yield from me.play(Key(P(sink=1, lean=.08, near=(6, -7), far=(3, -6), feet=((5, 0), (-5, 0))), 3)); me.offhand = gun; me.guns = 0
        yield from me.play(Key(P(sink=1, near=(-7, -8), far=(8, -15), feet=((5, 0), (-5, 0))), 4, ang2=-40), Key(moves.AIM, 3, ang2=0), Key(moves.AIM, 5, ang2=0)); h = me.hand(1); c.muzzle(me.x + h[0] + 8, me.y, -h[1] + 1, size=.8); c.jolt = 3; yield
        c.go(hit()); yield from me.play(Key(moves.RECOIL, 2, ang2=-50), Key(moves.RECOIL, 4, ang2=-55), Key(moves.AIM, 6, ang2=-20, how='both')); yield from me.play(Key(P(sink=1, near=(-7, -8), far=(7, -13), feet=((5, 0), (-5, 0))), 6, ang2=-70)); c.puff(me.x + 9, me.y, 22, 4, 'Wyyb', 12, vx=1.2)
        yield from me.play(Key(me.rest, 5)); me.offhand = None; me.guns = None
        me.solid = False; yield from me.go(56, 3); me.view = 'up'
        for i in range(17): me.p = P(feet=((0, -2 if i // 3 % 2 else 1), (0, 1 if i // 3 % 2 else -2)), sink=i // 3 % 2); me.y -= 3.2; c.go(wiped(0, 1, 4)) if i == 13 else None; yield
    def hit():
        yield; L = G.lock; c.burst('spark', 143, 52, 14, 14, 3, 180, 150, lift=1.6); c.burst('splinter', 146, 52, 12, 5, 1.8, 90, 200, lift=2, shape='chip'); c.go(rattle(3, 14)); L[4] = True
        for a in (-40, -52, -30, 10, 30, 18, -8, -16, -6, 4, 8, 6): L[3] = a; yield
        v = 0
        for i in range(8): v += .7; L[2] = max(5, L[2] - v); L[3] = lerp(6, 262, (i + 1) / 8); L[0] = 146 + math.sin(math.radians(L[3])) * 9 * min(1, i / 3); yield
        c.thud(146, 53, .6)
        for r in (1, 2, 3):
            q = [R0, RT, LT, RM]; G.end = r; a = q[r]; f = 0 if a[0] < 80 else 180
            for i in range(5): G.free = (a, (24 if r == 1 else 46) * (1 - (i / 5) ** 1.6), lerp(f, 90, EASE['into'](min(1, (i + 1) / 4)))); G.heap = (r - 1 + (i + 1) / 5) / 3; [G.sag.__setitem__(j, G.sag[j] + 1.1) for j in range(3 - r)]; c.burst('spark', a[0], 50, 50 - a[1], 1, 1.4, f, 90, life=8); yield
            c.jolt = max(c.jolt, 1); c.dust(80 + 8 * (3 - r), 52, 4, 1)
            G.free = None
    return c.film(s(), n=139)
SCENES = dict(sewn_whole=_sewn, boarding=_boarding, one_shot=_shot); LEVELS = {n: (2,) for n in SCENES}
