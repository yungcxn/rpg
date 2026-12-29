# scene.py: the fighter's stage (from the pirate's): him as an actor on man.py, the game's crab and banger as foes, smears drawn along the
# way of a fist, foot, elbow or knee, smoke, fire, dust. a chapter is a file with SCENES of functions name(level) -> frames; build.py runs them.
# he faces right (left mirrors). Key(pose, n frames, go px ahead, how eased, smear 'n' near fist, 'f' far fist, 'N' 'F' feet, lift px off the ground)
import keys
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from man import *
import copy, random
KIT = os.path.join(ROOT, 'agent/reference/kitframes')
@functools.lru_cache(maxsize=None)
def kitcells(name, cx, gy):
    L = [l.replace(' ', '') for l in open(f'{KIT}/r_{name}.txt') if l.strip() and l[0] != '#']; return [Cell({(x - cx, y - gy): L[y][i * 64 + x] for y in range(len(L)) for x in range(64) if L[y][i * 64 + x] not in '.?'}) for i in range(len(L[0]) // 64)]
CRAB = lambda k: kitcells('crab_' + k, 33, 27)
BANG = lambda k: kitcells('banger_' + k, 32, 30)
def lerp(a, b, k): return a + (b - a) * k
EASE = dict(line=lambda t: t, out=lambda t: 1 - (1 - t) ** 3, snap=lambda t: 1 - (1 - t) ** 5, into=lambda t: t ** 3, both=lambda t: t * t * (3 - 2 * t), hang=lambda t: t ** 2.2)
class Key:
    def __init__(s, pose, n, go=0, how='out', smear='', lift=None, wide=None, roll=None): s.pose, s.n, s.go, s.how, s.smear, s.lift, s.wide = pose if roll is None else pose.but(roll=roll), n, go, how, smear, lift, wide
def noise2(x, y, seed=0): v = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xffffffff; v = (v ^ (v >> 13)) * 1274126177 & 0xffffffff; return ((v ^ (v >> 16)) & 1023) / 1023
def soft(x, y, seed=0):                             # smooth noise, cells of 3 px
    a, b = x / 3, y / 3; i, j = math.floor(a), math.floor(b); u, v = a - i, b - j; return lerp(lerp(noise2(i, j, seed), noise2(i + 1, j, seed), u), lerp(noise2(i, j + 1, seed), noise2(i + 1, j + 1, seed), u), v)
BAY = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
def kept(x, y, k): return BAY[int(y) % 4][int(x) % 4] < k * 16
def shape(fn, ang, box, at=(0, 0)):                 # fn(along, across) -> letter, turned to ang and laid at a px
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); px = {}; r = math.ceil(max(abs(q) for q in box)) + 1
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            c = fn(x * u + y * v, -x * v + y * u)
            if c and c != '.': px[x + at[0], y + at[1]] = c
    return px
FACTS = {}                                           # what build.py tells of a scene: where he was each frame, how far each hit was from his limbs
def facts():
    way, hits = FACTS.get('way', []), FACTS.get('hits', []); out = []
    if not way: return ''
    xs = [w[0] for w in way]; lo, hi = min(xs), max(xs); out += [f'he leaves the view: x {lo:.0f} to {hi:.0f}'] if lo < 14 or hi > 162 else []
    top = [i for i, w in enumerate(way) if w[2] - w[1] < 27]; out += [f'his head over the top edge: frames {top[0]} to {top[-1]}'] if top else []
    jump = [(i, d) for i, (a, b) in enumerate(zip(way, way[1:]), 1) if (d := math.dist((a[0], a[1]), (b[0], b[1]))) > 7 and not b[3]]; out += ['jumps with no smear: ' + ', '.join(f'{i} ({d:.0f} px)' for i, d in jump[:8])] if jump else []
    far = [(f, d) for f, d in hits if d > 5]; out += ['struck with none of his limbs near, is a drawn thing there: ' + ', '.join(f'{f} ({d:.0f} px)' for f, d in far[:14])] if far else []
    def runs(q):                                     # frames in a row as from to, short ones left out
        r = []; [r.append([f, f]) if not r or f > r[-1][1] + 1 else r[-1].__setitem__(1, f) for f in sorted(set(q))]; return [f'{a} to {b}' for a, b in r if b - a > 4]
    if q := runs(FACTS.get('inside', [])): out += ['a foe stands in him: ' + ', '.join(q)]
    if q := FACTS.get('off', []): out += ['struck outside the view: ' + ', '.join(map(str, q[:12]))]
    calm = next((i for i, w in enumerate(reversed(way)) if not w[4]), len(way)); out += [f'only {calm} calm frames at the end'] if calm < 15 else []
    return ''.join(f'\n    {q}' for q in out)
class Him(Act):
    """me = Him(c, x, y, level, gear); yield from me.play(Key(..), ..), me.settle(), me.go(dx), me.dash(dx), me.stand(n). me.man() the
    joints of this frame (handat, footat, elbow, kneeat, chest, head, crown, belt), me.at(q) one of them as (x, y, height) on the stage"""
    WIDE = dict(n=7, f=7, N=8, F=8)
    def __init__(s, c, x, y, level, gear=None, body=None, tone='Wyb'):
        super().__init__(c, {}, x, y, 'right'); s.level, s.look, s.gear, s.tone = level, body or level, gear or Gear(), tone; s.rest = REST; s.p = REST; s.calm = True; s.lastx, s.lasty, s.vx, s.lastlift = x, y, 0, 0; s.tremble = 0; s.tint = None; s.over = []; s.smear = ''; s.wide = None; s.trail = []; s.spun = 0; s.chains = None; s._m = None
        c.acts.append(s); c.me = s
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    def live(s):
        p = copy.copy(s.p)
        if s.calm: p.i = s.c.t // 6
        return p
    def man(s): return Man(s.look, s.live(), s.gear, s.chains if not s.calm else None)
    def at(s, q): return s.x + s.f * q[0], s.y, s.lift - q[1]
    def cell(s):
        s._m = m = s.man(); px = dict(m.px)
        for g in s.over: px.update(g(s))
        if s.tint: px = {k: s.tint.get(v, v) for k, v in px.items()}
        q = Cell(px, True); return q.flip() if s.f < 0 else q
    def tick(s):
        super().tick(); FACTS.setdefault('way', []).append((s.x, s.lift, s.y, bool(s.smear), s.calm)); s.vx = s.x - s.lastx; vy = s.lift - s.lastlift; s.lastx, s.lastlift = s.x, s.lift
        m = Man(s.look, s.live(), None); hold = s.look > 1; kx, ky = s.x * s.f + m.knot[0], -s.lift + m.knot[1]
        if hold:                                     # his cloth: points that lag behind the knot, drawn toward the picked shape
            want = {2: (((-1, 4), (-1, 8), (0, 12)),), 3: (((-4, -1), (-8, -1), (-12, -2), (-16, -1)), ((-4, 3), (-8, 5), (-12, 5)))}[s.look]; a = math.radians(m.p.roll)
            if not s.chains or s.calm or not hasattr(s, '_c') or s._cf != s.f: s._c = [[[kx + x, ky + y, 0, 0] for x, y in w] for w in want]; s._cf = s.f
            for w, ch in zip(want, s._c):
                px_, py_ = kx, ky; seg = 4
                for (wx, wy), q in zip(w, ch):
                    tx, ty = kx + wx * (1 - abs(math.sin(a)) * .3), ky + wy; q[2] = (q[2] + (tx - q[0]) * .16) * .8; q[3] = (q[3] + (ty - q[1]) * .16) * .8; q[0] += q[2]; q[1] += q[3]; d = math.hypot(q[0] - px_, q[1] - py_) or 1; k = min(1, seg * 1.25 / d); q[0], q[1] = px_ + (q[0] - px_) * k, py_ + (q[1] - py_) * k; q[1] = min(q[1], -1); px_, py_ = q[0], q[1]
            s.chains = [[(m.knot[0], m.knot[1])] + [(q[0] - s.x * s.f, q[1] + s.lift) for q in ch] for ch in s._c]
        pts = dict(n=m.handat[0], f=m.handat[1], N=m.footat[0], F=m.footat[1]); s.trail.append({k: (s.x + s.f * q[0], s.lift - q[1]) for k, q in pts.items()} | dict(on=s.smear)); s.trail = s.trail[-6:]
    def swept(s, keep=4):                            # the way of a limb over the last frames: wide and white at the limb, thin and dark behind, torn
        px = {}
        for k in 'nfNF':
            T = [q[k] for q in s.trail[-keep:]]; on = [k in q['on'] for q in s.trail[-keep:]]
            if len(T) < 2 or not any(on[-2:]): continue
            S = []
            for j in range(len(T) - 1):
                if not on[j + 1]: continue
                p0, p1, p2, p3 = T[max(0, j - 1)], T[j], T[j + 1], T[min(len(T) - 1, j + 2)]; n = max(2, int(math.dist(p1, p2) * 1.5))
                for i in range(n): t = (i + 1) / n; S.append(tuple(.5 * (2 * p1[z] + (p2[z] - p0[z]) * t + (2 * p0[z] - 5 * p1[z] + 4 * p2[z] - p3[z]) * t * t + (3 * p1[z] - p0[z] - 3 * p2[z] + p3[z]) * t ** 3) for z in (0, 1)))
            N = len(S); W = s.wide or s.WIDE[k]
            for i, (x, u) in enumerate(S):
                q = (i + 1) / N; r = W / 2 * q ** .7
                for a in range(-round(r), round(r) + 1):
                    for b in range(-round(r), round(r) + 1):
                        d = math.hypot(a, b)
                        if d <= r and soft(x + a, u + b, s.c.t) < q * 1.5 + .1: X, Y = round(x + a), round(-(u + b)); c = s.tone[0] if q > .55 and d < r * .62 else s.tone[1] if q > .3 else s.tone[2]; px[X, Y] = c if px.get((X, Y)) != s.tone[0] else s.tone[0]
        return px
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); j = (s.c.t % 2) * s.tremble; r = 9 - min(5, s.lift * .12); sc.flat(Cell({(x, y): 'g' for x in range(-12, 13) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y)
        sw = {q: v for q, v in s.swept().items() if q[1] <= 5}
        if sw: sc.put(Cell(ink(sw), True), 0, s.y, shadow=False, z=.4)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        sc.put(c, s.x + j, s.y, lift=s.lift, shadow=False, z=s.z + .5)
    def play(s, *keys):
        s.calm = False
        for k in keys:
            a, x, l0 = s.p, s.x, s.lift; s.smear = k.smear; s.wide = k.wide
            for i in range(k.n):
                t = EASE[k.how]((i + 1) / k.n); s.p = a.mix(k.pose, t); s.x = x + k.go * t * s.f
                if k.lift is not None: s.lift = lerp(l0, k.lift, t)
                yield
            s.smear = ''
    def settle(s, n=7):
        s.p = s.p.but(roll=(s.p.roll + 180) % 360 - 180); yield from s.play(Key(s.rest.but(near=REST_HAND[0], far=REST_HAND[1], feet=REST_FEET), n, how='both', lift=0)); s.p = s.rest; s.calm = True
    def stand(s, n):
        s.p = s.rest; s.calm = True
        for _ in range(n): yield
    def go(s, dx, speed=1.3, run=False, pose=None, turn=True):         # pose: its arms, sink and lean stay while he walks
        s.calm = False; x1 = s.x + dx; n = 0
        if turn: s.dir = 'right' if dx > 0 else 'left'
        while abs(x1 - s.x) > speed:
            s.x += speed if dx > 0 else -speed; n += 1; k = n * speed / (26 if run else 17) * math.tau; way = 1 if (dx > 0) == (s.f > 0) else -1; L = 10 if run else 6; ft = lambda a: (math.cos(a) * L * way - 1, min(0, math.sin(a) * (6 if run else 3)))
            h = pose or (Pose(sink=1, lean=.3, near=(-4 - math.cos(k) * 9, -9 + abs(math.cos(k)) * 2), far=(5 + math.cos(k) * 9, -10)) if run else Pose(near=(-12 - math.cos(k) * 3, -6), far=(10 + math.cos(k) * 3, -8))); s.p = h.but(feet=(ft(k), ft(k + math.pi)), sink=h.sink + (abs(math.sin(k)) > .8) * 1)
            if run and n % 7 == 0: s.c.dust(s.x - 5 * s.f, s.y, 5, s.f)
            yield
        s.x = x1; s.calm = True; s.p = s.rest
    def dash(s, dx=40, n=8):                         # the slip: low and flat over the grass, his front stays where it was
        s.solid = False; back = (dx > 0) != (s.f > 0); s.c.dust(s.x, s.y, 7, s.f); P_ = Pose(sink=4, lean=-.2 if back else .45, near=(-13, -8), far=(9, -9), feet=((-12, -1), (8, 0)))
        yield from s.play(Key(P['crouch'], 2), Key(P_, n, abs(dx) * (-1 if back else 1)), Key(P['guard'], 4)); s.solid = True; s.c.dust(s.x + 4 * s.f, s.y, 5, -s.f)
def star(c, x, y, up, size=1.0, ang=0, tones='Wso', n=4, spikes=7):     # where a blow lands: a torn star, long along the blow
    t0 = c.t; seed = random.randrange(99); L = [random.uniform(.55, 1.25) for _ in range(spikes)]
    def d(sc, t):
        k = t - t0
        if k >= n: return
        R = (6, 11, 12, 10)[min(3, k)] * size; hole = (0, 0, 4, 7)[min(3, k)] * size; px = {}; Q = math.ceil(R * 1.5)
        for a in range(-Q, Q + 1):
            for b in range(-Q, Q + 1):
                r = math.hypot(a, b); th = (math.atan2(b, a) - math.radians(ang)) % math.tau; w = th / math.tau * spikes; i = int(w) % spikes; v = abs(w - int(w) - .5) * 2; edge_ = R * (.34 + .66 * v ** 2.2 * L[i if w - int(w) < .5 else (i + 1) % spikes]) * (1.35 if abs(math.cos(th)) > .9 else 1)
                if hole <= r <= edge_: px[a, b] = tones[0] if r < edge_ * .55 and k < 3 else tones[1] if r < edge_ * .8 else tones[2]
        sc.put(Cell(ink(px) if k < 3 else px, True), x, y + 3, lift=up, shadow=False, z=6)
    c.each.append(d)
PALE = dict(k='k', n='b', w='b', b='y', r='y', u='y', g='y')      # a struck foe: white, its own folds still seen (all white it was a roll of paper)
class Foe(Act):
    """the game's crab or banger: pushed, thrown up, stunned; it never plays a frame the game has not"""
    def __init__(s, c, x, y, big=False, dir='left', hp=9):
        super().__init__(c, {}, x, y, dir); s.big, s.vx, s.vy, s.vu, s.stunned, s.turn, s.spin, s.hp, s.way, s.speed = big, 0, 0, 0, 0, 0, 0, hp, None, .5; s.high = 12 if big else 9; s.w = 13 if big else 9; s.grip = None; s.hits = 0; s.over = []; s.lean = 0; s.held_ = False; s.sq = 1
        c.acts.append(s); c.foes.append(s)
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    def cell(s):
        K = BANG if s.big else CRAB; h = K('hurt'); w = K('walk'); i = K('idle') if not s.big else w[:1]
        q = h[min(len(h) - 1, max(0, len(h) - 1 - s.stunned // 5))] if s.stunned > 0 else w[s.steps // 4 % len(w)] if s.way is not None and not s.held_ else i[s.c.t // 8 % len(i)]; q = q.flip() if s.f < 0 else q
        if s.lean: q = bend(q, s.lean)
        if s.sq != 1: q = squash(q, 2 - s.sq, s.sq)
        if s.turn: q = Cell({(x, y - s.high): v for (x, y), v in rot(Cell({(x, y + s.high): v for (x, y), v in q.px.items()}), s.turn).px.items()})
        px = dict(q.px)
        for g in s.over: px.update(g(s))
        return Cell(px, q.glow)
    def tick(s):
        s.flash -= 1; s.stunned -= 1
        if s.grip: return
        s.x += s.vx; s.y += s.vy; s.lift += s.vu; s.turn += s.spin; air = s.lift > 0
        if air: s.vu -= .42
        elif s.vu < 0:
            hard = s.vu < -2.5; s.lift = 0; s.vu = -s.vu * .35 if hard and not s.big else 0; s.spin = 0; s.turn = 0 if abs(s.turn % 360) < 60 or abs(s.turn % 360) > 300 or not hard else s.turn; s.c.thud(s.x, s.y, .6 if hard else .3)
            if s.vu <= 0: s.turn = 0
        k = .97 if air else .8; s.vx *= k; s.vy *= k
        if s.stunned <= 0 and s.way is not None and not s.held_ and not air:
            d = s.way() if callable(s.way) else s.way
            if d and abs(d[0] - s.x) + abs(d[1] - s.y) > 3: g = math.hypot(d[0] - s.x, d[1] - s.y); s.x += (d[0] - s.x) / g * s.speed; s.y += (d[1] - s.y) / g * s.speed; s.dir = 'right' if d[0] > s.x else 'left'; s.steps += 1
    def hit(s, vx=1.5, vy=0, up=0, stun=14, spin=0, cut=None, size=1, scrap=True):
        if s.hidden: return
        if s.c.me:
            FACTS.setdefault('off', []).append(len(s.c.sc.frames)) if not 10 < s.x < 166 else None
            m = s.c.me; q = m.man(); FACTS.setdefault('hits', []).append((len(s.c.sc.frames), max(0, min(math.dist((x, u), (s.x, s.lift + s.high)) for x, _, u in (m.at(j) for j in (*q.handat, *q.footat, *q.elbow, *q.kneeat, q.head, q.chest))) - s.w - 3)))
        m = .28 if s.big else 1; s.vx, s.vy = vx * m, vy * m; s.vu = 0 if s.big else up; s.lift += .1 if s.vu else 0; s.stunned = max(s.stunned, stun); s.flash = 2; s.spin = 0 if s.big else spin; s.hits += 1; way = 1 if vx >= 0 else -1
        if scrap: s.c.burst('spark', s.x, s.y + 1, s.high + s.lift, round(6 * size), 2.6 * size ** .5, 0 if way > 0 else 180, 100, lift=1.4, life=14); s.c.burst('steel', s.x, s.y + 1, s.high + s.lift, round(2 * size), 1.6, 0 if way > 0 else 180, 140, lift=2, shape='shard', rest=18, streak=0, life=24)
        if cut is not None: slashmark(s.c, s, cut, 9 + 3 * size)
    def wreck(s, power=1.8, n=12, way=0):
        if s.hidden: return
        s.stunned = 0; shatter(s.c, s, n, power, None, 1.9, 18, 3, way); s.c.burst('ember', s.x, s.y, s.high, 12, 2.2, lift=1.5, life=20); s.c.burst('steel', s.x, s.y, s.high, 6, 2, lift=2.2, shape='shard', rest=16, streak=0, life=26); s.c.rags(s.x, s.y, s.high)
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); r = (11 if s.big else 9) - min(4, s.lift * .12); sc.flat(Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y)
        if s.flash > 0: c = Cell({q: PALE.get(v, 'W') for q, v in c.px.items()}, True)
        elif s.tint: c = c.recolour(s.tint)
        sc.put(c, s.x + ((s.c.t % 2) * 2 - 1 if s.shake else 0), s.y, lift=s.lift, shadow=False, z=s.z)
        sc.now.setdefault('foes', []).append((s, c, round(s.x), round(s.y) - round(s.lift), not (s.flash > 0 or s.stunned > 0 or s.tint or s.grip or s.held_)))
def slashmark(c, foe, ang, l, n=5):                  # the cut itself on the body: a bowed sliver, white, then warm, then torn
    t0 = c.t; a = math.radians(ang)
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}; w = (2.4, 2.8, 1.8, 1, .6)[min(4, k)]; L = l * (1 if k else .6)
        for i in range(-round(L), round(L) + 1):
            h = w * (1 - (i / L) ** 2); o = -3 * (1 - (i / L) ** 2)
            for j in range(-3, 4):
                if abs(j) <= h / 2 + .2: px[round(math.cos(a) * i - math.sin(a) * (j + o)), round(math.sin(a) * i + math.cos(a) * (j + o))] = 'W' if k < 3 else 's' if k == 3 else 'o'
        sc.put(Cell(ink(px) if k < 3 else px, True), foe.x, foe.y + 2, lift=foe.high + foe.lift + 2, shadow=False, z=6)
    c.each.append(d)
class Puff:                                         # one ball of smoke: lit from upper left, torn open from its thin side
    def __init__(s, x, y, up, r, ramp, life, vx=0, vu=0, vy=0, grow=1.3, seed=None, wait=0, z=3): s.x, s.y, s.up, s.r, s.ramp, s.life, s.vx, s.vu, s.vy, s.grow, s.t, s.seed, s.wait, s.z = x, y, up, r, ramp, life, vx, vu, vy, grow, 0, random.randrange(999) if seed is None else seed, wait, z
    def step(s):
        if s.wait > 0: s.wait -= 1; return
        s.t += 1; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vx *= .9; s.vu *= .95; s.vy *= .9
    def cell(s):
        k = s.t / s.life; r = s.r * (.45 + .55 * min(1, s.t / 3)) * (1 + (s.grow - 1) * k); px = {}; R = math.ceil(r) + 1; n = len(s.ramp)
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                d = math.hypot(x, y * 1.15) / r + (soft(x + s.seed, y + s.seed * 3, s.seed) - .5) * .55
                if d > 1 or soft(x + 40 + s.seed, y - s.t // 3, 5) < (k - .35) * 1.55: continue
                l = (x * .5 + y * .85) / r + d * .35 + k * .8 - .1; px[x, y] = s.ramp[max(0, min(n - 1, int(max(0, (l + .8) / 1.9) ** 1.45 * n)))]
        return px
class Stage(Show):
    def __init__(s, w=176, h=100, night=False, seed=5): super().__init__(w, h, night, seed=seed); s.foes, s.puffs, s.me = [], [], None; s.each.append(s._smoke); s.wind = -.1; keys.LOG.clear(); FACTS.clear(); keys.NOW[0] = lambda: len(s.sc.frames)
    def puff(s, x, y, up, r, ramp='WWyyb', life=26, **k): s.puffs.append(Puff(x, y, up, r, ramp, life, **k))
    def _clear(s):                                   # scrap never flies through him or lies on him; who stands in him or is struck outside the view is told
        m = s.me; t = len(s.sc.frames)
        for p in s.pieces:
            d = p.x - m.x
            if abs(d) < 15 and abs(p.y - m.y) < 9 and p.up < m.lift + 26:
                if p.down: p.lie = max(p.lie, p.rest - 6)
                elif p.vx * d < .6: p.vx = (1 if d > 0 else -1) * max(.8, abs(p.vx))
        for f in s.foes:
            if not (f.hidden or m.hidden or f.grip) and abs(f.x - m.x) < 14 and abs(f.y - m.y) < 6 and abs(f.lift - m.lift) < 8: FACTS.setdefault('inside', []).append(t)
    def _smoke(s, sc, t):
        if s.me: s._clear()
        for p in s.puffs:
            if p.wait <= 0: sc.put(Cell(p.cell(), True), p.x, p.y, lift=p.up, shadow=False, z=p.z)
            p.step()
        s.puffs = [p for p in s.puffs if p.t < p.life]
    def cloud_(s, x, y, up, n, size, ramp='WWyyb', way=0, power=1.5, life=28, spread=60, z=3):     # a gun's smoke: balls thrown along way, big ones first
        for i in range(n): a = math.radians(way + random.uniform(-.5, .5) * spread); p = power * random.uniform(.3, 1.2); s.puff(x + math.cos(a) * 2, y + random.uniform(-1, 1), up - math.sin(a) * 2, size * random.uniform(.55, 1.1), ramp, round(life * random.uniform(.7, 1.2)), vx=math.cos(a) * p, vu=-math.sin(a) * p + .12, wait=i // 3, z=z)
    def muzzle(s, x, y, up, ang=0, size=1.0, f=1):   # fire out of a barrel: a torn cone, three frames, then smoke
        t0 = s.t; seed = random.randrange(99)
        def d(sc, t):
            k = t - t0
            if k > 3: return
            L = (15, 19, 13, 7)[k] * size; W = (4, 5.5, 4, 2)[k] * size
            def fl(u, v):
                if u < 0 or u > L: return
                q = u / L; h = W * math.sin(min(1, q * 1.7 + .18) * math.pi * .62) * (1 - q * .55); j = abs(v) / max(.1, h) + (soft(int(u * 1.4) + seed, int(v * 2) + k * 9, seed) - .45) * .9 * q
                if j > 1: return
                return ('W' if j < .5 and q < .75 else 's' if j < .8 else 'o') if k < 2 else ('s' if j < .5 else 'o' if j < .85 else 'r')
            px = shape(fl, ang, (L, W)); star = {}
            if k < 2:
                for a in (60, 115, -60, -115): 
                    for r in range(1, round(7 * size)): star[round(math.cos(math.radians(ang + a)) * r), round(math.sin(math.radians(ang + a)) * r)] = 'W' if r < 4 else 's'
            sc.put(Cell({(a * f, b): v for (a, b), v in ink({**star, **px}).items()}, True), x, y + 1, lift=up, shadow=False, z=5)
        s.each.append(d); s.puff(x + f * 5, y, up, 6 * size ** .5, 'Wsou', 9, vx=f * 1.5, z=4); s.cloud_(x + f * 6 * math.cos(math.radians(ang)), y, up - 6 * math.sin(math.radians(ang)), round(7 * size), 6 * size ** .6, way=ang if f > 0 else 180 - ang, power=2.6 * size ** .5); s.burst('ember', x, y, up, round(6 * size), 3, ang if f > 0 else 180 - ang, 50, lift=.8, life=14)
        s.shine(x, y, 24 * size)
    def shine(s, x, y, r, n=3, tone='s'):              # the grass answers a light
        t0 = s.t
        def d(sc, t):
            k = t - t0
            if k < n: q = r * (1 - k / n * .5); sc.flat(Cell({(a, b): tone for a in range(-round(q), round(q) + 1) for b in range(-round(q * .4), round(q * .4) + 1) if math.hypot(a, b * 2.5) < q and kept(a + round(x), b + round(y), .75 - math.hypot(a, b * 2.5) / q * .7)}, True), x, y)
        s.each.append(d)
    lit = shine                                      # blaze.Air keeps its light mask under this name
    def bang(s, x, y, size=1.0, up=6):               # powder goes up on the ground: a ball of fire that opens, tears and turns to smoke
        t0 = s.t; seed = random.randrange(99); s.jolt = max(s.jolt, round(3 + 2 * size)); s.shine(x, y, 40 * size, 5)
        def d(sc, t):
            k = t - t0
            if k > 8: return
            r = (7, 13, 16, 17, 17, 16, 15, 13, 11)[k] * size; px = {}; R = math.ceil(r)
            for a in range(-R - 4, R + 5):
                for b in range(-R - 4, R // 2 + 2):
                    q = math.hypot(a, b * (1.05 if b < 0 else 1.9)) / r + (soft(a + seed, b + k * 2, seed) - .5) * .8
                    if q > 1 or soft(a + 9, b - k * 2 + seed, 3) < (k - 3.4) * .17: continue
                    m = q + k * .085; px[a, b] = 'W' if m < .5 else 's' if m < .72 else 'o' if m < .98 else 'r' if m < 1.25 else 'w'
            sc.put(Cell(ink(px) if k < 6 else px, True), x, y + 4, lift=up + k * .8, shadow=False, z=4)
        s.each.append(d); s.thud(x, y, 1.1 * size); s.burst('ember', x, y, up, round(16 * size), 3.4 * size ** .5, lift=2.6, life=30); s.burst('stone', x, y, up, round(5 * size), 2.2, lift=3, shape='chip', rest=50, streak=0, life=34)
        for i in range(round(9 * size)): a = i / 9 / size * math.tau; s.puff(x + math.cos(a) * 9 * size, y + math.sin(a) * 3 * size, up + 4 + 6 * size * random.random(), 7 * size ** .7 * random.uniform(.7, 1.1), 'sybn', round(34 * random.uniform(.8, 1.2)), vx=math.cos(a) * 1.1, vu=.7, wait=4 + i % 4)
        s.scorch(x, y, 11 * size)
    def scorch(s, x, y, r): seed = random.randrange(99); s.floor(Cell({(a, b): 'n' if math.hypot(a, b * 2.4) / r + soft(a, b, seed) * .5 < .62 else 'w' if kept(a, b, .6) else 'g' for a in range(-round(r) - 3, round(r) + 4) for b in range(-round(r / 2) - 1, round(r / 2) + 2) if math.hypot(a, b * 2.4) / r + soft(a, b, seed) * .5 < 1.05}), x, y)
    def rags(s, x, y, up): [s.puff(x + d * 7, y, up + abs(d) * 3, 4.5 - abs(d), 'ybn', 13, vx=d * .8, vu=.35) for d in (-1, 0, 1)]     # smoke of a foe that bursts: three small torn ones
    def fog(s, x, y, up=3, r=8, ramp='Wyyb', life=30, **k): s.puff(x, y, up, r, ramp, life, vu=.05, **k)
    def hold(s, n, fn=None):
        for i in range(n): fn(i) if fn else None; yield
    def film(s, *scripts, n=140): s.run(*scripts, n=n); s.sc._close(); return s.sc.frames[:n]
def near(c, x, y, r, dy=9): return [f for f in c.foes if not f.hidden and abs(f.x - x) <= r and abs(f.y - y) <= dy]
def ahead(c, reach, dy=10, back=0): m = c.me; return [f for f in c.foes if not f.hidden and -back <= (f.x - m.x) * m.f <= reach + f.w * .6 and abs(f.y - m.y) <= dy]
