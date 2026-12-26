# limbs_moves.py: what he does with it. a move is a generator (c, me, ..); a: me.lit_ is the list of burning limbs in the order he struck with
# them; b: me.one = (limb, size), the one fire. limbs.py strings them to scenes
from limbs_man import *
I = lambda px: ink(px)
TALL = Pose(sink=-1, lean=.02, near=(-11, -14), far=(13, -15), feet=((-7, 0), (7, -3)), knee=(-1, -1))      # his stance: tall, on the balls of his feet, a knee ready, fists high and wide
MAX = {1: 2, 2: 4, 3: 5}
WIND = dict(fist=TALL.but(sink=2, lean=-.2, near=(-15, -10), far=(9, -13), feet=((-8, 0), (5, 0))), elbow=TALL.but(sink=4, lean=.05, near=(-10, -12), far=(2, -5), feet=((-8, 0), (6, 0))),
    shin=TALL.but(sink=1, lean=.12, view='right', near=(-12, -15), far=(11, -15), feet=((-11, -1), (3, 0))), heel=TALL.but(sink=3, lean=.05, view='down', near=(-9, -10), far=(6, -9), feet=((-6, 0), (4, 0))),
    head=TALL.but(sink=2, lean=-.35, near=(-14, -13), far=(9, -17), feet=((-9, 0), (3, -2))))
A = dict(                                            # set a: five clear blows on his feet, each its own black shape
    fist=dict(hit=Pose(sink=2, lean=.45, near=(21, -11), far=(-7, -15), feet=((-12, 0), (8, 0))), push=(1.0, 0, 0, 24, 0), ang=0, smear='n'),
    elbow=dict(hit=Pose(sink=-2, lean=.3, near=(-12, -7), far=(4, -21), elbow=(1, -1), view='down', front=(0, 1, 1, 1), feet=((-9, 0), (6, -3))), push=(.8, 0, 1.6, 24, 0), ang=-50, fx=lambda F, k: F.arc((3, -9), 14, 95, 95 - 150 * k, 10, teeth=4), lift=2),
    shin=dict(hit=Pose(lean=-.45, view='down', near=(-14, -9), far=(-7, -16), feet=((18, -10), (-2, 0))), push=(1.2, 0, 0, 24, 0), ang=0, fx=lambda F, k: F.arc((0, -9), 23, 165, 165 - 158 * k, 12, teeth=5, flat=.42)),
    heel=dict(hit=Pose(lean=-.42, view='up', near=(-10, -8), far=(-1, -14), feet=((-2, 0), (19, -14)), front=(0, 0, 0, 1)), mid=Pose(sink=2, lean=0, view='left', near=(-7, -9), far=(6, -9), feet=((-4, 0), (6, -4))), push=(1.6, 0, 0, 26, 0), ang=-10, fx=lambda F, k: F.arc((0, -9), 24, -178, -178 + 176 * k, 11, teeth=5, flat=.42)),
    head=dict(hit=Pose(sink=1, lean=.7, head=(6, 3), near=(-15, -12), far=(-9, -16), feet=((-14, -1), (-2, 0))), push=(1.6, 0, 0, 28, 0), ang=0, fx=lambda F, k: F.arc((6, -8), 15, -150, -150 + 140 * k, 10, teeth=4)))
B = dict(                                            # set b: never both feet still: low, off the ground, turning
    fist=dict(hit=Pose(sink=5, lean=.35, view='down', near=(17, -7), far=(-8, -12), feet=((-9, 0), (9, 0)), front=(1, 0, 1, 1)), wind=TALL.but(sink=5, lean=-.1, near=(-13, -5), far=(7, -12), feet=((-8, 0), (7, 0))), push=(.7, 0, 0, 22, 0), ang=-10, smear='n'),
    shin=dict(hit=Pose(sink=6, lean=-.25, near=(-13, -2), far=(4, -11), feet=((19, -1), (-3, 0))), wind=TALL.but(sink=5, lean=.1, near=(-11, -8), far=(9, -9), feet=((-10, 0), (3, 0))), push=(.8, 0, 1.2, 22, 0), ang=0, fx=lambda F, k: F.arc((0, -2), 21, 172, 172 - 160 * k, 9, teeth=4, flat=.32)),
    elbow=dict(hit=Pose(sink=1, lean=.62, near=(-10, -13), far=(9, -17), elbow=(1, -1), view='right', front=(0, 1, 1, 1), feet=((-9, -5), (2, -3))), wind=TALL.but(sink=-2, lean=-.2, near=(-11, -15), far=(5, -25), feet=((-6, -4), (5, -6))), push=(.7, 0, 0, 24, 0), ang=40, up=11, lift=5, fx=lambda F, k: F.arc((2, -11), 17, -120, -120 + 135 * k, 11, teeth=4)),
    heel=dict(hit=Pose(sink=0, lean=-.6, view='up', near=(-12, -9), far=(-2, -15), feet=((-2, -6), (19, -10)), front=(0, 0, 0, 1)), wind=TALL.but(sink=1, view='down', near=(-9, -10), far=(6, -10), feet=((-4, -3), (4, -4))), mid=Pose(view='left', near=(-8, -10), far=(5, -10), feet=((-3, -4), (5, -6))), push=(1.5, 0, 2.6, 26, -9), ang=0, up=9, lift=8, fx=lambda F, k: F.arc((1, -10), 22, 178, 178 + 178 * k, 12, teeth=5, flat=.4)),
    head=dict(hit=Pose(sink=1, lean=.75, head=(6, 2), near=(-15, -10), far=(-11, -14), feet=((-16, -5), (-9, -2))), wind=TALL.but(sink=-1, lean=-.3, near=(-13, -15), far=(9, -18), feet=((-8, -3), (3, -5))), push=(1.6, 0, 2.2, 28, -8), ang=0, up=7, lift=4, fx=lambda F, k: F.arc((6, -8), 15, -160, -160 + 150 * k, 11, teeth=4)))
JOINT = dict(fist=lambda m: m.handat[0], elbow=lambda m: m.elbow[1], shin=lambda m: m.footat[0], heel=lambda m: m.footat[1], head=lambda m: (m.head[0] + 5, m.head[1] - 2), knee=lambda m: m.kneeat[0])
PAD = dict(fist=3, elbow=2, shin=2, heel=2, head=3, knee=3)
def gap(me, f, pose, limb, touch=2): return (f.x - me.x) * me.f - f.w * 1.15 + touch - JOINT[limb](Man(me.look, pose))[0] - PAD[limb]      # how far he has to go for that limb to touch
class Fighter(Five):
    def __init__(s, c, x, y, level, bounce=0): super().__init__(c, x, y, level); s.lit_ = []; s.one = None; s.bounce = bounce
    def swept(s, keep=4): return super().swept(keep) if s.trail and s.trail[-1]['on'] else {}      # the contact frame has no smear
    def ready(s, n, pose=None):                     # in his stance, on his toes
        s.calm = False; p0 = s.p; g = pose or TALL
        for i in range(n):
            u = math.sin(s.c.t * (.42 if s.bounce else .2)); q = g.but(sink=g.sink + (1.6 if s.bounce else .7) * (u > 0), far=(g.far[0], g.far[1] + (u > .5)), feet=((g.feet[0][0], -(s.bounce and u > .3) * 1), (g.feet[1][0], g.feet[1][1] - (u > .3)))); s.p = p0.mix(q, min(1, (i + 1) / 4)); yield
    def guard(s, n=5, go=0): yield from s.play(Key(TALL, n, go, 'both', lift=0))
    def lay(s, limb, size=2):
        if limb not in s.lit_: s.lit_.append(limb); s.light(limb, size); s.gear.grow[limb] = .5
    def snuff(s, smoke=False):
        for l in list(s.gear.fire): s.out(l) if smoke else s.gear.fire.pop(l)
        s.lit_ = []; s.one = None
    def spot(s, limb): return s.at(s.joint(s._m or s.man(), limb))
def each(c, n, fn, wait=0):                          # fn(sc, age) for n frames
    t0 = c.t + wait; c.each.append(lambda sc, t: fn(sc, t - t0) if 0 <= t - t0 < n else None)
def lay_(sc, px, x, y, up=0, f=1, z=.8): sc.put(Cell({(a * f, b): v for (a, b), v in px.items()}, True), x, y, lift=up, shadow=False, z=z) if px else None
def mark(c, fn, x, y, n=40, f=1): each(c, n, lambda sc, k: sc.flat(Cell({(a * f, b): v for (a, b), v in fn(k).items()}), x, y))
def burnt(size, seed=1):                             # singed turf, two tones, torn; gone from its rim in
    R = 5 + size * 1.6
    def fn(k):
        g = max(0, (k - 16) / 22); return {(a, b): 'w' if q < .55 - g and (a + b) % 3 else 'n' if q < .55 - g * .8 else 'g' for a in range(-round(R) - 2, round(R) + 3) for b in range(-3, 4) if (q := math.hypot(a, b * 2.5) / R + (soft(a, b, seed) - .5) * .7) < 1 - g}
    return fn
def crackle(size):
    def fn(k):
        px = cracks(k, size); g = max(0, (k - 26) / 14); return {p: v for p, v in px.items() if abs(p[0]) / (34 * size) < 1 - g} if g else px
    return fn
def burst(c, me, f, up, ang, size=1.0, n=4): star(c, f.x - me.f * (f.w * .9), f.y, up, size, ang if me.f > 0 else 180 - ang, 'Wso', n, 5)
def smash(c, f, power=1.8, n=12, way=0):                    # it breaks, burning: lumps, embers, a little dark smoke behind
    if f.hidden: return
    f.stunned = 0; f.ablaze = 0; shatter(c, f, n, power, None, 1.9, 40, 3, way); f.hidden = True; c.burst('ember', f.x, f.y, f.high + f.lift, 14, 2.4, lift=1.6, life=22); c.burst('steel', f.x, f.y, f.high + f.lift, 6, 2, lift=2.2, shape='shard', rest=36, streak=0, life=24); [c.puff(f.x + i * 6 - 3, f.y, f.high + f.lift + 6 + i * 4, 5 - i, 'nnwk' if i else 'bnnk', 20, vu=.7, z=-1) for i in (0, 1)]
def strike(c, me, limb, T, foes=(), wind=5, hold=5, light=True, power=1, stop=1, up=None, spin=None, far=14, before=None, lift=None, big=False):
    """one blow out of table T: wind up, strike, contact on a frame without smear, held; foes: whom it meets"""
    M = T[limb]; W = M.get('wind') or WIND[limb]; H = M['hit']; air = M.get('lift', 0) if lift is None else lift; top = M.get('up', 0) if lift is None else lift + 3; foes = [f for f in foes if not f.hidden]
    if before: before(wind)
    g = max(-9, min(far, min(gap(me, f, H, limb) for f in foes) if foes else 6)); w = max(min(0, g), g * .35)
    yield from me.play(Key(W, wind, w, 'both', lift=top or None)); fresh = light and T is A and limb not in me.lit_ and len(me.lit_) < MAX[me.level]
    if fresh: me.lay(limb)
    hot = limb in me.gear.fire; g -= w; me.gear.focus = limb
    if hot and 'fx' in M:
        def fx(sc, k, x0=me.x, l0=me.lift):
            if k > 5: return
            F = Fire(k, 2); M['fx'](F, min(1, (k + 1.4) / 3)); lay_(sc, I(F.out(3 if me.level == 3 else 2, max(0, k - 2) / 3.4)), me.x, me.y, me.lift, me.f, -.4 if T is A and limb in ('elbow', 'head') else .3)
        each(c, 6, fx)
    sm = M.get('smear') or ('' if hot else dict(shin='N', heel='F', elbow='f', head='').get(limb))
    if 'mid' in M: yield from me.play(Key(M['mid'], 2, g * .4, 'line', sm or 'F')); g *= .6
    yield from me.play(Key(H, 2, g - 1, 'snap', sm or 'n', lift=air or None)); vx, vy, u, stun, sp = M['push']
    for f in foes:
        f.hit(vx * me.f * power, vy, u if up is None else up, stun, (sp if spin is None else spin) * me.f); f.flash = 1; j = me.at(JOINT[limb](Man(me.look, H))); burst(c, me, f, j[2], M['ang'], .62 if not big else 1.05)
    [c.go(rocked(f, .26 * me.f)) for f in foes if f.big]
    if foes: c.stop = max(c.stop, stop)
    yield from me.play(Key(H, 1, 1), Key(H.but(sink=H.sink + .6), hold))
    me.gear.focus = None
    if air: yield from me.play(Key(TALL.but(sink=3, near=(-9, -11), far=(10, -12), feet=((-7, 0), (6, 0))), max(4, round(air / 3.2)), 2, 'into' if air < 12 else 'hang', lift=0)); c.dust(me.x, me.y, 4, me.f)
# ---- set a
GHOST = dict(                                        # he himself as fire, long in the limb, one shape a blow; all from the point that strikes: head, neck, belt, the limb, the other arm, the other leg(s), hand or foot at its end
    fist=dict(head=(-17, -13), neck=(-20, -7), belt=(-28, 1), limb=((-20, -6), (-10, -4), (0, 0)), arm=((-21, -6), (-31, -7), (-30, -14)), legs=(((-27, 2), (-16, 1), (-15, 9)), ((-29, 2), (-35, 5), (-45, 8))), end=3.1),
    elbow=dict(head=(-11, -14), neck=(-13, -7), belt=(-17, 3), limb=((-13, -7), (0, -1), (-11, 3)), arm=((-14, -6), (-22, -2), (-29, -8)), legs=(((-16, 4), (-6, 4), (-10, 12)), ((-18, 4), (-22, 10), (-32, 13))), end=2),
    shin=dict(head=(-34, -15), neck=(-29, -10), belt=(-21, 0), limb=((-20, 0), (-9, -3), (0, 0)), arm=((-29, -9), (-19, -10), (-15, -17)), legs=(((-22, 1), (-19, 6), (-22, 12)),), end='foot'),
    heel=dict(head=(-38, 1), neck=(-31, -1), belt=(-19, -1), limb=((-19, -1), (-10, -3), (0, 0)), arm=((-31, 0), (-36, 7), (-30, 11)), legs=(((-19, 1), (-11, 5), (-20, 9)),), end='foot'),
    head=dict(head=(-4, 1), neck=(-10, 1), belt=(-22, 1), limb=(), arm=((-11, 0), (-19, -7), (-31, -8)), legs=(((-22, 1), (-31, -1), (-42, 0)), ((-22, 2), (-30, 6), (-41, 9))), end=0))
def part_(px, t, pts, w, h, level, tear, seam=False, barbs=0, up=1):      # one part of him along its points, wide to thin, cool to hot; seam: a wine line where it lies over the rest; barbs: tongues swept back off its upper edge
    F = Fire(t, 5); L = [math.dist(a, b) for a, b in zip(pts, pts[1:])]; S = sum(L) or 1; at = 0; thin = 1 - .4 * min(1, tear)
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        for j in range(round(L[i] * 2) + 1): q = j / max(1, round(L[i] * 2)); z = (at + L[i] * q) / S; F.add(lerp(a[0], b[0], q), lerp(a[1], b[1], q), lerp(w[0], w[1], z) * thin, lerp(h[0], h[1], z) - .2 * tear)
        at += L[i]
    for j in range(barbs):
        z = (j + 1 - (t * .35) % 1) / (barbs + .3); d = z * S; i = 0
        while i < len(L) - 1 and d > L[i]: d -= L[i]; i += 1
        a, b = pts[i], pts[i + 1]; q = min(1, d / (L[i] or 1)); way = math.degrees(math.atan2(a[1] - b[1], a[0] - b[0])); g = up if j % 2 == 0 else -up; F.tongue((lerp(a[0], b[0], q), lerp(a[1], b[1], q) - g), way + g * 26, 8 + 3 * (j % 2), 4, lerp(h[0], h[1], z) * .8, .2, .05, -g * 20, j, .1)
    q = F.out(3 if level == 3 else 2, tear); [px.__setitem__((x + a, y + b), 'w') for x, y in q for a, b in N4 if (x + a, y + b) not in q and (x + a, y + b) in px] if seam else None; px.update(q)
def limbfire(me, limb, t, n=6):                           # one of his blows out of the ball: he, all fire, open and torn behind, there for the blow only. t 2 is the hit, gone after n - 1
    G = GHOST[limb]; k = min(1, (t + 1) / 3); tear = 0 if t < 3 else (.46, .18, 0)[min(2, n - 1 - t)] if n > 5 else (.42, 0)[min(1, n - 1 - t)] if n == 5 else .25; lv = me.level; d = 1 - k; T3 = 3 if lv == 3 else 2; px = {}
    bend_ = lambda p, far: (p[0] - d * far, p[1] + d * far * .15); hd, nk, bt = bend_(G['head'], 4), bend_(G['neck'], 4), bend_(G['belt'], 2); F = Fire(t, 6); wv = lambda i: 9 * math.sin(t * 1.5 + i * 2)         # what streams off his back: crown, shoulder, belt, heels
    for i, ((x, y), a, l, w) in enumerate((((hd[0], hd[1] - 2), 26, 15, 7.5), ((hd[0] - 1, hd[1] + 1), 6, 12, 6), ((nk[0], nk[1] + 1), 14, 17, 8), ((nk[0] * .5 + bt[0] * .5, nk[1] * .5 + bt[1] * .5), -2, 18, 8), ((bt[0], bt[1]), -12, 14, 7), *(((g[-1][0] + 1, g[-1][1]), 8, 12, 4.6) for g in G['legs']))): F.tongue((x, y), 180 + a + wv(i), l * (1.35 - .35 * k + .3 * tear), w * (1 - .3 * tear), .7 - .2 * tear, .2, .07, (26, 10, 14, -10, -16, 20)[min(i, 5)], i, .12)
    px.update(F.out(T3, tear * .8))
    part_(px, t, G['arm'], (2.6, 1), (.66, .5), lv, tear, barbs=1); [part_(px, t, g, (3.4, 1.3), (.72, .52), lv, tear, barbs=1) for g in G['legs']]; part_(px, t, (bt, nk), (3.2, 4.8), (.72, .8), lv, tear)
    H = Fire(t, 3); hot = .84 if G['limb'] else 1.0; H.add(hd[0], hd[1], 4.4, hot); H.add(hd[0] - 1, hd[1] - 2, 4.2, hot - .22); H.tongue((hd[0] - 1, hd[1] - 2.5), 208, 13, 7, hot - .16, .2, .05, 44, 1, .1); q = H.out(T3, tear)
    if not G['limb'] and tear < .4: H = Fire(t, 3); [H.add(hd[0] + 2.4 - i * .5, hd[1] - 1.6 + i * 1.2, 2.4, 1.35) for i in range(-1, 3)]; q.update(H.out(T3, tear * .7))
    def head_():
        [px.__setitem__((x + a, y + b), 'w') for x, y in q for a, b in N4 if (x + a, y + b) not in q and (x + a, y + b) in px]; px.update(q)
        if tear < .5: [px.__setitem__((round(hd[0]) + a, round(hd[1]) + b), c) for a, b, c in ((-1, -2, 'w'), (0, -1, 'w'), (1, -1, 'w'), (2, 0, 'k'), (3, 0, 'k'), (1, 0, 'k'), (3, 1, 'w'))]
    head_()
    if G['limb']:
        L = [(p[0] - d * 5 * (i + 1), p[1] - d * i * 2) for i, p in enumerate(G['limb'])]; leg = G['end'] == 'foot'; part_(px, t, L, (4, 2) if leg else (3.6, 1.7) if limb == 'fist' else (3.6, 1), (.72, 1.35) if limb != 'elbow' else (.9, .95), lv, tear * .85, True, 3 if limb != 'elbow' else 1); e = Fire(t, 2); x, y = L[-1]
        if leg: [e.add(x - 1.4 + i * .35, y + 2.6 - i * 1.3, 2.2 - i * .15, 1.3) for i in range(6)]
        elif limb == 'elbow': e.add(L[1][0] - 1.6, L[1][1], 3, 1.4); e.tongue((L[1][0] - 3, L[1][1]), 12, 6, 4.4, 1.35, .9)
        else: e.add(x - 1.8, y - .3, 3, 1.4); e.add(x - 1.4, y + 1.2, 2.4, 1.2)
        px.update(e.out(T3, tear * .9)) if tear < .4 else None
    push = (-9, -4, 1, 2, 2, 1, 0, -1)[min(7, t)]; return I({(x + push, y): c for (x, y), c in clean(px).items()})
def gather(c, me, step=4):                           # held: his list runs into his palms, limb by limb, in his order
    me.calm = False; H = TALL.but(sink=3, lean=-.1, near=(-9, -8), far=(-7, -10), hands='palm', feet=((-8, 0), (8, 0))); n = len(me.lit_); keys.press('light', MAX[me.level]); t0 = c.t; order = list(me.lit_); P0 = me.p
    st = dict(n=0); each(c, 6 + n * step, lambda sc, k: lay_(sc, I(licks(min(4, max(1, st['n'])), k, -90, 1, me.level)), me.x - 14 * me.f, me.y, 9, me.f, -.4) if st['n'] else None)
    for i in range(5): me.p = P0.mix(H, EASE['both']((i + 1) / 5)); yield
    for i, l in enumerate(order):
        a = me.joint(me.man(), l); me.gear.fire.pop(l, None); keys.stage(i + 1)
        for k in range(step): px = leap(a, (-10, -10), min(1, .25 + k / step), 2, k, me.level); each(c, 1, lambda sc, _, px=px: lay_(sc, I(px), me.x, me.y, me.lift, me.f, .7)); me.p = H.but(sink=3 + (k % 2) * .6 + i * .3); yield
        st['n'] = i + 1
    me.lit_ = []; return order
def rocked(f, k):                                    # the big one is not lifted: it sways from the blow
    for i in range(6): f.lean = k * (1 - i / 6) ** 1.5 if i < 5 else 0; yield
def fly(c, me, order, foe, hitn=5, last=None, step=5, sp=3.0):      # the ball on its way and what comes out of it: his blows again in his order
    f0 = me.f; x = me.x + 22 * f0; y = me.y; n = len(order); k = 0; t0 = c.t
    while (foe.x - x) * f0 > foe.w * .5 + 5: each(c, 1, lambda sc, _, x=x, k=k: lay_(sc, I(ball(n, k, me.level, min(1, .55 + k * .15))), x, y, 11, f0, .8)); c.lit(x, y, 13, 1) if k % 3 == 0 else None; mark(c, burnt(-1.4, k), x - 6 * f0, y + 1, 26) if k % 4 == 0 else None; x += f0 * min(sp + 1.6, sp - 1 + k * .3); k += 1; yield
    for i, l in enumerate(order):
        kind = me.LIMBS.index(l); end = i == n - 1
        at = {}
        n_ = 6 if end else step
        def he(sc, q, l=l, at=at, n_=n_): at.update(x=foe.x - f0 * foe.w * .85, u=foe.lift + foe.high + 3) if q < 3 else None; lay_(sc, limbfire(me, l, q, n_), at['x'], y, at['u'], f0, .9)
        each(c, n_, he)
        yield; yield
        if end and last: last(); star(c, foe.x - 3 * f0, y, foe.lift + foe.high, 1.4, 0, 'Wso', 2, 6); c.stop = 3; return
        vx, u = ((.9, 0), (.5, 2.6), (.6, 1.4), (.5, 1.6), (.4, 2))[kind]; foe.hit(vx * f0, 0, u, 20, 0 if kind == 0 else (7 if i % 2 else -7) * f0); foe.flash = 1
        if foe.big: c.go(rocked(foe, (.34, -.22, .3, -.26, .3)[kind] * f0))
        star(c, foe.x - 5 * f0, y, foe.lift + foe.high, .6, (0, -70, 0, 60, 0)[kind], 'Wso', spikes=5)
        for _ in range(step - 2): yield
def fireball(c, me, foe, last=None, step=5, quick=4):
    order = yield from gather(c, me, quick); keys.let('light'); T = Pose(sink=3, lean=.45, near=(16, -9), far=(17, -12), hands='palm', feet=((-13, 0), (9, 0)))
    c.burst('turf', me.x - 12 * me.f, me.y, 1, 7, 2, 180 if me.f > 0 else 0, 70, lift=1.4, shape='leaf', rest=20, glow=False); yield from me.play(Key(T, 2, 6, 'snap')); c.go(fly(c, me, order, foe, last=last, step=step)); yield from me.play(Key(T, 3, 1), Key(T.but(lean=.4), 9))
def axe(c, me, foes, n=0, second=None, hop=0):       # the heel comes down; out of the crack a flame for each limb that burns
    U_ = Pose(sink=-1, lean=-.3, near=(-12, -9), far=(3, -15), feet=((-3, 0), (8, -25))); D = Pose(sink=3, lean=.12, near=(-14, -12), far=(2, -17), feet=((-8, 0), (17, -2)), front=(1, 0, 1, 1), knee=(-1, -1))
    g = max(0, min(18, gap(me, foes[0], D, 'heel', 6))) if foes else 6
    me.gear.focus = 'heel'; yield from me.play(Key(TALL.but(sink=4, near=(-9, -12), far=(9, -13), feet=((-6, 0), (4, 0))), 4)); yield from me.play(Key(U_, 6, g * .5, lift=hop or None), Key(U_.but(sink=-2), 3, 1, 'line', lift=hop + 2 if hop else None))
    if 'heel' not in me.lit_ and len(me.lit_) < MAX[me.level]: me.lay('heel')
    n = n or len(me.lit_); X = me.x + (g * .5 - 1) * me.f; each(c, 8, lambda sc, k: lay_(sc, I(chop(k, me.level, 24, -120, 28, 3)), me.x + 2 * me.f, me.y, me.lift + 11, me.f, .3)); yield from me.play(Key(D, 3, g * .5 - 1, 'into', lift=0)); x = me.x + 20 * me.f; y = me.y
    mark(c, crackle(.75 + .13 * n), x, y + 1, 40, me.f); c.thud(x, y, 1.1); c.jolt = 3; c.stop = 2
    for f in foes: f.hit(.7 * me.f, 0, 1.8, 26, 0); f.flash = 1
    def row(sc, k):
        for i in range(n):
            q = k - i * 3
            if 0 <= q < 13: lay_(sc, I(licks((3, 3, 4, 4, 4)[i] if me.level > 1 else 2 + i % 2, q, -78, i, me.level, min(1, .35 + q * .3), max(0, q - 6) / 6)), x + (7 + i * 10) * me.f, y - 2, 0, me.f, -.6)
    each(c, 13 + n * 3, row)
    def reach_():
        for i in range(n):
            for _ in range(3): yield
            for f in near(c, x + (7 + i * 10) * me.f, y, 8):
                if f in foes and i in (1, 3) or second is f and not getattr(f, 'got', 0): f.got = 1; f.hit(1.1 * me.f, 0, 3.2, 26, 8 * me.f); f.flash = 1
    c.go(reach_()); yield from me.play(Key(D, 1, 1), Key(D.but(sink=3.6), 12)); me.gear.focus = None
TURN = ('right', 'down', 'left', 'up')
def lifted(me, f, k, w=17, u=20): f.x = me.x + me.f * lerp(f.w + 9, w, k); f.lift = me.lift + lerp(4, u, k)
UP0 = Pose(sink=0, lean=.25, near=(14, -17), far=(-9, -9), feet=((-9, 0), (4, -1))); UP = Pose(sink=-3, lean=-.05, near=(9, -27), far=(-9, -6), feet=((-5, 2), (2, -6)), knee=(-1, -1))
def rise(c, me, foes, high=30, n=10, spins=True, fire=None, load=8, crouch=None):       # the rising uppercut: fist under the chin, both go up, it up and ahead of him, the fire behind his back
    C = crouch or Pose(sink=6, lean=.3, near=(-9, -2), far=(9, -8), feet=((-9, 0), (7, 0))); f0 = foes[0]; yield from me.play(Key(C, load), Key(C.but(sink=7), 2)); keys.let('heavy'); me.gear.focus = 'fist'; g = max(0, min(14, gap(me, f0, UP0, 'fist', 3)))
    yield from me.play(Key(UP0, 2, g, 'snap', 'n', lift=2)); st = dict(t=c.t, x=me.x); c.thud(me.x - 4 * me.f, me.y, .6); fire(st)
    for f in foes: f.hit(0, 0, 1, 40, 0); f.grip = True; f.flash = 1
    burst(c, me, f0, 19, -65, .95, 2); c.stop = 4; l0 = me.lift; x0 = me.x; me.smear = ''
    for i in range(n):
        k = EASE['out']((i + 1) / n); v = ('down', 'left', 'up')[i // 2] if spins and i < 6 else 'right'; me.p = UP0.mix(UP, min(1, k * 1.4)).but(view=v); me.lift = lerp(l0, high, k); me.x = x0 + 5 * k * me.f; [lifted(me, f, min(1, k * 1.2), 18 + 9 * j, 21 + 9 * j) for j, f in enumerate(foes)]; me.smear = 'n' if i < 3 else ''; yield
    for f in foes: f.grip = None; f.stunned = 40; f.vx, f.vu, f.spin = .75 * me.f, 2.2, 12 * me.f
    me.gear.focus = None
    return st
def fall(c, me, n=8): yield from me.play(Key(UP.but(lean=0, near=(4, -20), far=(-10, -14), feet=((-5, -1), (4, -4))), 4, 0, 'both', lift=me.lift - 2), Key(TALL.but(sink=0, near=(-11, -17), far=(11, -17), feet=((-5, -2), (4, -4))), n + 2, 1, 'hang', lift=0)); c.thud(me.x, me.y, .5); yield from me.play(Key(TALL.but(sink=5, near=(-9, -8), far=(9, -7), feet=((-8, 0), (7, 0))), 4))
KNEEL = Pose(sink=5, lean=.06, near=(-13, -5), far=(7, -7), feet=((-12, 0), (6, 0)), knee=(1, -1))
def kneel(c, me, back, n=8, hold=8):                 # down again a good way off, on one knee, upright, clear of what bursts
    yield from me.play(Key(TALL.but(sink=0, near=(-12, -16), far=(11, -15), feet=((-7, -3), (4, -5))), 4, -back * .45, 'out', lift=me.lift + 2), Key(TALL.but(sink=0, near=(-13, -14), far=(10, -13), feet=((-8, -1), (5, -2))), n, -back * .5, 'hang', lift=0)); c.thud(me.x, me.y, .6); c.dust(me.x, me.y, 5, me.f); yield from me.play(Key(KNEEL, 3, -back * .05), Key(KNEEL.but(sink=5.6), hold))
def coiled(c, me, turns):
    def fire(st):
        def d(sc, k):
            b, a = coil(max(1.6, turns), me.lift + 24 if k < 13 else st['h'], k, min(1, .45 + k * .09), me.level, max(0, k - 11) / 9, 15, -k * .22, me.lift - 2 if k < 13 else st['h'] - 26)
            if k < 13: st['h'] = me.lift + 24
            lay_(sc, b, st['x'] - 5 * me.f, me.y, 0, me.f, -.8); lay_(sc, a, st['x'] - 5 * me.f, me.y, 0, me.f, .7)
        each(c, 20, d); each(c, 18, lambda sc, k: lay_(sc, I(crest(k, min(1, .4 + k * .12), me.level, max(0, k - 11) / 7, 13 + 2 * me.level)), me.at(me.man().handat[0])[0] - 3 * me.f, me.y, me.at(me.man().handat[0])[2] + 3, me.f, -.3)); mark(c, burnt(4), st['x'], me.y + 1, 40)
    return fire
def meteor(c, me, f):                                # at the top he turns over once and brings the heel down on it: both go back into the ground
    f.grip = True; x = f.x; l0 = f.lift; L = me.lift
    def hang():
        for i in range(12): f.lift = l0 + 3 * math.sin(i / 12 * 3); f.turn += 9 * me.f; yield
    c.go(hang()); B_ = Pose(sink=0, near=(5, -8), far=(6, -10), feet=((3, -2), (5, -3))); D = Pose(sink=1, lean=.1, near=(-14, -14), far=(-2, -19), feet=((-7, -4), (18, -5)), front=(1, 0, 1, 1), knee=(-1, -1)); go = max(0, (f.x - me.x) * me.f - 20)
    yield from me.play(Key(B_.but(roll=90), 3, go * .3, 'line', 'F', lift=L + 5), Key(B_.but(roll=220), 3, go * .3, 'line', 'F', lift=L + 8), Key(Pose(lean=-.3, near=(-12, -9), far=(3, -15), feet=((-3, -3), (8, -25)), roll=360), 4, go * .4, 'line', lift=L + 9))
    me.lay('heel', 3) if 'heel' not in me.gear.fire else None; me.gear.focus = 'heel'; each(c, 8, lambda sc, k: lay_(sc, I(chop(k, me.level, 24, -130, 35, 3)), me.x + 2 * me.f, me.y, me.lift + 12, me.f, -.3)); yield from me.play(Key(D, 2, 1, 'snap', lift=L + 4)); f.lift = me.lift - 8; f.grip = None; f.hit(0, 0, 0, 40, 0); f.flash = 1; f.vx = .3 * me.f; f.vu = -.1; burst(c, me, f, f.lift + 14, 70, 1); c.stop = 3
    f.grip = True; h = f.lift
    def alone():                                     # it goes down alone; what bursts opens beyond it, away from him
        for i in range(6): k = EASE['into']((i + 1) / 6); f.lift = h * (1 - k); f.turn = 180; f.x += .8 * me.f; yield
        f.grip = None; f.lift = 0; f.vu = 0; X = f.x; mark(c, crackle(1.25), X - 2 * me.f, me.y + 1, 44, me.f); c.thud(X, me.y, 1.6); c.jolt = 6; c.stop = 3; each(c, 14, lambda sc, k: lay_(sc, I(splash(k * .8 + 1, 3, 33)), X + 14 * me.f, me.y - 2, 0, me.f, -.7)); smash(c, f, 2.2, 14, .9 * me.f)
    c.go(alone()); yield from me.play(Key(D.but(sink=0), 3, -1)); me.gear.focus = None; yield from kneel(c, me, 20, 9, 5)
# ---- set b
def hop_(c, me, limb, n, frm=None):                   # the one fire leaves its limb (or a foe) and lands on the limb that strikes next, a size bigger
    old = me.one; size = min(5 if me.level == 3 else 4 if me.level == 2 else 3, (old[1] + 1) if old else 1); me.one = (limb, size)
    if not old: me.light(limb, 1); return
    src = frm or (lambda: me.spot(old[0])); a = src(); me.gear.fire.clear(); s0 = max(1, size - 1); n = min(4, n)
    def d(sc, k):
        if k >= n: return
        b = me.spot(limb); p = ((a[0] - me.x) * me.f, me.lift - a[2]); q = ((b[0] - me.x) * me.f, me.lift - b[2]); lay_(sc, I(leap(p, q, min(1, .3 + k * .75 / n), s0, k, me.level, 9 if frm else 20)), me.x, me.y, me.lift, me.f, .3)
    each(c, n, d); each(c, 1, lambda sc, k: (me.light(limb, size), me.gear.grow.__setitem__(limb, .7)), n)
def hand(c, me, limb, foes=(), frm=None, wind=5, **k):    # a blow of set b
    hop_(c, me, limb, wind, frm); yield from strike(c, me, limb, B, foes, wind=wind, light=False, **k)
def alight(c, f, size=3, n=60, level=2):             # it burns: the fire on its back, never over its eyes
    f.ablaze = c.t + n
    def d(sc, k):
        if f.hidden or c.t >= f.ablaze: return
        w = f.f; q = max(0, k - n + 10) / 10; lay_(sc, I(licks(size, k, -90 - 12 * w, 2, level, min(1, .4 + k * .2), q)), f.x - w * (f.w * .5), f.y, f.lift + f.high * 1.15, 1, .3); size > 2 and lay_(sc, I(licks(size - 1, k + 5, -90 - 25 * w, 4, level, min(1, k * .2), q)), f.x + w * f.w * .1, f.y, f.lift + f.high * 1.5, 1, -.5)
        if k % 6 == 0: c.rise_('ember', f.x, f.y, f.lift + 12, 1, 6, 1, 20, streak=2); c.puff(f.x - w * 4, f.y, f.lift + 24, 3, 'ybnn', 18, vu=.5, z=-1) if k % 12 == 0 else None
    each(c, n, d)
def stamped(c, me, foes, limb='fist', wind=7, n=60, power=1.6):     # heavy: the burning limb leaves all its fire in the foe
    size = me.one[1] if me.one else 1; W, H, sm = dict(fist=(Pose(sink=3, lean=-.35, near=(-16, -11), far=(10, -12), feet=((-9, 0), (6, -2))), Pose(sink=3, lean=.55, near=(21, -10), far=(-10, -13), feet=((-15, 0), (9, 0))), 'n'),
        heel=(Pose(sink=1, lean=-.1, near=(-12, -13), far=(9, -14), feet=((-4, 0), (7, -12))), Pose(sink=0, lean=-.4, near=(-13, -7), far=(-1, -14), feet=((-4, 0), (18, -11)), front=(1, 0, 1, 1)), 'F'), head=(WIND['head'], A['head']['hit'], ''))[limb]
    if me.one and me.one[0] != limb: hop_(c, me, limb, 4)
    f = foes[0]; g = max(-14, min(18, gap(me, f, H, limb, 4 if not f.big else 1))); w = min(0, g - 2); g -= w; yield from me.play(Key(W, wind, w, 'both'), Key(W.but(lean=W.lean - .06), 2)); yield from me.play(Key(H, 2, g - 1, 'snap', sm)); me.gear.fire.clear(); me.one = None
    each(c, 11, lambda sc, k: lay_(sc, I(pierced(k, me.level, max(2, size))), f.x + f.w * .5 * me.f, f.y, f.lift + 11, me.f, -.6)); f.hit(power * me.f, 0, 0, 30); f.flash = 1; burst(c, me, f, 12, 0, .9); c.stop = 3; alight(c, f, 3, n, me.level); mark(c, burnt(3), f.x + 8 * me.f, f.y + 1, 40)
    yield from me.play(Key(H, 1, 1), Key(H.but(sink=H.sink + .6), 9))
def thrown(c, me, foes, pip=0, on=None, reach_=120, stay=0, sp=3.4):   # held light: the fire goes off the limb it is on: off the heel low, off the fist straight, off the elbow short and wide
    limb, size = me.one; size = max(1, size); kind = dict(heel=runner, shin=runner, fist=dart, head=dart, elbow=fan)[limb]
    W, H = dict(fist=(WIND['fist'], A['fist']['hit']), heel=(B['shin']['wind'], Pose(sink=5, lean=-.3, near=(-13, -3), far=(3, -11), feet=((-4, 0), (18, -1)), front=(1, 0, 1, 1))), elbow=(WIND['elbow'], A['elbow']['hit']))[{'shin': 'heel', 'head': 'fist'}.get(limb, limb)]
    keys.press('light', 1); yield from me.play(Key(W, 8, 0, 'both'), Key(W.but(sink=W.sink + 1), 2)); keys.stage(1); keys.let('light'); yield from me.play(Key(H, 2, 4, 'snap', dict(fist='n', head='n', elbow='').get(limb, 'F'))); me.gear.fire.clear(); me.one = None; f0 = me.f; up = 0 if kind is runner else 11
    def go():
        x = me.x + (24 if kind is not fan else 16) * f0; k = 0; got = []; x1 = x + (reach_ if kind is not fan else 44) * f0
        while (x1 - x) * f0 > 0:
            end = max(0, 1 - (x1 - x) * f0 / 24); each(c, 1, lambda sc, _, x=x, k=k, end=end: lay_(sc, I(kind(k, size, me.level) if end <= 0 else kind(k, size, me.level, end * .9)), x, me.y, up, f0, .5)); x += sp * f0; k += 1
            if kind is runner and k % 3 == 0: mark(c, burnt(-.5, k), x - 6 * f0, me.y + 1, 40)
            for f in foes:
                if f not in got and not f.hidden and (f.x - x) * f0 < f.w * .6 + 6: got.append(f); (on or (lambda f: (f.hit(1.8 * f0, 0, 2.8, 26, 8 * f0), alight(c, f, 2, 40, me.level))))(f); f.flash = 1; star(c, f.x - 6 * f0, f.y, f.lift + 9, .8, 0, 'Wso', spikes=5); c.stop = 1; x1 = x if stay else x1
            yield
    c.go(go()); yield from me.play(Key(H, 3, 1), Key(H.but(sink=H.sink + .5), 8))
KNEE = Pose(sink=-3, lean=-.12, near=(-13, -10), far=(7, -17), feet=((9, -6), (-5, 1)), knee=(1, -1))
def climb(c, me, foes, high=28, n=9):                # b's held heavy: the one fire climbs him, a stage a joint: the heel drives him off the ground, the knee takes the foe along, the fist sends it up
    C = Pose(sink=6, lean=.22, near=(-11, -6), far=(9, -9), feet=((-9, 0), (7, 0))); f0 = foes[0]; hop_(c, me, 'heel', 4); me.gear.focus = 'heel'; yield from me.play(Key(C, 6)); keys.stage(1); yield from me.play(Key(C.but(sink=7), 3)); keys.let('heavy')
    lv = me.level; f = me.f; x0 = me.x; each(c, 13, lambda sc, k: lay_(sc, I(splash(k * .9, lv, 13 + 3 * lv)), x0 + 2 * f, me.y - 1, 0, f, -.8)); c.thud(x0, me.y, 1); mark(c, burnt(4), x0, me.y + 1, 40)
    def left(size, dx, up, wait=0): x = me.x + dx * f; each(c, 12, lambda sc, k: lay_(sc, I(licks(size, k, -96, 2, lv, 1, max(0, k - 2) / 9)), x, me.y, up + k * .5, f, -.7), wait)        # what the fire leaves in the air where a joint was
    hop_(c, me, 'knee', 2); g = max(-6, min(16, gap(me, f0, KNEE, 'knee', 3))); yield from me.play(Key(KNEE, 3, g, 'snap', 'N', lift=8)); keys.stage(2); me.gear.focus = 'knee'
    for j, q in enumerate(foes): q.hit(0, 0, 1, 40, 0, size=.7); q.grip = True; q.flash = 1; q.x = me.x + f * (q.w + 10 + 13 * j)
    kn = lambda: me.spot('knee'); each(c, 8, lambda sc, k: lay_(sc, I(licks(2 + (lv > 1), k, -112, 3, lv, min(1, .7 + k * .2), max(0, k - 4) / 5)), kn()[0] - 1 * f, me.y, kn()[2] + 1, f, .7)); burst(c, me, f0, 10, -40, .7, 2); yield; c.stop = 2; l1 = [q.lift for q in foes]
    for i in range(4): me.p = KNEE.but(sink=-3 - i * .4); me.lift = 8 + i * 1.4; [setattr(q, 'lift', lerp(l, me.lift + 2 + 8 * j, (i + 1) / 4)) for j, (q, l) in enumerate(zip(foes, l1))]; yield
    left(min(4, 1 + lv), 0, me.lift + 3); hop_(c, me, 'fist', 2); yield from me.play(Key(UP0.but(near=(4, -8), feet=((-7, 0), (4, -3))), 2, 0, 'both')); yield from me.play(Key(UP0, 2, 2, 'snap', 'n', lift=me.lift + 3)); keys.stage(3); me.gear.focus = 'fist'
    [(setattr(q, 'flash', 1), setattr(q, 'hits', q.hits + 1)) for q in foes]; burst(c, me, f0, f0.lift + 7, -65, 1, 2); c.stop = 3; l0 = me.lift; X = me.x; P0 = me.p; at = [(q.x, q.lift) for q in foes]; left(min(4, 2 + lv), -2, me.lift + 12, 3); yield
    for i in range(n):
        k = EASE['out']((i + 1) / n); me.p = P0.mix(UP, min(1, k * 1.4)); me.lift = lerp(l0, high, k); me.x = X + 5 * k * f; me.smear = 'n' if i < 3 else ''
        for j, q in enumerate(foes): z = min(1, k * 1.2); q.x = lerp(at[j][0], me.x + (18 + 9 * j) * f, z); q.lift = lerp(at[j][1], me.lift + 21 + 9 * j, z)
        yield
    for q in foes: q.grip = None; q.stunned = 40; q.vx, q.vu, q.spin = .75 * f, 2.2, 12 * f
    me.gear.focus = None
def sailed(c, me, size):
    def fire(st):
        def d(sc, k):
            st['h'] = me.lift + 27 if k < 13 else st['h']; lay_(sc, I(sail(k, size, st['h'], min(1, .5 + k * .1), me.level, max(0, k - 8) / 9)), st['x'] - 3 * me.f, me.y, 0, me.f, -.8)
        each(c, 19, d); mark(c, burnt(4), st['x'], me.y + 1, 40)
    return fire
def across(c, me, foes):                            # b at 3: at the top the fire leaps from the fist to the heel and kicks all of them off across the sky
    me.one = me.one or ('fist', 5); L = me.lift; H = B['heel']['hit'].but(feet=((-4, -7), (19, -13)))
    for f in foes: f.grip = True
    hop_(c, me, 'heel', 4); yield from me.play(Key(TALL.but(view='down', near=(-9, -12), far=(5, -12), feet=((-3, -4), (5, -5))), 3, 0, 'both', lift=L + 3), Key(TALL.but(view='left', near=(-8, -10), far=(5, -10), feet=((-3, -4), (6, -7))), 3, 2, 'line', 'F', lift=L + 5)); me.gear.focus = 'heel'
    def fx(sc, k): F = Fire(k, 2); F.arc((0, -11), 25, 178, 178 + 180 * min(1, (k + 1.4) / 3), 15, teeth=6, flat=.36); lay_(sc, I(F.out(3, max(0, k - 2) / 4)), me.x, me.y, me.lift, me.f, .3)
    each(c, 7, fx); yield from me.play(Key(H, 2, 5, 'snap', 'F', lift=L + 6))
    for j, f in enumerate(foes): f.grip = None; f.hit((2.6 + .5 * j) * me.f, 0, 1.2 + j, 40, 16 * me.f); f.flash = 1; alight(c, f, 3, 60, 3)
    burst(c, me, foes[0], foes[0].lift + 9, -10, 1.15); c.stop = 3; yield from me.play(Key(H, 6, 2)); me.gear.focus = None
def swing(c, f, me, on=None, back=9, touch=0):      # the banger's own blow: leans back, then its whole weight goes ahead. touch: how near its middle comes to his, its horn is on him then (0: it strikes where he no longer is)
    w = 1 if me.x > f.x else -1; f.way = None
    for i in range(back): f.lean = -.24 * w * EASE['out']((i + 1) / back); f.x -= .3 * w; yield
    x0 = f.x; go = (abs(me.x - x0) - touch) if touch else 15
    for i in range(3): f.lean = w * (-.24 + .6 * (i + 1) / 3); f.x = x0 + w * go * ((i + 1) / 3) ** 1.3; yield
    c.thud(f.x + 12 * w, f.y, .8)
    if on: on()
    for i in range(12): f.lean = .36 * w * (1 - EASE['both'](max(0, i - 1) / 10)); yield
    f.lean = 0
def taken(c, me, back=18):                           # a blow lands on him: thrown back, off his feet, up again
    me.flash = 2; star(c, me.x + 8 * me.f, me.y, 14, .8, 0, 'Wyb', spikes=5); c.stop = 2; c.jolt = 3; F_ = Pose(sink=1, lean=-.5, head=(-3, 1), near=(3, -14), far=(12, -13), feet=((-3, -3), (9, -5)))
    yield from me.play(Key(F_, 3, -back * .5, 'out', 'F', lift=6), Key(F_.but(lean=-.4, sink=4, feet=((-9, 0), (5, 0))), 5, -back * .5, 'line', lift=0)); c.dust(me.x, me.y, 6, me.f); yield from me.play(Key(TALL.but(sink=5, lean=.2, near=(-6, -8), far=(8, -8), feet=((-9, 0), (6, 0))), 3, -2))
def finish(c, f, way, W=34):                         # the big one breaks: the one burst of the scene
    c.stop = 4; c.jolt = 6; mark(c, crackle(1.3), f.x - 8 * way, f.y + 1, 46, way); c.thud(f.x, f.y, 1.6); each(c, 14, lambda sc, k, x=f.x: lay_(sc, I(splash(k * .8, 3, W)), x, f.y - 2, 0, way, -.7)); each(c, 12, lambda sc, k, x=f.x: lay_(sc, I(pierced(k, 3, 5)), x + 4 * way, f.y, 14, way, -.6)); smash(c, f, 2.8, 20)
def through(c, small, big, way):                     # the small one, burning, goes in at the big one's front and out at its back; the burst opens behind it, never on his side
    small.grip = True; x0, l0 = small.x, small.lift; small.dir = 'right'
    for i in range(8): k = (i + 1) / 8; small.x = lerp(x0, big.x - 8 * way, k); small.lift = lerp(l0, 11, k ** 1.7); small.turn += 26; yield
    big.hit(.5 * way, 0, 0, 60); big.flash = 1; big.lean = .3 * way; c.stop = 3; star(c, big.x - 10 * way, big.y, 14, 1, 0, 'Wso', spikes=6); each(c, 13, lambda sc, k: lay_(sc, I(pierced(k, 3, 5)), big.x + 8 * way, big.y, 14, way, -.6))
    for i in range(5): small.x += 6.5 * way; small.lift = 11 - i; small.turn += 30; yield
    X = big.x; c.stop = 4; c.jolt = 6; mark(c, crackle(1.2), X + 2 * way, big.y + 1, 46, way); c.thud(X + 14 * way, big.y, 1.6); each(c, 14, lambda sc, k: lay_(sc, I(splash(k * .8, 3, 30)), X + 24 * way, big.y - 2, 0, way, -.7)); smash(c, big, 2.4, 18, 1.5 * way); smash(c, small, 2, 10, .8 * way)
