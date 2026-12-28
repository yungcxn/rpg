# w_pair_play.py: what the three plays of Fire and Frost share: Hero (he in a fight, his small fire and his rime follow him home), fling (a flame through the
# air, a frost over the ground, a hand each), broken (who stands in ice breaks along lines of his own), shy, bitten; the poses, none of them a squat
from w_pair_look import *
WIND = (Pose(sink=0, lean=-.12, near=(-8, -14), far=(8, -8), hands='palm', feet=((-4, 0), (4, 0))), Pose(sink=0, lean=-.08, near=(-5, -7), far=(1, -7), hands='palm', feet=((-4, 0), (4, 0))))
GIVE = (Pose(sink=0, lean=.35, near=(12, -11), far=(-3, -7), hands='palm', feet=((-6, 0), (5, 0))), Pose(sink=0, lean=.25, near=(-5, -8), far=(12, -8), hands='palm', feet=((-6, 0), (5, 0))))
HURT = Pose(sink=0, lean=-.4, near=(-7, -9), far=(5, -12), feet=((-3, 0), (6, 0))); FRONT_ = Pose(view='down')
class Hero(One):
    def __init__(s, c, x, y, level, bits): super().__init__(c, x, y, level, bits); s.me.p = s.me.rest = Pose(); s.home = (x, y); s.st = 1.0
    def ground(s, a, t):
        x, y = s.me.x, s.me.y; L = s.level
        if math.dist(s.home, (x, y)) > 2 or not s.me.calm: s.st = max(0, s.st - .12)
        else: s.st = min(1, s.st + .06)
        if s.st <= 0: s.home = (x, y)
        if s.st > .1: prints(a, s.c, *s.home, L, t, s.st, s.me.rest.view == 'right')
        if t % 9 == 0 and s.me.x: X, Y = s.me.hand(0); s.bits.add(True, X, Y - 2, .05, -.4, 18, t // 9 % 2, 0)
        if t % 13 == 4: X, Y = s.me.hand(1); s.bits.add(False, X, Y + 1, 0, 0, 20, 0, y + 2)
def start(level, x, y, seed=5): c = Air(seed=seed); bits = Bits(c); s = Hero(c, x, y, level, bits); return c, s, s.me, bits
def later(c, n, fn):                                 # fn once, n frames on
    c.lay(lambda a, k: fn() if k == n else None, n + 1)
def broken(c, foe, way=1, n=10, power=1.5, life=70, seed=1, bits=None):       # it breaks along lines of its own: each piece keeps its colours, its broken side white; they fly low, lie, melt from their rim
    if foe.hidden: return
    px = foe.cell().px; X0, Y0 = foe.x, foe.y - foe.lift; foe.hidden = True; r = random.Random(seed); K = [q for q in px if q[1] < -2]; S = [r.choice(K)]
    while len(S) < n: S.append(max((r.choice(K) for _ in range(12)), key=lambda q: min(math.dist(q, z) for z in S)))
    P_ = [{} for _ in S]
    for q, v in px.items():
        if q[1] <= 0: P_[min(range(n), key=lambda i: math.dist(q, S[i]))][q] = v
    M = []
    for q in P_:
        if len(q) < 5: continue
        mx, my = sum(x for x, _ in q) / len(q), sum(y for _, y in q) / len(q); g = {(round(x - mx), round(y - my)): 'W' if (x, y - 1) in px and (x, y - 1) not in q else 'n' if (x + 1, y) in px and (x + 1, y) not in q else v for (x, y), v in q.items()}
        M.append([g, X0 + mx, Y0 + my, way * r.uniform(.2, 1.3) * power + mx * .2, -r.uniform(.8, 2.0) * power * .8 + my * .02, 0, way * r.uniform(-14, 18), Y0 + r.uniform(-4, 7)])
    Ground(c, False, X0 + 12 * way * power, foe.y + 1, 24, 7, 12, 26, seed, .8); life = min(life, 58)
    def d(a, k):                                     # they come down flat, apart from each other, lie under all feet and sink into the rime
        for m in sorted(M, key=lambda m: m[7]):
            m[1] += m[3]; m[2] += m[4]; m[4] += .3; m[5] += m[6]; m[3] *= .97; down_ = m[2] > m[7] - 1
            if down_: m[2] = m[7]; m[4] = -m[4] * .25 if m[4] > 1.6 else 0; m[3] *= .6; m[6] = 0; m[0] = m[0] if len(m) > 8 else m.append(1) or m[0]
            z = max(0, (k - life + 24) / 24); lying = len(m) > 8
            for (x, y), v in rot(Cell(m[0], True), round(m[5] / 15) * 15).px.items():
                if not z or noise2(x + 40, y + 40, 7) > z: put(a, c, m[1] + x, m[2] + (y * .4 if lying else y), {'o': 'y', 'r': 'u', 's': 'y'}.get(v, v) if lying and k > 14 else v)
    c.lay(d, life, back=True)
    if bits: bits.spray(False, X0, Y0 - 8, 9, 2.0, foe.y + 2, -20 * way, seed)
def shy(c, foes, x, n=16):                           # who stands near backs off, then comes on again
    for f in foes:
        if f.hidden or f.was and not f.half or f.stunned > 0: continue
        w, v = f.way, f.speed; f.way = (f.x + (30 if f.x > x else -30), f.y); f.speed = 1.1
        later(c, n, lambda f=f, w=w, v=v: (setattr(f, 'way', w), setattr(f, 'speed', v)))
def strike(s, hot, foe, bits, power=1.0, hold=False, flash=True):        # what one hand does to it: the half it met goes over and stays with that half when it turns; the other hand on it and it cracks. True: it had both
    c = s.c; other = foe.was and foe.half and foe.was != ('hot' if hot else 'cold'); way = 1 if foe.x > s.me.x else -1; same = foe.was == ('hot' if hot else 'cold')
    foe.hit(1.5 * way * power, stun=12, scrap=False); bits.spray(hot, foe.x - 5 * way, foe.y - 9, 8, 1.8, foe.y + 2, 0, c.t % 9)
    if other: foe.half = False; halves(s, foe, bits, hold)
    elif not same: foe.half, foe.was = True, 'hot' if hot else 'cold'; foe.struck(hot, way); climb(c, foe, 3, .4); Ground(c, hot, foe.x - 4 * way, foe.y + 1, 15, 5, 5, 0, c.t % 11, .55)
    d = foe.side if hot else -foe.side
    (pyre if hot else ice)(c, foe.x + d * (13 if other and foe.big else 9 if other else 8), foe.y + 1, 19 if not same else 11, 20, 0, 3 + c.t % 5, -3 * d if hot else 90 - 14 * d, bits); c.shake(2 + 2 * bool(other)); return other
def halves(s, foe, bits, hold=False):                # black falls to ash, white stands and breaks, each on the side it was struck
    c = s.c; split(s, foe, 0, bits) if not hold else setattr(foe, 'was', 'both'); foe.more = 1; foe.stunned = 999; foe.vx *= .3; foe.flash = 2; z = 1.3 if foe.big else 1; g = foe.side
    Ground(c, True, foe.x + 9 * g, foe.y + 1, 17 * z, 6, 6, 0, 4); Ground(c, False, foe.x - 11 * g, foe.y + 2, 20 * z, 7, 6, 0, 6); pyre(c, foe.x + 13 * z * g, foe.y + 1, 32 * z, 26, 0, 3, 3 * g, bits); ice(c, foe.x - 14 * z * g, foe.y + 1, 32 * z, 28, 0, 5, 90 + 16 * g, bits)
    if hold: c.lay(lambda a, k: setattr(foe, 'gap', min(6, k * .8)), 12)
def fling(s, hot, foe, miss=None, tap='light', speed=5, wind=4, then=5, after=None):       # foe: a Two, or (x, y); miss: (dx, dy) the thing goes past it. a flame leaves his palm and flies, a frost drops off it and runs
    c, me, bits = s.c, s.me, s.bits; X, Y = (foe.x, foe.y) if isinstance(foe, Foe) else foe; me.dir = 'right' if X > me.x else 'left'; f = me.f; i = 0 if hot else 1; keys.tap(tap)
    s.fire, s.cold = (.55, 0) if hot else (0, .8); yield from me.play(Key(WIND[i], wind, how='both')); s.fire = s.cold = 0; me.smear = 'nf'[i]; me.p = GIVE[i]; me.x += 2 * f; me.gust = (-1.3, .2); hx, hy = me.hand(i); ex, ey = X - 7 * f, Y; n = max(3, round(abs(ex - hx) / (9 + 2 * speed)))
    if miss: ex, ey = X + miss[0], Y + miss[1]; n += 2
    w = 8 if s.level > 2 else 6.5
    if hot:                                          # its root is the seen palm, its tail runs into what it hit
        def fly(a, k): u = min(1, (k + 1) / n); x = lerp(hx + 10 * f, ex, u); z = max(0, k - n + 1) / 4; tongue(a, c, x, lerp(hy, ey - 9, min(1, k / n)), f, w * (1 - .75 * z), max(6, min(abs(x - hx) + 3, 12 + 24 * min(1, k / 2)) * (1 - z)), c.t, 2)
        c.lay(fly, n + 3)
    else:
        x = me.x + 14 * f; path = [(x, me.y + 2, 2), (lerp(x, ex, .5), (me.y + ey) / 2 + 5, 5), (ex, ey + 3, 7), (ex + 9 * f, ey + 1, 4)]; H_ = (7, 21 if s.level > 2 else 17); bits.spray(False, hx, hy + 1, 5, .9, me.y + 3, 70 * -f, 2)
        c.lay(lambda a, k: low(a, c, path, c.t, (H_[0], H_[1] * (1 if k < 18 else max(.25, 1 - (k - 18) / 10))), 4, 11, 30 , min(1, (k + 1) / n), 0 if k < 12 else (k - 12) / 18), 30, back=True)
    yield; me.smear = ''; yield from me.keep(n - 1)
    if miss is None: strike(s, hot, foe, bits); (after or (lambda: None))()
    elif hot: pyre(c, ex, ey, 12, 14, 0, 3, bits=bits)
    yield from me.keep(then - 2); yield from me.settle(4)
def bitten(s, dx=-14, foe=None):                     # a blow taken: he goes back over his heels, both hands go out
    c, me = s.c, s.me; me.flash = 2; s.fire = s.cold = 0; me.gust = (-1.6, .8); me.flare = .6; c.shake(5); c.burst('stone', me.x, me.y, 4, 5, 1.8, 180 if me.f > 0 else 0, 90, lift=1.5, life=16); yield from me.play(Key(HURT, 3, dx * .6, how='out'), Key(HURT, 4, dx * .4)); me.flare = 0; yield from me.settle(6)
def bite(s, foe, dx=16, n=5, at=11):                 # it leaps, claw first, and has him on the white frame; he folds and is thrown back over his heels, it hangs on him and is shaken off
    c, me = s.c, s.me; way = 1 if foe.x > me.x else -1; x0, y0 = foe.x, foe.y; foe.grip = True; foe.stunned = 0; foe.dir = 'left' if way > 0 else 'right'; gap = at + (9 if foe.big else 0)
    for i in range(n): u = ((i + 1) / n) ** 1.4; foe.x, foe.y = lerp(x0, me.x + way * gap, u), lerp(y0, me.y + 1, u); foe.lift = 9 * math.sin(math.pi * min(1, u * 1.1) * .72); foe.turn = -14 * u * way; yield
    me.flash = 2; s.fire = s.cold = 0; me.dir = 'right' if way > 0 else 'left'; me.gust = (-1.6 * me.f, .8); me.flare = .6; c.shake(5); me.p = HURT.but(lean=-.15); foe.x = me.x + way * gap; yield; yield
    for i in range(6): d = dx * (.34, .24, .16, .12, .08, .06)[i]; me.x -= way * d; me.p = HURT; foe.x += way * (1.5 if i > 1 else -d); foe.lift = max(0, foe.lift - 1.5); yield
    foe.grip = None; foe.lift = max(foe.lift, .1); foe.vu = .8; foe.turn = 0; foe.vx = 2.2 * way; foe.stunned = 9; me.flare = 0; yield from me.settle(6)
def taken(c, foe, was, bits, n=4):                   # it touches the one or the other: a lick of that at its foot, the colour climbs in a few frames
    foe.was = was; foe.half = False; climb(c, foe, n, .15); bits.spray(was == 'hot', foe.x, foe.y - 6, 9, 2, foe.y, 0, c.t % 9)
def close(s, pose, n=7): me = s.me; yield from me.play(Key(pose, n, how='both')); me.rest = pose; yield from me.stand(200)      # the last picture: he stays in a pose of this weapon
def hiss(c, foe, wait=0):                            # fire went over ice: it runs down in drops, a rag of steam goes up
    def g(a, k):
        for i in range(5): j = (k * 1.1 + i * 7) % 22; put(a, c, foe.x - 8 + i * 4, foe.y - 14 + j * .7, 'W'); put(a, c, foe.x - 8 + i * 4, foe.y - 13 + j * .7, 'b')
        breath(a, c, [(foe.x + 3 * math.sin(k * .2), foe.y - 20 - k * .7, 13 * (1 - k / 34))], c.t, flat=.6, cut=.35)
    later(c, wait, lambda: None if foe.hidden else c.lay(g, 26))
