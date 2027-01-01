# zombie.py: the zombie as a puppet of his own picked px (bodies/sets.py b): at rest and in his picked walk he is the pick px for px; posed, trunk, head, arms, legs,
# the sword in his back and the chains' ends move by themselves, and every part can come off. px are {(x, y): letter} round his feet: x ahead, y down (up is
# negative), facing right; left mirrors right. 22 px high: hips -4, shoulders -9, neck -11, crown -21
import copy, functools, math, os, sys
sys.dont_write_bytecode = True
MINE = os.path.dirname(os.path.abspath(__file__)); BODIES = os.path.join(MINE, 'bodies')
sys.path[:0] = [MINE, os.path.join(MINE, '..', 'mobs', 'fights'), BODIES, os.path.join(MINE, '..', 'bodies-tools')]
import sets, chain as C, glyph
from show import *
CX, FEET = 32, 46
ORDER = dict(down=('sword', 'legs', 'trunk', 'near', 'far', 'ring'), right=('sword', 'legs', 'trunk', 'near', 'ring'))
SKIN = dict(sleeve='uww', far='www', hand='ep')
def lerp(a, b, k): return a + (b - a) * k
def moved(px, dx, dy): dx, dy = round(dx), round(dy); return {(x + dx, y + dy): c for (x, y), c in px.items()} if dx or dy else dict(px)
def turned(px, at, deg):                            # whole px, nearest, round a px of his frame
    if not px or abs(deg) < 1: return dict(px)
    a = math.radians(deg); u, v = math.cos(a), math.sin(a); ax, ay = math.floor(at[0] + .5), math.floor(at[1] + .5); R = math.ceil(max(math.hypot(x - ax, y - ay) for x, y in px)) + 1; out = {}
    for X in range(-R, R + 1):
        for Y in range(-R, R + 1):
            c = px.get((math.floor(X * u + Y * v + ax + .5), math.floor(-X * v + Y * u + ay + .5)))
            if c: out[X + ax, Y + ay] = c
    return out
@functools.lru_cache(maxsize=None)
def layers(level, f, walk):                         # level 2 and 3 wear the thorn (thorn.py), standing and walking
    L = plain(level, f, walk)
    if level == 1: return L
    import thorn
    if walk: return thorn.walk(level, layers(level, f, False), plain(level, f, False), L)
    return thorn.cut(level, f, L, sets.r6sets.BR)
@functools.lru_cache(maxsize=None)
def plain(level, f, walk):
    """[(role, sides that get ink, [px of each of 8 frames])], low to high; the up view comes from bodies/up.py when it is there, else from the front"""
    if f == 'up': return up_layers(level, walk)
    F = sets.make('b', f, level, False, walk); out = []
    for n, (p, mv, sides, *per) in enumerate(F.l):
        role = ORDER[f][n] if n < len(ORDER[f]) else 'head' if n == len(F.l) - 1 else 'cuff' if sides == 'lr' else 'tip' if sides else 'wound'; fr = []
        for i in range(8):
            g = {(x - CX, y - FEET): c for (x, y), c in (per[0][i] if per else {}).items()}
            for y in range(48) if p else ():
                for x in range(64):
                    c = p.get(mv(i, x, y))
                    if c: g[x - CX, y - FEET] = c
            fr.append(g)
        out.append((role, sides, fr))
    return out
def up_layers(level, walk):                         # from behind: the front's build, his own back of the head, the sword stands out of him toward the view
    out = []; hood = [r.strip() for r in open(os.path.join(MINE, '..', 'player', 'head_up.txt')) if r[0] != '#']
    for role, sides, fr in plain(level, 'down', walk):
        if role in ('tip', 'wound'): continue
        flip = [{(-1 - x, y): c for (x, y), c in g.items()} for g in fr]
        if role == 'trunk': flip = [{q: ('w' if c in 'rk' and q[1] > -10 else 'r' if c in 'rk' else c) for q, c in g.items()} for g in flip]
        if role == 'head':
            flip = []
            for g in fr:
                top = min(y for _, y in g); flip.append({(x - 8, y + top): c for y, r in enumerate(hood) for x, c in enumerate(r) if c != '.'})
        out.append((role, sides, flip))
    sword = [q for q in out if q[0] == 'sword']; rest = [q for q in out if q[0] not in ('sword', 'head')]; head = [q for q in out if q[0] == 'head']; return rest + head + sword
def line(px, a, b, w, tones):                       # w px wide, tones across from the lit upper left to the dark side
    d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; n = max(1, round(d * 2)); ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
    if uy + ux * .6 < 0: ux, uy = -ux, -uy
    for j, c in enumerate(tones):
        o = (j + .5) * w / len(tones) - w / 2
        for i in range(n + 1): k = i / n; px[math.floor(a[0] + (b[0] - a[0]) * k + ux * o + .5), math.floor(a[1] + (b[1] - a[1]) * k + uy * o + .5)] = c
def curve(pts, n=None):                             # a smooth way through the points (catmull rom), a place every half px
    Q = [pts[0], *pts, pts[-1]]; out = []
    for a, b, c, d in zip(Q, Q[1:], Q[2:], Q[3:]):
        m = n or max(2, round(math.dist(b, c) * 2))
        for i in range(m): t = i / m; out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out + [tuple(pts[-1])]
def joint(a, b, u, l, turn):
    dx, dy = b[0] - a[0], b[1] - a[1]; d = max(abs(u - l) + .1, min(math.hypot(dx, dy) or .1, u + l - .1)); k = (u * u - l * l + d * d) / (2 * d); h = math.sqrt(max(0, u * u - k * k)); L = math.hypot(dx, dy) or .1
    return a[0] + dx / L * k - dy / L * h * turn, a[1] + dy / L * k + dx / L * h * turn
def reach(a, b, far): d = math.hypot(b[0] - a[0], b[1] - a[1]); return b if d <= far else (a[0] + (b[0] - a[0]) * far / d, a[1] + (b[1] - a[1]) * far / d)
class Pose:
    """sink px the trunk goes down (4 at most: his legs are short); lean px of shift a px of height (facing right and left); head (dx, dy) past the trunk, tilt degrees it hangs
    forward (seen from 14 on, below it his px stay whole); near, far: (x, y) of the hands or None (as picked, hanging); elbow 1 or -1; feet ((x, y) near, (x, y) far) or None; fall: the whole of him turned
    round his feet, degrees, + forward (90 lies on his face); sword: (dx, dy, degrees) of the sword in his back, off its place; hide: roles left out (sword, tip, trunk,
    near, far, ring, legs, cuff, wound, head); pitch: seen from the front or behind, degrees he leans the way he looks, - back; from LIES on he lies on his face; seen: down or up, the view it is told for, else from the side; off: {role: (dx, dy, degrees)} parts that left their place; i the breath's frame; walk: a frame 0..5 of the picked walk or None"""
    def __init__(s, sink=0, lean=0, head=(0, 0), tilt=0, near=None, far=None, elbow=1, feet=None, fall=0, sword=(0, 0, 0), hide=(), off=None, i=0, walk=None, pitch=0):
        s.seen = ''; s.pitch = pitch; s.sink, s.lean, s.head, s.tilt, s.near, s.far, s.elbow, s.feet, s.fall, s.sword, s.hide, s.off, s.i, s.walk = sink, lean, head, tilt, near, far, elbow, feet, fall, sword, hide, off or {}, i, walk
    def mix(s, o, k):
        m = lambda a, b: a + (b - a) * k; many = lambda a, b: tuple(m(p, q) for p, q in zip(a, b)); hand = lambda a, b, w: many(a or w, b or w) if (a or b) and 0 < k < 1 else (b if k >= .5 else a); Z = (0, 0, 0); v = s.seen or o.seen; hangs = (((-6, -3), (6, -3)) if v == 'down' else ((6, -3), (-6, -3))) if v else ((0, -2), (2, -3))
        ft = None if not s.feet and not o.feet or (k >= 1 and not o.feet) else tuple(many(p, q) for p, q in zip(s.feet or LEGS_AT, o.feet or LEGS_AT))
        q = Pose(m(s.sink, o.sink), m(s.lean, o.lean), many(s.head, o.head), m(s.tilt, o.tilt), hand(s.near, o.near, hangs[0]), hand(s.far, o.far, hangs[1]), o.elbow if k >= .5 else s.elbow, ft, m(s.fall, o.fall),
            many(s.sword, o.sword), o.hide if k >= .5 else s.hide, {n: many(s.off.get(n, Z), o.off.get(n, Z)) for n in {*s.off, *o.off}}, o.i, o.walk if k >= .5 else s.walk, m(s.pitch, o.pitch)); q.seen = v; return q
LEGS_AT = ((-1, 0), (2, 0))
SHOULDER = dict(right=((-1, -9), (1, -9)), down=((-5, -9), (4, -9)), up=((4, -9), (-5, -9)))
ARM = 11                                            # as far as a hand reaches from its shoulder
MID = dict(sword=(-4, -8), trunk=(-1, -6), near=(-1, -5), far=(2, -5), ring=(-1, -5), legs=(0, -2), cuff=(1, -1), wound=(-3, -8), tip=(4, -5), head=(0, -15))
def shoulder(p, f, which): x, y = SHOULDER[f][which]; k = p.lean if f == 'right' else 0; return x - (y + 4) * k, y + round(p.sink) + (round(tipped(5, f, p.pitch)) if p.pitch and f != 'right' else 0)
def arm(f, hand, which, p):
    """a posed arm: px, the hand's place, the place the iron ring sits at"""
    sh = shoulder(p, f, which); hand = reach(sh, hand, ARM); el = joint(sh, hand, 5.4, 6.2, p.elbow if f == 'right' else (1 if (hand[0] - sh[0] > 0) != (which == 0) else -1)); px = {}; T = SKIN['far'] if which and f == 'right' else SKIN['sleeve']
    line(px, sh, el, 2.8, T); d = math.dist(el, hand) or 1; ux, uy = (hand[0] - el[0]) / d, (hand[1] - el[1]) / d; w = (hand[0] - ux * 3, hand[1] - uy * 3); line(px, el, w, 2.4, T[:2])
    line(px, (hand[0] - ux * 2, hand[1] - uy * 2), (hand[0] + ux, hand[1] + uy), 2.2, 'ep' if not (which and f == 'right') else 'pp'); px[math.floor(hand[0] + ux * 2 + .5), math.floor(hand[1] + uy * 2 + .5)] = 'p'
    return px, (math.floor(hand[0] + .5), math.floor(hand[1] + .5)), (hand[0] - ux * 3.4, hand[1] - uy * 3.4)
def iron(at, el=None): x, y = round(at[0]), round(at[1]); return {(x - 1, y): 'W', (x, y): 'y', (x + 1, y): 'b', (x - 1, y + 1): 'y', (x, y + 1): 'b', (x + 1, y + 1): 'n'}
def bark_(px, level):
    import thorn; return thorn.bark(px, level)
def legs(f, p):
    out = []; s = round(p.sink); k = p.lean if f == 'right' else 0
    for n, (x, y) in list(enumerate(p.feet))[::-1]:
        px = {}; hip = ((-1 if f == 'right' else -2) + 3 * n, -4 + min(2, s)); tones = 'nn' if f != 'right' or not n else 'kn'; line(px, hip, (x, y - 1), 2.6, 'nn'); 
        for q in range(-1, 3 if f == 'right' else 2): px[round(x) + q, round(y)] = 'w' if n else 'u'
        out.append(px)
    return out
def ringed(g, own, sides):                          # own laid on g with its ink on those sides
    for (x, y) in own:
        for a in sides:
            dx, dy = SIDES[a]
            if (x + dx, y + dy) not in own: g[x + dx, y + dy] = 'k'
    g.update(own)
SIDES = dict(l=(-1, 0), r=(1, 0), u=(0, -1), d=(0, 1))
LIES = 50
def tipped(h, f, deg):                               # px down the screen that a px h above his hips goes when he leans deg the way he looks: the view is from above, so ahead is down or up
    a = math.radians(deg); return h - h * math.cos(a) + (1 if f == 'down' else -1) * .75 * h * math.sin(a)
def leant(px, f, s, deg):                            # his trunk's rows pushed together (toward the view) or drawn out (away from it)
    base = -4 + s; k = 1 - tipped(1, f, deg); k = math.copysign(max(.6 if deg >= LIES else .3, min(.95 if deg >= LIES else 1.25, abs(k))), k); top = min([y for _, y in px] or [base]); out = {q: c for q, c in px.items() if q[1] >= base}; rows = {}
    for (x, y), c in px.items(): rows.setdefault(y, []).append((x, c))
    for n in range(1, round((base - top) * abs(k)) + 1):
        for x, c in rows.get(base - max(1, round(n / abs(k))), ()): out[x, base - n if k > 0 else base + n - 1] = c
    return out
def flatter(px, n):                                  # n rows out of his head's middle: it lies, and is seen from above
    ys = [y for _, y in px]; a = (min(ys) + max(ys)) // 2 if ys else 0; return {(x, y + (n if y < a else 0)): c for (x, y), c in px.items() if not a <= y < a + n}
def bowed(px, n):                                    # his head bent n px toward the view: the face goes down under it, the hair follows from the crown
    if n <= 0 or not px: return px
    top, low = min(y for _, y in px), max(y for _, y in px); out = {}
    for (x, y), c in px.items():
        a = y - n if y - top > 3 + n else top + 1 + (y - top) // 2 % 2 if y - top > 3 else y; out[x, y] = px.get((x, a), c)
    return {q: c for q, c in out.items() if q[1] <= low}
def lying(level, i):                                 # on his face, his head to the view: his back, shoulders down the screen, over it the back of his head
    out = []
    for role, sides, fr in layers(level, 'up', False):
        g = {(-1 - x, y): c for (x, y), c in fr[i].items()}
        if role in ('trunk', 'head') and g: a, b = min(y for _, y in g), max(y for _, y in g); g = {(x, a + b - y): c for (x, y), c in g.items()}
        if role in ('trunk', 'head', 'legs'): out.append((role, sides, g))
    back = next(fr[i] for role, _, fr in layers(level, 'down', False) if role == 'sword'); return sorted(out, key=lambda q: ('legs', 'trunk', 'head').index(q[0])), back
def cell(level, f, p, held=None, off=None, under=None, over=None):
    """the whole of him, facing right, down or up. held(hand), off(hand): px of what the near and the far hand hold; under, over: px laid behind and before him, not inked here"""
    i = (p.walk % 6 if p.walk is not None else p.i % 8); s = round(p.sink); k = p.lean if f == 'right' else 0; g = {}; neck = round(6 * k); posed = {}
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if hand is None or ('far' if which else 'near') in p.hide: continue
        px, at, w = arm(f, hand, which, p); posed['far' if which else 'near'] = (px, thing(at) if thing else {}, at, w)
    if level > 1 and 'bush' not in p.hide: import thorn; bush = thorn.bush(level, f, getattr(p, 't', 0), getattr(p, 'bloom', 0))
    else: bush = {}
    deg = p.pitch if f != 'right' else 0; flat = f == 'down' and deg >= LIES
    if deg and bush: bush = moved(bush, 0, tipped(5, f, deg))
    lean = lambda px: {(x + round(-(y + 4 - s) * k) if y < -4 + s else x, y): c for (x, y), c in px.items()} if abs(k) > .01 else px
    def limb(n):
        px, th, at, w = posed[n]; g.update(th); ringed(g, px, 'lrud')
        if n == 'near' and 'ring' not in p.hide and f != 'up' or n == 'far' and f == 'up' and 'ring' not in p.hide: ringed(g, iron(w), 'lrud')
    if f != 'up' and not flat: g.update(lean(moved(bush, 0, s)))
    behind = [n for n in posed if f == 'down' and 0 < deg < LIES and posed[n][2][1] <= shoulder(p, f, n == 'far')[1]]; [limb(n) for n in behind]; crest = []
    if f == 'up': [limb(n) for n in posed]
    elif 'far' in posed and f == 'right': limb('far')
    if flat:
        L, hilt = lying(level, i); G = {role: (sides, px) for role, sides, px in L}
        for q in () if 'legs' in p.hide else legs(f, p) if p.feet else ([G['legs'][1]] if 'legs' in G else []): ringed(g, bark_(q, level), 'lrud')
        back = leant({(x, y + s): c for (x, y), c in G['trunk'][1].items() if y <= -4}, 'down', s, deg); low = max([y for _, y in back] or [0]); 'trunk' in p.hide or ringed(g, back, 'lrud'); g.update(moved(bush, 0, s)); sw = moved(hilt, 0, s + tipped(4, f, deg)); sw = moved(turned(sw, (3, -6 + s), p.sword[2]), p.sword[0], p.sword[1]); 'sword' in p.hide or ringed(g, sw, 'lrud')
        head = G['head'][1]; top = min(y for _, y in head); 'head' in p.hide or ringed(g, moved(head, p.head[0], low - 2 - top + p.head[1]), 'lrud')
    for role, sides, fr in layers(level, f, p.walk is not None) if not flat else ():
        if role in p.hide or role in posed or role == 'ring' and 'near' in posed: continue
        if role == 'legs' and p.feet: [ringed(g, bark_(q, level), 'lrud') for q in legs(f, p)]; continue
        px = fr[i]
        if role in ('legs', 'cuff'): px = moved(px, 0, 0) if role == 'cuff' else {(x, y): c for (x, y), c in px.items() if y >= -4 + s or s <= 0}
        elif role == 'head':
            px = moved(px, neck + p.head[0], s + p.head[1])
            if deg and f == 'down': px = moved(bowed(px, round(deg / 13)), 0, tipped(7, f, deg) + .5 * tipped(5, f, deg))
            elif deg: px = moved(flatter(px, 2) if deg >= LIES else px, 0, crest[1] - crest[0])
            if abs(p.tilt) >= 14: px = turned(px, (neck + p.head[0], -11 + s + p.head[1]), p.tilt)
        elif role in ('sword', 'tip', 'wound'):
            if deg > 30 and role != 'sword': continue
            px = moved(px, round(4 * k), s + (tipped(4, f, deg) if deg else 0))
            if role == 'sword' and p.sword != (0, 0, 0): px = moved(turned(px, (-3 + round(4 * k), -8 + s), p.sword[2]), p.sword[0], p.sword[1])
        elif deg and role == 'trunk': was = moved(px, 0, s); px = leant(was, f, s, deg); crest = [min(y for _, y in q) for q in (was, px)]
        elif deg: px = moved(px, 0, s + tipped(3, f, deg))
        else: px = lean(moved(px, 0, s))
        o = p.off.get(role)
        if o: px = moved(turned(px, MID[role], o[2]), o[0], o[1])
        if role == 'head' and f == 'right' and 'near' in posed: limb('near')
        ringed(g, px, sides)
    if f == 'right' and 'near' in posed and 'head' in p.hide: limb('near')
    if f == 'down': [limb(n) for n in posed if n not in behind]
    if f == 'up': g.update(moved(bush, 0, s))
    for (x, y), c in list(g.items()):
        if c != 'k':
            for dx, dy in SIDES.values(): g.setdefault((x + dx, y + dy), 'k')
    xs = [q[0] for q in g] or [0]; ys = [q[1] for q in g] or [0]
    for y in range(min(ys), max(ys) + 1):
        for x in range(min(xs), max(xs) + 1):
            if (x, y) not in g and all((x + a, y + b) in g for a, b in SIDES.values()): g[x, y] = 'k'
    if abs(p.fall) > 1: g = turned(g, (0, -3), p.fall); p.down_ = min(0, 1 - max(y for _, y in g)) if getattr(p, 'keep', None) is None else p.keep; g = moved(g, 0, p.down_)
    return Cell({**(under or {}), **g, **(over or {})}, True)
def faced(p, d):                                     # a pose told from the side, seen from the front (d 1) or behind (-1)
    if p.seen: return p
    q = copy.copy(p); q.seen = 'down' if d > 0 else 'up'; q.pitch = math.degrees(math.atan(p.lean)) * .8 + p.tilt * .25; q.lean = q.tilt = q.fall = 0; q.head = (0, p.head[1] * .5); q.sword = (0, p.sword[1], p.sword[2])
    side = lambda h, m: h and (m * (7 + .15 * abs(h[0])), h[1] + d * h[0] * .35)
    q.near, q.far = side(p.near, -d), side(p.far, d); q.feet = p.feet and tuple((m * 3, y + d * x * .3) for (x, y), m in zip(p.feet, (-1, 1))); return q
BODY = ('trunk', 'legs', 'head', 'near', 'far', 'ring', 'cuff', 'wound')
def parts(level, f, p):
    """him in the layers the game lays, low to high: thorn behind, steel behind, himself, steel before, thorn before. the steel is the sword in his back at rest (its tip at his chest;
    from behind and on his face the whole of it), so that its level may be another than his; on his face the thorn stays his own px"""
    flat = f == 'down' and p.pitch >= LIES; q = copy.copy(p); q.keep = None; cell(level, f, q); keep = getattr(q, 'down_', None) if abs(p.fall) > 1 else None      # he lies on the grass by all of him
    def only(*hide, bare=False): q = copy.copy(p); q.keep = keep; q.hide = (*p.hide, *hide); q.near, q.far = (None, None) if bare else (p.near, p.far); return cell(level, f, q).px
    him = only('sword', 'tip', *(() if flat else ('bush',))); thorn = {} if flat else only(*BODY, 'sword', 'tip', bare=True); a, b = only(*BODY, 'bush', 'tip', bare=True), only(*BODY, 'bush', 'sword', bare=True)
    if f != 'up': head = only(*(n for n in BODY if n != 'head'), 'bush', 'sword', 'tip', bare=True); a, b = ({q_: c for q_, c in px.items() if q_ not in head} if px is b or flat else px for px in (a, b))
    return ({}, {}, him, {**b, **a}, thorn) if f == 'up' or flat else (thorn, a, him, b, {})
def ring_at(level, f, p):                           # where the wrist's chain hangs from, px of his frame
    if p.near is not None: return arm(f, p.near, 0, p)[2]
    x, y, z = sets.HANG['down' if f == 'up' else f, 'wrist']; x = -x if f == 'up' else x; return x - (z - 4) * 0 + (5 * p.lean if f == 'right' else 0), -z + round(p.sink)
def ankle_at(level, f, p):
    x, y, z = sets.HANG['down' if f == 'up' else f, 'ankle']; x = -x if f == 'up' else x
    if p.feet: return p.feet[1][0], p.feet[1][1] - z
    return x, -z
if __name__ == '__main__':                          # at rest and in the picked walk he is the pick
    from PIL import Image; bad = 0
    for f in ('down', 'right'):
        for l in (1,):                              # 2 and 3 wear the thorn: thorn.py checks them
            im = [r for r in sets.make('b', f, l, False).frames()]
            for i in range(8):
                want = {(x - CX, y - FEET): c for y, r in enumerate(im[i]) for x, c in enumerate(r) if c != '.'}; got = {a: c for a, c in cell(l, f, Pose(i=i)).px.items() if a[1] <= 1}; n = [a for a in set(want) | set(got) if want.get(a) != got.get(a)]; bad += len(n)
                if n and i == 0: print(f, l, len(n), sorted(n)[:6])
    print('px off the picked body:', bad)
