# weights_swing.py: the moves of The Weights, set b (Pendulum). he never takes the loads off and never stops them. Swinger: the loads that swing are off his limbs, each
# the one drawing at the end of a strap (out: which, fix: held somewhere by the scene, ring: on their way round him), on two straps to his wrist, and the air it tears lags behind it on
# its true way (air, wake()). strike(): back, on, the touch, and on through it: the foe stands two frames, the load never; whirl(): held, on one leg; leap(): off his
# feet after the load; halt(): stopping costs him a step
from weights_play import *
RING = {1: (23, 17, 13), 2: (25, 21, 14), 3: (28, 25, 16), 4: (30, 29, 17)}      # how far out, how high behind him, how low before him, a blow
FREE = 16; LEAD = 13
S.update(
    low_=S_(sink=-7, lean=-.08, near=(27, -4), far=(-20, -12), feet=((-11, 0), (12, 0)), elbow=(0, 0)),      # first swing: hip high out of a standing lunge, trunk upright
    round=S_(sink=-8, lean=.14, near=(32, -15), far=(-19, -6), feet=((13, 0), (-12, 0)), knee=(0, 0), elbow=(0, 0), front=(1, 0, 1, 0)),      # second swing: back and over, the other foot ahead, chest high
    broad=S_(sink=-9, lean=-.05, near=(31, -11), far=(-24, -9), feet=((-13, 0), (13, 0)), elbow=(0, 0), front=(1, 0, 1, 0)),      # third: both loads out, head high
    down_=S_(sink=-6, lean=.22, near=(34, -5), far=(-20, -10), feet=((-15, 0), (12, 0)), knee=(0, -.6), elbow=(0, 0)),      # fourth: down from over his head
    over_=S_(sink=-9, lean=-.08, near=(-12, -31), far=(17, -11), feet=((-9, 0), (9, -4)), elbow=(0, 0), knee=(0, .5)),      # the load hangs high behind him
    haul=S_(sink=-8, lean=.24, near=(32, -21), far=(-16, -7), feet=((-15, -3), (-5, 2)), knee=(.6, .5), elbow=(0, 0), front=(1, 0, 1, 0)),      # off his feet behind his own fist, head up
    brace=S_(sink=-6, lean=-.1, near=(22, -6), far=(-19, -8), feet=((-10, 0), (14, 0)), elbow=(0, 0)),      # the step it costs him: planted, tall
    under=S_(sink=-6, lean=-.06, near=(28, -8), far=(-19, -13), feet=((-13, 0), (12, 0)), elbow=(0, 0), front=(1, 0, 1, 0)),      # through the first blow: on and up
    swung=S_(sink=-8, lean=.2, near=(28, -26), far=(-18, -8), feet=((-13, 0), (13, 0)), elbow=(0, 0), front=(1, 0, 1, 0)),      # drawn on by it, the arm still rising
    hang=S_(sink=-8, lean=-.06, near=(-20, -24), far=(18, -10), feet=((-12, 0), (10, 0)), elbow=(0, 0)),      # it hangs behind him, chest open
    sweep=S_(sink=-7, lean=-.12, near=(-19, -12), far=(16, -20), feet=((24, -3), (-4, 0)), knee=(-.1, .3), elbow=(0, 0)),      # the leg load leads: low
    sweep0=S_(sink=-7, lean=.06, near=(18, -14), far=(-17, -12), feet=((-20, -7), (2, 0)), knee=(.2, .3), elbow=(0, 0)),
    kick_=S_(sink=-9, lean=-.14, near=(-19, -11), far=(-14, -21), feet=((21, -23), (-3, 0)), knee=(-.1, 0), elbow=(0, 0)),      # and up
    kick_on=S_(sink=-9, lean=-.1, near=(-20, -13), far=(16, -13), feet=((15, -29), (-3, 0)), knee=(-.1, 0), elbow=(0, 0)),
    twin=S_(sink=-7, lean=.12, near=(31, -6), far=(29, -17), feet=((-15, 0), (12, 0)), front=(1, 1, 1, 0), elbow=(0, 0)),      # both arms at once
    twin0=S_(sink=-7, lean=-.1, near=(-22, -10), far=(-19, -21), feet=((-10, 0), (12, 0)), elbow=(0, 0)),
    twin_up=S_(sink=-9, lean=-.04, near=(22, -30), far=(12, -36), feet=((-12, 0), (11, 0)), front=(1, 1, 1, 0), elbow=(0, 0)),
    dig=S_(sink=-6, lean=-.1, near=(-19, -4), far=(18, -15), feet=((-13, 0), (12, 0)), elbow=(0, 0)),      # the stone goes down behind him, into the turf
    rise_=S_(sink=-9, lean=.06, near=(20, -34), far=(-17, -5), feet=((-12, 0), (12, 0)), front=(1, 0, 1, 0), elbow=(0, 0)),      # out of the turf and up, he on his long legs under it
    vault=S_(sink=-8, lean=-.2, near=(-13, 0), far=(-15, -18), feet=((25, -9), (21, -2)), knee=(-.1, -.1), elbow=(0, 0)),      # over the load that stuck, both soles ahead
    flat_=S_(sink=-8, lean=.3, near=(30, 5), far=(-18, -14), feet=((-17, -2), (-9, 1)), knee=(.2, .5), elbow=(0, 0), front=(1, 0, 1, 0)),      # flat across, low over the grass
    above=S_(sink=-8, lean=.05, near=(-13, 2), far=(15, 2), feet=((-5, -5), (7, -8)), knee=(.9, .9), elbow=(0, 0)),      # he hangs over them, both arms down after the stones
    crater=S_(sink=-10, lean=0, near=(-20, 3), far=(21, 2), feet=((-12, 0), (12, 0)), knee=(.2, .2), elbow=(0, 0)),      # down between both
    legs=S_(sink=-6, lean=.1, near=(31, -3), far=(-17, -14), feet=((-14, 0), (13, 0)), elbow=(0, 0)),      # low, through under it
    clasp=S_(sink=-8, lean=.16, near=(28, -12), far=(24, -27), feet=((-14, 0), (12, 0)), front=(1, 1, 1, 0), elbow=(0, 0)),      # both close on it
    open_=S_(sink=-8, lean=-.06, near=(-20, -26), far=(21, -23), feet=((-12, 0), (12, 0)), elbow=(0, 0)),
)
class Swinger(Lifter):
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level); s.out = ''; s.fix = {}; s.ring = None; s.air = {}; s.n = 0; s.a = 180; s.tear = 1; s.free_ = FREE; s.cut = 1; s.back = False; s.lead = 0; s.was_a = 0; s.now = 0
    def take(s, limbs, n=1):                         # these loads go out on their straps
        for l in limbs:
            if l not in s.out: s.air[l] = []
        s.out = limbs; s.worn = [int(l not in limbs) for l in 'nfNF']; s.n = n; s.tear = 0; s.free_ = FREE; s.calm = False; s.smear = '~'
    def home(s): s.out = ''; s.worn = [1] * 4; s.fix = {}; s.ring = None; s.tear = 1; s.smear = ''; s.air = {}
    def head(s, l, m=None):                          # where a swinging load is, on the stage (y up is minus)
        if l in s.fix: return s.fix[l]
        if s.ring and l in 'nf': a, R, tilt = s.ring; q = orbit(a + 180 * (l == 'f') + LEAD * s.lead, (R[0] + 13, R[1] + 10, R[2] + 3), tilt * (1 if l == 'n' else -.6), -13)
        else: q = out_at(m or s.man(), l, s.free_)
        return s.x + s.f * q[0], q[1] - s.lift
    def draw(s, sc):
        s.now += 1; s.lead = 0 if not s.ring else s.lead or 1 if s.a == s.was_a else 1 if s.a > s.was_a else -1; s.was_a = s.a
        if s.out and not s.hidden:
            m = s.man()
            for l in s.out:
                H = s.head(l, m); A = s.air[l]; w = s.at((*m.handat, *m.footat)['nfNF'.index(l)]); O = (s.x, -s.lift - 14)
                if not A: A.append((*H, s.now))
                elif math.dist(A[-1][:2], H) > 1:
                    p = A[-1]; r0, r1 = math.dist(p[:2], O), math.dist(H, O); a0, a1 = (math.atan2(q[1] - O[1], q[0] - O[0]) for q in (p, H)); da = (a1 - a0 + math.pi) % math.tau - math.pi
                    for i in range(1, 9): k = i / 8; r = lerp(r0, r1, k); A.append((*((O[0] + math.cos(a0 + da * k) * r, O[1] + math.sin(a0 + da * k) * r) if l not in s.fix else (lerp(p[0], H[0], k), lerp(p[1], H[1], k))), s.now - 1 + k))
                s.air[l] = A = A[-80:]; n = min(4, s.n)
                if s.tear < 1:
                    px = wake(A, s.level, n, s.now, s.cut * (1 if l == s.out[0] else .75), s.tear)
                    if px: sc.put(Cell({(x - round(s.x), y): v for (x, y), v in px.items() if y < 7}, True), round(s.x), s.y, shadow=False, z=.4)
                to = (w[0] - H[0], -w[2] - H[1]); ang = math.degrees(math.atan2(-to[1], -to[0])); behind = s.ring and math.sin(math.radians(s.ring[0] + 180 * (l == 'f'))) < -.3
                sc.put(Cell({q: v for q, v in load(s.level, round(ang / 15) * 15 + 35 * (s.level == 1), to, l in 'NF' or s.level == 1 and True, 'nfNF'.index(l)).items() if q[1] + H[1] < 5}, True), H[0], s.y, lift=-H[1], shadow=False, z=-.5 if behind else .6)
        super().draw(sc)
def out_at(m, l, free=FREE): h = (*m.handat, *m.footat)['nfNF'.index(l)]; o = (2, -16) if l in 'nf' else (0, -15); d = math.dist(h, o) or 1; return h[0] + (h[0] - o[0]) / d * free, min(-5, h[1] + (h[1] - o[1]) / d * free)      # a load at the end of its strap, on from fist or foot
def far_(me, pose, l): return out_at(Trainer(me.look, pose, Loads(me.level, tuple(me.worn))), l)
def orbit(a, R, tilt=0, cy=-17): ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); return ca * R[0], cy + sa * (R[1] if sa < 0 else R[2]) - tilt * ca
def spin(a, R, tilt=0, leg=0, sink=-8, lean=0):      # him under the load: it is at a, the other one across from it; he turns with it. leg 0 his feet step round, 1 on one leg, 2 in the air, both legs behind the pull
    q = a % 360; v = 'right' if 45 <= q < 150 else 'down' if 150 <= q < 215 else 'left' if 215 <= q < 300 else 'up'; ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); n = orbit(a, R, tilt, -11); f = orbit(a + 180, (R[0], 9, 8), -tilt * .6, -11)
    b = math.radians(a + 35); w = 10 if abs(math.cos(b)) > .5 else 7; feet = (((-w if math.cos(b) > 0 else w), -3 if sa < -.5 else 0), ((w if math.cos(b) > 0 else -w), -3 if sa > .5 else 0)) if not leg else ((-17 * math.cos(b), -10 - 2 * math.sin(b)), (0, 0)) if leg == 1 else ((-9 * ca - 7, -5), (4 * ca - 9, 1))
    return S_(sink=sink, lean=lean, view=v, near=n, far=f, feet=feet, knee=(0, 0) if leg != 1 else (.4, 0), elbow=(0, 0), front=(sa > .2, sa < -.2, sa > 0 or leg == 1, sa <= 0 and leg != 1))
def knock(name, level, k, size=1.0, ang=0): return dented(name, k, size) if level == 2 else burst(dict(low='pull', press='wide').get(name, name), level, k, size, ang) if k < 6 else {}      # set b's touch: 2 has no flash, the shell gives and its plates go; no white bow at 1 and 3 either
def spark(c, me, name, x, up, size=.9, ang=0, y=None): put(c, lambda k: knock(name, me.level, k, size, ang), x, (me.y if y is None else y), up, .3, 14, me.f)
def tap_(key): keys.tap(key) if key else 0
def strike(c, me, f, n, pose, react, wind=None, on=None, turn=0, T=6, wait=5, limbs='n', name='low', size=.9, ang=0, key='light', up=0, after=5, push=7, reach_=40, X=None, deep=1):
    """blow n of the chain: the load hangs back (wind) or goes once round (turn: degrees), comes on faster and faster and touches; the foe stands two frames, the load goes on through it to pose on and draws him along"""
    tap_(key); me.take(limbs, n); P1 = S[pose]; me.lift = 0 if not up else me.lift
    if f: f.way = None
    if wind:
        p0 = me.p; x0 = me.x; l0 = me.lift
        for i in range(wait): k = EASE['both']((i + 1) / wait); me.p = p0.mix(S[wind], k); me.x = x0 - 2 * me.f * k; me.lift = lerp(l0, up, k); yield
    l = limbs[0]; q = far_(me, P1, l); fx = X if X is not None else f.x - me.f * (f.w - deep) if f else me.x + me.f * 40; go = clamp((fx - me.x) * me.f - q[0], -8, reach_); x0, l0, p0 = me.x, me.lift, me.p; a0 = me.a if turn else 0
    for i in range(T):
        t = (i + 1) / T; k = t ** 1.9; me.x = x0 + me.f * go * (k * .7 + t * .3); me.lift = l0 * (1 - k)
        if turn and i < T - 1: me.a = a0 + turn * k; me.ring = (me.a, RING[min(4, n)], 0); b = spin(me.a, RING[min(4, n)], 0, 0); me.p = p0.mix(b, .5) if i == 0 else b
        else: me.ring = None; me.p = P1 if i == T - 1 else p0.mix(P1, k)
        if i < T - 1: yield
    H = me.head(l); spark(c, me, name, H[0] + 4 * me.f, -H[1], size, ang) if f else 0; react(); c.jolt = max(c.jolt, 1 + n // 2 + me.level // 2); c.dust(me.x + 12 * me.f, me.y, 3 + n, me.f); hop_(c, me, me.x, min(5, n + me.level - 1)); yield
    x0 = me.x; P2 = S[on or pose]; me.a = 20
    for i in range(after): k = EASE['out']((i + 1) / after); me.p = P1.mix(P2, k); me.x = x0 + me.f * push * k; me.tear = .12 * i if after > 6 else me.tear; yield
def halt(c, me, n=11):                    # the load goes on without a blow: it drags him one step, his heel ploughs, he stands
    w = me.f; x0 = me.x; me.ring = None; me.fix = {}; p0 = me.p; s = dict(d=0); l0 = me.lift
    lie(c, lambda k: {(x, y): 'w' if y < 2 or soft(x, y, 3) > .5 else 'u' for x in range(0, max(0, round(s['d']))) for y in range(-1, 4) if soft(x * .8, y * 2 + 9, 4) > (.2 if 0 <= y < 3 else .5) + max(0, k - 22) / 16}, x0 + 10 * w, me.y, 38, w)
    for i in range(6):
        k = EASE['out']((i + 1) / 6); me.x = x0 + w * n * k; me.p = p0.mix(S['brace'], min(1, (i + 1) / 4)); s['d'] = n * k; me.tear = min(.95, (i + 1) / 6.5); me.lift = l0 * (1 - k); me.free_ = FREE * (1 - max(0, i - 2) / 3.2)
        if i % 2 == 0: c.dust(me.x + 14 * w, me.y, 4, w)
        yield
    me.home(); me.lift = 0; me.n = 0; c.jolt = max(c.jolt, me.level); c.thud(me.x + 12 * w, me.y, .5); yield from me.play(Key(S['brace'], 2)); yield from me.settle(6)
def back_(me, x, dir='right'):                       # home, twenty frames at most
    if abs(x - me.x) > 4: keys.stick(1 if x > me.x else -1); yield from me.go(x - me.x, max(2, abs(x - me.x) / 18), turn=False)
    keys.stick()
    if me.dir != dir: me.dir = dir; yield from me.settle(4)
def out_(c, me, f, way, vx=3, up=3.4, spin_=16, wreck=1):      # flung off the ring to the side it was struck
    was = me.dir; me.dir = 'right' if way > 0 else 'left'; fly(c, me, f, vx, up, spin_, die=wreck); me.dir = was
def level_(c, me, f, way=None): out_(c, me, f, way or me.f, 6.4, .9, 8)      # thrown level, a hand over the grass
def whirl(c, me, foes, T, sp=(26, 40), go=0, R=(2, 4), stages=1, leg=1, how='line', each=None, tilt=4, thrown=(4.2, 3.6)):
    """held: the swing goes on, he turns on one leg and goes where the stick says; who stands where a load comes by is struck and flies outward"""
    me.take('nf', 2); x0 = me.x; p0 = me.p; nst = 0; live_ = list(foes)
    for i in range(T):
        t = (i + 1) / T; r = lerp(R[0], R[1], t); R0, R1 = RING[int(r)], RING[min(4, int(r) + 1)]; Q = tuple(lerp(a, b, r - int(r)) for a, b in zip(R0, R1)); me.n = max(1, round(r) - 1); me.cut = .8
        me.a -= lerp(*sp, min(1, t * 1.4)); me.x = x0 + me.f * go * EASE[how](t); me.ring = (me.a, Q, tilt); body = spin(me.a, Q, tilt, leg, -8.5); me.p = p0.mix(body, (i + 1) / 3) if i < 2 else body
        if stages and int(t * stages) > nst: nst = int(t * stages); keys.stage(nst)
        for f in live_[:]:
            for l in 'nf':
                H = me.head(l); d = f.x - me.x
                if f in live_ and not f.hidden and i > 2 and d * (H[0] - me.x) > 0 and abs(H[0] - me.x) > 14 and abs(f.x - H[0]) < f.w + 7:
                    live_.remove(f); f.way = None; w = 1 if d > 0 else -1; f.x = H[0] + w * f.w; put(c, lambda k, w=w: knock('one', me.level, k, .8, 0), H[0] + 3 * w, me.y, -H[1], .3, 14, w); out_(c, me, f, w, *thrown); c.jolt = max(c.jolt, 2 + me.level // 2)
        if i % 4 == 0: c.dust(me.x, me.y, 3, 1 if i % 8 else -1)
        each and each(i, t); yield
    me.a %= 360; me.cut = 1
def leap(c, me, X, high, T, pose='down_', n=3, turns=1, key='heavy', react=None, foe=None, name='fourth', size=1.1, l1=0, limbs='n', each=None, rise=True, after=5, on=None, push=5, deep=2, ang=0, fly_='haul', thud=True):
    """the swing takes him off his feet: the load goes up over him and he after it, turned round under it in the air, head up; it touches at X in pose, the load goes on"""
    tap_(key); f = me.f
    if foe: foe.way = None
    if rise: me.take(limbs, n); p0, x0 = me.p, me.x; W_ = S['draw'].but(sink=-6, near=(-22, -19)); yield from ((setattr(me, 'p', p0.mix(W_, EASE['both']((i + 1) / 6))), setattr(me, 'x', x0 - 3 * f * (i + 1) / 6)) for i in range(6)); me.a = 170
    me.take(limbs, n); R = RING[min(4, n)]; P1 = S[pose]; q = far_(me, P1, limbs[0]); x1 = X - f * (q[0] + (foe.w - deep if foe else 0)); x0, l0, a0, p0 = me.x, me.lift, me.a, me.p; a1 = 384 + 360 * turns; c.dust(x0, me.y, 8, -f); hop_(c, me, me.x, 4)
    for i in range(T):
        t = (i + 1) / T; k = t + .11 * math.sin(math.tau * t); me.x = lerp(x0, x1, t); me.lift = lerp(l0, l1, t) + 4 * high * t * (1 - t); me.a = lerp(a0, a1, k); w = me.a % 360; o = orbit(me.a, R, 0, -13); me.ring = (me.a, R, 0)
        body = S[fly_].but(near=o) if w > 285 or w < 25 else S['over_'].but(near=o, feet=((-10, -4), (4, -8))) if w > 215 else spin(me.a, R, 0, 2); m = clamp((i + 2.6 - T) / 2.6, 0, 1)
        if i >= T - 2: me.ring = None
        me.p = P1 if i == T - 1 else p0.mix(body, .55) if i == 0 else body.mix(P1, m)
        if each: each(i, t)
        if i < T - 1: yield
    me.a = 20; H = me.head(limbs[0]); spark(c, me, name, H[0], -H[1], size, ang) if foe or react else 0; react and react(); c.jolt = max(c.jolt, 3 + me.level); c.thud(H[0], me.y, .7 + .2 * me.level) if thud else 0; yield
    x0 = me.x; P2 = S[on or pose]
    for i in range(after): k = EASE['out']((i + 1) / after); me.p = P1.mix(P2, k); me.x = x0 + f * push * k; yield
