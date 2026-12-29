# w_smoke_play.py: what the clips of The Smoke share: Shade (one self of smoke that moves from pose to pose, grows, is drawn out, goes), leave() his soot,
# land() the burst where a blow of smoke lands, edge() his own outline that he leaves behind when he turns or dashes, ankles() what his rags do at rest
from w_smoke_art import *
from w_smoke import Rags, kneel, foe, shade_, twin
EASE = dict(out=lambda t: 1 - (1 - t) ** 3, both=lambda t: t * t * (3 - 2 * t), **{'in': lambda t: t ** 2.4, 'line': lambda t: t})
P['press'] = P['cross'].but(lean=.7, near=(12, -8), far=(12, -11), feet=((-8, 0), (5, 0)))      # both fists into it
class Shade:
    """x, y its feet, S its size, p its pose, flow how it is drawn out (its own px), thin 0 there to 1 gone, dark; yield from to(n, pose, x=.., S=..): all at once, eased"""
    def __init__(s, c, x, y, S, pose, f=1, look='storm', flow=(-10, -6), thin=1.0, seed=1, back=True, eye=1.0, shadow=True, legs=True, z=None): s.legs = legs; s.c, s.x, s.y, s.S, s.p, s.f, s.look, s.fx, s.fy, s.thin, s.seed, s.eye, s.shadow, s.dark, s.foot, s.shut, s.curl, s.fist = c, x, y, S, G[pose], f, look, *flow, thin, seed, eye, shadow, 0, pose in STRIKE, 0, 1.3, 1.0; (c.back if back else c.front).append(s.draw)
    def draw(s, a, t):
        if s.thin >= .98: return
        if s.shadow and s.thin < .6: shade_(a, s.x, s.y, 13 * s.S)
        ghost(a, s.c.lit, s.x, s.y, s.S, s.p, s.f, t, (s.fx, s.fy), s.seed, s.look, s.dark, s.thin, s.fist, eye=s.eye, shut=1 if (t + s.seed * 17) % 53 < 3 else s.shut, foot=s.foot, curl=s.curl, legs=s.legs)
    def to(s, n, pose=None, how='both', fn=None, **k):
        A = s.p; B = G[pose] if pose else A; v0 = {q: getattr(s, q) for q in k}; s.foot = pose in STRIKE if pose else s.foot
        for i in range(n):
            e = EASE[how]((i + 1) / n); s.p = mixed(A, B, e); [setattr(s, q, v0[q] + (k[q] - v0[q]) * e) for q in k]; fn(i) if fn else None; yield
    def keep(s, n):
        for _ in range(n): yield
    def fist_at(s, n='near'): j = s.p[n][1]; return s.x + j[0] * s.S * s.f, s.y + j[1] * s.S
class Left(Shade):
    """he himself, px for px, in smoke, as he stood in his blow: his cap, his cloth, his size, two eyes; when it strikes it grows out of him (rise())"""
    def __init__(s, c, me, pose, f, look='sky', seed=1, back=True): super().__init__(c, me.x, me.y, .95, pose, f, look, (-6, -4), .5, seed, back=back, eye=1.5); s.px, s.hd, s.up = dict(me.man().px), me.man().head, None
    def rise(s): s.up = s.c.t
    def draw(s, a, t):
        k = 1 if s.up is None else (t - s.up) / 4
        if k > .3: super().draw(a, t) if s.up is not None else None
        if k <= .3 or s.up is None:
            if s.thin >= .98: return
            if s.thin < .6: shade_(a, s.x, s.y, 12)
            husk(a, s.c.lit, s.px, s.x, s.y, s.f, .03 + .9 * s.thin, t, s.seed, (s.fx, s.fy))
            if s.thin < .4 and (t + s.seed * 17) % 53 > 2:
                for d in (0, 3):
                    X, Y = round(s.x + (s.hd[0] + 1 + d) * s.f), round(s.y + s.hd[1] - 1)
                    if 1 <= X < W - 1 and 1 <= Y < H - 1: a[Y - 1:Y + 2, X - 1:X + 2] = Z['n']; a[Y, X] = Z['W']; a[Y - (d == 3), X] = Z['W']
def through(c, me, fs, x1, n=14, y1=None):           # light held in a: he is smoke himself and walks clean through them; they snap at where he was
    x0, y0 = me.x, me.y; y1 = y0 if y1 is None else y1; d = 1 if x1 > x0 else -1; me.dir = 'right' if d > 0 else 'left'; me.hidden = True; me.calm = False; done = set()
    c.lay(lambda a, k: husk(a, c.lit, me.man().px, me.x, me.y, me.f, .10 + .26 * math.sin(math.pi * min(1, (k + 1) / n)), c.t, 5, (-26, -4), .40), n)
    def snap(f):
        s = -d
        for i in range(12): f.stunned = 9; f.dir = 'right' if s > 0 else 'left'; f.lean = .5 * s * math.sin(math.pi * (i % 6 + 1) / 6); f.lift = 3 * math.sin(math.pi * (i % 6) / 6); yield
        f.lean = f.lift = 0
    for i in range(n):
        u = (i + 1) / n; me.x, me.y = lerp(x0, x1, u), lerp(y0, y1, u); q = i // 3 % 6; me.p = P['guard'].but(sink=0, lean=.3, feet=((mane.RUN[q][0], -mane.RUN[q][1]), (mane.RUN[(q + 3) % 6][0], -mane.RUN[(q + 3) % 6][1])))
        for f in fs:
            if f not in done and (me.x - f.x) * d > -12: done.add(f); f.way = None; f.vx = 0; c.scripts.append(snap(f))
        yield
    me.hidden = False
def leave(c, x, y, S, pose, f=1, seed=1, wait=0, n=7, live=70, stay=None, pale=False):      # his soot comes out of the ground where he stood, smoulders; stays, or fades after stay frames
    t0 = c.t + wait; c.back.insert(0, lambda a, t: soot(a, x, y, S, pose, f, seed, k=min(1, (t - t0 + 1) / n), t=t, live=max(.12, 1 - (t - t0) / live), pale=pale, fade=0 if stay is None else max(0, (t - t0 - stay) / 14)) if t >= t0 and (stay is None or t < t0 + stay + 14) else None)
def land(c, x, y, r, ang=0, fan=75, n=5, seed=1, look='sky', life=22, up=.5, back=False): c.lay(lambda a, k: burst(a, c.lit, x, y, r, ang, k / life, fan, n, seed, look, c.t, up, k < 4), life, back=back)
def edge(c, me, life=10, flow=(-14, -4), k0=.12, seed=1, look=None):  # his outline as he is now stays behind and goes
    px, x, y, f = me.man().px, me.x, me.y - me.lift, me.f; c.lay(lambda a, k: husk(a, c.lit, px, x, y, f, k0 + (1 - k0) * k / life, c.t, seed, flow), life, back=True)
def ankles(c, me, level):                            # the rags at rest: 1 a little dust when he shifts, 2 smoke curls off them, 3 it never stops and it is dark
    def g(a, t):
        if level == 1 and t % 40 > 14 or me.hidden: return
        for i in range(level): P_ = (17, 15, 12)[level - 1]; q = ((t + i * 5) % P_) / P_; d = -1 if i % 2 else 1; puff(a, c.lit, me.x + (5 + 6 * q) * d, me.y + 1 - 3 * q, 1.6 + .5 * level, .15 + .75 * q, t, i + level, ('dust', 'sky', 'storm')[level - 1], (4 * d, -3))
    c.back.append(g)
def flutter(c, me, n, up=.8, side=.7, wait=0):       # what blows round him turns: cloth and hide never strain one way for long
    c.lay(lambda a, k: setattr(me, 'gust', (side * math.sin(k * 1.15 + .6), up * (1 + .5 * math.sin(k * .8)))) if k >= wait else None, n + wait)
def after(c, n, fn):                                  # fn() n frames from now
    def g():
        for _ in range(n): yield
        fn()
    c.scripts.append(g())
def blow(c, f, vx=1.0, vy=0, up=0, stun=20, spin=0, stop=0, shake=0):    # a foe is struck: white where it stands, the picture stops after it, only then it flies, so that limb and foe are seen on each other
    f.way = None; f.vx = f.vy = 0; f.hit(0, 0, 0, stun, 0, scrap=False); f.flash = 2; m = .28 if f.big else 1; c.shake(shake) if shake else None
    def fly(): f.vx, f.vy = vx * m, vy * m; f.vu = 0 if f.big else up; f.lift += .1 if f.vu else 0; f.spin = 0 if f.big else spin; c.stop = max(c.stop, stop)
    after(c, 1, fly)
def tip(me, p):                                      # px of him that is furthest ahead in a blow, off the grass: (x, y) round his feet
    return max((v for v in Man(me.look, P[p].but(sink=min(0, P[p].sink))).px if v[1] < -3), key=lambda v: (v[0], v[1]))
def gap(me, f, p, deep=4):                           # how far he goes for limb p to stand deep px in the foe, on its body as it is drawn at that height
    u, v = tip(me, p); y = me.y - me.lift + v - f.y + f.lift; row = [a * me.f for a, b in f.cell().px if abs(b - y) <= 3] or [-6]; return (f.x - me.x) * me.f + min(row) + deep - u
def struck(c, me, f, p, r=6, seed=4, far=0, look='sky'):       # the burst at the limb, small for a tap; far: smoke torn out of the other side of the foe
    u, v = tip(me, p); X, Y = me.x + u * me.f, me.y - me.lift + v; land(c, X - 1 * me.f, Y - 2, r, -90 + 18 * me.f, 75, 5, seed, look, 9 + r // 2)
    if far: land(c, f.x + 7 * me.f, Y - 1, far, -12 if me.f > 0 else 192, 38, 5, seed + 1, look, 14 + far // 2, back=True)
def punch(c, me, fs, p='cross', n=4, r=6, far=0, hold=3, back=2, most=30, **k):      # one blow of his own that touches: drawn back, struck, held on the foe
    f = fs[0]; yield from me.play(Key(P['wind'].but(sink=0), n, -back, how='both')); f.way = None; f.vx = f.vy = 0; me.smear = {'jab': 'f', 'high': 'N', 'stamp': 'N', 'front': 'N'}.get(p, 'n'); yield from me.play(Key(P[p].but(sink=min(0, P[p].sink)), 2, max(-4, min(most, gap(me, f, p)))))
    [blow(c, q, **{**dict(vx=1.5 * me.f, stun=16, stop=2, shake=3), **k}) for q in fs]; struck(c, me, f, p, r, far=far); yield from me.keep(hold); me.smear = ''
def strands(c, me, n, life=16, look='sky', w=1.7):   # the way of his dash: long torn strands a hand over the grass, one behind the other
    q = []
    def g(a, k):
        if k < n: q.append((me.x - 5 * me.f, me.y - me.lift))
        u = max(0, k - n) / life; Q = q[int(len(q) * u * .8):]
        if len(Q) > 2:
            for i, (h, d) in enumerate(((4, 1), (10, 0), (15, 2))): P_ = Q[d:]; len(P_) > 1 and math.dist(P_[0], P_[-1]) > 5 and ribbon(a, c.lit, [(x, y - h - 2 * math.sin(j * .9 + i * 2 + c.t * .2)) for j, (x, y) in enumerate(P_)], .4, w * (1 - u), c.t + i * 7, i + 3, look, (.5 + .5 * u, .1 + .8 * u), (-7 * me.f, -2))
    c.lay(g, n + life, back=True)
def prowl(c, f, at, r=16, sp=.7, turn=.05, ph=0, flat=.35):      # never a post: it circles about a place at(), in and out
    f.speed = sp; f.way = lambda: (at()[0] + math.cos(c.t * turn + ph) * r, at()[1] + math.sin(c.t * turn + ph) * r * flat)
def blind(c, f, n, seed=1):                          # smoke in its eyes: it hangs about its head, it turns its back and gropes
    f.stunned = 9; f.way = None; f.dir = 'left' if f.dir == 'right' else 'right'; hits = f.hits; H_ = (24 if f.big else 13); y0 = f.y
    def g(a, k):
        if f.hidden or f.hits > hits: return
        f.stunned = max(f.stunned, 7 + k // 5 % 2 * 5); f.x += f.f * (.55 if k // 7 % 3 else -.2) * (.6 if f.big else 1); f.y = y0 + 1.5 * math.sin(k * .4)
        for i in range(3): q = ((k + i * 6) % 18) / 18; puff(a, c.lit, f.x - f.f * (7 * q - 3) + (i - 1) * 3, f.y - f.lift - H_ - 8 * q, (6.5 if f.big else 5) * min(1, (k + 3) / 6), .02 + .5 * q, c.t, i + seed, 'sky', (-5 * f.f, -4))
    c.lay(g, n)
def stamps(c, x, y, r=5): [c.lay(lambda a, k, d=d: puff(a, c.lit, x + d * (6 + k * .9), y - k * .25, r * (1 - .3 * k / 14), k / 14, c.t, d + 3, 'dust', (5 * d, -3)), 14, back=True) for d in (-1, 1)]      # the air under a heavy step
def ends(c, f, n=9, power=1.5):                      # it breaks, in a breath of smoke; power 0: it goes up in it whole, no bits
    def go():
        land(c, f.x, f.y - f.lift - 7, 8 if power else 12, -90, 120, 5 if power else 7, 4, 'sky', 18); f.wreck(power, 8) if power else None
        after(c, 0 if power else 3, lambda: setattr(f, 'hidden', True))
    after(c, n, go)
def ouch(c, me, dx, n=5):                            # he takes it: thrown back, on one knee, up again
    me.flash = 3; me.flare = .8; me.gust = (dx / 9, 1); c.shake(6); after(c, 1, lambda: setattr(c, 'stop', 3)); yield from me.play(Key(P['hurt'].but(sink=0), n, dx * me.f, lift=4)); yield from me.play(Key(P['crouch'].but(lean=.3), 4, dx * .3 * me.f, lift=0)); me.flare = 0
