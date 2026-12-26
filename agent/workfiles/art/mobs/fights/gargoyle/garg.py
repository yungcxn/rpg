# garg.py: the gargoyle as an act of the films: flesh while he moves, chalk where he sits; chalk climbs him and bursts off him
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw, random
from draw import held, chalk
RAMP |= dict(chalk='WWWyy', water='WWyyb', wet='yybb', flint='ybbnn')
ARC = dict(r=(1, -17, -96, 34, (22, 25, 28)), d=(4, -17, -70, 92, (17, 20, 23)), u=(8, -19, 10, -128, (19, 22, 25)))
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
class Garg(Rig):
    def __init__(s, c, x, y, dir, lv=2):
        s.lv, s.wings, s.head, s.gape, s.screw, s.high, s.stone, s.glint = lv, 'lr', None, False, 0, 14, 0, 0; s.cap = 99; s.air = None
        super().__init__(c, draw.load(lv), x, y, dir, lambda way, pose: held(way, pose, s.lv, s.wings)); s.high = 14; s.w = 16; s.per = 7
    def raw(s):
        h = s.head
        if h in ('l', 'r') and s.dir == 'left': h = 'r' if h == 'l' else 'l'                    # the whole cell is mirrored after
        return held(s.way(), s.pose, s.lv, s.wings, h, s.gape, s.screw)
    def cell(s):
        q = s.raw(); e = q.eyes; q = breathe(q, s.c.t, s.calm) if s.pose == 'walk1' and not s.stone and not s.turn else q
        if s.stone: q = chalk(q, s.stone)
        k = s.lean if s.dir in ('left', 'right') else 0; q = bend(q, k) if abs(k) > .02 else q; q = q.flip() if s.dir == 'left' else q
        return ground_(rot(q, s.turn)) if s.turn else q
    def draw(s, sc):
        super().draw(sc)
        if s.hidden or s.dead or s.turn or s.flash > 0 or s.stone > 26: return
        w = -1 if s.dir == 'left' else 1; e = {(x * w, y): 'W' for x, y in s.raw().eyes}
        if sc.night and e: sc.put(Cell(e, True), s.x, s.y, lift=s.lift, shadow=False, z=.5)
    def chips(s, n=10, power=1.6, tone='chalk'):
        for _ in range(n): u = random.randint(3, 28); s.c.burst(tone, s.x + random.randint(-15, 15), s.y + 1, u, 1, power, random.choice((0, 180)), 60, lift=1, shape='chip', rest=26, glow=False)
    def set_(s, n=8, to=60):                    # the chalk climbs him
        for i in range(n): s.stone = max(1, round(to * ease((i + 1) / n))); (s.chips(1, .8) if i % 2 else 0); yield
        s.c.jolt = max(s.c.jolt, 1)
    def shed(s, shake=5):                       # and bursts off
        s.shake = 1; yield from wait(shake); s.shake = 0; s.stone = 0; s.chips(16, 2.2); s.c.dust(s.x - 8, s.y, 6, -1); s.c.dust(s.x + 8, s.y, 6, 1)
    def tramp(s, x, y, speed=1.1, turn=True):
        n = 0
        for _ in s.walk(x, y, speed, turn):
            n += 1; s.lift = (0, 0, 1, 2, 1, 0, 0)[n % 7]
            if n % 14 == 7: s.c.dust(s.x + 8, s.y, 5); s.c.jolt = max(s.c.jolt, 1)
            elif n % 14 == 0: s.c.dust(s.x - 8, s.y, 5, -1)
            yield
        s.lift = 0
    def smear(s):                               # three claws, three lines, the middle one longest
        ox, oy, a0, a1, rr = ARC[s.way()]; w = -1 if s.dir == 'left' else 1; rows = []
        for k in (0, 1, 2):
            px = {}
            for j, r in enumerate(rr):
                lo = a0 + (a1 - a0) * (.12 * abs(j - 1) + .3 * k); m = 60
                for i in range(m + 1):
                    u = i / m; a = math.radians(lo + (a1 - lo) * u); p = (round(ox + math.cos(a) * r) * w, round(oy + math.sin(a) * r * .9))
                    if k == 2 and (p[0] + p[1]) % 2: continue
                    px[p] = 'W' if u > .55 - .2 * k else 'y'
                    if u > .5: px[p[0], p[1] + 1] = 'W' if u > .8 else 'y'
            rows.append(Cell(ink(px) if k < 2 else px, True))
        fx(s.c, rows, 0, 0, s.lift, 2, 4, follow=s)
    def rake(s, n=15, step=8, on=None, reach=30, turn=True):    # the hook goes up, hangs, tears down; flint on stones: sparks
        s.aim = -.12; yield from s.pose_for('wind', n, shake=5); s.aim = 0; s.lean = .16; a, b = WAY[s.dir]; s.smear(); yield from s.lunge('hit', 3, a * step, b * step)
        x, y = s.x + a * 24 + (0 if a else 4), s.y + b * (14 if b > 0 else 18) + 1; s.c.burst('spark', x, y, 2, 12, 2.6, dict(right=0, left=180, down=90, up=270)[s.dir], 120, lift=1.3); s.c.thud(x, y, .9)
        for j in (-4, 0, 4): s.c.gouge(x + (0 if a else j), y + (j * .6 if a else 0), 0 if a else 90, 12 if j else 16)
        if on: on()
        for i in range(10): s.lean = .16 * (1 - i / 10); yield
        s.pose = 'walk1'
    def clink(s, me):                           # a cut on the crust
        s.flash = 1; s.sign.hit(True); s.sign.drop(s.sign.k); x = s.x + (10 if me.x > s.x else -10) if abs(me.x - s.x) > 8 else s.x; clang(s.c, x, s.y + 1, 14, 0 if me.x > s.x else 180, 2); s.chips(4, 1.2)
def bled(c, me, f, way, push=16, harm=1): me.hurt(f, push, harm=harm); c.stop = 4; c.jolt = 6; c.burst('blood', me.x, me.y, 12, 10, 2.6, way, 100, lift=1.5)
