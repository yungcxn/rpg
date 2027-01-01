# morph_crows.py: change d of the page zombie-morph, They Knew It First: shadows circle round a living man, crows come down on him until nothing of him is seen; they
# burst up and a dead man stands there; his own stay (one, three, five by level). back: they come for him once more, and leave him to the living
from morph_kit import *
from morph_wound import grown, rusted, vars_
import crows
OWN = {1: 1, 2: 3, 3: 5}
SEATS = [(-8, -11), (6, -13), (0, -20), (-10, -5), (9, -7), (-4, -16), (4, -9), (-6, -20), (7, -18), (0, -4), (-12, -14), (11, -2), (-2, -12), (3, -24)]      # where they sit on him, px of his frame
SLUMP = P(sink=2, lean=.18, head=(1, 2), tilt=26, near=(1, -1), far=(3, -2), feet=((-2, 0), (3, 0)))
def ringed(i, n, t, r=26, up=34):                    # none on the other's way: each its own bow, wide or narrow, slow or quick, one way round or the other, higher and lower
    q = [noise2(round(i * 10), k, 21) for k in range(6)]; w = (.11 + .07 * q[0]) * (1 if q[1] > .4 else -1); a = i / n * math.tau + t * w; R = r * (.65 + .8 * q[2]); return 1.35 * R * math.cos(a) + 10 * (q[3] - .5) + 6 * math.sin(a * 2.3 + i), .45 * R * math.sin(a) + 3 * math.sin(a * 1.7), up * (.75 + .6 * q[4]) + 7 * math.sin(a * 1.6 + i)
class Bird(crows.Crow):                              # flies its circle over him until it is called down
    def __init__(s, c, me, i, n): s.me, s.i, s.n, s.mode = me, i, n, 'ring'; s.far_ = 70; s.t0 = 0; super().__init__(c, 1, s.around, False, i); s.still = True; s.beat = i * 2
    def around(s): x, y, u = ringed(s.i, s.n, s.c.t, 26 + s.far_ * .8, 34 + s.far_ * .7); x2 = ringed(s.i, s.n, s.c.t + 1, 26 + s.far_ * .8)[0]; return s.me.x + x, s.me.y + 2 + y, u, 1 if x2 > x else -1
    def down(s, n=9): q = SEATS[s.i % len(SEATS)]; s.still = False; s.to(lambda: (s.me.x + q[0], s.me.y + (1 if s.i % 3 else -1) , -q[1], 1 if q[0] < 0 else -1), n, 6, 0, None, True)
    def away(s, n=12): a = (s.i * 2.4) % math.tau; s.fly = None; s.still = False; p = (s.me.x + 95 * math.cos(a), s.me.y + 26 * math.sin(a), 75 + s.i % 4 * 9, 1); s.to(lambda: p, n, 4, 0, lambda: setattr(s, 'gone', True), True)
    def step(s):
        super().step()
        if not s.fly and s.mode == 'on' and s.c.t % 3 == s.i % 3: s.dip = 1.6                      # each tears at him, none sits still
    def pose(s): return (('bow', 0), ('land', 1), ('mid', 0), ('up', 0))[(s.c.t // 2 + s.i) % 4] if s.mode == 'on' and not s.fly else super().pose()
def rag(c, me, col, n=1):
    for _ in range(n): c.bit(me.x + random.uniform(-8, 9), me.y + 2, random.uniform(5, 20), random.uniform(-1.6, 1.6), 0, random.uniform(.6, 1.9), .09, 22, col, shape='quill' if col[0] == 'n' else 'leaf', rest=10, sway=.4)
def into(c, me):
    N = 14; F = crows.Flock(c); F.all += [Bird(c, me, i, N) for i in range(N)]; B = F.all; m = man()
    heard(c, 'come')
    for i in range(10):                              # their shadows first; he looks up
        for b in B: b.far_ = 70 * (1 - EASE['out']((i + 1) / 10))
        me.pic = m if i < 4 else bend(Cell(man('lift', 0)), -.1).px; yield
    dead = me.zom(P(**{**vars_(SLUMP), 'hide': ('bush',)}))
    heard(c, 'fall')
    for i in range(20):
        i == 9 and heard(c, 'tear')
        if i < N: B[i].mode = 'on'; B[i].down(7)
        hurt_ = man('hurt') if i % 4 < 2 else man('lift', 0); k = max(0, (i - 5) / 13); me.pic = moved(blend(hurt_, dead, min(1, k), [(0, -18)], soft_=9), (i // 2 % 2) * (i > 3), 0); i > 7 and rag(c, me, 'ruuw' if i % 3 else 'nnk'); i in (8, 13) and setattr(c, 'jolt', 1); yield
    heard(c, 'burst!'); me.fetters(); c.jolt = 3; c.burst('nnkk', me.x, me.y + 1, 12, 14, 2.6, lift=1.2, g=.05, life=30, shape='quill', sway=.4, rest=14, drag=.94)      # all of them at once
    for i, b in enumerate(B):
        b.mode = 'fly'
        if i < OWN[me.level]: b.mode = 'ring'; b.i = i * N / OWN[me.level]; b.fly = None; b.still = False; b.to(b.around, 14, 8, 0, lambda b=b: setattr(b, 'still', True), True)
        else: b.away(11 + i % 4)
    for i in range(12): me.pic = grown(me, SLUMP, 0); yield                                          # nothing
    up = P(sink=1, lean=.04, head=(0, 0), tilt=-10, near=(0, -1), far=(3, -2), feet=((-2, 0), (3, 0)))
    heard(c, 'head')
    for i in range(2): me.pic = grown(me, SLUMP.mix(up, (i + 1) / 2), .2 * i); yield
    for i in range(4): me.pic = grown(me, up, .3 + .24 * i); yield
    heard(c, 'rise')
    for i in range(6): me.pic = me.zom(up.mix(me.rest, EASE['both']((i + 1) / 6))); yield
    me.birds_ = [b for b in B if b.mode == 'ring']; me.flock_ = F
def back(c, me):
    B = me.birds_; F = me.flock_; m = man(); me.calm = False; N = 14; low = P(sink=1, lean=.1, head=(1, 1), tilt=16, near=(1, -1), far=(3, -2), hide=('bush',)); dead = me.zom(low)
    new = [Bird(c, me, i, N) for i in range(9)]; F.all += new; rusted(c, me, 18)
    for b in new: a = b.i * 2.4; b.x, b.y, b.up = me.x + 80 * math.cos(a), me.y + 20 * math.sin(a), 70; b.fly = None; b.mode = 'on'; b.down(9 + b.i % 3)
    for i, b in enumerate(B): b.fly = None; b.i = 9 + i; b.mode = 'on'; b.down(9)
    heard(c, 'again')
    for i in range(10): me.pic = grown(me, me.rest.mix(low, min(1, (i + 1) / 6)), 1 - i / 9); yield
    heard(c, 'pull')
    for i in range(7): me.pic = moved(blend(dead, m, (i + 1) / 7, [(0, -4)], soft_=8), i % 2, 0); rag(c, me, 'nnk'); yield
    heard(c, 'leave'); c.jolt = 2; c.burst('nnkk', me.x, me.y + 1, 12, 10, 2.4, lift=1.2, g=.05, life=26, shape='quill', sway=.4, rest=10, drag=.94)
    for b in (*new, *B): b.mode = 'fly'; b.away(10 + b.i % 4)
    for i in range(10): me.pic = man('hurt') if i < 3 else bend(Cell(man('lift', 0)), -.08).px if i < 8 else man(); yield      # he looks after them
SCENES = dict(crows=lambda level: morph(level, into, back)); LEVELS = {}
