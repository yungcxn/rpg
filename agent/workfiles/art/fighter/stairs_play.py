# stairs_play.py: the moves of The Stairs. fly(): what a struck foe does (pale where it stands, two frames with the blow, then it flies); kick(): the
# knee first, the sole on the foe on one frame; step_up(): a step in the air, then the foot, then his weight; mount(): up onto a foe, its head is the
# next step; heel(): his straight leg falls from where he is, the ground goes down in ledges and cracks to who stands near; walk_on(), sky(), leap():
# what is held. a move is a generator (c, me, ..)
from stairs_air import *
def film(c, gen, tail=16, cap=212):                  # cut where the scene is over, calm frames after it
    end = []
    def g():
        yield from gen; end.append(len(c.sc.frames))
        while True: yield
    fr = c.film(g(), n=cap); e = end[0] if end else cap; return fr[:min(cap, e + tail)]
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
HEAL = 20
def broken(c, me, x, depth, n=26):                   # the ground gone down under him: ledges, the near edge before his shoes, then the grass grows in from the rim
    h = lambda k: max(0, (k - n) / HEAL); lie(c, lambda k: pit(depth, k, h(k)), x, me.y, n + HEAL, me.f); put(c, lambda k: rim(depth, h(k)) if k > 1 else {}, x, me.y, 0, .8, n + HEAL - 3, me.f)
def quake(c, me, x, foes, depth=1):                  # a crack runs through the turf to each of them and lifts it on the frame it is there, a slab under it
    for i, g in enumerate(foes):
        if g.hidden: continue
        s = 1 if g.x > x else -1; x0 = x + s * (13 + 4 * depth); n = max(3, round(abs(g.x - x0) / 9)); g.way = None; gx = g.x
        lie(c, lambda k, x0=x0, gx=gx, n=n, i=i: crack(0, gx - x0, k, n, i) if k < n + 14 else {p: v for p, v in crack(0, gx - x0, k, n, i).items() if abs(p[0]) > (k - n - 14) * 5}, x0, g.y + 1, n + 26)
        def up(g=g, s=s, n=n, gx=gx):
            for _ in range(n): yield
            put(c, block, gx, g.y + 1, 0, -.3, 8); g.lift = 6; fly(c, me, g, 2.3 * s * me.f, 3.6 + depth * .4, 14 * s, die=1); c.jolt = max(c.jolt, 2)
        c.go(up())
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

def spark(c, me, f, name, x, y, up, size=.8, ang=0): put(c, lambda k: burst(name, me.level, k, size, ang), x, y, up, .3, 6, me.f)      # behind his foot, over the foe
def struck(f, stun=30): f.hit(0, 0, 0, stun, size=.6, scrap=False)
def crumbs(c, me, x, up=2, n=5): c.burst('turf', x, me.y, up, n, 1.5, -90, 120, lift=1.7, shape='leaf', rest=8, glow=False); me.level == 1 and c.burst('dirt', x, me.y, up, n - 1, 1.3, -90, 140, lift=1.6, shape='chip', rest=8, glow=False)
def fly(c, me, f, vx=2.4, up=3.4, spin=16, die=0, stop=0, to=None, brk=False, each=None):
    """from the frame it is struck. to: (dx, lift): it rises there eased, turning, and hangs (a step in the air). die: it breaks where it lands. brk: a big foe that breaks. each(f): while it flies"""
    f.tok = tok = object(); struck(f); f.grip = True; w = me.f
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
                k = EASE['out'](min(1, (i + 1) / 9)); f.x, f.lift, f.turn = x + (to[0] * w - (x - x0)) * k, l + (to[1] - l) * k, a * (1 - k) + 360 * w * k; f.stunned = 20; yield
            return
        f.grip = None; f.vx, f.vu, f.spin = vx * w, up, spin * w
        while f.lift > 0 or f.vu > 0:
            if f.tok is not tok or f.hidden: return
            f.stunned = 20; each and each(f); yield
            if die and not 8 < f.x < 168: break
        if die: gone(c, f, w)
        else: f.turn = f.spin = 0
    x0 = f.x; c.go(g())
def clamp(v, a, b): return max(min(a, b), min(max(a, b), v))
def tread_(c, me, x=None, up=None):                  # a step in the air: whole in 3 frames, there while he stands on it, 1 px down under his weight, crumbled 7 frames after him
    c.steps = getattr(c, 'steps', 0) + 1; n = c.steps; x = me.x if x is None else x; up = me.lift if up is None else up; f = me.f; s = dict(k=0, e=0, on=0)
    def d(sc, t):
        if s['e'] >= 1: return
        on = abs(me.lift - up) < 2.6 and abs(me.x - x) < 9 and s['e'] == 0
        if on: s['on'] += 1
        elif s['on'] or s['k'] > 7: s['e'] += .15
        q = stair(me.level, s['k'], s['e'], n); s['k'] += 1; sc.put(Cell(q if f > 0 else {(-a, b): v for (a, b), v in q.items()}, True), x, me.y + 1, lift=up - (0 < s['on'] < 5), shadow=False, z=-3)
    c.each.append(d)
def step_up(c, me, dx=4, up=9, leg='other', load=4, n=4, hop=2):      # the step first, then the foot, then his weight dips it
    x, l0 = me.x + dx * me.f, me.lift; other = leg == 'other'; tread_(c, me, x, l0 + up); crumbs(c, me, x, 1 + l0, 2)
    yield from me.play(Key(S['wind2' if other else 'wind'].but(sink=-4), load, 0, 'both', '', l0)); yield from me.play(Key(S[leg], n, dx, 'both', 'F' if up > 15 else '', l0 + up + hop), Key(S[leg].but(sink=-5), 2, 0, 'line', '', l0 + up - 1), Key(S[leg], 2, 0, 'both', '', l0 + up))
def kick(c, me, f, name='tread', wait=4, at=None, foot=None, size=.8, stop=0, spark_=None, push=2, then=None, after=None, more=(), **k):
    """the knee up, one frame on the way, contact: the sole on the foe's near edge, the foot a px further, then taken back. at: how high on the foe (in the air he comes to it). after: a pose it goes on to (scoop)"""
    n = (1 if name in ('tread2', 'back') else 0) if foot is None else foot; w = S['wind2' if n else 'wind']; yield from me.play(Key(w, wait, -2, 'both', ''))
    p = S[name]; p0 = me.p; me.calm = False; me.p = p; q = me.man().sole(n); me.p = p0.mix(p, .55); x0, l0 = me.x, me.lift; x1 = clamp(f.x - me.f * ((f.w - 3) + q[0]), x0 - 8, x0 + 18 * me.f) if f else x0 + 5 * me.f; l1 = max(0, f.lift + (at or f.high) + q[1]) if f and l0 > 2 else l0
    me.smear, me.wide = 'NF'[n], 4; me.x = (x0 + x1) / 2; me.lift = (l0 + l1) / 2; yield
    me.p = p; me.x, me.lift = x1, l1; q = me.at(me.man().sole(n)); f and spark(c, me, f, spark_ or {'tread2': 'side', 'back': 'side'}.get(name, name if name in BURST else 'tread'), q[0] + me.f, me.y, q[2], size)
    for g in (f, *more):
        if g: then(g) if then else fly(c, me, g, stop=stop, **k)
    yield
    me.x += push * me.f; yield
    if after: yield from me.play(Key(S[after], 3, 2, 'out', 'NF'[n]))
    else: me.smear = ''
    yield from me.play(Key(me.p.mix(w, .8), 4, 0, 'both'))
def mount(c, me, f, n=5, hop=3, leg='stand', dx=0, size=.7, hit=True, step=True):     # up onto it: the sole comes down on its head, there he stands. f stays under him till let go
    if step: tread_(c, me, me.x, me.lift)
    f.held_ = True; me.calm = False; x0, l0 = me.x, me.lift; p0 = me.p
    for i in range(n): k = (i + 1) / n; e = EASE['both'](k); me.p = p0.mix(S[leg], e); me.x = lerp(x0, f.x + dx, e); me.lift = lerp(l0, f.lift + f.top, 1 - (1 - k) ** 1.7) + hop * math.sin(k * math.pi); yield
    if hit: struck(f); spark(c, me, f, 'stamp', me.x, me.y, me.lift, size)
    for q in (.88, .94): f.sq = q; me.lift = f.lift + f.top; yield
    f.sq = 1
def stay(c, me, f, n, leg='stand'):                  # calm on its head: his arrogance. it gives a little under him
    me.calm = False
    for i in range(n): f.stunned = 12; f.sq = 1 - .03 * (i // 3 % 2); me.lift = f.lift + f.top; me.x += (f.x - me.x) * .4; me.p = me.p.mix(S[leg], .3); yield
    f.sq = 1
def raised(me, n, go=0, lift=None):                  # the leg goes up beside him in a bow: past his head it is a leg's length out, never a shoe at his face. as it falls it swings out in front of him, under his chest
    for i, _ in enumerate(me.play(Key(S['raise_'], n, go, 'out', '', lift))): e = EASE['out']((i + 1) / n); (x, y), q = me.p.feet; me.p = me.p.but(feet=((x + 9 * math.sin(e * math.pi), y), q)); yield
def heel(c, me, x, depth=1, under=(), hop=8, wait=6, near_=(), hold=6, out=0, step=True, still=2):
    """the leg up beside him, a moment, then he falls on it, straight; under: who is hit by the leg; near_: to whom the ground cracks. out: where he steps out to"""
    under = [u for u in (under if isinstance(under, (list, tuple)) else [under]) if not u.hidden]; w = me.f; tread_(c, me) if step and me.lift > 6 else None
    yield from raised(me, wait, clamp((x - me.x) * w, -14, 14), min(max(48, me.lift), me.lift + hop)); yield from me.play(Key(S['raise_'], still, 0, 'line', '', me.lift + 1)); top = max([u.top + u.lift for u in under] or [0]); h = me.lift - top
    n = max(2, round(h / 13)); m = n // 2; q = m / n; g = (x - me.x) * w; yield from me.play(*([Key(S['raise_'].mix(S['drop'], q).but(feet=((19, -11), (-4, -4))), m, g * q, 'line', '', lerp(me.lift, top + 1, q))] if m else []), Key(S['drop'], n - m, g * (1 - q), 'line', 'N', top + 1, 4))      # the arc behind the heel, only as it falls
    if under:
        for u in under: u.tok = object(); u.grip = True; struck(u); u.held_ = True
        me.lift = top - 1; spark(c, me, under[0], 'axe' if depth < 2 else 'knock', me.x, me.y, lambda: me.lift, .8); yield; c.stop = max(c.stop, 2); yield
        for k in (.7, .4):
            for u in under: u.sq = k; u.stunned = 20
            me.lift = top * k * .9; yield
    me.lift = -DROP; me.smear = ''; broken(c, me, x, depth, 20 + 3 * depth); put(c, lambda k: burst('drop', me.level, k, .65 + .2 * depth), x, me.y, 0, .3, 5, w); put(c, lambda k: slabs(depth, k, 18 + 7 * depth), x, me.y + 2, 0, .2, 20); c.jolt = max(c.jolt, 2 + depth); c.thud(x, me.y, .6 + .3 * depth)
    for u in under: gone_big(c, u, w, True) if u.big else gone(c, u)
    quake(c, me, x, near_, depth)
    for i in range(depth * 2): me.lift = -DROP * min(depth, 1 + i // 2); me.p = me.p.mix(S['land'], .5); yield
    me.p = S['land']; me.lift = -DROP * depth
    for i in range(hold): me.p = S['land'].but(sink=-6 + (1 < i < 4)); yield
    o = out or -(14 + 6 * depth); yield from me.play(Key(S['wind'], 4, o * .35, 'both', '', 0), Key(S['stand'], 5 + abs(int(o)) // 12, o * .65, 'both', '', 0)); me.p = me.rest; me.calm = True      # then up out of it, two steps of his own
PIECE = ('kkk.\noouk\n.uwk', '.kk.\nkouk\nkuk.')
def scrap_(c, me, x, up, i=0):                       # a piece of its shell, torn off by a step, flies back
    t0 = c.t; w = me.f; v = (1.6 + i % 3 * .5, 2.4 + i % 2 * .7); put(c, lambda k: stamp(PIECE[i % 2], (0, 0), k // 2 * 90 % 360) if up + v[1] * k - .22 * k * k > 0 else {}, lambda: x - w * v[0] * (c.t - t0), me.y, lambda: max(0, up + v[1] * (c.t - t0) - .11 * (c.t - t0) ** 2), .6, 26, w)
def walk_on(c, me, f, n, dx=0, foes=(), pace=8, roll=False):      # light held: tall on it he walks it forward, his knees up; each step breaks a piece off it, who stands in its way is knocked over. roll: it goes round under him
    me.calm = False; v = dx / n; hit = set(); f.grip = True; f.tok = object(); x0 = f.x
    for i in range(n):
        q = i / pace; a = q * math.pi; ft = lambda s: (5.5 * s * math.cos(a) + 5 * max(0, s * math.sin(a)), -max(0, s * math.sin(a)) * 6 - .01); down_ = i % pace == 0 and i
        f.x += v; f.turn += v * 6 if roll else 0; f.lean = 0 if roll else .1 * math.sin(a) * me.f; f.sq = .88 if i % pace < 2 else 1; f.stunned = 20; me.x += (f.x - me.x) * .7; me.lift = f.lift + f.top + 1; me.p = S_(sink=-6, lean=.05, feet=(ft(1), ft(-1)), knee=(-1.5, -1.5))
        if down_: spark(c, me, f, 'trot', me.x + 3 * me.f, me.y, me.lift - 1, .7); scrap_(c, me, f.x - 5 * me.f, 9, i // pace); crumbs(c, me, f.x - 8 * me.f, 1, 3); lie(c, lambda k, i=i: {p: v for p, v in crack(0, -9 * me.f, 5, 1, i).items() if k < 14 or noise2(p[0] // 2, i) > (k - 14) / 8}, f.x, me.y + 1, 22)
        for g in foes:
            if g not in hit and not g.hidden and abs(g.x - f.x) < 19 and abs(g.lift - f.lift) < 14: hit.add(g); spark(c, me, g, 'side', f.x + 8 * me.f, me.y, 8, .8); fly(c, me, g, 3.2, 1.8, 17, die=1)
        yield
    f.lean = 0; f.sq = 1
def axe(c, me, f=None, depth=1, wait=6):             # heavy from the grass: the leg up beside him, the heel straight down through it
    x = f.x if f else me.x + 20 * me.f; yield from me.play(Key(S['wind'], 3, -1, 'both')); yield from raised(me, wait, clamp((x - me.x) * me.f - 17, -4, 14)); yield from me.play(Key(S['raise_'].but(lean=-.5), 2)); p = S['axe']; me.p = me.p.mix(p.but(feet=((21, -17), (-2, 0)), view='right'), .8); me.smear, me.wide = 'N', 5; me.x += 1 * me.f; yield
    me.p = p.but(feet=((18, -9), (-2, 0)))
    if f: f.tok = object(); f.grip = True; struck(f); spark(c, me, f, 'axe', f.x, me.y, 11, .8); yield; c.stop = max(c.stop, 2); yield; f.sq = .5; yield
    else: yield
    me.p = p; broken(c, me, x, depth, 20); put(c, lambda k: burst('drop', me.level, k, .7), x, me.y - 2, 0, .3, 5, me.f); put(c, lambda k: slabs(depth, k, 18), x, me.y + 2, 0, .2, 20); c.jolt = 3; c.thud(x, me.y, .8); f and gone(c, f); yield
    me.smear = ''; yield from me.play(Key(p, 3), Key(p.mix(S['wind'], .6), 5, 0, 'both')); yield from me.settle(5)
def sky(c, me, n, rise=20, go=6, legs=('other', 'stand', 'other'), hold=2):      # heavy held: a step a stage, up into the empty air
    keys.press('heavy', n)
    for i in range(n): yield from step_up(c, me, go, rise, legs[i], 4 if i else 5, 5); keys.stage(i + 1); yield from me.play(Key(S[legs[i]], hold))
def leap(c, me, x, top, n=16, turns=1):              # off what he stands on, once round in the air, upright, hands on his back: the view turns
    V = ('front', 'away', 'turn', 'stand'); me.calm = False; x0, l0 = me.x, me.lift; crumbs(c, me, me.x, me.lift, 4)
    for i in range(n): k = (i + 1) / n; me.p = S[V[int(k * 4 * turns - .01) % 4]].but(sink=-6); me.x = lerp(x0, x, EASE['both'](k)); me.lift = lerp(l0, top, EASE['out'](k)); me.smear, me.wide = 'N' if k < .45 else '', 3; yield
def home(c, me, x):
    if abs(x - me.x) > 34: yield from me.dash(x - me.x, 9)
    elif abs(x - me.x) > 3: yield from me.go(x - me.x, 1.8)
    me.dir = 'right'; me.p = me.rest; me.calm = True
