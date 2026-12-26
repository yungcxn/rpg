# man.py: the fighter as a puppet of his own picked px (bodies/parts/c<level>): at rest he is the pick px for px. posed, every limb
# has two bones: fists, elbows, knees and feet go anywhere, the whole man can lean, turn (view) and roll (falls, flips, handstands).
# px are {(x, y): letter} round his feet: x ahead, y down (up is negative), facing right; scene.py mirrors him.
import functools, math, os, sys
sys.dont_write_bytecode = True
MINE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(MINE, *['..'] * 4))
sys.path[:0] = [os.path.join(MINE, '..', 'mobs', 'fights'), os.path.join(MINE, '..', 'bodies-tools')]
import parts as partlib
from show import *
CX, FEET = 32, 46
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
HIP = (-1, -6); PIVOT = (-1, -9)                     # the roll turns him round his belt
SHOULDER = ((-3, -9), (3, -9)); THIGH = ((-3, -5), (2, -5))
ARM, LEG = 16, 17                                   # how far a fist and a kicking foot reach from their joint
KNOT = (-9, -19)
def rows(x0, y0, text): return {(x0 + x - CX, y0 + y - FEET): c for y, r in enumerate(text) for x, c in enumerate(r) if c != '.'}
def move(px, dx, dy): dx, dy = round(dx), round(dy); return {(x + dx, y + dy): c for (x, y), c in px.items()}
def turn(p, deg, at=PIVOT):
    a = math.radians(deg); x, y = p[0] - at[0], p[1] - at[1]; return at[0] + x * math.cos(a) - y * math.sin(a), at[1] + x * math.sin(a) + y * math.cos(a)
def roll(px, deg):                                  # nearest px, from the target back; quarter turns are exact
    if not deg or not px: return dict(px)
    q = [turn(p, deg) for p in px]; out = {}
    for x in range(math.floor(min(a for a, _ in q)) - 1, math.ceil(max(a for a, _ in q)) + 2):
        for y in range(math.floor(min(b for _, b in q)) - 1, math.ceil(max(b for _, b in q)) + 2):
            u, v = turn((x, y), -deg); c = px.get((math.floor(u + .5), math.floor(v + .5)))
            if c: out[x, y] = c
    return out
@functools.lru_cache(maxsize=None)
def picked(level, f): P, beats, _ = partlib.read(f'{MINE}/bodies/parts/c{level}_{f}.txt'); return P, beats
@functools.lru_cache(maxsize=None)
def pick(level, f): return [{(x - CX, y - FEET): c for y, r in enumerate(g) for x, c in enumerate(r) if c != '.'} for g in _pick(level, f)]
def _pick(level, f):                                # the strip as the user picked it
    from PIL import Image
    im = Image.open(f'{MINE}/../picks/fighter-body-{f}-{level}.png').convert('RGBA'); p = im.load()
    return [[''.join(stage.BACK[p[i * 64 + x, y][:3]] if p[i * 64 + x, y][3] else '.' for x in range(64)) for y in range(48)] for i in range(8)]
def part(level, f, name, i=0):
    P, beats = picked(level, f)
    if name not in P: return {}
    q = P[name]; dx, dy = partlib.shift(P, beats, name, i); return move(rows(q['x'], q['y'], [''.join('s' if c == '1' else c for c in r) for r in q['rows'] + [q['rows'][-1]] * q['cover']]), dx, dy)
def joint(a, b, u, l, bend):                        # the elbow or knee between a and b
    dx, dy = b[0] - a[0], b[1] - a[1]; L = math.hypot(dx, dy) or .1; d = max(abs(u - l) + .1, min(L, u + l - .1)); k = (u * u - l * l + d * d) / (2 * d); h = math.sqrt(max(0, u * u - k * k))
    return a[0] + dx / L * k - dy / L * h * bend, a[1] + dy / L * k + dx / L * h * bend
def reach(a, b, far): d = math.hypot(b[0] - a[0], b[1] - a[1]); return b if d <= far else (a[0] + (b[0] - a[0]) * far / d, a[1] + (b[1] - a[1]) * far / d)
def bone(px, a, b, w0, w1, tones):                  # a limb from a to b, w0 px wide at a, w1 at b; tones from the lit side (upper left) to the dark
    n = max(1, round(math.hypot(b[0] - a[0], b[1] - a[1]) * 2)); d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
    if uy + ux * .6 < 0: ux, uy = -ux, -uy
    for i in range(n + 1):
        k = i / n; w = w0 + (w1 - w0) * k
        for j in range(round(w * 2) + 1):
            o = j / 2 - w / 2 + .01
            if o > w / 2 - .4: continue
            px[math.floor(a[0] + (b[0] - a[0]) * k + ux * (o + .4) + .5), math.floor(a[1] + (b[1] - a[1]) * k + uy * (o + .4) + .5)] = tones[min(len(tones) - 1, int((o + w / 2) / w * len(tones)))]
def stamp(text, at, ang, px=None):                  # a small drawing (rows, its middle at at), turned to ang: 0 points ahead
    R = text.split(); h, w = len(R), max(map(len, R)); out = {} if px is None else px; a = math.radians(ang); r = max(h, w)
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            u, v = math.floor(x * math.cos(a) + y * math.sin(a) + w / 2 + .01), math.floor(-x * math.sin(a) + y * math.cos(a) + h / 2 + .01)
            if 0 <= v < h and 0 <= u < len(R[v]) and R[v][u] != '.': out[math.floor(at[0] + .5) + x, math.floor(at[1] + .5) + y] = R[v][u]
    return out
HANDS = dict(fist=('.ooo.\nosooo\nsooou\noouuu\n.uuu.', '.uuu.\nuouuu\nouuuu\nuuuuw\n.uww.'), palm=('.oo\n.so\noso\noou\n.ou\n.uu', '.uu\n.ou\nuou\nuuu\n.uw\n.uw'),
    point=('.oo...\nsoooos\noouu..\n.u....', '.uu...\nouuuuo\nuuww..\n.w....'), claw=('.oos\nsok.\nooos\nouk.\n.uoo', '.uuo\nouk.\nuuuo\nuwk.\n.wuu'), hook=('.ooo.\nsoooo\noouko\n.uu..', '.uuu.\nouuuu\nuuwkw\n.ww..'))
class Gear:
    """what a weapon puts on him. tones: strings lit to dark for (near, far); None: his own. hand, foot: px laid on that fist or foot
    (at the place, ang of the limb, which 0 near 1 far); on(man) more px over all, under(man) behind all, both as {(x, y): letter}"""
    sleeve = fore = thigh = shin = None; fistless = (False, False)
    def hand(s, at, ang, which, man): return {}
    def foot(s, at, ang, which, man): return {}
    def knee(s, at, ang, which, man): return {}
    def on(s, man): return {}
    def under(s, man): return {}
class Pose:
    """sink px down (negative up), lean k a px of height (forward +), roll degrees of the whole man round his belt (clockwise, + falls
    forward), view the side of trunk and head: right, down (he looks at us), left (away from his way), up (his back). near, far (x, y)
    of the fists or None (as picked), feet ((x, y) near, (x, y) far) or None, all as he stands, before the roll; head (dx, dy);
    hands the two shapes; elbow, knee which way they bend (1 or -1 each); front which of near arm, far arm, near leg, far leg lie over
    the trunk (None: by the view)"""
    F = ('sink', 'lean', 'roll', 'head', 'near', 'far', 'feet')
    def __init__(s, sink=0, lean=0, roll=0, view='right', near=None, far=None, feet=None, head=(0, 0), hands=('fist', 'fist'), elbow=(1, 1), knee=(-1, -1), front=None, i=0):
        s.sink, s.lean, s.roll, s.view, s.near, s.far, s.feet, s.head, s.elbow, s.knee, s.front, s.i = sink, lean, roll, view, near, far, feet, head, elbow, knee, front, i
        s.hands = (hands, hands) if isinstance(hands, str) else hands
    def but(s, **k): q = Pose(**{**s.__dict__, **k}); return q
    def mix(s, o, k):
        m = lambda a, b: a + (b - a) * k; two = lambda a, b: (m(a[0], b[0]), m(a[1], b[1])); w = o if k >= .5 else s
        A = [two(p or REST_HAND[n], q or REST_HAND[n]) if (p or q) and not (k >= 1 and q is None) else None for n, (p, q) in enumerate(((s.near, o.near), (s.far, o.far)))]
        f0, f1 = s.feet or REST_FEET, o.feet or REST_FEET; ft = None if (s.feet is None and o.feet is None) or (k >= 1 and o.feet is None) else (two(f0[0], f1[0]), two(f0[1], f1[1]))
        return Pose(m(s.sink, o.sink), m(s.lean, o.lean), m(s.roll, o.roll), w.view, A[0], A[1], ft, two(s.head, o.head), w.hands, w.elbow, w.knee, w.front, w.i)
REST_HAND = ((-15, -6), (12, -8)); REST_FEET = ((-7, 0), (4, 0))
FRONT = dict(right=(1, 0, 1, 0), down=(1, 1, 1, 1), left=(0, 1, 0, 1), up=(0, 0, 0, 0))
TORSO = ('neck', 'trunk', 'collar', 'hip', 'hipL', 'hipR'); HEAD = ('head', 'cap', 'knot')
@functools.lru_cache(maxsize=None)
def torso(level, view, i, bare_hip):                # trunk and head apart, as picked; his back is drawn from the front's outline
    f = 'right' if view in ('right', 'left') else 'down'; P, _ = picked(level, f); T, H = {}, {}
    for n, q in sorted(P.items(), key=lambda v: v[1]['z']):
        if n in TORSO and not (bare_hip and n[:3] == 'hip'): T.update(part(level, f, n, i))
        elif n in HEAD: H.update(part(level, f, n, i))
    if not T.get((-1, -5)): T.update({(x, -5): 'r' if x < 2 else 'w' for x in range(-4, 3)})
    if view == 'up':
        face = part(level, f, 'head', i); top = min(y for _, y in face)
        for (x, y) in face: H[x, y] = 'k' if (x + (y & 1)) % 4 == 0 and y > top else 'w'
        H.update({k: v for k, v in part(level, f, 'cap', i).items()})
        for (x, y), c in list(T.items()):
            if y < -7: T[x, y] = 'y' if x < -3 and y < -9 else 'n' if x > 1 or x == -1 and y > -10 else 'b'
        if level > 1: T.update({(x, -7): 's' for x in range(-4, 4) if (x, -7) in T})
    if view == 'left': T, H = ({(-1 - x, y): c for (x, y), c in q.items()} for q in (T, H))
    return T, H
def tails(level, i): return {k: v for n in picked(level, 'right')[0] if n in ('t1', 't2') or n[:2] in ('up', 'lo') for k, v in part(level, 'right', n, i).items()}
def cloth(chain, w0=3, w1=2, tones='rrw'):          # a tail of his cloth along points, torn at its end
    px = {}; n = len(chain) - 1
    for j, (a, b) in enumerate(zip(chain, chain[1:])): bone(px, a, b, w0 + (w1 - w0) * j / n, w0 + (w1 - w0) * (j + 1) / n, tones)
    return px
class Man:
    """one drawn frame: where all joints are (for gear and effects), px the whole man"""
    def __init__(s, level, p, gear=None, chains=None):
        s.level, s.p, s.gear = level, p, gear or Gear(); g = s.gear; i = p.i % 8; sk = p.sink; k = p.lean
        still = not (p.near or p.far or p.feet or p.roll or p.head != (0, 0)) and p.view in ('right', 'down') and abs(k) < .01 and round(sk) == 0
        tf = lambda q: turn((q[0], q[1] + sk), p.roll); ln = lambda q: (q[0] - (q[1] + 5) * k if q[1] < -5 else q[0], q[1]); s.tf = tf
        s.shoulder = [tf(ln((q[0] if p.view != 'left' else -1 - q[0], q[1]))) for q in SHOULDER]; s.hip = [tf(q) for q in THIGH]
        s.handat = [reach(s.shoulder[n], tf(h), ARM) if h else tf(REST_HAND[n]) for n, h in enumerate((p.near, p.far))]
        s.elbow = [joint(s.shoulder[n], s.handat[n], *((6.6, 7.6) if math.dist(s.shoulder[n], s.handat[n]) < 13.5 else (7.6, 8.8)), p.elbow[n]) for n in (0, 1)]
        ft = p.feet or REST_FEET; s.footat = [reach(s.hip[n], turn(ft[n], p.roll) if p.roll else ft[n], LEG) for n in (0, 1)]
        s.kneeat = [joint(s.hip[n], (s.footat[n][0], s.footat[n][1] - (1.5 if not p.roll else 0)), *(lambda d: (3.6, 3.9) if d <= 7.4 else (d * .52, d * .55) if d > 11 else (5.5, 6))(math.dist(s.hip[n], s.footat[n])), p.knee[n]) for n in (0, 1)]
        s.head = tf((1 + p.head[0] + 10 * k, -15 + p.head[1])); s.crown = tf((p.head[0] + 10 * k, -24 + p.head[1])); s.knot = tf((KNOT[0] + p.head[0] + 10 * k, KNOT[1] + p.head[1])); s.chest = tf(ln((0, -8))); s.belt = tf((-1, -6))
        s.arm_ang = [math.degrees(math.atan2(s.handat[n][1] - s.elbow[n][1], s.handat[n][0] - s.elbow[n][0])) for n in (0, 1)]
        s.leg_ang = [math.degrees(math.atan2(s.footat[n][1] - s.kneeat[n][1], s.footat[n][0] - s.kneeat[n][0])) for n in (0, 1)]
        out = {}; out.update(ink(q)) if (q := g.under(s)) else None
        if still and not (g.fore or g.sleeve or g.shin or g.thigh):
            out.update(pick(level, p.view)[i]); [out.update(ink(q)) for n in (1, 0) if (q := g.foot(s.footat[n], 0, n, s))]; [out.update(ink(q)) for n in (1, 0) if (q := g.hand(s.handat[n], (180, 0)[n], n, s))]
        else: s.build(out, i, k, sk, tf, chains)
        out.update(ink(q)) if (q := g.on(s)) else None
        s.px = tidy(out)
    def limb(s, n):                                 # an arm: sleeve, forearm, fist, what is worn on it
        g = s.gear; p = s.p; far = n; sl = (g.sleeve or ('ybbn', 'bnn'))[n]; fo = (g.fore or ('oou', 'uuw'))[n]; q = {}
        bone(q, s.shoulder[n], s.elbow[n], 4, 4, sl); f = {}; bone(f, s.elbow[n], s.handat[n], 3, 3, fo)
        if s.level == 3: a = s.elbow[n]; b = s.handat[n]; d = math.dist(a, b) or 1; u = ((b[0] - a[0]) / d, (b[1] - a[1]) / d); bone(f, (a[0] + u[0] * 2.5 + u[1] * 2, a[1] + u[1] * 2.5 - u[0] * 2), (a[0] + u[0] * 2.5 - u[1] * 2, a[1] + u[1] * 2.5 + u[0] * 2), 1.6, 1.6, 'rw')
        q.update(f); h = {}
        if not g.fistless[n]: stamp(HANDS[s.p.hands[n]][far], s.handat[n], s.arm_ang[n], h)
        out = ink(q); out.update(ink(h)) if h else None; w = g.hand(s.handat[n], s.arm_ang[n], n, s); out.update(ink(w)) if w else None; return out
    def leg(s, n):
        g = s.gear; th = (g.thigh or ('rrrw', 'rww'))[n]; sh = (g.shin or ('ybbn', 'bnn'))[n]; q = {}; up = s.p.roll or s.footat[n][1] < -2.5 or math.dist(s.hip[n], s.footat[n]) > 13
        bone(q, s.hip[n], s.kneeat[n], 4.4, 4, th); bone(q, s.kneeat[n], s.footat[n] if up else (s.footat[n][0], s.footat[n][1] - 2), 3.6, 3.6, sh); a = s.leg_ang[n]; b = {}
        if up: stamp('.bn\nybn\nybn\nybn\nbnn' if not n else '.nn\nbnn\nbnn\nbnn\nnnn', s.footat[n], a, b)
        else: x, y = round(s.footat[n][0]), round(s.footat[n][1]); b.update({(x + i, y - 2 + j): c for j, r in enumerate(('.bbn.', 'ybbbn', 'bbnnn') if not n else ('.bbn.', 'bbnnn', 'bnnnn')) for i, c in enumerate(r, -2) if c != '.'})
        q.update(b); out = ink(q); w = g.knee(s.kneeat[n], a, n, s); out.update(ink(w)) if w else None; w = g.foot(s.footat[n], a if up else 0, n, s); out.update(ink(w)) if w else None; return out
    def build(s, out, i, k, sk, tf, chains):
        p = s.p; L = s.level; T, H = torso(L, p.view, i, bool(p.feet or p.roll)); shear = lambda px: {(round(x - (y + 5) * k) if y < -5 else x, y): c for (x, y), c in px.items()} if abs(k) > .01 else px
        T = shear(T); H = move(H, p.head[0] + 10 * k, p.head[1])
        T, H = (roll(move(q, 0, sk), p.roll) for q in (T, H)); fr = p.front or FRONT[p.view]; own = p.view == 'right'
        arms = [None, None]
        for n, h in enumerate((p.near, p.far)):
            if h is None and own and not p.roll and not (s.gear.fore or s.gear.sleeve):
                a = shear(move(part(L, 'right', ('armN', 'armF')[n], i), 0, sk)); w = s.gear.hand(s.handat[n], (180, 0)[n], n, s); a = ink(a); a.update(ink(w)) if w else None; arms[n] = a
            else: arms[n] = s.limb(n)
        legs = [s.leg(0), s.leg(1)] if p.feet or p.roll or s.gear.shin or s.gear.thigh or own is False else [None, None]
        tail = {}
        for c in chains or (): tail.update(cloth(c))
        if not chains and not p.roll: tail = move(tails(L, i), p.head[0] + 10 * k, p.head[1] + sk)
        lay = lambda q: out.update(q) if q else None
        if p.view != 'up': lay(ink(tail)) if tail else None
        [lay(legs[n]) for n in (1, 0) if not fr[2 + n]]; [lay(arms[n]) for n in (1, 0) if not fr[n]]
        if legs[0] is None: q = move(part(L, 'right', 'legs', i), 0, 0); q = {(x, y): c for (x, y), c in q.items()} if round(sk) <= 0 else {(x, max(y, -6 + round(sk))): c for (x, y), c in q.items()}; lay(ink(q))
        lay(ink(T)); [lay(legs[n]) for n in (1, 0) if fr[2 + n]]
        lay(ink(H)); lay(ink(tail)) if tail and p.view == 'up' else None
        [lay(arms[n]) for n in (1, 0) if fr[n]]
def tidy(px):                                       # a clear px shut in on four sides is ink
    xs = [x for x, _ in px]; ys = [y for _, y in px]
    for x in range(min(xs), max(xs) + 1):
        for y in range(min(ys), max(ys) + 1):
            if (x, y) not in px and all((x + a, y + b) in px for a, b in N4): px[x, y] = 'k'
    return px
# poses to start from: change a copy with .but(). a kick stretches the leg, a blow leans the whole man into it
REST = Pose()
P = dict(
    guard=Pose(sink=1, lean=.06, near=(3, -9), far=(11, -11), feet=((-6, 0), (5, 0))), low=Pose(sink=3, lean=.12, near=(1, -7), far=(10, -8), feet=((-8, 0), (7, 0))),
    wind=Pose(sink=2, lean=-.15, near=(-13, -9), far=(8, -10), feet=((-7, 0), (5, 0))), jab=Pose(sink=1, lean=.18, near=(-7, -9), far=(18, -10), feet=((-7, 0), (6, 0))),
    cross=Pose(sink=2, lean=.4, near=(20, -10), far=(-3, -10), feet=((-9, 0), (7, 0))), hook=Pose(sink=2, lean=.2, view='down', near=(12, -10), far=(-8, -9), feet=((-6, 0), (6, 0))),
    elbow=Pose(sink=2, lean=.35, near=(4, -12), far=(-6, -8), feet=((-8, 0), (7, 0)), elbow=(-1, 1)), upper=Pose(sink=-3, lean=-.1, near=(6, -27), far=(-7, -7), feet=((-4, 0), (3, -4))),
    crouch=Pose(sink=5, lean=.25, near=(-9, -3), far=(8, -5), feet=((-7, 0), (6, 0))), palms=Pose(sink=2, lean=.3, near=(16, -9), far=(16, -12), hands='palm', feet=((-9, 0), (7, 0))),
    hip=Pose(sink=3, lean=-.05, near=(-11, -6), far=(-8, -7), hands='palm', feet=((-7, 0), (7, 0))), knee=Pose(lean=-.1, near=(-6, -9), far=(7, -11), feet=((10, -9), (-1, 0)), knee=(1, -1)),
    front=Pose(lean=-.25, near=(-8, -8), far=(4, -11), feet=((16, -11), (-2, 0))), high=Pose(sink=0, lean=-.55, near=(-12, -7), far=(2, -9), feet=((12, -23), (-2, 0))),
    round=Pose(sink=0, lean=-.4, view='down', near=(-9, -8), far=(-3, -11), feet=((19, -11), (-2, 0))), back=Pose(lean=-.45, view='up', near=(-8, -9), far=(3, -11), feet=((-1, 0), (19, -10)), front=(0, 0, 0, 1)),
    sweep=Pose(sink=6, lean=-.2, near=(-11, -1), far=(4, -9), feet=((19, -1), (-3, 0))), axe=Pose(lean=-.3, near=(-9, -8), far=(4, -10), feet=((8, -26), (-2, 0))),
    leap=Pose(sink=-1, lean=.15, near=(-10, -13), far=(9, -13), feet=((-8, -4), (4, -6))), flykick=Pose(sink=-2, lean=-.35, near=(-9, -9), far=(3, -12), feet=((19, -9), (-3, -7))),
    hands=Pose(roll=180, near=(-5, -29), far=(6, -29), hands='palm', feet=((-9, 0), (9, 0))), ball=Pose(sink=3, near=(5, -5), far=(6, -7), feet=((3, -3), (5, -3))),
    fall=Pose(roll=-80, near=(-9, -14), far=(9, -12), feet=((-3, 0), (6, -1))), stamp=Pose(sink=0, lean=.1, near=(-9, -8), far=(8, -9), feet=((6, -9), (-2, 0)), knee=(1, -1)))
if __name__ == '__main__':                          # at rest he is the pick; then a sheet of all poses, scratch/fighter/poses.png
    from PIL import Image; bad = 0
    for l in (1, 2, 3):
        for f in ('right', 'down'):
            for i in range(8): bad += len(set(Man(l, Pose(view=f, i=i)).px.items()) ^ set(pick(l, f)[i].items()))
    print('px off the picks:', bad)
    names = ['rest'] + list(P); W, H, K = 48, 44, 4; o = Image.new('RGB', (8 * W, -(-len(names) // 8) * H), (106, 150, 70)); inv = {c: r for r, c in stage.BACK.items()}
    for j, n in enumerate(names):
        for (x, y), c in Man(1 + j % 3 if len(sys.argv) < 2 else int(sys.argv[1]), P.get(n, REST)).px.items():
            X, Y = j % 8 * W + 22 + x, j // 8 * H + 38 + y
            if 0 <= X < o.width and 0 <= Y < o.height: o.putpixel((X, Y), inv[c][:3])
    o.resize((o.width * K, o.height * K), 0).save(f'{ROOT}/agent/scratch/fighter/poses.png')
