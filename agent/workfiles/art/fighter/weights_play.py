# weights_play.py: the moves of The Weights, set a. film to fly are the stairs' (a foe pales where it stands, two frames with the blow, then it flies; how it
# breaks); Lifter: him as an actor, his loads drag the torn sheet, his bare limbs thin wind; Loose: a load off him (hangs, flies, lies, comes home);
# blow(): wind up, lunge to the touch; slide(): shoved through the turf; throw(), hang_all(), fall_all(), wear(). a move is a generator (c, me, ..)
from weights_fx import *
from weights_shapes import TILT
def film(c, gen, tail=16, cap=236):                  # cut where the scene is over, calm frames after it
    end = []
    def g():
        yield from gen; end.append(len(c.sc.frames))
        while True: yield
    cap = int(os.environ.get('CAP', cap)); fr = c.film(g(), n=cap); e = end[0] if end else cap; return fr[:min(cap, e + tail)]
def put(c, fn, x, y, up=0, z=1, n=40, f=1):          # an element by its age; fn gives {} when it is over
    t0 = c.t
    def d(sc, t):
        k = t - t0; q = fn(k) if k < n else None
        if q: sc.put(Cell(q if f > 0 else {(-a, b): v for (a, b), v in q.items()}, True), x() if callable(x) else x, y, lift=up() if callable(up) else up, shadow=False, z=z)
    c.each.append(d)
def lie(c, fn, x, y, n=34, f=1):                     # a mark in the grass for n frames
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k < n: px = fn(k); sc.flat(Cell(px if f > 0 else {(-a, b): v for (a, b), v in px.items()}), x, y)
    c.each.append(d)
class Foe(Foe):
    """the kit's foe; struck it pales for one frame, only its shell: ink, eyes, claws and horn keep their own"""
    def draw(s, sc):
        if s.flash > 0 and not s.hidden: c = s.cell; q = c(); s.flash = 0; s.cell = lambda: Cell({p: 'W' if v in 'uoew' else v for p, v in q.px.items()}, True); super().draw(sc); s.cell = c
        else: super().draw(sc)
    @property
    def top(s): return (25 if s.big else 15) * s.sq
def come(c, x, x1, n=30, big=False, y=84): f = Foe(c, x, y, big=big, dir='left' if x > x1 else 'right'); f.way = (x1, y); f.speed = abs(x - x1) / n; return f
def gone(c, f, way=1, x=None, out=0):                # a small foe breaks: two halves of its shell and its legs fly out to both sides over 10 frames. out: all of it to that side, gone sooner (set b: away from him)
    if f.hidden: return
    q = {p: v for p, v in f.cell().px.items()}; f.tok = object(); f.grip = None; f.hidden = True; x0, y0, l0, t0 = f.x, f.y, f.lift, c.t; ys = [y for _, y in q]; lo, hi = min(ys), max(ys); P = {n: {} for n in ('left', 'right', 'leg', 'claw')}
    for (a, b), v in q.items(): P[('leg' if a < 0 else 'claw') if b > lerp(lo, hi, .72) else 'left' if a + (noise2(b // 2, 5) - .5) * 5 < 0 else 'right'][a, b] = v
    FLY = dict(left=(-2.7, 2.7, -17), right=(2.7, 3.1, 15), leg=(-1.7, 1.5, -11), claw=(2.0, 1.7, 13)); out = out or (getattr(c, 'outward', False) and (1 if f.x > c.me.x else -1)); FLY = {n: (out * (abs(v[0]) * .7 + .3 * (n in ('right', 'claw')) + .4), v[1], v[2]) for n, v in FLY.items()} if out else FLY; E0, E1 = (8, 13) if out else (11, 17); M = {n: (round(sum(a for a, _ in r) / len(r)), round(sum(b for _, b in r) / len(r))) for n, r in P.items() if r}
    B = {n: Cell(ink({(a - M[n][0], b - M[n][1]): v for (a, b), v in P[n].items()}), True) for n in M}
    def d(sc, t):
        k = t - t0
        if k > E1: return
        for n, (vx, vu, spin) in FLY.items():
            if n not in B: continue
            mx, my = M[n]; h = l0 - my; T = (vu + math.sqrt(vu * vu + .8 * max(0, h))) / .4; j = min(k, T); u = max(2, h + vu * j - .2 * j * j); ang = round(spin * j / 15) * 15; cell = rot(B[n], ang) if ang else B[n]
            if k > E0: cell = Cell({p: v for p, v in cell.px.items() if noise2(p[0] // 2, p[1] // 2, 3) > (k - E0) / (E1 - E0 + 1)}, True)
            sc.put(cell, x0 + mx + vx * j + way * .5 * j, y0 + 1, lift=u, shadow=False, z=.2)
    c.each.append(d); c.thud(f.x, f.y, .4)
def gone_big(c, b, way=1, apart=False, skip=0, up=0):              # a big foe breaks: three frames the cracks run over it, then two halves fly along the blow, its feet drop, the horn turns in the air and falls last. in front of all. apart: from above, both halves and the horn out to the sides, behind him, never across his face. skip: that many frames of the cracks left out. up: it breaks that high in the air
    if b.hidden: return
    b.flash = 0; b.stunned = 26; q = {p: v for p, v in b.cell().px.items()}; b.tok = object(); b.hidden = True; x0, y0, t0 = b.x, b.y, c.t; f = b.f; P = {n: {} for n in 'horn up low near far'.split()}
    for (x, y), v in q.items(): P['horn' if y < -17 and not (apart and x * way < -2) else ('near' if x < 1 else 'far') if y > -6 else ('up' if x * way > 0 else 'low') if apart else 'up' if y < -11 - x * .35 + noise2(x // 2, 3) * 2 else 'low'][x, y] = v
    cut = {(x, y) for n, r in P.items() for x, y in r if any((x + a, y + d) in q and (x + a, y + d) not in r for a, d in N4)}; order = sorted(cut, key=lambda p: math.dist(p, (-6 * way, -10)))
    M = {n: (round(sum(x for x, _ in r) / len(r)), round(sum(y for _, y in r) / len(r))) for n, r in P.items() if r}; B = {n: Cell(ink({(x - M[n][0], y - M[n][1]): v for (x, y), v in P[n].items()}), True) for n in M}
    FLY = dict(up=(3.4, 3.0, 11, 0), low=(-3.2, 2.6, 10, 0), near=(-2.4, 1.6, 6, 0), far=(2.5, 1.4, 6, 0), horn=(3.6, 5.2, 17, 0)) if apart else dict(up=(2.7, 3.4, 13, 0), low=(1.7, 2.2, 9, 0), near=(-.6, .8, 0, 2), far=(.7, .6, 0, 1), horn=(.5, 5.6, 17, 0)); c.jolt = 4
    def d(sc, t):
        k = t - t0 + skip
        if k < 3: n = len(order) * (k + 1) // 3; px = dict(q); px.update({p: 'k' for p in order[:n]}); px.update({p: 'W' for p in order[max(0, n - 9):n]}); sc.put(Cell(px, True), x0 + (k % 2) * way, y0, lift=up, shadow=False, z=.2 if apart else 7); return
        for n, (vx, vu, spin, wait) in FLY.items():
            if n not in B: continue
            j = k - 3 - wait; mx, my = M[n]; j = max(0, j); u = up - my + vu * j - .19 * j * j; T = (vu + math.sqrt(vu * vu + .76 * (up - my))) / .38; e = j - T
            if e > 0: j = T; u = 3 if n != 'horn' else 4
            if e > 14: continue
            cell = B[n]; ang = round(spin * j * way / 15) * 15; cell = rot(cell, ang) if ang else cell
            if e > 6: cell = Cell({p: v for p, v in cell.px.items() if noise2(*p, 3) > (e - 6) / 8}, True)
            sc.put(cell, x0 + mx + vx * j * way + (0 if not apart else 9 * (1 if vx > 0 else -1) * way), y0 + 1, lift=max(3, u), shadow=False, z=.2 if apart else 7)
    c.each.append(d); c.thud(b.x, b.y, 1.1)
def struck(f, stun=30): f.hit(0, 0, 0, stun, size=.6, scrap=False)
def clamp(v, a, b): return max(min(a, b), min(max(a, b), v))
def fly(c, me, f, vx=2.4, up=3.4, spin=16, die=0, stop=0, to=None, brk=False, each=None, T=9, w=None):
    """from the frame it is struck. to: (dx, lift): it rises there eased, turning, and hangs (a step in the air). die: it breaks where it lands. brk: a big foe that breaks. each(f): while it flies"""
    f.tok = tok = object(); struck(f); f.grip = True; w = w or me.f
    def g():
        yield; c.stop = max(c.stop, stop); yield
        if f.big:
            for i in range(5): f.x += vx * w * (.5 - i * .1); f.lean = .12 * w * vx / 2; yield
            f.grip = None; f.vx = 0
            if brk: gone_big(c, f, w)
            else:
                for i in range(12): f.lean *= .85; yield
            return
        for i in range(2): f.x += vx * w * .6; f.lift += up * .6; f.turn += spin * w * .3; yield
        if to:
            x, l, a = f.x, f.lift, f.turn
            for i in range(60):
                if f.tok is not tok or f.hidden: return
                k = EASE['out'](min(1, (i + 1) / T)); f.x, f.lift, f.turn = x + (to[0] * w - (x - x0)) * k, l + (to[1] - l) * k, a * (1 - k) + (360 * w * k if spin else 0); f.stunned = 20; yield
            return
        f.grip = None; f.vx, f.vu, f.spin = vx * w, up, spin * w
        while f.lift > 0 or f.vu > 0:
            if f.tok is not tok or f.hidden: return
            f.stunned = 20; each and each(f); yield
            if die and not 8 < f.x < 168: break
        if die: gone(c, f, w)
        else: f.turn = f.spin = 0
    x0 = f.x; c.go(g())
SMALL = lambda n: n > 1
def short(P_, l=15):                                 # a level blow: the smear lies along the striking arm only, never out of the other fist
    d = 0
    for i in range(len(P_) - 1, 0, -1):
        d += math.dist(P_[i], P_[i - 1])
        if d > l: return P_[i:]
    return P_
class Lifter(Him):
    """him with his loads. worn: which are on him (near wrist, far wrist, near ankle, far ankle); slip: px each wrist load slid to the fist"""
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level, None, tone=AIR[level]); s.worn = [1] * 4; s.slip = [0, 0]; s.hist = {k: [] for k in 'nfNF'}; s.old = dict.fromkeys('nfNF', 9); s.gone_ = 0; s.rest = s.p = S['stand']; c.loose = []
    @property
    def bare(s): return not any(s.worn)
    def live(s):
        p = copy.copy(s.p)
        if s.calm:
            k = .5 - .5 * math.cos(s.c.t / (19 if s.bare else 30) * math.tau); p = (S['stand'].mix(S['beam'], k) if s.level < 3 else S['stand3'].mix(S['beam3'], k)) if not s.bare else S['free'].but(sink=-8 + 1.2 * k, near=(-17, -8 - 2 * k), far=(17, -13 + 2 * k)); p.i = s.c.t // 6
        return p
    def man(s): return Trainer(s.look, s.live(), Loads(s.level, tuple(s.worn), slip=tuple(s.slip)), s.chains if not s.calm else None)
    def swept(s, keep=4): return {}
    def tick(s):
        was = s.smear; s.smear = was or ('N' if s.gone_ else ''); super().tick(); s.smear = was; T = s.trail[-1]
        for k in 'nfNF':
            H = s.hist[k]
            if s.gone_ or s.p.feet == S['drop'].feet: H.clear(); s.old[k] = 9; continue      # none under him as he falls
            if k in was:
                if s.old[k]: H.clear(); H.append(s.trail[-2][k] if len(s.trail) > 1 and not s.gone_ else T[k])
                H.append(T[k]); s.old[k] = 0
            else: s.old[k] += 1
        s.gone_ = max(0, s.gone_ - 1)
    def draw(s, sc):
        if not s.hidden:
            for j, k in enumerate('nfNF'):
                H, o = s.hist[k][-8:], s.old[k]
                if o > 2 or len(H) < 2 or sum(math.dist(a, b) for a, b in zip(H, H[1:])) < 9: continue
                P_ = line(*[(x, -u) for x, u in H]); P_ = short(P_) if j < 2 and max(p[1] for p in P_) - min(p[1] for p in P_) < 12 else P_; turn_ = sum((b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0]) for a, b, c in zip(P_, P_[1:], P_[2:])); side = (1 if turn_ >= 0 else -1) if abs(turn_) > .5 else 1 if P_[-1][0] > P_[0][0] else -1
                px = swing(P_, (11, 9)[j > 1] + s.level, SWING[s.level], s.level + j, (0, .4, .75)[o], side) if s.worn[j] else wind(P_, 8, AIR[s.level], 3 + j, (0, .35, .7)[o], False)
                sc.put(Cell({q: v for q, v in px.items() if q[1] < 4}, True), 0, s.y, shadow=False, z=.4)
            if s.calm and s.level > 1 and s.worn[2] and s.worn[3]: sc.flat(Cell(sunk(s.level, s.man())[0] if s.f > 0 else {(-x, y): v for (x, y), v in sunk(s.level, s.man())[0].items()}, True), s.x, s.y)
        super().draw(sc)
    def settle(s, n=6): s.p.roll = 0; q = s.live_rest(); yield from s.play(Key(q, n, how='both', lift=0)); s.slip = [0, 0]; s.p = s.rest; s.calm = True
    def live_rest(s): was, s.calm = s.calm, True; q = s.live(); s.calm = was; return q
    def go(s, dx, speed=None, run=False, turn=True):          # with the loads on he treads: every step shakes the land; without them he is off
        W_ = S['stand'].but(sink=-6, lean=.06) if any(s.worn) else S['free'].but(sink=-6, lean=.22); heavy = s.worn[2] or s.worn[3]; x0 = s.x; k = 0
        for _ in super().go(dx, speed or (1.5 if heavy else 2.6), run, W_.but(lean=.16) if run else W_, turn):
            if heavy and int(abs(s.x - x0) / 13) > k: k += 1; s.tread(k)
            yield
        s.p = s.rest
    def tread(s, k=0):
        x = s.x + 6 * s.f
        s.c.dust(x, s.y, 3 + s.level, s.f)
        if s.level > 1: s.c.jolt = max(s.c.jolt, 1)
        if s.level == 3: lie(s.c, lambda q, k=k: {p: v for p, v in crack(3 + k % 3, 11, 1, 20).items() if q < 16 or noise2(*p, 3) > (q - 16) / 14}, x, s.y + 1, 30, s.f); s.c.burst('dirt', x, s.y, 1, 3, 1.2, -90, 140, lift=1.6, shape='chip', rest=6, glow=False)
    def dash(s, dx=36, n=8):
        back = (dx > 0) != (s.f > 0); L_ = S['stand'].but(lean=-.22 if back else .34, near=(-20, -13), far=(18, -9), feet=((-15, 0), (11, 0))); s.c.dust(s.x, s.y, 7, s.f)
        yield from s.play(Key(S['draw'], 3, 0, 'both'), Key(L_, n, abs(dx) * (-1 if back else 1), 'both', 'NF')); s.c.dust(s.x + 6 * s.f, s.y, 6, -s.f); yield from s.settle(6)
    def flit(s, x, y=None, lift=0, dir=None, pose=None):       # gone, and there: only thin wind between
        x0, y0, l0 = s.x, s.y, s.lift; s.x, s.y, s.lift = x, y if y is not None else s.y, lift; s.dir = dir or s.dir; s.calm = False; s.p = pose or s.p; s.gone_ = 1; w = x - x0
        if abs(w) > 12: put(s.c, lambda k: wind(line((w * .62, (l0 - lift) * .62 - 5), (w * .8, -6 + (l0 - lift) * .8), (w, l0 - lift)), 9, AIR[s.level], 5, (0, .25, .55, .8)[k], False) if k < 4 else {}, x0, min(y0, s.y) - .5, l0 + 15, -1, 5)
def pound(c, x, y, size, r=13):                      # a load in the ground: crumbs only outward, from beyond its hole
    for w in (-1, 1): c.burst('dirt', x + r * w, y + 1, 1, round(4 * size), 1.5 * size, 0 if w > 0 else 180, 60, lift=1.7 * size, shape='chip', rest=24, glow=False); c.burst('turf', x + r * w, y, 1, 2, 1.6 * size, 0 if w > 0 else 180, 60, lift=1.4 * size, shape='leaf', rest=18, glow=False)
    c.jolt = max(c.jolt, round(2 + 2 * size))
class Loose:
    """a load off him. mode hang fly lie; at x, y, lift"""
    def __init__(s, c, me, n):
        m = me.man(); j = (*m.handat, *m.footat)[n]; s.c, s.me, s.n, s.level = c, me, n, me.level; s.x, s.y, s.lift = me.at(j); s.ang = me.f * ((*m.arm_ang, *m.leg_ang)[n] + TILT[n][0]); s.mode = 'hang'; s.t0 = c.t; s.path = []; me.worn[n] = 0; c.loose.append(s); c.each.append(s.draw); s.spin = 0; s.lift += 3 if n > 1 else 1; s.z = .6; s.hard = 0
    def draw(s, sc, t):
        k = t - s.t0; L = s.level
        if s.mode == 'off': return
        if s.mode == 'lie':
            up = (.35, .8, 1, 1.05, 1, 1, .97, .95, .9, .8, .66, .5, .36, .24, .14)[min(14, k)] if s.hard else 0; small = s.n > 1; sc.put(Cell(down(L, 1 + s.n, small, up if up > .3 else 0, s.n, 'back'), True), s.x, s.y, lift=0, shadow=False, z=-.4); sc.put(Cell(down(L, 1 + s.n, small, 0, s.n, 'load'), True), s.x, s.y, lift=0, shadow=False, z=.6 if s.hard and k < 14 else -.35); return
        a = s.ang * s.me.f; px = load(L, 15 * round(a / 15), small=s.n > 1, n=s.n); sc.flat(Cell({(x, y): 'g' for x in range(-6, 7) for y in (0, 1) if abs(x) + y < 6}), s.x, s.y); sc.put(Cell(px, True), s.x, s.y, lift=s.lift + (s.mode == 'hang' and (t + s.n) % 4 < 2), shadow=False, z=s.z)
        if s.mode == 'fly' and len(s.path) > 2: P_ = line(*s.path[-7:]); sc.put(Cell(swing(P_, 7 + L, SWING[L], 3 + s.n, .15, 1 if P_[-1][0] > P_[0][0] else -1, 0), True), 0, s.y, shadow=False, z=.3)
    def fly(s, x1, high=30, T=14, l1=2, spin=24, how=1.25):
        s.mode = 'fly'; s.path = [(s.x, -s.lift)]; x, l = s.x, s.lift
        for i in range(T): t = ((i + 1) / T) ** how; s.x, s.lift = lerp(x, x1, t), lerp(l, l1, t) + 4 * high * t * (1 - t); s.ang += spin; s.path.append((s.x, -s.lift)); yield
    def land(s, foes=(), hard=1, up=4.2, vx=2.2):                # like a safe: the turf stands up round it
        c = s.c; s.mode = 'lie'; s.t0 = c.t; s.hard = hard; s.lift = 0
        if hard: pound(c, s.x, s.y, .9 + .25 * s.level); c.jolt = max(c.jolt, 3 + s.level); lie(c, lambda k: {p: v for p, v in crack(4, (14, 24, 34)[s.level - 1], s.level, 10).items() if k < 22 or noise2(*p, 3) > (k - 22) / 16}, s.x + 4, s.y + 1, 38)
        for f in foes: w = 1 if f.x >= s.me.x else -1; fly(c, s.me, f, vx + .5 * ((f.x - s.x) * w > 0), up, 15, die=1, stop=2, w=w)
def spark(c, me, name, x, up, size=.9, ang=0, y=None): put(c, lambda k: burst(name, me.level, k, size, ang), x, (me.y if y is None else y), up, .3, 6, me.f)
def aim(me, P1, limb, f):                            # a kick goes to the middle of the foe, where it is
    if limb in 'nf' or f.big: return P1
    i = 'NF'.index(limb); ft = list(P1.feet); want = clamp(f.lift + f.high - 2 - me.lift, 3, 27); y = -want; x = (math.sqrt(max(9, 19 ** 2 - (want - 14) ** 2)) + 3) if f else 0; ft[i] = (min(ft[i][0], x), y); return P1.but(feet=tuple(ft))
def tip(me, pose, limb): m = Trainer(me.look, pose, Loads(me.level, tuple(me.worn), slip=tuple(me.slip))); return (*m.handat, *m.footat)['nfNF'.index(limb)]
def blow(c, me, f, pose, limb, react, wind=None, wait=8, n=3, name='press', stop=2, size=.9, lift=None, push=2, post=5, ang=0, key='light', reach_=30):
    """wind up, lunge so that the limb touches f on the last frame of the strike, react() on that frame, two frames on with it, held"""
    keys.tap(key) if key else 0; j = 'nfNF'.index(limb); P1 = S[pose]; was = me.lift; me.lift = me.lift if lift is None else lift; P1 = aim(me, P1, limb, f); me.lift = was; W_ = S[wind or ('draw' if j < 2 else 'lift')]
    if j < 2 and me.worn[j]: me.slip[j] = 3
    yield from me.play(Key(W_, wait - 1, -2, 'both', '', lift if lift is None else me.lift), Key(W_, 1, -1, 'line')); f.way = None if f.way else f.way; q = tip(me, P1, limb); go = clamp((f.x - me.x) * me.f - (f.w - (2 if j < 2 or f.big else 3)) - q[0], -8, reach_)
    yield from me.play(Key(P1, n, go, 'snap', limb, lift)); x, y, u = me.at(q); spark(c, me, name, x, u, size, ang); react(); heavy = me.worn[j]
    if heavy: c.jolt = max(c.jolt, 2 + me.level); hop_(c, me, me.x, 2 + me.level)
    yield from me.play(Key(P1, 2 + stop * 0, push, 'line', '', lift), Key(P1.but(lean=P1.lean * .9), post, 1, 'out', '', lift))
def hop_(c, me, x, n): [c.burst('dirt', x + d, me.y + 2, 1, 2, .8, -90, 60, lift=2, shape='chip', rest=6, glow=False) for d in (-18, -9, 12, 22, 32)[:n]]
def slide(c, me, f, dist=44, T=13, into=(), die=1, stop=2):      # shoved: it goes through the turf on its feet, a furrow behind it, into whoever stands there
    w = me.f; f.tok = object(); struck(f); f.grip = True; x0 = f.x; into = list(into); s = dict(d=0)
    def track(k): d = s['d']; h = max(0, (k - 30) / 14); return {(x, y): 'w' if y < 1 or soft(x, y, 3) > .5 else 'u' for x in range(round(d * h), round(d)) for y in range(-1, 3) if soft(x * .8, y * 2 + 9, 4) > (.3 if 0 <= y < 2 else .55)}
    lie(c, track, x0, f.y, 44, w)
    def g():
        yield; c.stop = max(c.stop, stop); yield
        for i in range(T):
            t = EASE['out']((i + 1) / T); f.x = x0 + w * dist * t; s['d'] = dist * t; f.turn = -9 * w * (1 - t) if not f.big else 0; f.lean = .14 * w * (1 - t) if f.big else 0; f.stunned = 20
            if i % 2 == 0: c.dust(f.x + 6 * w, f.y, 5, w)
            for q in list(into):
                if not q.hidden and abs(q.x - f.x) < f.w + q.w - 2: into.remove(q); q.way = None; spark(c, me, 'light', q.x - 8 * w, 9, .7, y=q.y); fly(c, me, q, 2.6, 3.4, 16, die=1)
            yield
        f.turn = 0; f.grip = None
        if die: gone(c, f, w)
    c.go(g())
def throw(c, me, n, x1, high=30, T=14, pose='toss', limb='N', l1=2, wait=8, how=1.25, key='heavy', y=None, spin=24, touch=()):      # off his limb into the air: (yields the Loose in c.loose[-1]); it lands by its own script. touch: who is there when it comes down
    keys.tap(key) if key else 0; yield from me.play(Key(S['lift' if n > 1 else 'draw'], wait, -1, 'both'), Key(S[pose], 3, 2, 'snap', limb)); L = Loose(c, me, n); c.dust(L.x, me.y, 4, me.f)
    def g():
        if y: L.y = y
        yield from L.fly(x1, high, T, l1, spin * me.f, how); L.land([f for f in touch if not f.hidden])
    c.go(g()); yield from me.play(Key(S[pose].but(sink=-9), 6, 1, 'out'))
def hang_all(c, me): return [Loose(c, me, n) for n in range(4) if me.worn[n]]
def fall_on(c, me, L, foes, T=7, mid=None):                    # each hanging load comes down on one foe, that one is struck as it lands and flies outward
    for i, (l, f) in enumerate(zip(L, foes)):
        def g(l=l, f=f, i=i):
            for _ in range(i * 3): yield
            x0, u0, fx, fu = l.x, l.lift, f.x, f.lift; w = 1 if fx > (me.x if mid is None else mid) else -1; f.tok = object(); f.grip = True; l.mode = 'fly'; l.path = [(l.x, -l.lift)]
            for q in range(T):
                k = ((q + 1) / T) ** 1.7; l.x = lerp(x0, fx - 5 * w, k); l.lift = lerp(u0, 2, k) + 34 * k * (1 - k); l.y = lerp(l.y, f.y + .5, k); l.ang += 24 * w; f.lift = lerp(fu, 0, k); f.stunned = 20; l.path.append((l.x, -l.lift)); yield
            l.land(); fly(c, me, f, 2.7, 4.2, 15, die=1, stop=1 if i % 2 else 0, w=w)
        c.go(g())
def fall_all(c, me, hard=1, foes=(), wide=1):                # they fall where they hang; the last one shakes the land
    L = [l for l in c.loose if l.mode == 'hang']
    def g(l, i):
        for _ in range(i): yield
        v = 0; out = (-3, 3.4, -1, 1.4)[l.n] * me.f * wide
        while l.lift > 2: v += .9; l.lift = max(0, l.lift - v); l.x += out; yield
        l.land([f for f in foes if not f.hidden] if i == len(L) - 1 else (), hard and i > len(L) - 3, vx=3.6)
    for i, l in enumerate(L): c.go(g(l, i))
def wear(c, me, x=None, say='they come home to his heel'):       # to where they lie; his heel strikes, they leap, he is in them
    L = [l for l in c.loose if l.mode == 'lie']; x = x if x is not None else sum(l.x for l in L) / len(L); keys.say(say) if say else 0
    if abs(x - me.x) > 6: yield from me.go(x - me.x, 3.4)
    me.dir = 'right'; me.calm = False; yield from me.play(Key(S['lift'], 4, 0, 'both')); yield from me.play(Key(S['stand'], 2, 0, 'into', 'N')); c.thud(me.x, me.y, .8); m = Trainer(me.look, S['stand'], Loads(me.level)); J = (*m.handat, *m.footat); done = []
    def g(l, i):
        x0, l0 = l.x, 3; X, _, U = me.at(J[l.n]); l.mode = 'hang'
        for q in range(i): l.lift = l0 + q; yield
        for q in range(6): k = (q + 1) / 6; l.x, l.lift = lerp(x0, X, k), lerp(l0, U, k) + 26 * k * (1 - k); l.ang += 20; yield
        l.mode = 'off'; me.worn[l.n] = 1; done.append(1); c.jolt = max(c.jolt, 1 + me.level); c.burst('spark', X, me.y, U, 3, 1.6, lift=1, life=8)
    for i, l in enumerate(L): c.go(g(l, i))
    while len(done) < len(L): yield
    c.loose = [l for l in c.loose if l.mode != 'off']; c.thud(me.x, me.y, .7); yield from me.play(Key(S['stand'].but(sink=-6), 2), Key(S['stand'], 3, 0, 'both')); yield from me.settle(4)
