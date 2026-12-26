# him_moves.py: his body without a weapon, for game.py: idle, his limp, his fast one, the lurch and how he gets up from it, halt, a blow taken, out of breath; body levels 1 2 3, one picture a frame.
# side: the picked poses (scene.py, himself.py lurch). down and up are drawn here: VIEW holds each pose of the lurch from the front and from behind. what the game does itself: the chains
# (marks wrist, ankle, hand: where they hang from; his own by body level, none while he has the irons), petals, dust, the furrow and the blot (himfx_moves.py), white at a blow. layers low to high: uwake (what the lurch
# tears along), uthorn, the sword of himsteel_moves.py (usteel), him, steel, thorn. the sword is never in his px: its level may be another than his
from game import *
import scene, himself, zombie
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'halt', 'hurt', 'tired')
SWAY = 72                                            # frames of the blackthorn's sway and of eight breaths
WALK, STEP = 20, 12; RUN, LEAP = 28, 9               # px and frames of a round: .83 and 1.55 px a tick
DROP = 24                                            # frames of the lurch till he lies; the rest is land
def F(pitch, near, far, head=(0, 0), sink=0, feet=None, sword=(0, 0, 0), v=''): q = P(pitch=pitch, near=near, far=far, head=head, sink=sink, feet=feet, sword=sword); q.seen = v; return q
VIEW = dict(                                         # near is the hand with the iron: left on the screen from the front, right from behind
    down=dict(back=F(-16, (-8, -5), (8, -6), (0, -1), 2, ((-3, 1), (3, 0)), (0, 0, 4)), one=F(34, None, None, (-1, 0), 2, ((-3, -3), (3, 2)), (0, 0, -8)), two=F(42, None, None, (1, 1), 3, ((-3, 2), (3, -3)), (0, 0, -12)),
        lies=F(68, (-9, 1), (9, 0), (0, 0), 2, ((-3, -7), (3, -8)), (0, 0, -10)), up=F(30, (-9, 0), (9, 0), (0, 0), 4, ((-4, 0), (4, -1))), up2=F(10, None, None, (0, 1), 2, ((-3, 0), (3, 0)))),
    up=dict(back=F(-14, (8, -4), (-8, -5), (0, 1), 2, ((-3, -1), (3, 0)), (0, 0, 4)), one=F(30, (10, -5), (-9, -4), (-1, 0), 1, ((-3, -2), (3, 1)), (0, 0, -8)), two=F(38, (10, -4), (-10, -5), (1, 0), 2, ((-3, 1), (3, -2)), (0, 0, -12)),
        lies=F(62, (11, -14), (-11, -16), (0, 0), 4, ((-4, 3), (4, 2)), (0, 0, -14)), up=F(34, (9, -5), (-9, -6), (0, 2), 4, ((-4, 0), (4, 1))), up2=F(10, None, None, (0, 1), 2, ((-3, 0), (3, 0)))))
for _v, _p in VIEW.items():
    for _q in _p.values(): _q.seen = _v
def faced(p, d):                                     # a pose told from the side, seen from the front (d 1) or behind (-1)
    if p.seen: return p
    q = copy.copy(p); q.seen = 'down' if d > 0 else 'up'; q.pitch = math.degrees(math.atan(p.lean)) * .8 + p.tilt * .25; q.lean = q.tilt = q.fall = 0; q.head = (0, p.head[1] * .5); q.sword = (0, p.sword[1], p.sword[2])
    side = lambda h, m: h and (m * (7 + .15 * abs(h[0])), h[1] + d * h[0] * .35)
    q.near, q.far = side(p.near, -d), side(p.far, d); q.feet = p.feet and tuple((m * 3, y + d * x * .3) for (x, y), m in zip(p.feet, (-1, 1))); return q
class Him(Zombie):
    """our actor for a film: no chains, one clock for breath and thorn, his facing stays, every side pose has its front and back"""
    steel = False; lock = False; still = None; named = None; t0 = 0      # t0: frames his sway is ahead of the film
    def __init__(s, c, x, y, level, f): s._dir = f; super().__init__(c, x, y, level, f, chains=False); s.lock = True; s.wk = 0; s.trail = []; s.flash = 0
    @property
    def dir(s): return s._dir
    @dir.setter
    def dir(s, v): s._dir = s._dir if s.lock else v
    def live(s):
        p = super().live(); t = (s.c.t + s.t0) % SWAY; p.t, p.bloom = (t, 0) if s.still is None else (s.c.t * SWAY / s.still % SWAY, -s.c.t * SWAY / s.still % SWAY); p.i = t // 9 % 8 if s.calm else p.i      # still: a round of that many frames, one sway in it, no flower opens
        return p if s.side_ == 'right' else faced(p, 1 if s.dir == 'down' else -1)
    def play(s, *ks):
        if s.named and s.side_ != 'right': ks = [Key(VIEW[s.side_][s.named.pop(0)] if s.named else k.pose, k.n, k.go, k.how, k.lift, k.side) for k in ks]
        if s.side_ != 'right':
            d = 1 if s.dir == 'down' else -1; s.p = faced(s.p, d); ks = [Key(faced(k.pose, d), k.n, k.go, k.how, k.lift, k.side) for k in ks]
        yield from super().play(*ks)
    def draw(s, sc):                                 # him and his blackthorn; or, for himsteel_moves.py, the sword in his back alone
        s.flash = 0
        if s.hidden: return
        for who, px, z in zip(('uthorn', 'usteel', s, 'steel', 'thorn'), zombie.parts(s.level, s.side_, s.live()), (-2, -1, .5, 1, 2)):
            px = px if s.f > 0 else {(-x, y): c for (x, y), c in px.items()}
            if px and (who in ('usteel', 'steel')) == s.steel: sc.who = who; sc.put(Cell(px, True), s.x, s.y, lift=s.lift, shadow=False, z=z)
        sc.who = s
def make(c, x, y, level, f): return Him(c, x, y, level, f)
def hand_at(me, p):                                  # where the hand is the box hangs from, px of his frame, on his way down too: the one with the iron, from behind the left one
    x, y = me.hand(int(me.side_ == 'up' and p.near is not None and p.near[0] > 0))
    if me.side_ == 'up' and x > 0: x = -x
    if abs(p.fall) > 1: a = math.radians(p.fall); x, y = x * math.cos(a) - (y + 3) * math.sin(a), -3 + x * math.sin(a) + (y + 3) * math.cos(a); q = copy.copy(p); zombie.cell(me.level, me.side_, q); y += q.down_
    return x, y
def marks(me):
    p = me.live(); return {q: (at[0] * me.f, at[1]) for q, at in (('wrist', zombie.ring_at(me.level, me.side_, p)), ('ankle', zombie.ankle_at(me.level, me.side_, p)), ('hand', hand_at(me, p)))}      # at every level: the irons hang there too
def part(r, me): return r.who if r.who in ('uwake', 'uthorn', 'thorn', 'usteel', 'steel') else None if r.who is not me or r.flat else ''
def numbers(me, R, off):
    """for the sword as a weapon, once a blow has driven it out of him (blade.py says what they mean): x y lean turn high dug notch stood sheer"""
    p = me.live(); f = me.side_; s = round(p.sink); g = lambda n: getattr(me, n, 0); high = 7.6 - s
    if f == 'right':
        x, y = -2 + 3.6 * p.lean, -high; lean, turn = p.lean * 22, p.fall
        if abs(p.fall) > 1: a = math.radians(p.fall); x, y = x * math.cos(a) - (y + 3) * math.sin(a), -3 + x * math.sin(a) + (y + 3) * math.cos(a); q = copy.copy(p); zombie.cell(me.level, f, q); y += q.down_
    else:                                            # leant back it stands up before him, on his face it goes into the grass
        x, y, lean = 0, -high + zombie.tipped(3.6, f, p.pitch), max(0, min(p.pitch, 30)) * .25; fell = g('falling'); turn = p.pitch * (1.6 if f == 'down' and fell else 1) if p.pitch < 0 else p.pitch if fell else max(0, p.pitch - 30) * 1.9
    return [] if me.steel else [f"{x + off[0]:.2f} {y + off[1]:.2f} {lean:.2f} {turn + g('bend'):.2f} {high:.2f} {int(g('dug') or turn > 25)} {g('notch'):.2f} {g('stood'):.2f} {g('sheer')}"]
def limp_pose(me, w):                                # w 0..1 of a round: a quick step of the good foot, a long pull of the other
    d = 1 if me.dir == 'down' else -1; L = me.level; c = .38
    if w < c: a = w / c; e = EASE['both'](a); good, bad = lerp(-5, 6, e), lerp(3, -6, a); rise = -1.8 * math.sin(math.pi * a); drop = 0
    else: a = (w - c) / (1 - c); good, bad = 6 - 11 * a, lerp(-6, 3, a); rise = 0; drop = math.sin(math.pi * min(1, a * 1.5))
    late = math.sin((w - .12) * math.tau)
    if me.side_ == 'right': return P(sink=.6 + .7 * drop, lean=.1 + .1 * drop + .02 * L, head=(.6 * (late < -.3), .8 * drop), tilt=5 + 7 * late, near=(-1 - 2 * math.cos(w * math.tau), -1.4 + (.5 if L > 1 else 0)), feet=((bad, 0), (good, rise)), sword=(0, -.5 * drop, 3 * late))
    p = P(sink=.4 + .9 * drop, pitch=7 + 7 * drop, head=(-d * (late > .35) + d * (late < -.6), .7 * drop), feet=((-3, d * bad * .3), (3, d * good * .3 + rise)) if d > 0 else ((-3, d * good * .3 + rise), (3, d * bad * .3)), sword=(0, -.5 * drop, 3 * late)); p.seen = me.dir; return p
def limp(f, level, who=make, hold=lambda me: None, rounds=1, **how):
    """a round is WALK px, the planted foot stays where it stands. hold(me): what a weapon changes in the pose; rounds: how many go by before the one that is kept"""
    d = 1 if f == 'down' else -1; A = 9                       # px he goes while the good foot steps
    def g(me):
        me.calm = False; me.still = STEP; x0, y0 = me.x, me.y
        for i in range(STEP * (rounds + 2) + 1):
            w = i / STEP % 1; go = i // STEP * WALK + (A * w / .38 if w < .38 else A + (WALK - A) * (w - .38) / .62); me.p = limp_pose(me, w)
            if f == 'right': me.x = x0 + go
            else: me.y = y0 + d * go
            hold(me); yield
    return film(who, g, level, f, **{**dict(part=part, marks=marks, num=numbers), **how}, warm=STEP * rounds)[:STEP]
def falls(f, level, who=make, hold=lambda me: None, rounds=1, **how):
    """his fast one: always falling, always caught"""
    d = 1 if f == 'down' else -1
    def g(me):
        me.calm = False; me.still = LEAP; x0, y0 = me.x, me.y
        for i in range(LEAP * (rounds + 2) + 1):
            w = i / LEAP % 1; a = math.sin(w * math.tau); b = math.cos(w * math.tau); go = i / LEAP * RUN
            if f == 'right': me.x = x0 + go; me.p = P(sink=1 + abs(a), lean=.5 + .12 * abs(b), head=(1, 1 + .6 * abs(a)), tilt=14 + 6 * a, near=(-6 + 1.5 * a, -5 + b), far=(-4 - 1.5 * a, -6 - b), feet=((7 * a, -1.8 * max(0, b)), (-7 * a, -1.8 * max(0, -b))), sword=(0, 0, -4 + 5 * b))
            else: me.y = y0 + d * go; me.p = F(27 + 5 * abs(b), *(((8, -6 + a), (-8, -6 - a)) if d < 0 else (None, None)), (round(a), .6 * abs(a)), 1 + abs(a), ((-3, 2.4 * a - 1.8 * max(0, b * d)), (3, -2.4 * a - 1.8 * max(0, -b * d))), (0, 0, -4 + 5 * b), f)
            hold(me); yield
    return film(who, g, level, f, **{**dict(part=part, marks=marks, num=numbers), **how}, warm=LEAP * rounds)[:LEAP]
def wake(me, sc):                                    # himself.wake, from the front and behind too: the rows of it become columns
    t = me.c.t; me.trail = [q for q in me.trail if t - q[1] < 9]; right = me.side_ == 'right'; at = me.x if right else me.y
    if me.wk: me.trail.append((at, t))
    if len(me.trail) < 3: return
    L = me.level; n = abs(me.trail[-1][0] - me.trail[0][0]); age = t - me.trail[-1][1]; px = {}; top = (8, 12, 15)[L - 1]; way = me.f if right else 1 if me.dir == 'down' else -1
    if n < 5: return
    for j in range(-1, top + 1) if right else range(-7, 8):
        v = abs(j / top) if right else abs(j) / 9; l = n * (.25 + .95 * soft((-j if right else j) * 1.7, 3, L)) * (1 - .45 * v ** 2) * (1 if right else .8); cut = age * n / 8 + 3 + (0 if right else 4 * (way > 0))
        for x in range(round(l)):
            q = x / l
            if x < cut or soft(x * .45, (-j if right else j) * 1.5 + 30, 7) < q * .8 + .16 + .2 * v: continue
            c = ('Wyys' if (j < 4 if right else j % 3) else 'syuu')[min(3, int(q * 4))] if L == 1 else ('WWyb' if (j // 2) % 3 else 'soou')[min(3, int(q * 4))] if L == 2 else 'eipk'[min(3, int(q * 3 + soft(x, j, 9) * 1.6))]
            px[(round(-x * way), -j) if right else (j, round(-x * way) - (6 if way > 0 else 0))] = c
    sc.who = 'uwake'; sc.put(Cell(px, True), me.x, me.y - 1, shadow=False, z=-3); sc.who = me
class Faller(Him):
    def draw(s, sc): s.steel or wake(s, sc); super().draw(sc)
def acted(script, f, level, who=None):               # a move that leads into standing: its last frame is the first of idle, the blackthorn's sway too
    who = who or Him; n = film(who, script, level, f, count=True)
    def m(c, x, y, l, f): me = who(c, x, y, l, f); me.t0 = 1 - n; return me
    return film(m, script, level, f, part, marks, num=numbers)
def lurch(me): me.named = ['back', 'one', 'two', 'one', 'lies', 'lies', 'up', 'up2']; yield from himself.lurch(me, 40, lambda: None)
def moves(name, f, level):
    if name == 'idle': return stood(f, level)
    if name == 'walk': return limp(f, level)
    if name == 'run': return falls(f, level)
    if name in ('dash', 'land'):
        fr = acted(lurch, f, level, Faller); a = fr[:DROP]; a[-1].hit = 'lands'; return a if name == 'dash' else fr[DROP:]
    if name == 'halt':                               # his feet stop, he does not: falls ahead over them, catches it, hangs back
        def g(me): me.p = P(sink=1, lean=.55, head=(1, 1), tilt=14, near=(-6, -5), far=(-4, -6), feet=((-6, 0), (6, 0))); me.calm = False; yield from me.play(Key(P(sink=3, lean=.5, head=(1, 2), tilt=18, near=(1, -3), far=(3, -4), feet=((-2, 0), (6, 0))), 3, 5), Key(P(sink=2, lean=-.08, head=(-1, 0), tilt=-4, near=(-2, -2), feet=((-2, 0), (3, 0))), 5, 1, 'both')); yield from me.settle(5)
        return acted(g, f, level)
    if name == 'hurt':
        def g(me): me.struck(-1 if f != 'down' else 1); yield from me.stand(12)
        return acted(g, f, level)
    if name == 'tired': return tired(f, level)
def stood(f, level):                                 # sixteen pictures of 9 ticks at every level, so that steel and body of unlike levels run by one clock
    def g(me): yield from me.stand(SWAY + 1)
    fr = film(make, g, level, f, part, marks, num=numbers); out = []
    for i in range(16): k = fr[int(i * 4.5)]; k.ticks = 9; out.append(k)
    return out
def tired(f, level):                                 # hangs in himself, arms to the ground, the chest goes slowly
    out = []
    def g(me):
        me.calm = False; me.still = 12
        for i in range(12): k = .5 - .5 * math.cos(i / 12 * math.tau); me.p = P(sink=3 - k, lean=.34 - .1 * k, head=(1, 2 - .8 * k), tilt=16 - 3 * k, near=(5, 0), far=(6, -1), feet=((-3, 0), (3, 0)), sword=(0, 0, -4 + 3 * k)) if f == 'right' else F(26 - 8 * k, ((-7, -1), (8, -1))[f == 'up'], ((7, -1), (-8, -1))[f == 'up'], (0, 1 - k), 3 - k, None, (0, 0, -4 + 3 * k), f); yield
        yield
    fr = film(make, g, level, f, part, marks, num=numbers)[:12]; [setattr(k, 'ticks', 6) for k in fr]; return fr
