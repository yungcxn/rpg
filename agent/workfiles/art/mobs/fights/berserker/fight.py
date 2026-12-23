# fight.py: how he is beaten: hitting only makes him mad; roll through under the axe and he hacks off his own arms, one by one;
# with one left the axe is too heavy for him and pulls him over on his back
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 7); me = c.hero(44, 80); OPP = dict(left='right', right='left', up='down', down='up')
class Ber(Rig):
    def __init__(s, *a): s.have, s.ang, s.mad = set(draw.ALL), 0, 0; super().__init__(*a, None); s.w = 14
f = None
def held(way, pose):
    q = draw.held(way, pose if pose in draw.SHIFT else 'walk1', f.have if f else draw.ALL, f.ang if f else 0)
    return q.recolour({'r': 'o', 'w': 'r', 'i': 's'}) if f and f.mad and c.t % (14 - 3 * f.mad) < 2 else q
Ber.__init__ = lambda s, c_, x, y, d: (setattr(s, 'have', set(draw.ALL)), setattr(s, 'ang', 0), setattr(s, 'mad', 0), Rig.__init__(s, c_, F, x, y, d, held))[-1]
f = Ber(c, 176, 76, 'left'); s = Sign(c, f)
def live():
    while not f.dead:
        if f.mad and c.t % max(1, 7 - 2 * f.mad) == 0: c.rise_('blood', f.x, f.y + 1, 30, 1, 10, .9, 18, shape='flake')
        for n, (x, y) in draw.STUMP[f.way()].items():
            if n not in f.have and c.t % 5 == 0 and not f.turn: w = 1 if x * f.side() > 0 else -1; c.burst('blood', f.x + x * f.side(), f.y + 1, -y, 1, 1.1, 0 if w > 0 else 180, 60, lift=.6, streak=3)
        yield
def smear(a0, a1):                              # what the axe left in the air between two angles
    px = {}; lo, hi = sorted((a0, a1)); n = max(2, round((hi - lo) / 2)); sx, sy = draw.SHOULDER[f.way()]
    for i in range(n + 1):
        u = i / n; u = u if a1 > a0 else 1 - u; a = math.radians(lo + (hi - lo) * i / n - 48)
        for r in range(round(29 - 10 * u), 30): px[round(sx + math.cos(a) * r) * f.side(), round(sy + math.sin(a) * r)] = 'W' if r > 27 else 's' if u > .7 else 'o' if u > .35 else 'r'
    fx(c, [Cell(px, True), Cell({q: v for q, v in px.items() if (q[0] + q[1]) % 2}, True)], f.x, f.y, 0, 2, 4)
def lift_(n, back=-34):
    f.pose = 'wind'; f.aim = -.14
    for i in range(n): f.ang = back * ease((i + 1) / (n * .75)); f.shake = i > n - 5; yield
    f.shake = 0
def drop_(to, n=3, step=0):
    a0 = f.ang; f.pose = 'hit' if to > 0 else 'wind'; f.aim = 0; f.lean = .16; a, b = WAY[f.dir]
    for i in range(n): was = f.ang; f.ang = a0 + (to - a0) * out((i + 1) / n); f.x += a * step / n; f.y += b * step / n; smear(was, f.ang); yield
def back_(n):
    a0 = f.ang
    for i in range(n): f.ang = a0 * (1 - ease((i + 1) / n)); yield
    f.ang = 0; f.pose = 'walk1'
def bite_ground():
    a, b = WAY[f.dir]; x, y = f.x + a * 30 + (12 if b else 0), f.y + 4 + b * 12; c.thud(x, y, 1.6); c.gouge(x, y + 1, 20 if a >= 0 else 160, 16)
def strike(n, step=0, lands=False):             # his plain blow, at you
    yield from lift_(n); yield from drop_(74, 3, step)
    if lands: me.hurt(f, 18); c.stop = 4; c.jolt = 5; c.burst('blood', me.x, me.y, 13, 10, 2.6, 180 if f.dir == 'left' else 0, 90)
    else: bite_ground()
    yield from wait(5); yield from back_(7)
def wait(n):
    for _ in range(n): yield
def hack(part, to, n):                          # you are through before it falls; it finds an arm of his own
    yield from lift_(n, -34 if to > 0 else 30); way = OPP[f.dir]; c.go(me.roll(way, 60 if way in ('left', 'right') else 44)); yield; yield; yield from drop_(to)
    w = f.side(); z = draw.part(f.way(), part).px; f.have.discard(part); x, y = draw.STUMP[f.way()][part]; f.mad = min(3, f.mad + 1); s.step(); d = 1 if x * w > 0 else -1; c.hit(f.x + x * w, f.y + 1, -y, 0 if d > 0 else 180, False, 26, 6); c.jolt = 6; c.flash = 1
    z = {(a * w, b): v for (a, b), v in z.items()}; mx = round(sum(a for a, _ in z) / len(z)); my = round(sum(b for _, b in z) / len(z)); c.pieces.append(Piece({(a - mx, b - my): v for (a, b), v in z.items()}, f.x + mx, f.y + 3, -my, d * 1.25, .1, 3.2, .24, .22, 400, .3))
    for i in range(9): f.lean = .16 * (1 - i / 9) + .05 * math.sin(i * 2); yield
    me.face(f); yield from back_(6); f.pose = 'hurt'; f.shake = 1; yield from wait(6); f.shake = 0; f.pose = 'walk1'; f.face(me)
def cut(foe=f):
    def on(q): q.flash = 2; s.hit(True); s.drop(0); c.hit(q.x + (8 if me.x > q.x else -8), q.y + 1, 18, 0 if me.dir == 'right' else 180, False, 10, 2)
    yield from me.swing(f, reach=60, on=on)
def play():
    c.go(live()); c.go(me.walk(64, 82, 1)); yield from f.walk(122, 78, 1.6); c.go(delay(9, me.roll('left', 34))); yield from strike(13, 10); me.dir = 'right'   # rolled away: he only follows
    c.go(me.walk(68, 82, 1.3)); yield from wait(6); yield from f.walk(106, 80, 1.6)
    for i in range(2): yield from cut(); f.mad = min(2, i + 1); c.burst('blood', f.x, f.y, 28, 6 + 6 * i, 1.8, lift=1.5); c.jolt = 2 + 2 * i; yield from wait(2)      # hitting: he only gets mad
    yield from strike(7, 6, True); me.dir = 'right'; yield from wait(6); me.dir = 'left'; yield from me.run(40, 84, 2.6); me.dir = 'right'; c.go(f.walk(84, 80, 2)); yield from me.stand(12); f.mad = 1
    yield from f.walk(80, 82, 1.6); yield from hack('claw', 74, 13)                                                                        # from the side
    c.go(me.run(150, 82, 2.6)); yield from f.walk(116, 62, 1.8); yield from me.run(118, 98, 2.6); me.dir = 'up'; f.dir = 'down'; yield from wait(3); yield from hack('low', 128, 12)      # from below, up through his legs
    me.dir = 'down'; f.dir = 'up'; yield from strike_up(); c.go(me.run(78, 82, 3)); f.dir = 'left'; yield from f.walk(112, 80, 1.6, turn=False); yield from wait(3); me.dir = 'right'; f.dir = 'left'
    yield from hack('back', -98, 11); yield from fall()
def strike_up():                                # behind him: he turns, shows his back to us, swings up the picture
    c.go(delay(3, me.roll('left', 40))); yield from lift_(8); yield from drop_(74, 3, 4); c.thud(f.x + 20, f.y - 8, 1); yield from wait(4); yield from back_(6)
def fall():                                     # one arm left: the axe goes up, further than he can hold it
    f.mad = 0; x0 = f.x; w = f.side(); f.pose = 'wind'; f.calm = 99
    for i in range(30): u = ease((i + 1) / 26); f.ang = -78 * u; f.aim = f.lean = -.1 * u + .05 * math.sin(i * .8) * u; f.x = x0 - w * 3 * u + math.sin(i * .8); f.shake = i > 20; yield
    f.shake = 0; f.lean = f.aim = 0; c.go(near(f.x, w)); up = s.spot()[1]; s.spot = lambda: (f.x - w * 20 * abs(f.turn) / 90, up + (f.y - 22 - up) * abs(f.turn) / 90)
    yield from f.topple(-w, 12); c.jolt = 8; c.dust(f.x - w * 30, f.y, 9, -w); yield from until(lambda: ready)
    s.smash(); yield from me.swing(act='chop'); x = f.x - w * 22; c.hit(x, f.y + 1, 8, 90, False, 30, 9); c.flash = 2; c.jolt = 8; c.burst('blood', x, f.y + 1, 6, 40, 3, lift=2.8, life=38, streak=7, rest=40); yield
    for i in range(22): c.burst('blood', x, f.y + 1, 6, 2, 1.2 * (1 - i / 26), 270, 60, lift=2.2 * (1 - i / 26), streak=5, rest=30); f.shake = i < 8; yield
    f.shake = 0; c.pool(x, f.y + 5, 19); yield from me.stand(60)
ready = []
def near(x0, w): yield from wait(9); yield from me.run(x0 - w * 30, f.y + 8, 3); me.dir = 'up'; ready.append(1)
def delay(n, g): yield from wait(n); yield from g
c.run(play(), n=520); c.save(__file__); sheet(__file__, F)
