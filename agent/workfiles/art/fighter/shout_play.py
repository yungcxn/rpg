# shout_play.py: the moves of The Shout. blow(): limb, then the air bites a stride further on; send(): a mouth that runs, closes on who is in it, throws, tears;
# walked(): he leans into the mouth and steps | set b's moves are in shout_b.py
# me.want is the breath he goes toward, me.leak what it loses a frame. a move is a generator (c, me, ..)
from shout_man import *
def film(c, gen, tail=17, cap=210):
    end = []
    def g():
        yield from gen; end.append(len(c.sc.frames))
        while True: yield
    fr = c.film(g(), n=cap); e = end[0] if end else cap; print(f'  over at {e} of {cap}') if e + tail > cap else 0; return fr[:min(cap, e + tail)]
def put(c, fn, x, y, up=0, z=1, n=99, f=1):          # an element by its age, with its ink; fn gives None or {} when it is over
    t0 = c.t
    def d(sc, t):
        k = t - t0; q = fn(k) if 0 <= k < n else None
        if q: q = q if f > 0 else {(-a, b): v for (a, b), v in q.items()}; sc.put(Cell(q, True), x() if callable(x) else x, y, lift=up() if callable(up) else up, shadow=False, z=z)
    c.each.append(d)
def lie(c, px, x, y, n=36, f=1):                     # a mark in the grass: n frames, then it closes px by px. px may go by age
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k < n: q = px(k) if callable(px) else px; sc.flat(Cell({(a * f, b): v for (a, b), v in q.items() if k < n - 12 or noise2(a, b, 3) > (k - n + 12) / 12}), x, y)
    c.lies_ = True; c.each.insert(0, d)
class Foe(Foe):
    """the kit's foe; struck it pales one frame, only its shell; crazed: 0..1 cracks in it"""
    crazed = 0; tok = None
    def draw(s, sc):
        base = s.cell
        if s.crazed: q0 = base(); s.cell = lambda: Cell({p: 'k' if v != 'k' and abs(noise2((p[0] + p[1] // 2) // 3, 5, 2) * 6 - (p[1] % 7)) < (min(s.crazed, .42) if s.big else s.crazed) * 1.4 else v for p, v in q0.px.items()}, True)
        if s.flash > 0 and not s.hidden: q = s.cell(); s.flash = 0; s.cell = lambda: Cell({p: 'W' if v in 'uoew' else 's' if v == 'W' else v for p, v in q.px.items()}, True)
        super().draw(sc); s.cell = base
def come(c, x, x1, n=30, y=84, big=False): f = Foe(c, x, y, big=big, dir='left' if x > x1 else 'right'); f.way = (x1, y); f.speed = abs(x - x1) / n; return f
def later(c, n):                                     # the hit stop, a frame after the pale one: it holds the foe in its own colours
    def g(): c.stop = max(c.stop, n); yield
    c.go(g())
def crumble(c, f, way=1, rest=16):                            # a big foe: falls apart from below upward over 8 frames, before everything, the horn last
    if f.hidden: return
    P_ = parts(f.cell(), 9, 4); f.hidden = True; P_.sort(key=lambda p: -p[2])
    for i, (px, mx, my) in enumerate(P_): c.pieces.append(Piece(px, f.x + mx, f.y + 2, -my + f.lift, way * (1.1 + .22 * i), random.uniform(-.2, .3), .5 + .22 * i, g=.26, spin=(.1, -.1)[i % 2], rest=rest, wait=i, z=6))
    c.thud(f.x, f.y, .7)
def gone(c, f, way=1):
    if f.hidden: return
    if f.big: crumble(c, f, way); return
    f.grip = None; shatter(c, f, 6, 1.2, None, 1.2, 4, 3, way * 1.1)
def struck(c, me, g, vx=3.5, vu=2, spin=16, die=True, stop=2, n=0, carry=1.0, slam=False):   # seen where it stands, two frames with the blow, then it flies; comes apart where it lands
    g.tok = tok = object(); g.way = None; g.hit(0, 0, 0, 40, scrap=False); g.grip = True; way = 1 if vx >= 0 else -1; spark(c, me, g.x - way * 5, g.y, g.lift + g.high, n, way) if n is not None else 0; later(c, stop)
    c.burst('turf', g.x, g.y, g.lift + 6, 4, 2, 0 if way > 0 else 180, 90, lift=1.6, shape='leaf', rest=8, glow=False)
    def go():
        yield
        for i in range(2):
            if g.tok is not tok: return
            g.x += vx * carry * .7; g.lift = max(0, g.lift + vu * .6); g.turn += spin * .4; g.sq = .7 if slam else 1; yield
        if g.tok is not tok: return
        if g.big:
            g.grip = None; g.vx = vx * .6; g.crazed = min(1, g.crazed + .3); lie(c, furrow(9, me.level), g.x + way * 3, g.y, 30, way)
            if die: yield; yield; gone(c, g, way)
            return
        g.grip, g.vx, g.vu, g.spin = None, vx, vu, spin; g.lift = max(.1, g.lift); yield
        while g.lift > 0 and g.tok is tok: g.stunned = 20; yield
        if g.tok is tok and die: g.sq = 1; gone(c, g, way)
        elif g.tok is tok: g.turn = g.spin = 0; g.sq = 1
    c.go(go())
TEAR = (                                             # where a limb lands: a few torn slivers thrown off along the blow, another set for each kind: (x0, y0, bent over, x1, y1, thick)
    ((2, -3, 7, -9, 11, -8, 4), (4, 1, 9, 1, 13, 4, 4), (1, 4, 4, 8, 8, 9, 3)),                    # 0 fist: a fan ahead
    ((1, -3, 6, -6, 5, -13, 4), (5, 0, 11, -3, 11, -9, 3.4)),                                      # 1 heel, elbow: hooks upward
    ((3, 2, 8, 4, 14, 1, 4), (-3, 2, -8, 4, -13, 1, 4)),                                           # 2 hammer: flat to both sides
    ((3, -10, 10, -4, 9, 3, 4.6), (6, 5, 6, 9, 2, 11, 3)),                                         # 3 palms: a bowed front
    ((2, -1, 7, -3, 12, -1, 3), (-1, -3, 1, -7, 5, -10, 3)))                                       # 4 finger, stone
def spark(c, me, x, y, up, n=0, f=1):
    def fn(k):
        px = {}
        for i, (a, b, u, v, d, e, w) in enumerate(TEAR[n % 5]): g = 1 + k * .28; q = .5 * k / 2; sheet(px, bez((lerp(a, d, q) * g, lerp(b, e, q) * g), (u * g, v * g), (d * g, e * g)), lambda z, w=w: 1 + w * (1, .9, .5)[k] * (1 - abs(z - .4) * 1.4), ('W', 'W', 's', 'o') if k < 2 else ('s', 's', 'o', 'o'), i, .2, .3)
        return ink(px)
    put(c, fn, x, y, up, 5, 3, f)
class Caller(Shouter):
    """want: where the breath goes, leak: lost a frame, b's rule; stones never before a fist"""
    def __init__(s, c, x, y, level, full=1.0): super().__init__(c, x, y, level); s.full = s.want = full; s.leak = 0; s.rest = B['stand']; s.p = s.rest; s.guard = B['stand']
    def tick(s): s.want = max(0, s.want - s.leak); s.full += max(-.05, min(.06, s.want - s.full)); super().tick()
    def stand(s, n):
        for i in range(n): b = (s.c.t // 9) % 2; g = s.guard; s.p = g.but(sink=g.sink + b, near=(g.near[0], g.near[1] - b), far=(g.far[0], g.far[1] - b)); s.calm = True; yield      # fists at the ribs: hanging arms read as a man about to be sick
    home = True                                      # where his stones hang at rest; set b: 'back', all behind him
    def settle(s, n=7): s.say = 'set'; yield from s.play(Key(s.guard, n, how='both', lift=0)); s.stones = s.home; s.calm = True
    def dash(s, dx=40, n=8):                         # low over the grass, but on his legs
        s.solid = False; back = (dx > 0) != (s.f > 0); s.c.dust(s.x, s.y, 7, s.f); s.stones = 'back'; s.blown = 1
        yield from s.play(Key(B['load'], 2), Key(B['line'].but(lean=-.2 if back else .4, near=(-13, -8), far=(11, -8)), n, abs(dx) * (-1 if back else 1)), Key(B['ready'], 3)); s.solid = True; s.c.dust(s.x + 4 * s.f, s.y, 5, -s.f)
    def face(s, way):                                # turned round on the spot, his chest to us
        if s.f != way: yield from s.play(Key(B['ready'].but(view='down', far=(9, -5)), 2)); s.dir = 'right' if way > 0 else 'left'; keys.stick(way)
    def man(s): return Tall(s.look, s.live(), s.gear, None)
# a blow: before, half way (or None), the hit, its limb, how far that reaches, the spark, how the foe is knocked on, how high, where the mouth looks
ARC = dict(side=(B['coil'], None, B['straight'], 'f', 30, 0, 18, 11, 180), heel=(B['load'], None, B['heel'], 'F', 28, 1, 18, 23, 128), over=(B['chop'], B['arc'], B['hammer'], 'f', 22, 2, 5, 7, -90),
    twin=(B['draw'], None, B['twin'], 'nf', 29, 3, 20, 13, 180), split=(B['gather'], None, B['split'], 'nf', 30, 0, 18, 11, 180))
def blow(c, me, kind, foes=(), cost=.33, wait=5, hold=5, size=1.0, spit=False, both=(), die=True, lift=None):
    """the limb lands on foes[0], all of foes are knocked a stride on, there the air shuts on them: born beyond them, it looks back at him. both: the
    foe behind him (split). cost 0 or no breath: only the limb. spit: the mouth throws the foe back at him. a big foe stays, it is bitten from its far side"""
    w, half, p, sm, far, n, on, up, ang = ARC[kind]; f = me.f; air = me.want > .12 and cost > 0; me.stones = 'back'; me.say = 'set'; g = foes[0] if foes else None; L0 = me.lift if lift is None else lift
    go = max(0, min(16, (g.x - me.x) * f - g.w * .5 - far + 1)) if g else 5
    yield from me.play(Key(w, wait, -2, 'both', lift=L0 + 3 if kind == 'over' and lift is None else L0)); me.blown = 1.25; yield from me.play(Key(half or w.mix(p, .6), 1, (go + 2) * .5, 'line', sm), Key(p, 1, (go + 2) * .5, 'line', sm, lift=L0)); me.want -= cost if air else 0
    if kind == 'over' and L0 < 3: c.thud(me.x + f * 18, me.y, .7); lie(c, dent(me.level, 6), me.x + f * 20, me.y, 26)
    for F, s in ((foes, f), (both, -f)):
        if not F and s != f: continue
        big = F and F[0].big; X = sum(h.x for h in F) / len(F) + s * (0 if big else on) if F else me.x + f * 50; U = 12 if big else up
        for i, h in enumerate(F): meet(c, me, h, n if i == 0 else None, s, (X + (i - (len(F) - 1) / 2) * 13 * s, U - h.high + (i % 2) * 6) if air and not big else None, die)
        if air: bitten(c, me, F, X, me.y, U, ang, s, size, spit, die)
    yield from me.play(Key(p.but(lean=p.lean + .03), hold, 1))
def meet(c, me, g, n, f, to, die):                   # the hit: seen where it stands, then knocked to the place the mouth waits; to None: it just flies, or it is big
    if not to: struck(c, me, g, (3 if die else 1.7) * f, 2.4, 14 * f, die and not g.big, 2, n); return
    g.tok = tok = object(); g.way = None; g.hit(0, 0, 0, 40, scrap=False); g.grip = True; spark(c, me, g.x - f * 6, g.y, g.high + g.lift, n, f) if n is not None else 0; x0, u0 = g.x, g.lift; later(c, 1)
    def go():
        yield
        for i in (1, 2):
            if g.tok is tok: g.x, g.lift, g.turn = lerp(x0, to[0], i / 2), lerp(u0, max(0, to[1]), i / 2), 12 * i * f
            yield
    c.go(go())
def bitten(c, me, F, X, y, up, ang, f, size=1.0, spit=False, die=True):    # the small mouth: two jaws apart, the foe between them, teeth on it, it breaks there
    ground = ang == -90; put(c, lambda k: {q: v for q, v in snap(me.level, k, ang, size).items() if not ground or q[1] < up + 2}, X, y + 1, up, 4, 10, f); toks = [h.tok for h in F]
    def go():
        for _ in range(MEET): yield
        if F: c.jolt = 2; later(c, 2)
        lie(c, {(a - 10, b): v for (a, b), v in swath(me.level, 22).items()}, X, y, 30, f)
        for h in F:
            if h.hidden: continue
            h.hit(0, 0, 0, 30, scrap=False)
            if h.big: h.crazed = min(1, h.crazed + .3); h.grip = None; h.vx = f * .9; continue
            if me.level == 1: h.flash = 0; continue        # in the straw it is seen whole, in its own colours
            h.crazed = .6
        yield
        for h in F:
            if h.big or h.hidden: continue
            if spit: h.crazed = .6; h.grip = None; h.tok = object(); h.vx, h.vu, h.spin = -f * 2.6, 2.2, -14 * f
            elif die: yield; gone(c, h, f * .5)
    c.go(go())
LEN = (33, 44, 57)
class Jaw:                                           # the great mouth: let go or walked. it shuts when bite is set to 0, it never jumps in size
    def __init__(s, c, L, x, y, k, f, up=11): s.c, s.L, s.x, s.y, s.k, s.f, s.up = c, L, x, y, k, f, up; s.t = 0; s.bite = 9; s.tear = 0; s.ang = 0; s.wide = 1.35; s.grown = .3; put(c, s.px, lambda: s.x, y, lambda: s.up + (y - s.y), 4, 170, f)
    def px(s, _):
        if s.tear >= 1: return
        g = (.55, .35, .45, .7, 1.0)[s.bite] if s.bite < 5 else s.wide; q = jaws(s.L, s.k * s.grown, s.t // 3 * 3, s.tear, g, s.ang); return q if s.L == 1 else ink(q)
    def step(s): s.t += 1; s.bite += 1; s.grown = min(1, s.grown + .2)
    @property
    def mid(s): return LEN[s.L - 1] * s.k * .74
def send(c, me, f, k, D, foes, x0=None, up=11, z=1.0, die=True, vx=3.4, vu=4.2, T=None, cut=None, swath_=True, jaw=None, take=False, has=()):    # a mouth let go: born over 4 frames, slow to fast, shuts on the first, throws it out over its lip, goes on to the next; a big one stops it and is pushed a furrow long. take: it carries them along and spits them out in a heap
    L = me.level; k *= z; s = jaw or Jaw(c, L, me.x + f * 29 if x0 is None else x0, me.y + 1, k, f, up); ln = LEN[L - 1] * s.k; a = s.x; T = T or round(12 + D / 7); left = list(foes); held = list(has)
    if swath_: lie(c, lambda q: swath(L, max(3, abs(s.x - a) + ln * .8)), a - f * 6, me.y, 44, f)
    def go():
        stuck = None; i = end = n = 0
        while s.tear < 1:
            s.step(); n += 1; s.wide = .85 if held else 1.35
            if stuck:
                stuck[1] += 1; q = stuck[0]
                if stuck[1] <= 9 and not q.hidden: q.x += f * 1.5; s.x += f * 1.5; q.stunned = 20; s.bite = min(s.bite, 2); c.dust(q.x + f * 6, q.y, 2, f) if stuck[1] % 3 == 0 else 0
                else: end = 1
            elif i < T: i += 1; s.x = a + f * D * (i / T) ** 1.8
            else: end = 1; s.x += f * 1.5
            for g in list(left):
                if not g.hidden and (g.x - s.x) * f <= s.mid + 3 and (g.x - s.x) * f > -4:
                    left.remove(g); s.bite = 0
                    if g.big: stuck = [g, 0]; g.way = None; g.hit(0, 0, 0, 40, scrap=False); g.crazed = min(1, g.crazed + .35); later(c, 2); c.jolt = 3; lie(c, furrow(14, L), g.x + f * 12, g.y, 40, f)
                    elif take: g.way = None; g.tok = object(); g.grip = True; g.hit(0, 0, 0, 90, scrap=False); g.crazed = .4; held.append(g); later(c, 2)
                    else: struck(c, me, g, vx * f, vu + 1.2 * noise2(int(g.x), 3), 16 * f, die, 2, None, carry=1.6)
            for j, g in enumerate(held):             # what it carries tumbles in the gap, one over the other
                if not end: g.x += (s.x + f * (s.mid - 7 - 12 * j) - g.x) * .5; g.lift += ((1, 5, 9)[j % 3] - g.lift) * .3; g.turn += 9 * f; s.bite = 0 if n % 9 == 0 else s.bite
            if end and held:
                for j, g in enumerate(held): struck(c, me, g, (2.6 - .5 * j) * f, 2.2 + .5 * j, 13 * f, die, 2 if j == 0 else 0, None)
                held.clear()
            if cut and cut(): end = 1
            s.tear += end / 8; yield
    c.go(go()); return s
def wave(c, me, foes, k=None, die=True, D=None, wait=8, cost=.5, take=False):
    k = k or .45 + .55 * me.full; me.stones = 'back'; me.say = 'set'; p = B['wave']
    yield from me.play(Key(B['draw'], wait, -3, 'both')); me.blown = 1.3; yield from me.play(Key(p, 2, 6, 'snap', 'nf')); me.want -= cost; c.jolt = 3; c.dust(me.x - 8 * me.f, me.y, 6, -me.f); s = send(c, me, me.f, k, D or 26 + 34 * k, foes, die=die, take=take)
    yield from me.play(Key(p.but(lean=.24), 8, 1)); yield from me.play(Key(B['ready'], 5)); return s
def walked(c, me, foes, steps=4, throw=False, big=None, spend=1.0, keep=False, spat=None):    # he leans into it and walks it: the mouth at his palms shuts on who comes. keep: the first stays in its teeth, the others the upper lip throws. spat: the lips close at the end and spit the first at this foe
    held = None; L = me.level; f = me.f; k0 = (.55 + .45 * me.full) * (1 if L < 3 else .92); me.stones = 'back'; me.say = 'set'; N = steps * 6; left = list(foes)
    yield from me.play(Key(B['draw'], 7, -3, 'both')); me.blown = 1.3; yield from me.play(Key(B['walk'], 2, 5, 'snap', 'nf')); c.jolt = 3; s = Jaw(c, L, me.x + f * 29, me.y + 1, k0, f); me.calm = False; w0 = me.want
    for i in range(N):
        s.step(); me.blown = max(me.blown, .55); j = i % 6; o = i // 6 % 2; r = min(1, (j + 1) / 5); h = math.sin(r * math.pi) * 3; v = 1.7 if j < 5 else .4
        b, q = lerp(-18, 5, r), lerp(5, -18, r); me.p = B['walk'].but(feet=((b, -h), (q, 0)) if o else ((q, 0), (b, -h)), sink=B['walk'].sink + (j < 2) * 1, near=(19, -3), far=(22, -15))
        me.x += f * v; s.x += (me.x + f * 29 - s.x) * .7; me.want = max(0, w0 * (1 - spend * (i + 1) / N)); s.k = k0 * (1 - .12 * i / N); c.dust(me.x - 14 * f, me.y, 4, -f) if j == 0 else 0
        if i % 4 == 0: lie(c, swath(L, 24), s.x - f * 8, s.y, 44, f)
        X, Y = s.x + f * s.mid, s.y
        if held: held.x += (X + 2 * f - held.x) * .6; s.ang *= .7; held.lift += (6 + (j < 3) - s.ang * .55 - held.lift) * .6; held.turn = 6 * (i // 3 % 2) - 3; held.stunned = 0; held.held_ = True; s.wide = 1.35; s.bite = max(s.bite, 3)
        for g in list(left):
            if g.hidden or (g.x - X) * f > (13 if held else 3) or math.dist((g.x, g.y), (X, Y)) > 26: continue
            if keep and not held and not g.big: left.remove(g); held = g; s.bite = 0; g.way = None; g.tok = object(); g.grip = True; g.hit(0, 0, 0, 200, scrap=False); later(c, 2); c.jolt = 2; g.z = 5; fangs(c, g, f)
            elif g.big: g.way = None; g.stunned = 30; g.x = X; g.crazed = min(1, g.crazed + .025); (g.hit(0, 0, 0, 30, scrap=False), setattr(s, 'bite', 0), setattr(c, 'jolt', 2)) if i % 9 == 0 else setattr(s, 'bite', min(s.bite, 3)); c.dust(g.x + 6 * f, g.y, 2, f) if i % 4 == 0 else 0
            elif held: left.remove(g); s.ang = 15; struck(c, me, g, 4.4 * f, 2.6, 15 * f, True, 3, 2, carry=1.3, slam=True)     # the upper lip comes down on it
            else: left.remove(g); s.bite = 0; struck(c, me, g, 4.2 * f, 4 + 1.2 * noise2(i, 3), 18 * f, True, 2, None, carry=1.3)
        yield
    if big and not big.hidden:                       # the last bite splits it, on that frame
        s.bite = 0; big.hit(0, 0, 0, 30, scrap=False); big.crazed = 1; later(c, 3); c.jolt = 5; yield; crumble(c, big, f); big = None
        for i in range(3): s.step(); s.bite = min(s.bite, 1); yield
    if spat:                                         # the lips close, a breath of nothing, then they part and spit it at who stands beyond
        held.z = 0
        for i in range(9): s.step(); s.bite = min(i, 1) if i < 7 else 2; held.crazed = .3; held.lift += (7 - held.lift) * .4; held.x += (s.x + f * (s.mid - 3) - held.x) * .5; me.p = me.p.mix(B['draw'].but(view='right'), .16); later(c, 2) if i == 1 else 0; c.jolt = 3 if i == 1 else c.jolt; yield
        me.want = 0; me.blown = 1.3; s.bite = 9; s.wide = 1.5; c.jolt = 3; struck(c, me, held, 5.4 * f, 1.4, 20 * f, False, 0, None); held.flash = 0; tok = held.tok
        def go():
            for _ in range(20):
                if (spat.x - held.x) * f < 13 or held.tok is not tok: break
                yield
            struck(c, me, spat, .5 * f, 4.4, 15 * f, True, 2, 0); gone(c, held, f)
        c.go(go()); p = B['wave'].but(lean=.3)
        for i in range(12): s.step(); s.bite = 9; s.tear += (i > 3) / 8; me.p = me.p.mix(p, .6); me.x += .8 * f * (i < 5); yield
        return
    if throw:                                        # it snaps shut where it stands, thins, opens again and runs
        for i in range(7): held and (setattr(held, 'z', 0), setattr(held, 'x', lerp(held.x, s.x + f * (s.mid - 5), .5))); s.step(); s.ang = 0; s.bite = 0 if i < 3 else s.bite; s.tear = (0, .1, .2, .26, .2, .1, 0)[i]; me.p = me.p.mix(B['draw'].but(view='right'), .3); yield
        me.want = 0; me.blown = 1.3; send(c, me, f, 1, 46, [g for g in left if not g.big], swath_=False, jaw=s, has=[held] if held else ()); yield from me.play(Key(B['wave'].but(lean=.3), 2, 4, 'snap', 'nf')); yield from me.play(Key(B['wave'], 9))
    else:
        s.bite = 0
        for i in range(8): s.step(); s.bite = min(s.bite, 2); s.tear += 1 / 8; me.p = me.p.mix(B['wave'], .3); yield
def fangs(c, g, f):                                  # who is carried is seen before the mouth, two of its teeth over him
    put(c, lambda k: {**ink(wedge({}, (2, -g.high), 92, 7, 5, ('W', 'y'))), **ink(wedge({}, (-3, g.high), -84, 6, 5, ('W', 'y')))} if g.z == 5 else None, lambda: g.x, g.y, lambda: g.lift + g.high - 1, 6, 80, f)
def gather(c, me, n=26, to=1.0):                     # feet apart, he shakes, the field answers: stones come up, the bed grows; then the scream, chin up
    me.stones = True; yield from me.play(Key(B['gather'].but(sink=-3), 6, 0, 'both')); w0 = me.want; me.calm = False
    for i in range(n): me.want = lerp(w0, to, min(1, i / n * 1.3)); me.tremble = 1; k = i / n; me.p = B['gather'].but(sink=-3 - 4 * k, near=(-14 - 2 * k, -6 + k * 2 - i % 2), far=(14 + 2 * k, -6 + k * 2 - i % 2)); i % 3 or c.rise_('dirt', me.x, me.y, 2, 2, 20, .9, 18, shape='chip', glow=False); yield
    me.tremble = 0; me.want = to; me.say = 'shout'; c.jolt = 3; yield from me.play(Key(B['roar'], 2, 0, 'snap'), Key(B['roar'], 6)); me.say = 'set'
