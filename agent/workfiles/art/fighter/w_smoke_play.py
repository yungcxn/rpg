# w_smoke_play.py: what the clips of The Smoke share: Shade (one self of smoke that moves from pose to pose, grows, is drawn out, goes), leave() his soot,
# land() the burst where a blow of smoke lands, edge() his own outline that he leaves behind when he turns or dashes, ankles() what his rags do at rest
from w_smoke_art import *
from w_smoke import Rags, kneel, foe, shade_, twin
EASE = dict(out=lambda t: 1 - (1 - t) ** 3, both=lambda t: t * t * (3 - 2 * t), **{'in': lambda t: t ** 2.4, 'line': lambda t: t})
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
def blow(c, f, vx=1.0, vy=0, up=0, stun=20, spin=0, stop=0, shake=0):    # a foe is struck: white one frame only, the picture stops after it, so that who was hit is seen
    f.way = None; f.hit(vx, vy, up, stun, spin, scrap=False); f.flash = 2; c.shake(shake) if shake else None; after(c, 1, lambda: setattr(c, 'stop', max(c.stop, stop))) if stop else None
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
def ends(c, f, n=9, power=1.5): after(c, n, lambda: (land(c, f.x, f.y - f.lift - 7, 8, -90, 100, 5, 4, 'sky', 16), f.wreck(power, 8), setattr(f, 'hidden', True)))      # it breaks, in a breath of smoke
def ouch(c, me, dx, n=5):                            # he takes it: thrown back, on one knee, up again
    me.flash = 3; me.flare = .8; me.gust = (dx / 9, 1); c.shake(6); after(c, 1, lambda: setattr(c, 'stop', 3)); yield from me.play(Key(P['hurt'].but(sink=0), n, dx * me.f, lift=4)); yield from me.play(Key(P['crouch'].but(lean=.3), 4, dx * .3 * me.f, lift=0)); me.flare = 0
