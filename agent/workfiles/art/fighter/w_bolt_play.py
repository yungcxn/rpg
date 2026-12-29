# w_bolt_play.py: what the look and the fights of Three Steps are played with: the field that lies in the light, the stars, the threads, one step, one hit
from w_bolt import *
Lad.last = None; Lad.fell = 0                                  # the star of his last step
class Field:                                         # what lies under all: the light of the bolts, the prints, the threads, the broken ground
    def __init__(s, c): s.c = c; s.lights, s.prints, s.threads, s.holes = [], [], [], []; s.life = 60; BARE[0] = None; s.bare = c.sc.ground.copy(); s.was = 0; c.each.append(s.lit_); c.back.append(s.draw)
    def shine(s, pts, r, k=1.0, n=14, night=False): s.lights.append((pts, r, k, s.c.t, n, night))
    def tread(s, x, y, f=1, seed=1, r=12, h=9, life=60, wait=0): s.prints.append((x, y, f, seed, r, h, s.c.t + wait, life))
    def tie(s, p, q, seed=1, life=50, w=1.3): u = norm(*p, *q); v = (u[1], -u[0]); s.threads.append(((p[0] + v[0] * 12, p[1] + v[1] * 8 - 1), (q[0] - v[0] * 13, q[1] - v[1] * 8 - 1), seed, s.c.t, life, w))
    def hole(s, x, y, r, seed): s.holes.append((x, y, r, seed, s.c.t))
    def out(s, lo=-99, hi=999): s.prints = [(*q[:7], min(q[7], s.c.t - q[6] + 1) if lo < q[0] < hi else q[7]) for q in s.prints]; s.threads = [(*q[:4], min(q[4], s.c.t - q[3] + 3), q[5]) for q in s.threads]
    def lit_(s, sc, t):                              # the light of a bolt lies on the grass itself: it is no effect, it hurts nobody
        s.lights = [q for q in s.lights if t - q[3] < q[4]]
        if not s.lights and not s.was: return
        a = nums(s.bare); s.was = len(s.lights); D = np.full((H, W), 999.); dark = 0
        for pts, r, k, t0, n, night in s.lights: u = max(0, (t - t0) / n); D = np.minimum(D, off(pts) * 30 / (r * (1 - .35 * u) + .1) / min(1, .3 + 2.4 * (1 - u))); dark = max(dark, k * min(1, 3.2 * (1 - u)) if night else 0)
        if s.lights: dusk(a, D, 30, dark, dark > .3)
        sc.ground = Image.fromarray(PAL[a])
    def draw(s, a, t):
        for x, y, r, seed, t0 in s.holes: ground.crater(a, x, y, r, seed, k=min(1, (t - t0 + 1) / 3), lit=s.c.lit)
        for p, q, seed, t0, life, w in s.threads:
            e = t - t0
            if e < life: L = min(1, (e + 1) / 3); through(a, s.c.lit, [p, (p[0] + (q[0] - p[0]) * L, p[1] + (q[1] - p[1]) * L)], w, t, seed, 'violet', 13, .4, .25, .12, .12, max(0, (e - life + 16) / 16) * .9, belly=.4)
            elif e < life + 70: track(a, on_seg_w([z for i, z in enumerate(crooked(*p, *q, 12, .35, seed)) if hash_(i, 3, seed) > (e - life - 30) / 40], .7), seed, .25 if e < life + 20 else 0, .7)
        for x, y, f, seed, r, h, t0, life in s.prints:
            e = t - t0
            if e > life + 40: r, h = r * max(0, 1 - (e - life - 40) / 40), 0      # dead for long: the grass closes over it
            if e >= 0 and r > 2: step_(a, s.c.lit, x, y, f, t, seed, r * min(1, .6 + e * .2), h * min(1, (e + 1) / 4), max(1.001, 1.8 - e * .1) if e < life else max(0, 1 - (e - life) / 40))
def near_way(x, y, pts):                             # how far a point is from a way
    d = 999
    for (ax, ay), (bx, by) in on_seg(pts): L = (bx - ax) ** 2 + (by - ay) ** 2 or 1; u = max(0, min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / L)); d = min(d, math.dist((x, y), (ax + (bx - ax) * u, ay + (by - ay) * u)))
    return d
def send(foe, to, up=3.6, spin=16, stun=60, size=1.4):     # struck so that it comes down there
    T = 2 * up / .42; K_ = (1 - .97 ** T) / .03 + 3.2 * .97 ** T; foe.way = None; foe.turn = 0; foe.hit((to[0] - foe.x) / K_, (to[1] - foe.y) / K_, up, stun, spin, size=size); foe.lift = max(foe.lift, 2)
def step(F, me, x, y, f, kick='front', foe=None, pts=(), seed=1, w=2.4, pre=3, hold=4, hit=(2.2, 0, 3.4, 22), tie=True, r=26, night=False, look='violet', deep='go', star=True, n=10, first=None, to=None, cham=2, thru={}):
    """one step: he tips forward, two frames he is only the bolt, there he stands on one leg, the knee up, then the leg is out and the foe is struck on that frame; whoever the bolt goes through is struck too"""
    c = me.c; me.dir = 'right' if x > me.x else 'left' if abs(x - me.x) > 4 else me.dir
    if foe: x = foe.x - (28 if foe.big else 24) * f; me.dir = 'right' if x > me.x else 'left'; y = foe.y if y is None else y; foe.way = None
    me.gust = (.2, .8); yield from me.play(Key(K[deep], pre, how='both')) if pre else iter(()); x0, y0 = me.x, me.y
    S_ = (x - 15 * f, y + 1) if star or foe else (x + 4 * f, y - 2); way_ = [(x0, y0 - 9)] + ([(lerp(x0, S_[0], .5) * .45 + .55 * sum(p[0] for p in pts) / len(pts), lerp(y0 - 7, S_[1], .5) * .45 + .55 * sum(p[1] for p in pts) / len(pts))] if pts else []) + [(S_[0], S_[1] - 1)]; F.shine([(x0, y0), (x, y)], r, 1, 13, night); me.hidden = True
    if star: F.tread(*S_, f, seed, 13, 8, F.life, 1)
    if first and star: F.tread(x0 - 15 * me.f, y0 + 1, me.f, seed + 50, 13, 8)
    def g(a, k):
        q = way_
        if k == 0: q = [way_[0], ((way_[0][0] + 2 * way_[1][0]) / 3, (way_[0][1] + 2 * way_[1][1]) / 3)]
        light(a, c.lit, tree(crooked_way(q[::-1] if k > 1 else q, 18, .9, seed * 5 + k // 2), w * (1 if k < 4 else .8), 1.0, seed + k // 2, .6, .2), look, 0, seed + k // 2, max(0, (k - 3) / 7))
    c.lay(g, n, back=True); yield
    for e in c.foes:
        if e is not foe and not e.hidden and near_way(e.x, e.y - e.high - e.lift, way_) < 12: send(e, thru[e], 2.9, 14 * f) if e in thru else e.hit(.6 * f, 0, 0 if e.big else 2.2, 24, 8 * f, size=.8); e.lift = max(e.lift, 0 if e.big else 1)
    yield
    me.x, me.y = x, y; me.lastx = x - 4 * f; me.dir = 'right' if (f > 0) != (kick == 'heel') else 'left'; me.calm = False; me.hidden = False
    if star and tie and me.last: F.tie(me.last, S_, seed)
    if star: me.last = S_
    if foe or kick in ('front', 'side', 'heel', 'axe', 'fly'):
        me.p = K['chamber'] if kick != 'heel' else K['heel'].but(feet=((-6, -10), (1, 0)), lean=.8)
        for _ in range(cham): yield
    me.p = K[kick]
    if foe: struck(me, foe, f, hit, seed, to); me.gust = (.8 * f * me.f, .5); yield from me.keep(hold); foe.lean = 0 if foe.big else foe.lean; foe.sq = 1
    else: me.gust = (.8, .5); yield from me.keep(2)
def struck(me, foe, f, hit=(2.2, 0, 3.4, 22), seed=1, to=None):      # the frame of the hit: sole, flash and burst on one place
    c = me.c; me.gear.hot = 6; X, Y = me.foot(0); send(foe, to, max(2.4, hit[2]), hit[3] * f) if to else foe.hit(hit[0] * f, hit[1], hit[2], 30, hit[3] * f, size=1.4); hitburst(c, X + 5 * f, Y, 30 if me.level == 3 else 24, 0 if f > 0 else 180, seed + 3); c.shake(3)
    if foe.big: foe.lean = .35; foe.sq = .92
    else: foe.lift = max(foe.lift, 3); foe.turn = 16 * f
def upright(me, n=4, stay=3, pose='land', f=None):   # the leg comes home folded: the knee first, then he stands there whole
    if me.p.feet == K['heel'].feet: yield from me.play(Key(K['heel'].but(feet=((-6, -10), (1, 0)), lean=.7), 2, how='both')); me.dir = 'left' if me.dir == 'right' else 'right'
    elif me.p.sink < -4: yield from me.play(Key(K['chamber'], 2, how='both'))
    if f: me.dir = 'right' if f > 0 else 'left'
    yield from me.play(Key(K[pose], n, how='both')); yield from me.keep(stay)
def felled(F, me, dx=-20, lie=8, lo=-99, hi=999):          # the price: he folds, goes down on hands and knees, every star and thread goes black, who did it stays on its feet
    c = me.c; me.flash = 3; me.p = P['hurt']; me.gust = (-1.6, .8); me.flare = 0; me.gear.hot = 0; c.shake(7); c.turf(me.x + 4 * me.f, me.y, 6, 2.4); F.out(lo, hi); me.last = None; me.smear = 'N'; yield; yield
    yield from me.play(Key(P['hurt'].but(roll=-24), 7, dx, 'out', 'N')); me.smear = ''; yield from me.play(Key(K['down'], 4, how='into')); c.dust(me.x, me.y, 6, me.f); c.shake(2); yield from me.keep(lie); yield from me.play(Key(K['land'], 6, how='both'))
def hitburst(c, x, y, r, ang, seed, look='violet', w=1.8, n=7, spread=220, back=False): c.lay(lambda a, k: strike(a, c.lit, x, y, r * (.75, 1, 1, .9, .8, .7, .6)[min(k, 6)], ang, spread, n, c.t, seed, look, w, max(0, (k - 2) / 6)), 8, back=back)
def gone(q, power=1.5, n=9):                         # a foe that breaks up: its pieces do not stay as litter
    if q.hidden: return
    k = len(q.c.pieces); q.wreck(power, n)
    for p in q.c.pieces[k:]: p.rest = min(p.rest, 8)
def crackle(c, me, on_, every=6, n=1):               # at rest a thin spark jumps off his heel now and then, in a blow more of them; on level 3 the grass he stands in rises to him
    def g(a, t):
        T = 26 // n if me.calm else every
        if on_() and not me.hidden and (t + 7 * n) % T < 3: r = random.Random(t // T * 7 + round(me.level)); s = -me.f if me.calm else r.choice((-1, 1)); light(a, c.lit, [(crooked(me.x + s * 4, me.y - 2, me.x + s * r.uniform(11, 15), me.y - r.uniform(5, 13), 8, .8, t // T * 5 + t % 3 // 2), [1.0] * 9)], 'white' if me.level < 2 else 'violet', 0, 1, .3 * (t % T))
    def grass(a, t):
        if on_() and not me.hidden and me.level == 3: tufts(a, [(me.x - 7, me.y + 3), (me.x + 7, me.y + 3)], 12, 12, t // 9, 5)
    c.front.append(g); c.back.append(grass)
def tapspark(c, x, y, h, i): c.lay(lambda a, k: nails(a, c.lit, x, y, h * (1, 1, .8, .6, .4, .2)[k], i), 6, back=True); c.lay(lambda a, k: [trace(a, [(x - 5 + j * 3, y + 2 - j % 2), (x - 1 + j * 3, y - j % 2)], 'n' if k < 60 else 'g', 1) for j in range(3)], 170, back=True)
def bones(f, **k): f.__class__ = Lit; f.xray = None; f.flash = 0; xray(f, **k); return f          # for a blink a foe of the fight is black and its bones are seen: f.xray = None ends it
def darkman(me, on_=True):                           # he in the head of a bolt: a black shape, his bones lit: skull, spine, ribs, limbs
    def g(s):
        m = s._m; o = {q: 'k' for q in m.px}; L = [[m.chest, m.belt], [m.head, m.chest]] + [[m.shoulder[n], m.elbow[n], m.handat[n]] for n in (0, 1)] + [[m.hip[n], m.kneeat[n], m.footat[n]] for n in (0, 1)]; cx, cy = map(round, m.chest); hx, hy = map(round, m.head)
        B = [q for l in L for q in dots(l)] + [(cx + i, cy + j) for j in (-1, 1, 3) for i in (-3, -2, 2, 3)] + [(hx + i, hy + j) for i in range(-3, 4) for j in range(-3, 3) if not (j in (-1, 0) and i in (-2, 1, 2)) and abs(i) + abs(j) < 5]
        o.update({q: 'W' for q in B if q in m.px}); return o
    me.over = [g] if on_ else []
def heavy_(F, me, seed=1, stay=2, deep=True):        # the press of the rope: a stamp, the star burns under his own foot
    c = me.c
    if deep: yield from me.play(Key(K['lift'], 3, how='both'))
    me.p = K['stamp']; F.tread(me.x + 6 * me.f, me.y + 1, me.f, seed, 13, 8, F.life); F.shine([(me.x, me.y), (me.x + 6 * me.f, me.y)], 26, 1, 12); hitburst(c, me.x + 6 * me.f, me.y, 13, -90, seed); c.shake(3); me.gust = (.3, .7); yield from me.keep(stay)
