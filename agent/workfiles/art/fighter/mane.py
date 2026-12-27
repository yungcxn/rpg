# mane.py: The Mane (fits.py, his picked body) as an actor that strikes, kicks, leaps and rolls. at rest, walking and running he IS
# fits.figure, 0 px off; in a blow the same head, trunk, belt and hide on limbs of two bones. his hide, the skin down his back and the cloth
# on his head follow late: wind (x along his way, y up) is what the air does to them, flare 0 to 1 stands his hair on end.
# take(scene): the stage plays with him. python3 mane.py: a sheet of all poses at three levels -> scratch/fighter/kit/poses.png
# poses are man.py's Pose in px of this body: shoulder 10 up, hip 6 up; a fist reaches ARM, a foot LEG; the arms stay short and close.
import functools, math, os, sys
from types import SimpleNamespace as NS
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import man as kit, fits
from man import Pose, Gear, joint, reach, turn, ink, stamp, tidy
from walker import WALK, RUN, KNEE
ARM, LEG, PIVOT = 9.5, 12, (0, -9)
SHOULDER = {'right': ((0, -10), (1, -10)), 'down': ((-4, -10), (5, -10)), 'up': ((5, -10), (-4, -10))}
THIGH = {'right': ((-1, -6), (1.2, -6)), 'down': ((-1.6, -6), (2.6, -6)), 'up': ((2.6, -6), (-1.6, -6))}
REST_HAND = ((1.6, -6), (.6, -6)); REST_FEET = ((-1.6, 0), (1.8, 0)); FRONT = dict(right=(1, 0, 1, 0), down=(1, 1, 1, 1), up=(0, 0, 1, 1))
LEGS = (('nnk', 'kkk', 'uw'), ('wwk', 'kkk', 'yb'), ('rrw', 'www', 'kn')); BELT = ('uw', 'rrw', 'sso'); BAND = (None, 'yb', 'so')
HAIR = (('u', 'w', 'k'), ('W', 'y', 'b'), ('b', 'n', 'k')); SIZE = ((4, 6.0, 0), (5, 7.2, 6), (6, 8.0, 9))      # lit mid low; rows, width below, how long down his back
def stroke(pts, w0, w1, tone):                       # a limb as clean rows or columns across its way, w0 px wide at its root, w1 at its end
    out = {}; seg = list(zip(pts, pts[1:])); m = len(seg)
    for i, (a, b) in enumerate(seg):
        dx, dy = b[0] - a[0], b[1] - a[1]; flat = abs(dx) > abs(dy) * 1.1; n = max(1, math.ceil(max(abs(dx), abs(dy))))
        for j in range(n + 1):
            f = j / n; w = max(1, round(w0 + (w1 - w0) * (i + f) / m)); x, y = a[0] + dx * f, a[1] + dy * f
            for q in range(w):
                c = tone[min(len(tone) - 1, q * len(tone) // w)]
                if flat: out[round(x), round(y - (w - 1) / 2) + q] = c
                else: out[round(x - (w - 1) / 2) + q, round(y)] = c
    return out
def hair(lv, x, y, f, ph=0):                         # as mane() in fits.py
    lit, mid, low = HAIR[lv - 1]; root = (x * 5 + 40) % 7; dark = x % 3 == 0 and y % 4 in (1, 2)
    return 'r' if lv == 3 and root == 3 and y in (2, 3, 6) else low if dark or f > .88 else lit if f < .3 and not dark or y == 0 and f < .7 else mid
@functools.lru_cache(maxsize=None)
def still(level, view, move, phase): return fits.figure('d', level, 'right' if view == 'left' else view, move, phase)
class Man:
    """one drawn frame: px, and its joints for gear and effects: shoulder, elbow, handat, hip, kneeat, footat (near, far), head, crown, knot,
    chest, belt, arm_ang, leg_ang. step ('walk' or 'run', phase): his own gait; a pose without fists and feet: his rest"""
    def __init__(s, level, p, gear=None, chains=None, wind=(0, 0), flare=0, step=None, t=0):
        v = 'right' if p.view == 'left' else p.view; s.level, s.p, s.gear, s.view = level, p, gear or Gear(), v; calm = not (p.near or p.far or p.feet or p.roll or p.sink or p.lean); g = s.gear
        side = v == 'right'; k = p.lean if side else 0; sk = p.sink; ph = p.i; bob = 0; REST_H = REST_HAND if side else ((-4.5, -5), (5.5, -5)) if v == 'down' else ((5.5, -5), (-4.5, -5)); REST_F = REST_FEET if side else ((-1.6, 0), (2.6, 0)) if v == 'down' else ((2.6, 0), (-1.6, 0))
        if step: calm = True; ph = step[1] % 6; bob = ((0, 1, -1, 0, 1, -1) if step[0] == 'run' else (0, 1, 0, 0, 1, 0))[ph]
        elif calm: bob = int(ph % 8 in (3, 4, 5, 6))
        ln = lambda q: (q[0] + (-6 - q[1]) * k if q[1] < -6 else q[0], q[1] + sk + bob); tf = (lambda q: turn(q, p.roll, PIVOT)) if p.roll else (lambda q: q)
        s.turned = 'cup' in p.hands and side; far_ = 12 if s.turned else ARM          # the ball's hands: his chest turned to us, one arm across the belly, his face still ahead
        sh = [ln(q) for q in SHOULDER['down' if s.turned else v]]; hp = [(q[0], q[1] + sk + bob) for q in THIGH[v]]; feet = p.feet or REST_F
        if step and side: cyc = RUN if step[0] == 'run' else WALK; feet = tuple((cyc[(ph + 3 * n) % 6][0], -cyc[(ph + 3 * n) % 6][1]) for n in (0, 1))
        hand = [reach(sh[n], (h[0], h[1] + sk + bob), far_) if h else (REST_H[n][0] + (4 * k), REST_H[n][1] + sk + bob) for n, h in enumerate((p.near, p.far))]
        elb = [joint(sh[n], hand[n], 5.8 if s.turned and n else 4.6, 6 if s.turned and n else 4.8, p.elbow[n]) for n in (0, 1)]; ft = [reach(hp[n], feet[n], LEG) for n in (0, 1)]; ank = [(f[0], f[1] - 2.6) if f[1] > -1.5 else f for f in ft]
        kne = [joint(hp[n], ank[n], 5.4, 5.6, p.knee[n]) if math.dist(hp[n], ank[n]) > 5.4 else ((hp[n][0] + ank[n][0]) / 2 + 1.2 * side, (hp[n][1] + ank[n][1]) / 2) for n in (0, 1)]; kne = [(x, min(y, -2.4)) for x, y in kne]
        hx, hy = round(5 * k + p.head[0]), round(sk + bob + p.head[1]); s.k = k; s._sh, s._el, s._ha, s._hp, s._kn, s._an = sh, elb, hand, hp, kne, ank
        s.shoulder, s.elbow, s.handat, s.hip, s.kneeat, s.footat = ([tf(q) for q in L] for L in (sh, elb, hand, hp, kne, ft)); s.head = tf((1 + hx, hy - 14)); s.crown = tf((hx, hy - 25)); s.knot = tf((hx - 6, hy - 18)); s.chest = tf(ln((0, -9))); s.belt = tf((0, sk - 6))
        ang = lambda a, b: math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])); s.arm_ang = [ang(s.elbow[n], s.handat[n]) for n in (0, 1)]; s.leg_ang = [ang(s.kneeat[n], s.footat[n]) for n in (0, 1)]
        blown = max(abs(wind[0]), abs(wind[1])) > .12 or flare > .02; under = ink(q) if (q := g.under(s)) else {}
        if calm and not blown and not dressed(g): body = {**under, **still(level, v, *(step or ('idle', ph)))}
        else: body = {**under, **s.build(hx, hy, wind, flare, t, step)}
        if q := g.on(s): body.update(ink(q))
        if p.view == 'left': body = {(-x, y): c for (x, y), c in body.items()}; s.flip()
        s.px = body
    def flip(s):
        for a in ('shoulder', 'elbow', 'handat', 'hip', 'kneeat', 'footat'): setattr(s, a, [(-x, y) for x, y in getattr(s, a)])
        for a in ('head', 'crown', 'knot', 'chest', 'belt'): x, y = getattr(s, a); setattr(s, a, (-x, y))
        s.arm_ang, s.leg_ang = [180 - a for a in s.arm_ang], [180 - a for a in s.leg_ang]
    def build(s, hx, hy, wind, flare, t, step):
        p, g, v, lv, k = s.p, s.gear, s.view, s.level, s.k; sk = round(s._hp[0][1] + 6); side = v == 'right'; fr = p.front or FRONT[v]; body = {}; wx, wu = max(-1.2, min(1.2, wind[0])), max(-1.2, min(1.2, wind[1]))
        shear = lambda y: round((-6 + sk - y) * k) if y < -6 + sk else 0; lay = fits.lay; n_rows, wide, long = SIZE[lv - 1]
        c = NS(lv=lv, view=v, side=side, up=v == 'up', go=abs(wx) > .3 or bool(step), run=abs(wx) > .75 or bool(step and step[0] == 'run'), ph=0, t=t * .5, bob=hy, hip=0, sway=0 if side else hx, lean=hx if side else 0)
        def back():                                  # the skin down his back: its own way through the air, joint by joint
            B = {}; x, y = -3 + shear(-10 + sk), -10. + sk
            if v == 'down' or not long: return {}
            for j in range(long):
                lag = min(1, (j + 1) / 4); a = max(-1.45, min(1.45, (wx * 1.25 - k * .3) * lag)); up = wu * .9 * lag; dx, dy = -math.sin(a), max(-.7, math.cos(a) + up); wave = math.sin(t * .7 - j * .8) * .5 * min(1, abs(wx) + abs(wu))
                if not side: dx = math.sin(t * .5 - j * .5) * .3 + wx * .4
                w = (3 if j < 6 else 2) if side else (7 if j < 6 else 5); w += round(2 * flare); flat = abs(dx) > abs(dy)
                for q in range(w):
                    o = q - (w - 1) // 2; X, Y = (round(x), round(y + wave) + o) if flat and side else (round(x) + o + (0 if side else 4), round(y))
                    if j < long - 1 or q % 2: B[X, Y] = hair(lv, q - 1, j, (q + .5) / w)
                x += dx; y += dy
            return {q: c_ for q, c_ in B.items() if q[1] < -1}
        def leg(n):
            tone, dark, shin = LEGS[lv - 1]; f = s._an[n]; up = f[1] < -3.2 or bool(p.roll); one = n == 1 and s._an[0][1] < -4; tone = g.thigh[n] if g.thigh else tone if n == 0 or one else dark; low = g.shin[n] if g.shin else shin if n == 0 or one else shin[-1] + 'k'
            L = stroke([s._hp[n], s._kn[n]], 3, 3, tone); L.update(stroke([s._kn[n], f], 3, 3, tone)); cut = math.dist(s._kn[n], f) * .5
            for q in L:
                if math.dist(q, f) <= max(1.6, cut): L[q] = low[min(len(low) - 1, 0 if q[0] <= f[0] else 1)] if not up else low[0 if q[1] <= f[1] else -1]
            if up: a = math.degrees(math.atan2(f[1] - s._kn[n][1], f[0] - s._kn[n][0])); stamp('uou\nwuu\nwuw\nww.' if not n else 'uwu\nwww\nwww\nww.', f, a, L)
            else: L.update(fits.shoe(f[0] + .4 * side, -1, n == 1 and side, side))
            if q := g.foot(f, s.leg_ang[n] if up else 0, n, s): L.update(q)
            return L
        def arm(n):
            tone = (g.sleeve or ('ou', 'ou' if not side else 'uw'))[n]; A = stroke([s._sh[n], s._el[n]], 2, 2, tone); A.update(stroke([s._el[n], s._ha[n]], 2, 2, (g.fore or (tone, tone))[n])); x, y = s._ha[n]; X, Y = math.floor(x), math.floor(y); band = BAND[lv - 1]
            if band and not g.fore:
                a, b = s._el[n], s._ha[n]; q = (b[0] + (a[0] - b[0]) * .42, b[1] + (a[1] - b[1]) * .42); fl = abs(a[0] - b[0]) > abs(a[1] - b[1]); A.update({(round(q[0]) + (0 if fl else i), round(q[1]) + (i if fl else 0)): c_ for i, c_ in enumerate(band)})
            if not g.fistless[n] and p.hands[n] == 'cup':        # the ball's hands: heels together, one jaw above and one below, open the way they reach
                d, u = (1 if x >= s._sh[n][0] + 1.5 else -1), (1 if n == 0 else -1); A.update({(X, Y): 'u', (X, Y + u): 'o', (X + d, Y + u): 'u', (X + d, Y + 2 * u): 'o', (X, Y + 2 * u): 'u', (X + d, Y + 3 * u): 'u', (X + 2 * d, Y + 3 * u): 'o', (X + 3 * d, Y + 3 * u): 's', (X + 4 * d, Y + 2 * u): 's'})
            elif not g.fistless[n] and p.hands[n] == 'push':     # let go: wrists together, both palms out, one up and one down
                u = 1 if n == 0 else -1; A.update({(X, Y): 'o', (X + 1, Y): 'o', (X, Y + u): 'u', (X + 1, Y + u): 'o', (X + 2, Y + u): 'o', (X + 1, Y + 2 * u): 'u', (X + 2, Y + 2 * u): 's'})
            elif not g.fistless[n]:
                R = {'palm': ('so', 'oo', 'ou'), 'claw': ('soo', 'o.u'), 'point': ('soo', 'ou.')}.get(p.hands[n], ('soo', 'soo', 'ouu') if math.dist(s._sh[n], s._ha[n]) > 7.5 else ('so', 'ou')); A.update({(X + i, Y + j - (len(R) > 2)): c_ for j, r in enumerate(R) for i, c_ in enumerate(r) if c_ != '.'})
            if q := g.hand(s._ha[n], math.degrees(math.atan2(s._ha[n][1] - s._el[n][1], s._ha[n][0] - s._el[n][0])), n, s): A.update(q)
            return A
        behind = lambda q: [body.setdefault(a, b) for a, b in {**{a: 'k' for a in ink(q)}, **q}.items()]
        [lay(body, leg(n)) for n in (1, 0) if not fr[2 + n]]
        if not fr[1]: behind(arm(1))
        if not fr[0]: behind(arm(0))
        T = {(x + shear(y), y): c_ for (x, y), c_ in kit_rows(fits.SKIN['down' if s.turned else v], -11 + sk).items()}
        near_leg = [leg(n) for n in (1, 0) if fr[2 + n]]; low = [q for q in near_leg]; [lay(body, q) for q in low]; lay(body, T, None); a, b = (-3, 2) if side and not s.turned else (-3, 4); body.update({(x, -6 + sk): BELT[lv - 1][min(len(BELT[lv - 1]) - 1, (x - a) * len(BELT[lv - 1]) // (b - a + 1))] for x in range(a, b + 1)})
        if any(s._an[n][1] < -4 for n in (0, 1)): [lay(body, q) for q in near_leg]     # a kicking leg comes over his belt
        B = back()
        if v == 'up' and B: lay(body, B)
        elif B: behind(B)
        H = {}; w0, w1, x0 = (3.4, wide * .72, -1.2) if side and not s.turned else (4.2, wide * (.86 if s.turned else 1), 0); rows_ = n_rows + round(flare)
        for j in range(rows_):                       # the hide on his shoulders: each row later than the one above
            f = j / rows_; half = w0 + (w1 - w0) * f + flare * 2.4 * (.4 + f); y = -11 + sk + j - round(max(0, wu) * j * .55); off = shear(-11 + sk) * (1 - f * .5) - wx * f ** 1.2 * 3.2; m = x0 + off + .5
            for x in range(round(m - half), round(m + half) + 1):
                if j == rows_ - 1 and (x + p.i) % 3 == 0 and not flare: continue
                if j < rows_ - 1 or (x + j) % 3: H[x, y] = hair(lv, x - round(off), j, (x - m + half) / (2 * half))
            if flare > .3 and j % 2 == 0: H.update({(round(m + e * (half + q)), y - (q > 1)): HAIR[lv - 1][0 if e < 0 else 1] for e in (-1, 1) for q in range(1, 1 + round(2.4 * flare))})
        if v == 'down' or s.turned: H = {q: c_ for q, c_ in H.items() if abs(q[0] - .5 - shear(q[1])) > .9 + (q[1] + 11 - sk) * .5}
        lay(body, {q: c_ for q, c_ in H.items() if q[1] < -1})
        if lv == 3 and side and not s.turned: x = 2 + shear(-10 + sk); body.update({(x, -10 + sk): 'W', (x, -9 + sk): 's'})
        elif lv == 3 and (v == 'down' or s.turned): o = shear(-10 + sk); body.update({(-1 + o, -10 + sk): 'W', (2 + o, -10 + sk): 'W', (o, -9 + sk): 's', (1 + o, -9 + sk): 's'})
        fits.head(c, body); [lay(body, arm(n), 'w' if side else 'k') for n in (1, 0) if fr[n]]
        for _ in (0,):
            for y in range(-12 + sk, 0):
                for x in range(-9, 10):
                    if (x, y) not in body and sum(q in body for q in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))) >= 3: body[x, y] = 'k'
        return kit_roll(body, p.roll) if p.roll else body
def dressed(g): return any((g.sleeve, g.fore, g.thigh, g.shin, any(g.fistless))) or type(g).hand is not Gear.hand or type(g).foot is not Gear.foot
def kit_rows(text, y0): return {(x - 7, y0 + y): c for y, r in enumerate(text) for x, c in enumerate(r) if c != '.'}
def kit_roll(px, deg):                               # turned as a whole: each px asks its three nearest, the outline is closed again
    q = [turn(p, deg, PIVOT) for p in px]; out = {}
    for x in range(math.floor(min(a for a, _ in q)) - 1, math.ceil(max(a for a, _ in q)) + 2):
        for y in range(math.floor(min(b for _, b in q)) - 1, math.ceil(max(b for _, b in q)) + 2):
            u, w = turn((x, y), -deg, PIVOT); c = px.get((math.floor(u + .5), math.floor(w + .5)))
            if c: out[x, y] = c
    return {**{a: 'k' for a in ink({a: b for a, b in out.items() if b != 'k'})}, **{a: b for a, b in out.items() if b != 'k'}}
q = Pose
P = dict(                                            # the fists never rest before his face, the standing leg is straight under a kick (sink -2)
    guard=q(sink=1, lean=.12, near=(6, -7), far=(9, -10), feet=((-4, 0), (4, 0))), low=q(sink=2, lean=.2, near=(6, -6), far=(9, -8), feet=((-6, 0), (5, 0))),
    wind=q(sink=1, lean=-.1, near=(-9, -12), far=(9, -10), feet=((-5, 0), (4, 0))), jab=q(sink=1, lean=.3, near=(-4, -7), far=(11, -9), feet=((-6, 0), (5, 0)), front=(1, 1, 1, 0)),
    cross=q(sink=1, lean=.5, near=(12, -9), far=(-3, -7), feet=((-7, 0), (5, 0))), elbow=q(sink=1, lean=.6, near=(3, -11), far=(-4, -7), feet=((-7, 0), (6, 0)), elbow=(-1, 1)), upper=q(sink=-2, lean=-.12, near=(5, -20), far=(-4, -6), feet=((-3, 0), (3, -3))),
    hip=q(sink=1, lean=.1, near=(-5, -7), far=(-5, -11), hands='cup', feet=((-6, 0), (6, 0)), front=(1, 1, 1, 0)), palms=q(sink=2, lean=.45, near=(10, -7), far=(10, -8), hands='push', feet=((-8, 0), (5, 0)), front=(1, 1, 1, 0)),
    crouch=q(sink=3, lean=.5, near=(6, -2), far=(-6, -9), feet=((-6, 0), (3, 0))), raise_=q(sink=-1, near=(-3, -20), far=(5, -20), hands='palm', feet=((-3, 0), (4, 0))),
    wide=q(sink=1, near=(-10, -10), far=(11, -10), feet=((-4, 0), (5, 0)), view='down', hands='palm'), clap=q(sink=1, lean=.2, near=(8, -8), far=(9, -10), hands='palm', feet=((-5, 0), (5, 0)), front=(1, 1, 1, 0)),
    knee=q(sink=-2, lean=-.15, near=(-6, -7), far=(-2, -7), feet=((7, -5), (-1, 0)), knee=(-1, -1)), front=q(sink=-2, lean=-.35, near=(-5, -7), far=(3, -9), feet=((13, -8), (-1, 0))),
    high=q(sink=-2, lean=-.8, head=(-2, 1), near=(-7, -6), far=(0, -7), feet=((12, -15), (-1, 0))), back=q(sink=-2, lean=-.5, view='up', near=(6, -7), far=(-3, -8), feet=((-1, 0), (13, -8))),
    axe=q(sink=-2, lean=-.8, head=(-2, 1), near=(-7, -6), far=(0, -7), feet=((9, -20), (-1, 0))), stamp=q(sink=-1, lean=.1, near=(-8, -12), far=(9, -11), feet=((7, -7), (-2, 0))),
    leap=q(lean=.25, near=(-8, -10), far=(7, -8), feet=((-6, -3), (5, -4))), fly=q(sink=-1, lean=-.4, near=(-6, -7), far=(2, -9), feet=((13, -7), (2, -6))),
    dash=q(sink=2, lean=.8, near=(-6, -12), far=(7, -8), feet=((-9, -1), (5, 0))), ball=q(sink=2, lean=.2, near=(4, -4), far=(5, -6), feet=((1, -4), (3, -4))), arrow=q(sink=2, lean=1.0, near=(13, -9), far=(5, -6), feet=((-11, -4), (-9, -2))),
    hurt=q(sink=1, lean=-.4, near=(-6, -9), far=(5, -11), feet=((-3, 0), (5, 0))))
def take(scene):
    scene.Man, scene.REST_HAND, scene.REST_FEET, scene.P = Man, REST_HAND, REST_FEET, P; kit.REST_HAND, kit.REST_FEET, kit.KNOT = REST_HAND, REST_FEET, (-6, -18)
if __name__ == '__main__':
    from PIL import Image; W, H, K = 44, 42, 4; names = ['rest', 'down', 'up'] + list(P); C = 9; R = -(-len(names) // C); o = Image.new('RGB', (C * W, 3 * R * H), (136, 196, 77)); inv = {c: r[:3] for r, c in kit.stage.BACK.items()}; OUT = f'{kit.ROOT}/agent/scratch/fighter/kit'; os.makedirs(OUT, exist_ok=True)
    for l in (1, 2, 3):
        for v in ('right', 'down', 'up'):
            for i in range(8): assert Man(l, Pose(view=v, i=i)).px == fits.figure('d', l, v, 'idle', i), 'rest is not the pick'
        for j, n in enumerate(names):
            m = Man(l, P.get(n) or Pose(view=n if n != 'rest' else 'right'), wind=(.5, 0) if n in ('jab', 'cross', 'front', 'arrow', 'dash') else (0, 0)); X0, Y0 = j % C * W + 18, ((l - 1) * R + j // C) * H + 38
            for (x, y), c in m.px.items():
                if 0 <= X0 + x < o.width and 0 <= Y0 + y < o.height: o.putpixel((X0 + x, Y0 + y), inv[c])
    o.resize((o.width * K, o.height * K), 0).save(f'{OUT}/poses.png'); print('rest 0 px off the pick;', len(names), 'poses')
