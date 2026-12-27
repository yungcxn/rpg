# rise_play.py: the moves of The Way Up. blow(): an uppercut whose fist meets the foe on the frame it is drawn there; loft(): the foe a storey higher, hung a moment;
# Post: the pillar that stays standing and throws who comes into it; geyser(): the ground's own uppercut, over there. a move is a generator (c, me, ..)
from rise_man import *
import math
def film(c, gen, tail=15, cap=236):                  # cut where the scene is over, calm frames after it
    end = []
    def g():
        yield from gen; end.append(len(c.sc.frames))
        while True: yield
    fr = c.film(g(), n=cap); e = end[0] if end else cap; return fr[:min(cap, e + tail)]
def put(c, fn, x, y, up=0, z=1, n=99, f=1):          # an element by its age; fn gives None or {} when it is over
    t0 = c.t
    def d(sc, t):
        k = t - t0; q = fn(k) if k < n else None
        if q: q = q if f > 0 else {(-a, b): v for (a, b), v in q.items()}; sc.put(Cell(q, True), x() if callable(x) else x, y, lift=up() if callable(up) else up, shadow=False, z=z)
    c.each.append(d)
def lie(c, px, x, y, n=34):                          # a mark in the grass: there for n frames, then it closes px by px
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k < n: sc.flat(Cell(px if k < n - 10 else {p: v for p, v in px.items() if noise2(*p, 3) > (k - n + 10) / 10}), x, y)
    c.each.append(d)
def burst(c, me, f, ang, size=1.0, seed=0): put(c, lambda k: crown(k, me.level, ang, size, seed), f.x, f.y - 1, f.lift + f.high, -.8, 6)
def crumbs(c, me, x, y, up=2, n=5): c.burst('turf', x, y, up, n, 1.5, -90, 120, lift=1.7, shape='leaf', rest=8, glow=False); me.level == 1 and c.burst('dirt', x, y, up, n - 1, 1.3, -90, 140, lift=1.6, shape='chip', rest=8, glow=False)
def gone(c, f, way=1):                               # a foe comes apart: small pieces, away from him, soon gone
    if f.hidden: return
    f.tok = object(); f.grip = None; shatter(c, f, 7, 1.4, dict(e='u', o='w', s='u', i='w'), 1.0, 2, 3, way * 1.2)
def struck(c, me, f, ang=-90, size=1.0, seed=0, flash=True): f.hit(0, 0, 0, 26, size=.6 * size, scrap=False); burst(c, me, f, ang, size, seed); c.burst('steel', f.x, f.y + 1, f.high + f.lift, 3, 1.8, -90, 120, lift=2, shape='shard', rest=4, streak=0, life=16)
def loft(c, f, dx, lift, n=9, turn=200, hang=9, die=0, vx=.4, drop=0):     # up to lift, eased out, turning; hangs, then falls of itself. die: it bursts where it lands
    f.tok = tok = object(); f.grip = True; x, l, a = f.x, f.lift, f.turn
    def g():
        for i in range(n + hang):
            if f.tok is not tok or f.hidden: return
            k = EASE['out'](min(1, (i + 1) / n)); f.x, f.lift, f.turn = x + dx * k + max(0, i - n) * vx * .5, l + (lift - l) * k - max(0, i - n) ** 2 * .035, a + turn * k + max(0, i - n) * (4 if turn > 0 else -4 if turn else 0); f.stunned = 12; yield
        f.grip = None; f.vx, f.vu, f.spin = vx, -.4 - drop, 7 if turn > 0 else -7 if turn else 0
        while f.lift > 0:
            if f.tok is not tok or f.hidden: return
            f.stunned = 12; yield
        if die: c.thud(f.x, f.y, .8); gone(c, f, die); return
        f.turn = f.spin = 0; f.stunned = 14
    c.go(g())
def blow(c, me, name, foes=(), go=0, lift=None, load='load', wait=5, back=-1, ang=-70, to=(6, 14), hold=5, size=1.0, turn=200, hang=9, stop=2, carry=0, seed=0, die=0, limb=None, mid=None, vx=.4, gap=12, up=None):
    """load, one frame on the way, then contact: fist (or limb) and foe meet on that frame. to: how far the foe goes (dx, its new lift). carry: he rises on with it for that many px"""
    f_ = me.f; l0 = me.lift; l1 = l0 if lift is None else lift
    if wait: yield from me.play(Key(me.do(load), wait, back, 'both'))
    p0 = me.p; p = me.do(name); x0 = me.x; me.calm = False; me.smear, me.wide = 'fnNF'[{'far': 0, 'near': 1}.get(limb, 0)] if limb in (None, 'near') else ('N' if limb == 'kneeat' else 'f'), 2.4 if name == 'ride' else 3.4
    me.p = p0.mix(p, .55); me.p.view = mid or me.p.view; me.x = x0 + go * .55 * f_; me.lift = l0 + (l1 - l0) * .5; yield
    me.p = p; me.x = x0 + go * f_; me.lift = l1; me.gear.tipk = 1 if me.want else me.gear.tipk
    m = me.man(); q = m.kneeat[0] if limb == 'kneeat' else m.elbow[1] if limb == 'elbow' else m.handat[1]; x, _, u = me.at(q); a = math.radians(ang)
    for i, f in enumerate(foes if isinstance(foes, (list, tuple)) else [foes]):
        if f.hidden: continue
        if not f.big: f.x = x + (math.cos(a) * gap + i * 9) * f_; f.lift = max(0, u - math.sin(a) * gap - f.high)
        struck(c, me, f, ang if f_ > 0 else 180 - ang, size, seed + i)
        if not f.big: loft(c, f, (to[0] + i * 8) * f_, to[1], turn=turn * f_, hang=hang + i * 3, die=die * f_, vx=vx * f_)
    me.gear.torch = (me.gear.torch[0], 0) if foes else me.gear.torch
    yield
    me.smear = ''; c.stop = max(c.stop, stop if foes else 0)
    yield from me.play(Key(p.but(near=(p.near[0], p.near[1] + 1)), hold, 1, 'out', '', None if not carry else me.lift + carry))
def down(c, me, n=7, go=2, settle=True, land=5):      # he comes down upright, feet first, and stands
    me.want = None; p = me.do('fall'); yield from me.play(Key(p, 4, go * .5, 'out', '', me.lift)); yield from me.play(Key(p, n, go * .5, 'into', '', 0)); crumbs(c, me, me.x - 6 * me.f, me.y, 1, 4); me.c.dust(me.x, me.y, 4, me.f)
    yield from me.play(Key(me.do('land'), 2), Key(me.do('land'), land))
    if settle: yield from me.settle(6)
def step(c, me, x, up, i=0, life=24):                 # what he left in the air and stands on for the next blow: 1 a sod, 2 a tongue of flame, 3 turf on a barb of the bolt
    L = me.level; end = life - 8
    def d(k):
        e = max(0, (k - end) / 8); g = min(1, (k + 1) / 3)
        if L == 1: return sod({}, 0, 2 + e * e * 20, i % 2 * 2, k, i % 2, 1 - e * .5)
        if L == 2: px = {}; [blade(px, a, 5, h * g * (1 - e), w, k, a, l, .5, fat=.2, foot=.6) for a, h, w, l in ((-5, 7, 4, -.5), (5, 7, 4, .5), (0, 9, 5, 0))]; return inkc(px, 'n')
        px = {}; e < 1 and jag(px, [(-7, 9), (1, 5), (-1, 3), (8, -3)], 4.5, root=.6, cut=e); px = ink(px); sod(px, 0, 1 + e * e * 20, i, k, i % 2, 1 - e * .4); return px
    put(c, d, x, me.y - 1, up, -1, life)
class Post:
    """the pillar he leaves: stands for life frames; whoever comes into it is thrown up again, times times"""
    def __init__(s, c, me, x, life=60, h=None, up=5, times=9, to=(20, 12), die=0, aim=None, skip=(), turn=240):
        s.c, s.me, s.x, s.y, s.h, s.up, s.t0, s.end, s.n = c, me, x, me.y, h or (30, 38, 46)[me.level - 1], up, c.t, life, 0; L = me.level; lie(c, print_(L), x, me.y, life + 6); s.wait = {}; s.aim = aim
        put(c, s.draw, x, me.y - .5, up, -1, life + 12); L == 3 and put(c, lambda k: hung(k, s.h, 3, min(1, (k + 1) / 5) if k < life else max(0, 1 - (k - life) / 9)) if k < life + 9 else None, x, me.y - 1, up, -1.2)
        def g():
            [s.wait.__setitem__(f, 999) for f in skip]
            for k in range(life):
                for f in c.foes:
                    s.wait[f] = s.wait.get(f, 0) - 1
                    if f.hidden or s.wait[f] > 0 or k < 3 or abs(f.x - x) > (15 if f.big else 11) or abs(f.y - s.y) > 8 or f.lift > s.h + up - 2: continue
                    s.touch(f, to, die, turn); s.wait[f] = 16; s.n += 1
                    if s.n >= times: s.end = k + 4; return
                yield
        c.go(g())
    def free(s, f): s.wait[f] = 0
    def touch(s, f, to, die, turn):
        c = s.c; way = 1 if to[0] >= 0 else -1
        if f.big: struck(c, s.me, f, -90 - 60 * (1 if f.x < s.x else -1), 1.1); f.vx = 1.2 * (1 if f.x > s.x else -1) * 2; f.stunned = 46; c.jolt = 3; c.stop = 2; return
        f.thrown = getattr(f, 'thrown', 0) + 1; aim = s.aim and (s.aim() if callable(s.aim) else s.aim); way = way if aim is None else 1 if aim >= f.x else -1
        last = die and f.thrown >= die; struck(c, s.me, f, -90 + 25 * way, 1.0, s.n); loft(c, f, to[0] if aim is None else aim - f.x + (26 * way if last else 0), s.h + s.up + to[1], 8 if aim is None else 10, turn * way, 8 if aim is None else 5, way if last else 0, .5 * way if aim is None else 0); c.stop = max(c.stop, 1); crumbs(c, s.me, f.x, s.y, max(4, f.lift), 3)
    def draw(s, k):
        g = min(1, (k + 1) / 3) if k < 3 else 1; e = max(0, (k - s.end) / 11); return pillar(k, s.me.level, s.h * (.35, .75, 1)[min(2, k)], e) if e < 1 else None
def geyser(c, me, x, wait=3, h=None, life=9, to=None, dx=0, die=0, big=0, foes=None, hang=9, turn=190, ang=-90, dy=0, size=1.0, over=8):     # over there the ground strikes: up in 3 frames, stands, goes from below
    L = me.level; H = h or (26, 34, 44)[L - 1]
    def g():
        for i in range(wait):
            if i == wait - 3: lie(c, crack(L, 9, -1), x + 8, me.y + 1 + dy, life + 30)
            yield
        put(c, lambda k: spout(k + 1, L, H, (.4, .8, 1)[min(2, k)], max(0, (k - life) / 9)) if k < life + 9 else None, x, me.y + dy, 0, -.5, 40); crumbs(c, me, x - 10, me.y, 2, 3); crumbs(c, me, x + 10, me.y, 2, 3); c.jolt = max(c.jolt, 2 if H < 30 else 3)
        for k in range(life + 2):
            top = H * (.4, .8, 1)[min(2, k)]
            for f in foes if foes is not None else c.foes:
                if f.hidden or getattr(f, 'by', None) == (g, x) or abs(f.x - x) > (15 if f.big else 12) or abs(f.y - me.y) > 9 or f.lift > top + 5: continue
                f.by = (g, x); f.lift = max(f.lift, top * .6 if not f.big else 0); struck(c, me, f, ang, size, int(x))
                if f.big: f.lean = big * .28; f.vx = big * 1.6; f.stunned = 40
                else: loft(c, f, dx, to or H + over, 8, turn, hang, die, .5 * (1 if dx >= 0 else -1))
                c.stop = max(c.stop, 1)
            yield
    c.go(g())
def fist(c, me, name='down', wait=5, load='high', hold=6, go=3, mark=True):       # his fist goes into the ground, to the wrist
    if wait: yield from me.play(Key(me.do(load), wait, -1, 'both'))
    p0 = me.p; p = me.do(name); me.calm = False; me.smear, me.wide = ('nf' if name == 'grip' else 'f'), 3.4; x0 = me.x; me.p = p0.mix(p, .5); me.x += go * .5 * me.f; yield
    me.p = p; me.x = x0 + go * me.f; mark and lie(c, crack(me.level), me.x + 15 * me.f, me.y, 26); crumbs(c, me, me.x + 19 * me.f, me.y, 1, 4); c.jolt = max(c.jolt, 2); yield
    me.smear = ''; yield from me.play(Key(p, hold))
def walk(f, x, y=None, speed=1.9): f.way = (x, f.y if y is None else y); f.speed = speed
def rest(me, x):                                     # the slip home, then his own stance
    if abs(x - me.x) > 5: me.want = None; yield from me.dash(x - me.x, 8 + int(abs(x - me.x) / 14)); yield from me.settle(5)
