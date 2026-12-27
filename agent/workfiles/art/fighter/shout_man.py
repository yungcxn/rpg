# shout_man.py: him with the breath in his belly: what he wears a level, his poses, his mouth, and the actor who shows how much is left
from shout_air import *
import man
_torso = man.torso
def torso_(level, view, i, bare):                    # view 'open': his chest to us, his face still ahead
    if view != 'open': return _torso(level, view, i, bare)
    return _torso(level, 'down', i, bare)[0], _torso(level, 'right', i, bare)[1]
man.torso = torso_; FRONT['open'] = (1, 1, 1, 1); man.ARM, man.LEG = 19, 21                        # long limbs: his blows reach
man.HANDS['push'] = ('.o.o.\noo.oo\nsoooo\nsooou\n.oouu\n..uu.', '.u.u.\nou.uu\nouuuu\nouuuw\n.uuww\n..ww.')      # an open hand, fingers up and apart
P = {k: q if q.roll or k == 'ball' else q.but(sink=q.sink - 5) for k, q in P.items()}                # the kit's poses, stood up
class Tall(Man):
    """his legs: a thigh wider than the shin, a boot flat on the ground with its toe ahead; in the air sole and toes are seen"""
    def leg(s, n):
        h, a = s.hip[n], s.footat[n]; d = math.dist(h, a); k = s.kneeat[n] if d < 11 else joint(h, (a[0], a[1] - 2), d * .51, d * .51, s.p.knee[n]); up = s.p.roll or a[1] < -2.5; q = {}; b = {}
        bone(q, h, k, 5.6, 4.4, ('rrrw', 'rrww')[n]); bone(q, k, a if up else (a[0], a[1] - 2), 4, 3, ('ybbn', 'bnnn')[n])
        if up: stamp(('.yb.\nybbs\nybbs\nybbu\nybbs\nbbnu\n.bnu\n....', '.bb.\nbbns\nbbnu\nbbnu\nbnnu\nbnnu\n.nnu\n....')[n], a, s.leg_ang[n], b)
        else: x, y = round(a[0]), round(a[1]); b.update({(x + i, y - 3 + j): c for j, r in enumerate((('.bbn..', '.bbn..', 'ybbbn.', 'bbbbnn'), ('.bnn..', '.bnn..', 'bbbnn.', 'bnnnnn'))[n]) for i, c in enumerate(r, -2) if c != '.'})
        q.update(b); return ink(q)
class Belt(Gear):
    """the band round his belly and what hangs on it. full 0..1 lifts it. 1 a broad grey belly band, two ends | 2 a long split coat skirt
    of night cloth, a torn hem of cold air | 3 the skirt in strips, white hems, a split iron plate on his belly"""
    def __init__(s, level): s.level = level; s.full = 1; s.t = 0; s.blown = 0
    def skirt(s, m):                                 # strips from the belt, hanging or stood out by the breath
        L, f, t = s.level, min(1, s.full * 1.7), s.t; b = m.belt; px = {}
        S = {1: ((-4, -160, 13), (-3, -130, 11)), 2: ((-5, -170, 11), (-4, -143, 14), (-3, -116, 10)), 3: ((-5, -166, 13), (-4, -146, 17), (-3, -122, 12), (5, -30, 10))}[L]
        for i, (x, a, l) in enumerate(S):
            hang = 98 if x < 0 else 82; a2 = a if a >= 0 else a + 360; a2 = a2 if x < 0 else (a if a > -180 else a + 360); g = lerp(hang, a2, f) + math.sin(t * .45 + i * 1.9) * (5 + 5 * f); g = lerp(g, 184 + 9 * i, s.blown); l = l * (1 + .25 * s.blown); q = math.radians(g); p = (b[0] + x, b[1] + (0 if L == 1 else 1))
            tip = (p[0] + math.cos(q) * l, min(-1, p[1] + math.sin(q) * l)); mid = (lerp(p[0], tip[0], .5), max(p[1], tip[1]) * .5 + min(p[1], tip[1]) * .5 + 2.5 * f); W = (3, 2.8, 3.2)[L - 1]
            c = {}; tones = (('W', 'y', 'y', 'b'), ('b', 'n', 'n', 'k'), ('b', 'n', 'n', 'k'))[L - 1]; sheet(c, bez(p, mid, tip), lambda v: W * (1.2 - .5 * v), tones, i + L * 5, 0, .4)
            if L > 1: hem = {}; sheet(hem, bez((lerp(p[0], tip[0], .7), lerp(p[1], tip[1], .7)), tip, (tip[0] + math.cos(q) * 5 * f, tip[1] + math.sin(q) * 5 * f - 2 * f)), lambda v: W * (1.1 - .8 * v), (('y', 'b', 'b', 'n') if L == 2 else AIR[3]), i + t // 3, .3, .5); c.update({k: v for k, v in hem.items() if f > .25})
            px.update(ink(c))
        return px
    def under(s, m): return {k: v for k, v in s.skirt(m).items() if v != 'k'}
    def band(s, m):                                  # over the trunk, not over his arms: laid by the actor
        L = s.level; bx, by = m.belt; k = m.p.lean; px = {}; R = {1: ('WWWyyb', 'WWyyyb', 'yyybbn'), 2: ('ybbbnn', 'nnnnnn', 'bbbnnn', 'ybbnnn'), 3: ('yybbnn', 'ybbnnn', 'WWiipp', 'bbnnnk', 'bnnnnk')}[L]
        for j, r in enumerate(R):
            for i, c in enumerate(r): px[round(bx) - 2 + i - 1 + (0 if k < .3 else 1), round(by) - len(R) + 2 + j] = c
        return px
def mouth(m, kind):                                  # px on his face: the jaw drops a px or two, square, teeth above: a roar, no yawn
    x, y = round(m.head[0]), round(m.head[1]); px = {}
    if kind == 'shout': rows_ = ('..kkk.', '..WWkk', '..kwkk', '..kwok', '.kuouk', '..kkk.')
    else: rows_ = ('......', '..kkk.')
    return {(x + i - 1, y + 2 + j): c for j, r in enumerate(rows_) for i, c in enumerate(r) if c != '.'}
V = dict(view='open', front=(1, 1, 1, 1))
B = dict(                                            # head high, legs long and apart, knees soft, both arms low and wide: nobody pushes him over
    stand=Pose(sink=-9, near=(-15, -8), far=(16, -9), feet=((-10, 0), (9, 0)), elbow=(1, -1), head=(0, -1), **V),
    gather=Pose(sink=-7, near=(-13, -5), far=(13, -5), feet=((-11, 0), (10, 0)), elbow=(1, -1), head=(0, -1), **V),           # drawn down beside the ribs, elbows out
    roar=Pose(sink=-8, near=(-19, -13), far=(20, -13), feet=((-11, 0), (10, 0)), elbow=(1, -1), hands='claw', head=(1, -2), **V),
    straight=Pose(sink=-5, lean=.26, near=(-13, -10), far=(24, -11), feet=((-16, 0), (8, 0)), view='right', head=(-1, -1)),
    split=Pose(sink=-6, near=(-22, -10), far=(22, -10), feet=((-13, 0), (12, 0)), elbow=(1, -1), head=(0, -1), **V),           # a fist to each side
    heel=Pose(sink=-7, lean=-.3, near=(-12, -9), far=(6, -13), feet=((-4, 0), (22, -15)), view='open', knee=(-1, 1), front=(1, 1, 0, 1)),
    hammer=Pose(sink=-3, lean=.2, near=(-13, -13), far=(17, 1), feet=((-15, 0), (8, 0)), knee=(-1, -1), view='right', elbow=(1, 1), head=(-1, -1)),
    wave=Pose(sink=-6, lean=.2, near=(17, -4), far=(20, -15), feet=((-15, 0), (7, 0)), hands='push', view='right', head=(-1, -1)),
    walk=Pose(sink=-5, lean=.42, near=(19, -3), far=(22, -15), feet=((-18, 0), (5, -2)), hands='push', view='right', head=(-2, -1)),
    line=Pose(sink=-3, lean=.4, near=(-11, -9), far=(22, -12), feet=((-17, -1), (9, 0)), view='right'),
    elbow=Pose(sink=-5, lean=.3, near=(-13, -9), far=(7, -3), feet=((-15, 0), (9, 0)), view='right', elbow=(1, -1), front=(0, 1, 1, 1)),
    flick=Pose(sink=-8, near=(-14, -3), far=(12, -16), feet=((-9, 0), (8, 0)), elbow=(1, -1), hands=('fist', 'hook'), head=(0, -1), **V),
    flung=Pose(sink=-8, lean=.06, near=(-14, -3), far=(19, -15), feet=((-9, 0), (8, 0)), elbow=(1, -1), hands=('fist', 'palm'), head=(0, -1), **V),
    raise_=Pose(sink=-7, near=(-10, -28), far=(12, -28), feet=((-10, 0), (10, 0)), elbow=(1, -1), hands='palm', view='open', front=(0, 0, 1, 1)),
    heave=Pose(sink=-5, lean=.3, near=(17, -19), far=(21, -16), feet=((-16, 0), (8, 0)), hands='palm', view='right', head=(-1, -1)),
    chop=Pose(sink=-8, lean=-.14, near=(-13, -8), far=(3, -29), feet=((-11, 0), (7, 0)), view='open', head=(0, -1)),
    arc=Pose(sink=-6, lean=.08, near=(-13, -11), far=(21, -20), feet=((-13, 0), (8, 0)), view='right', head=(0, -1)),            # the hammer's fist half way, far out
    coil=Pose(sink=-5, lean=-.16, near=(-14, -7), far=(-7, -11), feet=((-11, 0), (7, 0)), view='open', head=(1, -1)),             # before a fist: the hip turned back, chin up
    load=Pose(sink=-4, lean=.06, near=(-14, -6), far=(8, -12), feet=((-9, 0), (-12, -4)), view='right', head=(0, -1)),            # before a heel
    draw=Pose(sink=-6, lean=-.1, near=(-13, -6), far=(-6, -12), feet=((-12, 0), (8, 0)), hands='push', view='open', head=(0, -1)), # before both palms
    twin=Pose(sink=-5, lean=.32, near=(20, -5), far=(22, -16), feet=((-17, 0), (9, 0)), hands='push', view='right', head=(-1, -1)),
    ready=Pose(sink=-7, lean=.06, near=(-12, -4), far=(14, -8), feet=((-9, 0), (8, 0)), elbow=(1, -1), head=(0, -1), **V))
class Rock:                                          # one stone of his breath. it never blinks: it comes out of the ground, hangs, trails behind him, falls, rolls, lies, sinks away
    def __init__(s, me, i, n, x, u): s.me, s.i, s.x0, s.u0 = me, i, x, u; s.px = stone(n, me.level == 3, x > 0); s.h = max(b for _, b in s.px) + 1; s.x = me.x + me.f * x; s.y = me.y + (-3 if i % 2 == 0 else 2); s.lift = u; s.vx = s.vu = s.leap = 0; s.state = 'hung'; s.n = 0
    def tick(s, may):
        me, t = s.me, s.me.c.t; N = len(HANG[me.level]); has = me.full * N; back = me.stones is not True; s.n += 1
        if s.state == 'hung':
            X, U = BACK[me.level][s.i] if back and (me.level == 3 or getattr(me, 'home', 0) == 'back') else (-abs(s.x0) - (5 if s.x0 > 0 else 0), s.u0 * .8) if back else (s.x0, s.u0); at = me.f * (s.x - me.x); over = back and at > -17; U = 64 if over else U; s.leap = max(0, s.leap - 1.4)
            d = me.x + me.f * X - s.x; s.vx = max(-9, min(9, s.vx * .45 + d * (.09 if over and s.lift < 42 else .16))); s.x += s.vx; s.y += (me.y + (-3 if s.i % 2 == 0 else 2) - s.y) * .2; s.lift += (U + s.leap + math.sin(t * .11 + s.i * 2) * 1.2 + me.lift * .7 - s.lift) * (.4 if over or s.leap else .14)
            if has < s.i + .35 and may and not (back and abs(at) < 15): s.state = 'fall'; s.vu = .8; s.n = 0; s.vx = max(-1.2, min(1.2, s.vx * .3)) or .4; return True
        elif s.state == 'fall':
            s.vu -= .34; s.lift += s.vu; s.x += s.vx; s.px = {(-b, a): c for (a, b), c in s.px.items()} if s.n % 5 == 0 else s.px
            if s.lift <= s.h - 1: s.lift = s.h - 1; s.vu = -s.vu * .3; me.c.dust(s.x, s.y, 2, 1); s.vx *= .7
            if s.lift <= s.h and abs(s.vu) < .7: s.state = 'lie'; s.n = 0
        elif s.state == 'lie':
            if s.n < 7: s.x += s.vx * .8
            if s.n > 20: s.lift -= .7
            if s.lift < -s.h: s.state = 'gone'; s.n = 0
        elif s.state == 'gone' and has > s.i + .6 and may: s.state = 'hung'; s.vx = 0; s.x = me.x + me.f * (s.x0 if not back else -abs(s.x0)); s.y = me.y + (-3 if s.i % 2 == 0 else 2); s.lift = -s.h; return True
    def draw(s, sc):
        if s.state == 'gone': return
        q = {(a, b): c for (a, b), c in ink(s.px).items() if b - round(s.lift) <= 1}; low = s.lift - s.h
        if s.lift > -2: r = 4 if low < 14 else 3; sc.flat(Cell({(a, b): 'g' for a in range(-r, r + 1) for b in (-1, 0) if abs(a) + abs(b) < r + 1}), s.x, s.y)
        if q: sc.put(Cell(q, True), s.x, s.y, lift=round(s.lift), shadow=False, z=-4 if abs(s.x - s.me.x) < 15 else -2 if s.i % 2 == 0 else 2)
class Shouter(Him):
    """full 0..1: the breath left. it is seen on the ground (the bed of flat grass), on what hangs over it and on his cloth, no bar.
    stones True: round him; 'back' or False: all behind him, so none hangs before a fist. blown 1: his cloth stands straight back, it falls by itself"""
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level, Belt(level)); s.full = 1.0; s.say = 'set'; s.show = True; s.stones = True; s.over = []; s.blown = 0; s.fell = 0; s.rocks = [Rock(s, i, *q) for i, q in enumerate(HANG[level])]
    def tick(s):
        super().tick(); s.blown = max(0, s.blown - .09); s.fell -= 1
        for r in reversed(s.rocks):
            if r.tick(s.fell <= 0): s.fell = 4
    def cell(s):
        s.gear.full = s.full; s.gear.t = s.c.t; s.gear.blown = min(1, s.blown); p = s.live(); up = max(s.full, s.blown)
        m0 = Tall(s.look, p, None); n = m0.knot; w = lambda i: math.sin(s.c.t * .5 + i * 1.3) * 1.4
        C = None
        if s.level > 1 and not p.roll: C = [[n] + [(n[0] - i * lerp(1, 3.1, up), n[1] + i * lerp(4, -2.3, up) + w(i)) for i in (1, 2, 3, 4)[:3 if s.level == 2 else 4]]] + ([[n] + [(n[0] - i * lerp(2, 3.8, up), n[1] + i * lerp(4, .3, up) + w(i + 1)) for i in (1, 2, 3)]] if s.level == 3 else [])
        q = Pose(**p.__dict__); m = Tall(s.look, q, s.gear, C); s._m = m; px = dict(m.px); arms = {}
        [arms.update(m.limb(i)) for i in (1, 0) if (p.front or FRONT[p.view])[i] and (p.near if i == 0 else p.far)]; px.update({a: b for a, b in s.gear.band(m).items() if a not in arms}) if p.view != 'up' else 0
        if s.say and p.view != 'up': px.update({a: b for a, b in mouth(m, s.say).items() if a not in arms or s.say == 'shout'})
        if s.tint: px = {a: s.tint.get(b, b) for a, b in px.items()}
        q = Cell(px, True); return q.flip() if s.f < 0 else q
    def swept(s, keep=4):                            # the way of a limb: curved, thick and pale at the limb, thin and in rags behind
        px = {}
        for k in 'nfNF':
            T = [q[k] for q in s.trail[-keep:]]; on = [k in q['on'] for q in s.trail[-keep:]]
            if len(T) < 2 or not any(on[-2:]): continue
            S = []
            for j in range(len(T) - 1):
                if not on[j + 1]: continue
                p0, p1, p2, p3 = T[max(0, j - 1)], T[j], T[j + 1], T[min(len(T) - 1, j + 2)]
                for i in range(8): t = (i + 1) / 8; S.append(tuple(.5 * (2 * p1[z] + (p2[z] - p0[z]) * t + (2 * p0[z] - 5 * p1[z] + 4 * p2[z] - p3[z]) * t * t + (3 * p1[z] - p0[z] - 3 * p2[z] + p3[z]) * t ** 3) * (1, -1)[z] for z in (0, 1)))
            sheet(px, S, lambda q: 1 + (s.wide or 6.5) * q ** 1.4, (s.tone[0], s.tone[1], s.tone[2], s.tone[2]), s.c.t, .75, 0, .22)
        return px
    def draw(s, sc):
        if s.show:
            t = s.c.t; F = lambda q: q if s.f > 0 else {(-a, b): c for (a, b), c in q.items()}
            sc.flat(Cell(F(bed(s.level, s.full, t))), s.x, s.y); free = lambda q: q if s.stones is True else {a: b for a, b in q.items() if a[0] < 2}; sc.put(Cell(F(free(rim(s.level, s.full, t))) or {(0, 0): 'g'}, True), s.x, s.y, shadow=False, z=-3)
            r = F(free(rim(s.level, s.full, t, front=True))); sc.put(Cell(r, True), s.x, s.y, shadow=False, z=3) if r else None
            for r in s.rocks: r.draw(sc)
        Him.draw(s, sc)
