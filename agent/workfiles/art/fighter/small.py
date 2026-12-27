# small.py: the fighter on the player's own px: 22 high, trunk and resting arms inside 18 px (the user 12-27: "sized like the player").
# take(): the stage (scene.py) plays with him from then on. poses are man.py's Pose, its numbers now px of this body: shoulder 10 up,
# hip 5 up, fists reach ARM, feet LEG; a head is the player's, his cloth on it by level. python3 small.py: a sheet of all poses
import functools, math, os, sys
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import man as kit
from man import Pose, Gear, bone, joint, reach, turn, roll, ink, stamp, tidy, cloth
ARM, LEG = 10, 10.5; PIVOT = (0, -8)
SHOULDER = ((-2, -10), (2, -10)); THIGH = ((-1.4, -5), (1.2, -5)); REST_HAND = ((-6, -5), (6, -6)); REST_FEET = ((-3, 0), (2, 0))
FACE = dict(right=('..kwuwwwwwowwk.', '.kwwwoowwooook.', '..kwwoouuowwok.', '...kwwouuoWkok.', '...kkwowwwooook', '.....kwwwwwkk..'),
    down=('..kwwwwowowowk.', '..kuwooooooouk.', '..kuowwoowwouk.', '...kuWkookWuk..', '....kwoooowk...', '.....kwuuwk....'),
    up=('..kuuwwwuwuuwuk', '..kwuuwuwwuwwk.', '..kwwwwwwwwwwk.', '..kwuwwwwuwwwk.', '...kwwwwwwwwk..', '....kkkkkkkk...'))
CAP = {1: ('.....kkkkk.....', '....kyybbbk....', '...kyybbbbnk...', '..kyybbbbbnnk..', '.kkkkkkkkkkkkk.'),
    2: ('.....kkkkk.....', '....krrrwrk....', '...krrrwwrrwk..', '..krrwwrrrwwk..', '..krwrrrrwwwk..'),
    3: ('......kkkk.....', '....kkrrwrkk...', '...krrrwwrrrwk.', '..krrwwrrrrwwk.', '..kssssssssssk.')}
TRUNK = {'right': ('.kybbbbk..', '.kybbook..', '.kbbbouk..', '.kbbbnuk..', '.krrrrwk..', '.kbbnnnk..'), 'down': ('.kybrrbbk.', 'kybboobbnk', 'kybboubbnk', '.kbbuubnk.', '.krrrrwwk.', '.kbbnbnnk.'),
    'up': ('.kybbbbk..', 'kybbbbbbnk', 'kybbbbbnnk', '.kbbbbnnk.', '.krrrrwwk.', '.kbbnbnnk.')}
def grid(rows, x0, y0): return {(x0 + x, y0 + y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
@functools.lru_cache(maxsize=None)
def head(level, view):                               # round its own middle column, chin on 0
    v = 'right' if view == 'left' else view; q = grid(FACE[v], -7, -5); q.update(grid(CAP[level], -7, -10)); return {(-x, y): c for (x, y), c in q.items()} if view == 'left' else q
@functools.lru_cache(maxsize=None)
def trunk(level, view):
    v = 'right' if view == 'left' else view; q = grid(TRUNK[v], -5, -11)
    if level == 3 and v != 'up': q = {k: 's' if c == 'r' and k[1] == -7 and k[0] % 3 == 0 else c for k, c in q.items()}
    if level == 3: q = {k: 's' if c == 'y' and k[1] > -11 else 'W' if c == 'y' else c for k, c in q.items()}
    return {(-1 - x, y): c for (x, y), c in q.items()} if view == 'left' else q
FORE = {1: ('ou', 'uw'), 2: ('rw', 'ww'), 3: ('sr', 'uw')}; SHIN = {1: ('bn', 'nn'), 2: ('rw', 'ww'), 3: ('sr', 'uw')}      # what the levels put on him: skin, red wraps, gold over red
FISTS = dict(fist=('.kk.\nksok\nkouk\n.kk.', '.kk.\nkouk\nkuwk\n.kk.'), palm=('.kk.\nksok\nkook\nkouk\n.kk.', '.kk.\nkouk\nkuuk\nkuwk\n.kk.'))
class Man:
    """as man.Man: one drawn frame, its joints for gear and effects, px the whole man"""
    def __init__(s, level, p, gear=None, chains=None):
        s.level, s.p, s.gear = level, p, gear or Gear(); sk, k = p.sink, p.lean; tf = s.tf = lambda q: turn((q[0], q[1] + sk), p.roll, PIVOT)
        ln = lambda q: (q[0] - (q[1] + 5) * k if q[1] < -5 else q[0], q[1]); flip = -1 if p.view == 'left' else 1; still = not (p.near or p.far or p.feet)
        s.shoulder = [tf(ln((q[0] * flip, q[1]))) for q in SHOULDER]; s.hip = [tf(q) for q in THIGH]; breath = still and p.i % 8 in (3, 4, 5, 6)
        s.handat = [reach(s.shoulder[n], tf(h or REST_HAND[n]), ARM) for n, h in enumerate((p.near, p.far))]
        s.elbow = [joint(s.shoulder[n], s.handat[n], 5.2, 5.2, p.elbow[n]) for n in (0, 1)]; ft = p.feet or REST_FEET
        s.footat = [reach(s.hip[n], turn(ft[n], p.roll, PIVOT) if p.roll else ft[n], LEG) for n in (0, 1)]
        s.kneeat = [joint(s.hip[n], s.footat[n], 5.3, 5.3, p.knee[n]) if math.dist(s.hip[n], s.footat[n]) > 6 else ((s.hip[n][0] + s.footat[n][0]) / 2 + .8, (s.hip[n][1] + s.footat[n][1]) / 2) for n in (0, 1)]
        hx, hy = p.head[0] + 6 * k, -11 + p.head[1] + breath; s.head = tf((1 + hx, hy - 3)); s.crown = tf((hx, hy - 11)); s.knot = tf((hx - 6 * flip, hy - 5)); s.chest = tf(ln((0, -8))); s.belt = tf((0, -6))
        s.arm_ang = [math.degrees(math.atan2(s.handat[n][1] - s.elbow[n][1], s.handat[n][0] - s.elbow[n][0])) for n in (0, 1)]
        s.leg_ang = [math.degrees(math.atan2(s.footat[n][1] - s.kneeat[n][1], s.footat[n][0] - s.kneeat[n][0])) for n in (0, 1)]
        T = {(round(x - (y + 5) * k) if y < -5 else x, y + round(sk)): c for (x, y), c in trunk(level, p.view).items()}; H = {(x + round(hx), y + round(hy + sk)): c for (x, y), c in head(level, p.view).items()}
        if p.roll: T, H = kit.roll({}, 0) or s.spun(T, p.roll), s.spun(H, p.roll)
        out = {}; lay = out.update; g = s.gear; lay(ink(q)) if (q := g.under(s)) else None; fr = p.front or kit.FRONT[p.view]; tail = {}
        for c in chains if chains is not None else rest_tails(level, s.knot, p.i, flip): tail.update(cloth(c, 2, 1.4, 'rw'))
        lay(ink(tail)) if tail and p.view != 'up' else None
        arms, legs = [s.limb(n) for n in (0, 1)], [s.leg(n) for n in (0, 1)]
        [lay(legs[n]) for n in (1, 0) if not fr[2 + n]]; [lay(arms[n]) for n in (1, 0) if not fr[n]]; lay(T); [lay(legs[n]) for n in (1, 0) if fr[2 + n]]
        lay(H); lay(ink(tail)) if tail and p.view == 'up' else None; [lay(arms[n]) for n in (1, 0) if fr[n]]; lay(ink(q)) if (q := g.on(s)) else None; s.px = tidy(out)
    @staticmethod
    def spun(px, deg):
        out = {}; q = [turn(p, deg, PIVOT) for p in px]
        for x in range(math.floor(min(a for a, _ in q)) - 1, math.ceil(max(a for a, _ in q)) + 2):
            for y in range(math.floor(min(b for _, b in q)) - 1, math.ceil(max(b for _, b in q)) + 2):
                u, v = turn((x, y), -deg, PIVOT); c = px.get((math.floor(u + .5), math.floor(v + .5)))
                if c: out[x, y] = c
        return out
    def limb(s, n):                                  # sleeve to the elbow, skin, a fist of its own ink
        g = s.gear; q = {}; bone(q, s.shoulder[n], s.elbow[n], 2.4, 2.2, (g.sleeve or (('Wb' if s.level == 3 else 'yb'), 'bn'))[n]); bone(q, s.elbow[n], s.handat[n], 2, 2, (g.fore or FORE[s.level])[n]); out = ink(q)
        if not g.fistless[n]:
            x, y = round(s.handat[n][0]), round(s.handat[n][1]); R = FISTS['palm' if s.p.hands[n] == 'palm' else 'fist'][n].split('\n'); out.update({(x - 2 + i + (s.handat[n][0] >= s.shoulder[n][0]), y - len(R) // 2 + j): c for j, r in enumerate(R) for i, c in enumerate(r) if c != '.'})
        w = g.hand(s.handat[n], s.arm_ang[n], n, s); out.update(ink(w)) if w else None; return out
    def leg(s, n):
        g = s.gear; q = {}; f = s.footat[n]; up = s.p.roll or f[1] < -2.5 or math.dist(s.hip[n], f) > 8.5; a = s.leg_ang[n]
        bone(q, s.hip[n], s.kneeat[n], 2.6, 2.4, (g.thigh or ('bn', 'nn'))[n]); bone(q, s.kneeat[n], (f[0], f[1] - (0 if up else 1.5)), 2.4, 2.2, (g.shin or SHIN[s.level])[n])
        if up: stamp('wu\nwu\nww' if not n else 'ww\nww\nww', f, a, q)
        else: x, y = round(f[0]), round(f[1]); q.update({(x + i, y + j): c for j, r in enumerate(('uw.', 'wwu') if not n else ('ww.', 'www')) for i, c in enumerate(r, -1) if c != '.' for j in (j - 1,)})
        out = ink(q); w = g.foot(f, a if up else 0, n, s); out.update(ink(w)) if w else None; return out
TAILS = {1: (), 2: (7,), 3: (12, 9)}
def rest_tails(level, knot, i, flip=1): return [[knot] + [(knot[0] - flip * (j * 2 + (n and j)), knot[1] + j * (1.6 - .5 * n) + math.sin(i * .79 + j * .9 + n) * .5 * j * .5) for j in range(1, long // 3 + 1)] for n, long in enumerate(TAILS[level])]
q = Pose; M = math
P = dict(
    guard=q(sink=1, lean=.1, near=(3, -8), far=(8, -10), feet=((-5, 0), (4, 0))), low=q(sink=2, lean=.2, near=(2, -6), far=(8, -8), feet=((-6, 0), (6, 0))),
    wind=q(sink=1, lean=-.2, near=(-8, -8), far=(6, -10), feet=((-5, 0), (4, 0))), jab=q(sink=1, lean=.25, near=(-4, -8), far=(13, -10), feet=((-6, 0), (5, 0))),
    cross=q(sink=1, lean=.45, near=(14, -10), far=(-4, -8), feet=((-7, 0), (6, 0))), upper=q(sink=-2, lean=-.1, near=(4, -22), far=(-5, -6), feet=((-3, 0), (3, -4))),
    hip=q(sink=2, lean=.05, near=(-9, -6), far=(-7, -8), hands='palm', feet=((-5, 0), (6, 0)), front=(1, 1, 1, 0)), palms=q(sink=2, lean=.35, near=(12, -6), far=(12, -9), hands='palm', feet=((-8, 0), (6, 0))),
    crouch=q(sink=3, lean=.35, near=(-6, -3), far=(6, -4), feet=((-5, 0), (5, 0))), raise_=q(sink=-1, lean=-.15, near=(-4, -20), far=(5, -20), hands='palm', feet=((-4, 0), (4, 0))),
    wide=q(sink=1, near=(-11, -11), far=(11, -11), feet=((-5, 0), (5, 0)), view='down', hands='palm'), clap=q(sink=1, lean=.2, near=(9, -9), far=(10, -11), hands='palm', feet=((-6, 0), (5, 0))),
    knee=q(lean=-.1, near=(-5, -8), far=(6, -10), feet=((7, -8), (-1, 0)), knee=(1, -1)), front=q(lean=-.3, near=(-6, -8), far=(3, -10), feet=((12, -8), (-2, 0))),
    high=q(lean=-.6, near=(-8, -6), far=(1, -8), feet=((8, -16), (-2, 0))), back=q(lean=-.5, view='up', near=(-6, -8), far=(2, -10), feet=((-1, 0), (12, -9)), front=(0, 0, 0, 1)),
    axe=q(lean=-.3, near=(-7, -8), far=(3, -10), feet=((5, -18), (-2, 0))), stamp=q(lean=.1, near=(-7, -10), far=(6, -11), feet=((5, -7), (-2, 0)), knee=(1, -1)),
    leap=q(lean=.15, near=(-7, -12), far=(7, -12), feet=((-6, -3), (3, -5))), fly=q(lean=-.4, near=(-7, -8), far=(2, -11), feet=((12, -7), (-2, -5))),
    dash=q(sink=3, lean=.7, near=(-9, -9), far=(-7, -7), feet=((-9, -1), (6, 0))), ball=q(sink=2, near=(4, -4), far=(5, -6), feet=((2, -3), (4, -3))),
    hurt=q(sink=1, lean=-.35, near=(-7, -11), far=(6, -13), feet=((-3, 0), (5, 0))))
def old(p):                                          # a pose drawn for the big body, on this one (the seven styles that stay)
    h = lambda q, n: q and (SHOULDER[n][0] + (q[0] - kit.SHOULDER[n][0]) * .62, SHOULDER[n][1] + (q[1] - kit.SHOULDER[n][1]) * .62)
    return p.but(sink=p.sink * .6, near=h(p.near, 0), far=h(p.far, 1), feet=p.feet and tuple((x * .66, y * .66) for x, y in p.feet), head=tuple(v * .6 for v in p.head))
def take(scene):
    scene.Man, scene.REST_HAND, scene.REST_FEET, scene.P = Man, REST_HAND, REST_FEET, P; kit.REST_HAND, kit.REST_FEET, kit.KNOT = REST_HAND, REST_FEET, (-6, -16)
    scene.Him.TAILS = {2: ((-2, 2), (-3, 5), (-5, 7)), 3: ((-4, 1), (-8, 1), (-12, 2))}
if __name__ == '__main__':
    from PIL import Image; W, H, K = 40, 36, 6; names = ['rest', 'down', 'up', 'left'] + list(P); o = Image.new('RGB', (9 * W, 3 * -(-len(names) // 9) * H), (136, 196, 77)); inv = {c: r for r, c in kit.stage.BACK.items()}
    for l in (1, 2, 3):
        for j, n in enumerate(names):
            m = Man(l, P.get(n) or Pose(view=n if n != 'rest' else 'right')); X0, Y0 = j % 9 * W + 18, ((l - 1) * -(-len(names) // 9) + j // 9) * H + 31
            for (x, y), c in m.px.items():
                if 0 <= X0 + x < o.width and 0 <= Y0 + y < o.height: o.putpixel((X0 + x, Y0 + y), inv[c][:3])
        r = Man(l, Pose()).px; print(l, 'rest', len(r), 'px, wide', max(x for x, _ in r) - min(x for x, _ in r) + 1, 'high', max(y for _, y in r) - min(y for _, y in r) + 1)
    o.resize((o.width * 4, o.height * 4), 0).save(f'{kit.ROOT}/agent/scratch/fighter/small.png')
