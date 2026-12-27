# was_hit.py: what he left does the hitting. blow() his limb on the shell one frame, two frames of give, then flight; second: the one he was there
# runs on through the foe and it bursts out of its far side | passes() any left one straight through a foe | gore() the banger's horn into a chest
from was_out import *
from was_play import *
class Lawn(Stage):                                   # dust and clods here are grey, navy and grass; what is set going runs from this very frame
    def dust(s, x, y, size=6, way=1):
        n = len(s.live); super().dust(x, y, min(6, size), way); sc = s.sc; old = s.live[n:]; del s.live[n:]
        for q in old: s.live.append(tuple(tinted(sc, z) if callable(z) else z for z in q) if isinstance(q, (tuple, list)) else q)
    def burst(s, kind, *a, **k): super().burst('turf' if kind == 'dirt' else kind, *a, **k)
    def go(s, *gs):
        for g in gs:
            try: next(g)
            except StopIteration: continue
            super().go(g)
def tinted(sc, fn):
    def d(*a):
        put = sc.put; sc.put = lambda c, *q, **k: put(c.recolour({'s': 'y', 'u': 'b', 'o': 'y', 'r': 'b', 'W': 'W'}), *q, **k)
        try: return fn(*a)
        finally: sc.put = put
    return d
def new(level, x=48, y=64, seed=5): c = Lawn(seed=seed); me = Swift(c, x, y, level); me.pose_name = 'jab'; return c, me
def struck_(c, f, n=40): f.hit(0, 0, 0, n, scrap=False); f.flash = 0; f.way = None; f.jab = None; f.vx = f.vy = f.vu = f.spin = 0; f.grip = True; f.gripped = False
def give(c, f, way, down=False, n=2, stop=2):        # the limb lies on it, nothing else yet; then two frames it gives: narrower, or lower from above
    struck_(c, f); yield
    for i in range(n):
        f.x += way * (1 if i else 2) * (not down); f.sq = ((.84, .7) if down else (1.1, 1.2))[min(i, 1)]; f.flash = 2 if i == 0 else 0
        if i == n - 1: c.stop = max(c.stop, stop)
        yield
def free(c, f, way, vx=0, up=0, spin=0, kind='tap', size=1.0, jolt=2, then=None, stun=30, vy=0):      # it goes, and what went through it bursts out of its far side
    if f.hidden: return
    m = .3 if f.big else 1; spill(c, f, way, kind, size=size); f.grip = None; f.sq = 1; f.stunned = stun; f.vx, f.vy, f.vu, f.spin = vx * m, vy * m, 0 if f.big else up, 0 if f.big else spin; f.lift += .1 if f.vu else 0; c.jolt = max(c.jolt, jolt)
    if then: yield from then
    yield
def passes(c, f, L, way, dist=26, kind='heel', n=4, rise=0, going=True, **k):      # a left one, whole, from where it stands straight through f; at its middle the foe lets go
    # going: True it is spent and tears | 'back' it goes back to where it stood | 'stay' it stands where it came out
    x0, y0, l0 = L.x, L.y, L.lift; x1 = f.x + way * dist; L.hot = 0; L.dir = ('right' if way > 0 else 'left') if abs(dist) > 8 else L.dir; L.t = max(L.t, 6); done = False
    for i in range(n):
        t = EASE['out']((i + 1) / n); L.x, L.y, L.lift = lerp(x0, x1, t), lerp(y0, f.y - .5, t), l0 + rise * t
        if not done and (i >= n // 2 or (L.x - f.x) * way > -6): done = True; c.go(free(c, f, way, kind=kind, **k))
        yield
    if going is True: L.gone = 2; return
    yield from pause(3); x1, y1, l1 = L.x, L.y, L.lift; x2, y2 = (x0, y0) if going == 'back' else (x1, y1); L.pose = 'jab'; L.awake = 1
    for i in range(5): t = EASE['into']((i + 1) / 5); L.x, L.y, L.lift = lerp(x1, x2, t), lerp(y1, y2, t), lerp(l1, 0, t); yield
def tip(me, P, limb):                                # how far ahead of him that limb ends in that pose, and how high
    m = Quick(me.look, P, Bare(me.level)); x, y = dict(n=m.handat[0], f=m.handat[1], N=m.footat[0], F=m.footat[1])[limb]; return x, -y
def blow(me, wind, hit, f, kind='tap', n=(4, 1), vx=3, up=0, spin=0, limb='f', lift=None, hold=4, then=None, second=False, wmove=-2, stun=30, size=1.0, down=False, rise=0, dist=26, jolt=2, keep=None, by=None, going=True):
    """wind n[0] frames, over n[1], then the limb lies on its shell (he moves so far that it does); second: he stays, the one he was goes on through it
    by: the one that stands on its other side does that"""
    c = me.c; P_ = S[hit] if isinstance(hit, str) else hit; me.pose_name = hit if isinstance(hit, str) else me.pose_name; l0 = me.lift
    yield from me.play(Key(S[wind], n[0], wmove, how='both', lift=lift)) if n[0] else pause(0)
    s = me.f; tx, _ = tip(me, P_, limb); d = (f.x - me.x) * s - (f.w - 4) - tx; me.calm = False
    yield from me.play(Key(S[wind].mix(P_, .55), n[1], d * .6, how='line', smear=limb)) if n[1] else pause(0)
    d = (f.x - me.x) * s - (f.w - 4) - tx; me.p = P_; me.x += d * s; me.smear = ''; me.trail = []; f.grip = True; x0 = f.x; c.go(give(c, f, s, down)); yield
    me.smear = ''; me.x += 1.5 * s; me.p = P_.but(lean=P_.lean + .03); yield
    me.x += s; me.p = P_.but(lean=P_.lean + .06); yield
    k = dict(vx=vx * s, up=up, spin=spin * s, size=size, then=then, stun=stun, jolt=jolt + (2 if second else 0))
    if by: by.pose = keep or me.pose_name; c.go(passes(c, f, by, s if abs(dist) < 9 else 1 if f.x > by.x else -1, dist, kind, rise=rise, going=going, **k))
    elif second: L = Left(c, me, keep or me.pose_name, lift=me.lift); L.t = 6; me.late1 = L; c.go(passes(c, f, L, s, dist, kind, rise=rise, going=going, **k))
    else: c.go(free(c, f, s, kind=kind, **k))
    yield from me.play(Key(P_.but(lean=P_.lean + .04), max(1, hold), .6, how='out'))
def glint(sc, x, y, lift, k): sc.put(Cell({(0, 0): 'W', (-1, -1): 's', (1, -1): 'W', (0, -1): 'W'} if k < 1 else {(0, 0): 's', (-1, 0): 'W', (1, 0): 's'}, True), x, y, lift=lift, shadow=False, z=6)
def rings(c, me, lefts=None):                        # he stamps: three px of light at his ankle, then each of them jerks awake in turn, its edge white for a frame
    t0 = c.t; Q = [q for q in (me.lefts if lefts is None else lefts) if not q.dead]
    def d(sc, t): glint(sc, me.x - 9 * me.f, me.y + 1, 7, t - t0) if t - t0 < 3 else None
    c.each.append(d); c.floor(Cell(press(me.level, me.f)), me.x, me.y); c.dust(me.x + 5, me.y, 5, 1); c.jolt = 1
    for i, q in enumerate(Q): c.go(wakes(q, 2 + 2 * i))
def wakes(q, n):
    yield from pause(n); q.awake = 2; q.lift += 2; yield; yield; q.lift -= 1; yield; q.lift -= 1
def gore(c, b, L, back=8, mind=lambda: None, run=0):        # the banger's horn never comes near a head: it drops its brow, runs in at the belt and on through; what it struck is torn there; it is out again in four frames
    b.way = None; b.dir = 'right' if L.x > b.x else 'left'; s = b.f; x0 = b.x; b.gored = True
    for i in range(7): t = EASE['both']((i + 1) / 7); b.lean = -.12 * t; b.turn = 0; b.x = x0 - 3 * s * t; yield
    for i in range(3): t = (i + 1) / 3; b.lean = lerp(-.12, .2, t); b.turn = 58 * s * t; b.x = lerp(x0 - 3 * s, x0 + (7 + run) * s, t); yield
    L.hole = (-s * L.f, c.t); L.struck(s) if hasattr(L, 'struck') else None; c.jolt = 3; c.dust(b.x + 10 * s, b.y, 5, s); mind(); yield
    for i in range(4): t = EASE['out']((i + 1) / 4); b.lean = .2 * (1 - t); b.turn = 58 * s * (1 - t); b.x = lerp(x0 + (8 + run) * s, x0 - back * s, t); yield
    b.turn = 0; b.lean = 0; c.go(b.upright(6))
def soon(c, rest=2, n=60):                           # what is left of the big one is gone sooner: it does not bounce, it does not lie
    for _ in range(n): [(setattr(p, 'rest', min(p.rest, rest)), setattr(p, 'bounce', 0)) for p in c.pieces if isinstance(p, Bitten)]; yield
def when(f, *gs):                                    # the moment f is touched, these go too
    n = f.hits; yield from until(lambda: f.hits > n, 60); f.c.go(*gs)
def kicks(c, L, f, pose, kind, reach=23, **k):       # a left one, awake, goes in and strikes with its foot: on the shell, two frames of give, off it goes
    s = 1 if f.x > L.x else -1; L.dir = 'right' if s > 0 else 'left'; m = Quick(L.level, S[pose], Bare(L.level)); reach = max(q[0] for q in m.footat) + f.w - 4
    x0, y0 = L.x, L.y; L.x -= 2 * s; yield; L.x -= s; yield
    for t in (.4, .8): L.x, L.y = lerp(x0, f.x - reach * s, t), lerp(y0, f.y - 1, t); L.pose = 'run'; yield
    L.pose = pose; L.x, L.y = f.x - reach * s, f.y - 1; c.go(sent(c, f, s, kind, **k)); yield
    for _ in range(2): L.x += 1.5 * s; yield
def sent(c, f, way, kind, n=2, down=False, **k): yield from give(c, f, way, down, n=n); yield from free(c, f, way, kind=kind, **k)      # struck by what flies into it, or by a left one
def bind(c, Ls, fs, x, y, n=12):                     # 2: their loose ends fly round the foes: slack, then drawn tight in two frames; the foes stand on their toes, one bundle
    t0 = c.t; on = {'b': True}; X0 = [(f.x, f.y) for f in fs]
    def d(sc, t):
        k = t - t0
        if not on['b'] and k > on.setdefault('t', k) + 1: return
        for j, q in enumerate(Ls):
            if q.dead: continue
            s = 1 if x > q.x else -1; h = 13 - 6 * j; e = min(1, k / 5); sag = 11 * (1 - max(0, min(1, (k - 6) / 2))); xa, ya = q.x + 6 * s, q.y - 17; xb, yb = x + 11 * s, y - h; P = [(lerp(xa, xa + (xb - xa) * e, i / 8) - x, lerp(ya, ya + (yb - ya) * e, i / 8) + (sag + (k % 3 - 1) * .7) * math.sin(math.pi * i / 8) - y) for i in range(9)]
            sc.put(Cell(ink(strip(P, 2, 2.6, RAG[2][0], folds=5)), True), x, y + 3, lift=3, shadow=False, z=3)
    c.each.append(d); yield from pause(7)
    for f in fs: f.grip = True; f.way = None; f.stunned = 60
    for i in range(2):
        for j, f in enumerate(fs): t = (i + 1) / 2; f.x, f.y, f.lift = lerp(X0[j][0], x + (j - (len(fs) - 1) / 2) * 9, t), lerp(X0[j][1], y - j % 2 * 2, t), (3, 6, 2)[j % 3] * t; f.turn = (-9, 3, 10)[j % 3] * t
        yield
    n0 = fs[0].hits; yield from until(lambda: fs[0].hits > n0, 40); on['b'] = False
def home(me, x=46, y=66):                            # behind everything, not through the wreck
    yield from me.slip((me.x + x) / 2, 45, face='left' if x < me.x else 'right', n=3, land=1); yield from me.slip(x, y, face='right', land=2)
