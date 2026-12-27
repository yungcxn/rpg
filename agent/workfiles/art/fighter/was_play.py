# was_play.py: the style in motion. Swift the actor (he on Quick, slips, strikes), Left what he leaves standing (an actor: born, struck, finishes its
# blow, blows off), crabs and the banger that fall for it, contact() the hit as it is seen, breakup() and fallapart() the ends of a foe
import scene
from was_wake import *
from was_air import *
@functools.lru_cache(maxsize=4000)
def left_(level, pose, seed, tear, born, t, hot): return left(level, S[pose], seed=seed, tear=tear, born=born, t=t, hot=hot)
@functools.lru_cache(maxsize=400)
def burst_(*a): return burst(*a[:3], size=a[3], flip=a[4], open=a[5], only=a[6])
S.update(
    jab=S_(lean=.24, near=(-16, -9), far=(20, -2), feet=((-13, 0), (7, 0)), elbow=(0, .3), sink=-10),
    heel=S_(view='left', lean=-.4, near=(-17, -8), far=(-14, -3), feet=((-2, 0), (22, -14)), knee=(0, -.3), front=(1, 0, 0, 1)),
    fly=S_(sink=-12, lean=-.3, near=(-15, -12), far=(-12, -17), feet=((20, -14), (-5, -10)), knee=(-.3, 1), front=(1, 0, 1, 0)),
    drive=S_(sink=-11, lean=.3, near=(-17, -12), far=(-14, -6), feet=((14, -13), (-14, -3)), knee=(1.2, .2), front=(1, 0, 1, 0)),
    cock=S_(sink=-9, lean=-.12, near=(-14, -13), far=(-3, -10), feet=((-10, 0), (3, 0)), elbow=(1, 1)), coil=S_(sink=-9, lean=.12, view='open', near=(-12, -14), far=(9, -7), feet=((-4, 0), (6, 0)), elbow=(1, 1)),
    knee=S_(sink=-12, lean=-.12, near=(-15, -10), far=(-9, -14), feet=((9, -13), (-3, 0)), knee=(1, 0), front=(1, 0, 1, 0)),
    leap=S_(sink=-12, lean=.1, near=(-14, -15), far=(-11, -18), feet=((-6, -6), (5, -9)), knee=(.8, .8)),
    stamp0=S_(sink=-12, lean=-.05, near=(-16, -12), far=(13, -13), feet=((5, -10), (-3, 0)), knee=(1, 0), front=(1, 0, 1, 0)), stamp1=S_(sink=-9, lean=.12, near=(-17, -3), far=(15, -4), feet=((7, 0), (-7, 0))),
    up=S_(sink=-13, lean=-.28, near=(-14, -5), far=(-11, -9), feet=((11, -34), (-3, 0)), knee=(-.3, 0), front=(1, 0, 1, 0)),
    skid=S_(sink=-8, lean=-.2, near=(13, -9), far=(16, -13), feet=((-10, 0), (8, 0)), elbow=(0, 0)),
    elbowed=S_(lean=.3, near=(-9, -8), far=(9, -13), feet=((-12, 0), (8, 0)), elbow=(1, -1.4)))
class Swift(Him):
    """me.slip(x, y, pose, leave) he is gone from here and stands there; me.blow(...) wind up, strike, contact held; me.lefts who he left"""
    def __init__(s, c, x, y, level): s.firm = level == 1; super().__init__(c, x, y, level); s.p = s.rest; s.back, s.long, s.up, s.f_ = 1, 1.0, 0, 0; s.lefts = []; s.shade = level == 3; s.trailed = []; s.wind = 1.0; s.still = 0; s.late = []; s.off = 0; s.left2 = None
    @property
    def rest(s): return S['firm' if s.firm else 'stand']      # firm: he went through them, or he is the honest one: planted, fists low
    @rest.setter
    def rest(s, p): pass
    def rags(s): return Rags(s.level)
    def man(s): return Quick(s.look, s.live(), s.rags(), s.chains if not s.calm and s.level > 1 else None)
    def tick(s):
        was = scene.Man; scene.Man = lambda l, p, g=None, ch=None: Quick(l, p, Bare(l), ch)
        try: super().tick()
        finally: scene.Man = was
        s.still = s.still + 1 if s.calm else 0
    def draw(s, sc):
        s.step(); x0 = s.x; s.x += s.off
        if s.shade and not s.hidden:                 # his shadow is late by four frames, and looks after him
            m = s.man(); q = shade(m.px, m.head if s.calm else None); s.late.append(({(x * s.f, y): v for (x, y), v in q.items()}, s.x, s.y)); s.late = s.late[-5:]; q, x, y = s.late[0]; sc.flat(Cell(q), x, y)
        super().draw(sc); s.x = x0
        if s.left2 and s.c.t - s.left2[0] < 2: _, x, px = s.left2; sc.put(Cell(px, True), x, s.y, lift=s.lift, shadow=False, z=-.6)
    def trace(s): return {(x * s.f, y): 1 for x, y in shade(s.man().px)} if s.level == 3 else None
    def step(s):                                     # too quick even at rest: every 40 frames he stands a step further, and for two frames his late edge is where he was
        if not s.calm and s.off: s.x += s.off; s.off = 0
        if s.calm and s.still % 40 == 26 and s.c.stop <= 0:
            px = s.cell().px; w = 1 if s.off else -1; to = 0 if s.off else 5 * s.f; e = 1 if to < s.off else -1; s.left2 = (s.c.t, s.x + s.off, {(x, y): {1: 's', 2: 'y', 3: 'k'}[s.level] if (x + e, y) not in px else {1: 'W', 2: 'b', 3: 'w'}[s.level] for x, y in px if (x + 2 * e, y) not in px}); s.off = to; s.long = 1.5
    def settle(s, n=6): s.p = s.p.but(roll=0); yield from s.play(Key(s.rest, n, how='both', lift=0)); s.p = s.rest; s.calm = True
    def leave(s, pose=None, lift=None, **k): l = Left(s.c, s, pose or s.pose_name, s.lift if lift is None else lift, **k); s.lefts.append(l); return l
    def slip(s, x, y=None, face=None, leave=None, n=4, land=3, how='out', arc=0):      # gone in n frames, the cloth of his ankles drawn out behind him; face: where he looks when he stands there
        y = s.y if y is None else y; x0, y0, l0 = s.x, s.y, s.lift; L = s.leave(leave) if leave else None; s.calm = False; go = 1 if x > x0 else -1; s.dir = 'right' if go > 0 else 'left'; s.solid = False; s.back = 1; s.c.dust(x0 - 4 * go, y0, 5, -go); wx, wy = x - x0, y - y0; c = s.c; W = Wake(c, s.level, x0, y0, l0, c.t % 7)
        s.p = S['run']; s.smear = 'X'
        for i in range(n): t = EASE[how]((i + 1) / n); s.x, s.y, s.lift = x0 + wx * t, y0 + wy * t + arc * math.sin(math.pi * t), l0 * (1 - t); s.p = S['run'].but(i=i); W.to(s.x, s.y, s.lift, s.trace()); yield
        s.smear = ''; s.dir = face or s.dir; s.back = 1 if (s.f > 0) == (go > 0) else -1; s.solid = True; s.c.dust(x + 5 * go, y, 6, go); s.c.floor(Cell(press(s.level, go)), x, y)
        yield from s.play(Key(S['skid'] if s.back < 0 else s.rest.but(lean=-.1), 1, go=3 * (1 if s.back > 0 else -1)), Key(s.rest, land, how='both')); s.back = 1; return L
    def walk(s, x1, y1=None, speed=1.2, face=None, mark=True, each=None, low=-11):      # quick light steps on the balls of his feet, upright, arms behind; every step pressed in, none left
        s.calm = False; y1 = s.y if y1 is None else y1; d = math.hypot(x1 - s.x, y1 - s.y); n = max(1, round(d / speed)); x0, y0 = s.x, s.y; go = 1 if x1 >= x0 else -1; s.dir = face or ('right' if go > 0 else 'left'); w = go * s.f
        for i in range(n):
            k = (i + 1) / n * d / 15 * math.tau; L = 7; ft = lambda a: (math.cos(a) * L * w - 1, min(0, math.sin(a) * 4)); s.x, s.y = x0 + (x1 - x0) * (i + 1) / n, y0 + (y1 - y0) * (i + 1) / n
            s.p = S_(view='open', hands=('give', 'give'), feet=(ft(k), ft(k + math.pi)), sink=low - (abs(math.sin(k)) > .7), near=(-12 - math.sin(k) * 2.5, -3 + low * .1), far=(12 - math.sin(k) * 2.5, -4), elbow=(.8, -.8), knee=(-.4, -.4), lean=.1 + (low + 11) * .035, i=i // 5)
            if s.firm: s.p = s.p.but(view='right', hands='low', near=(-9 + math.sin(k) * 3, -3), far=(11 - math.sin(k) * 3, -4), elbow=(1, -1), lean=.04, head=(0, -1), feet=(ft(k), ft(k + math.pi)))
            if mark and i % 7 == 3: s.c.dust(s.x - 3 * go, s.y, 2, -go)
            each(i, n) if each else None; yield
        s.p = s.rest; s.calm = True
class Left(Act):
    """a thing now: it stands, is struck (it rocks, the bell on its ankle swings), finishes its blow on finish(), blows off on go()"""
    def __init__(s, c, me, pose, lift=0, x=None, y=None, dir=None, born=0): super().__init__(c, {}, me.x if x is None else x, me.y if y is None else y, dir or me.dir); s.level, s.pose, s.lift, s.t, s.gone, s.hot, s.rock, s.seed, s.lookat, s.dx, s.ring, s.hole, s.awake = me.level, pose, lift, -born, None, 0, 0, len(me.lefts) + 1, None, 0, 0, None, 0; s.solid = False; s.dead = False; c.acts.insert(0, s)
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    def tick(s): super().tick(); s.t += 1; s.rock *= -.78; s.hot -= 1; s.ring -= 1; s.awake -= 1
    def struck(s, way=1): s.rock = 3.4 * way; s.ring = 14; s.c.burst({1: 'dirt', 2: 'ash', 3: 'feather'}[s.level], s.x, s.y, 14 + s.lift, 9, 1.8, 0 if way > 0 else 180, 90, lift=.7, shape='shard', life=16)
    def go(s): s.gone = 0 if s.gone is None else s.gone
    def draw(s, sc):
        if s.dead or s.t < 0: return
        born = min(1, (s.t + 1) / 4); tear = 0
        if s.gone is not None:
            s.gone += 1; tear = s.gone / 9
            if tear > 1: s.dead = True; return
        px = left_(s.level, s.pose, s.seed, round(tear, 2), round(born, 2), s.c.t // 4 % 8, s.hot > 0); sh = round(s.rock)
        if s.rock: H = -30; px = {(x + round(sh * min(1, y / H)), y): v for (x, y), v in px.items()}
        if s.hole: px = {(x, y): v for (x, y), v in px.items() if ((x - 1) / 5.2) ** 2 + ((y + 17) / 4.2) ** 2 + soft(x * 1.4, y * 1.4, 5) * .8 - .4 > min(1, (s.c.t - s.hole[1] + 1) / 3)}      # torn there, and it stays torn
        if s.awake > 0: px = {**{(x + a, y + b): 'W' for x, y in px for a, b in N4 if y < -1}, **px}
        px = {(x * s.f, y): v for (x, y), v in px.items()}
        if s.lift < 2: sc.flat(Cell(BLOB(8)), s.x, s.y)
        else: px = {p: v for p, v in px.items() if s.level != 3 or p[1] < 1}
        sc.put(Cell(px, True), s.x + s.dx, s.y, lift=s.lift, shadow=False, z=-.6)
        if 11 < s.ring: k = 14 - s.ring; sc.put(Cell({(0, 0): 'W', (-1, -1): 's', (1, -1): 'W'} if k < 1 else {(0, 0): 's', (-1, 0): 'W', (1, 0): 's'}, True), s.x - 9 * s.f, s.y + 1, lift=s.lift + 7, shadow=False, z=5)
def bell(k):                                         # it rings after all: the bell swings, two short strokes jump off its mouth
    px = {(i - 3, j - 7): c for j, r in enumerate(('..kkk..', '.ksssk.', '.kWsuk.', 'kWsssuk', 'ksssuuk', 'kkkkkkk', '..kuk..')) for i, c in enumerate(r) if c != '.'}; r = 6 + k % 7
    for sx in (-1, 1):
        for a in (-.5, .25): px.update({(round(sx * (r + i) * math.cos(a)), round(-4 + (r + i) * math.sin(a))): 's' if i else 'W' for i in range(3)}) if k < 11 else None
    return px
class Crab(Foe):
    """a crab that falls for it: goes(to) walks there, bites at what stands there (strike)"""
    def __init__(s, c, x, y, to=None, big=False, speed=1.15, dir=None): super().__init__(c, x, y, big=big, dir=dir or 'left'); s.speed = speed; s.jab = None; s.way = to; s.sunk = 0; s.fooled = False
    def cell(s): q = s.cell_(); return Cell({(x, y + round(s.sunk)): v for (x, y), v in q.px.items() if y + s.sunk <= 1}, q.glow) if s.sunk else q
    def cell_(s):
        if s.jab is None or s.big or s.stunned > 0: return super().cell()
        k = s.c.t - s.jab; j = CRAB('jab'); i = 0 if k < 5 else 1 if k < 8 else 2 if k < 13 else 3
        if k > 16: s.jab = None
        q = j[i]; q = q.flip() if s.f < 0 else q; return Cell({(x + (s.f * 3 if 8 <= k < 13 else 0), y): v for (x, y), v in q.px.items()}, q.glow)
    def bite(s, l): # generator: it draws back, strikes the left one, the bell rings
        s.way = None; s.dir = 'right' if l.x > s.x else 'left'
        if s.big:                                    # the banger puts its whole weight behind the horn, through him, and stays bent there
            for i in range(9): s.lean = -.16 * EASE['both']((i + 1) / 9); yield
            for i in range(3): s.lean = lerp(-.16, .46, (i + 1) / 3); s.x += 1.5 * s.f; yield
            s.c.jolt = 3; s.c.dust(s.x + 14 * s.f, s.y, 7, s.f); s.c.go(s.upright())
        else: s.jab = s.c.t; yield from pause(8)
        if s.stunned <= 0 and not s.hidden: l.struck(s.f)
def upright_(s, wait=16, n=10):
    yield from pause(wait); a = s.lean
    for i in range(n): s.lean = a * (1 - EASE['both']((i + 1) / n)); yield
Crab.upright = upright_
class Bitten(Piece):                                 # a part of a foe: seen all its way down, it blinks out over its last five frames on the grass
    def draw(s, sc):
        if s.lie > s.rest or (s.lie > s.rest - 5 and s.lie % 2): return
        r, s.rest = s.rest, 99; super().draw(sc); s.rest = r
def pause(n):
    for _ in range(n): yield
def fx(c, blow, x, y, up, level, ang=0, flip=False, size=1.0, only=None, n=(.6, 1, 1.06), out=(.3, .6, .9), z=5):      # birth, peak, held, then torn open over three frames; frozen while c.stop holds
    t0 = c.t; steps = [(q, 0) for q in n] + [(n[-1] * 1.04, o) for o in out]
    def d(sc, t):
        k = t - t0
        if 0 <= k < len(steps): sc.put(Cell(burst_(blow, level, ang, round(size * steps[k][0], 2), flip, steps[k][1], only), True), x, y + 3, lift=up + 3, shadow=False, z=z)
    c.each.append(d)
def contact(c, f, vx=0, up=0, spin=0, stop=3, stun=20, push=1, vy=0, jolt=0, then=None):      # the hit as it is seen: white where it stands | its own colours, held, a px with the blow | another px | it goes
    if f.hidden: return
    s = 1 if vx >= 0 else -1; f.hit(0, 0, 0, stun, scrap=False); f.flash = 2; f.way = None; f.vx = f.vy = f.vu = 0; f.jab = None; yield
    f.x += push * s; c.stop = max(c.stop, stop); c.jolt = max(c.jolt, jolt); c.burst('steel', f.x, f.y + 1, f.high + f.lift, 3, 1.8, 0 if s > 0 else 180, 100, lift=1.8, shape='shard', rest=8, streak=0, life=18); yield
    f.x += 2 * push * s; yield
    m = .3 if f.big else 1; f.vx, f.vy = vx * m, vy * m; f.vu = 0 if f.big else up; f.lift += .1 if f.vu else 0; f.spin = 0 if f.big else spin
    if then: yield from then
def breakup(c, f, way=0, up=1.4, n=8, rest=9):       # a small one: it cracks for three frames, then its parts go on the way it had
    if f.hidden: return
    cr = {}; r = random.Random(3)
    for q in range(4):
        x, y, a = 0, -f.high, q * 1.6 + r.random()
        for i in range(9): x += math.cos(a); y += math.sin(a); a += r.uniform(-.6, .6); cr[round(x), round(y)] = 'W' if i < 3 else 'k'
    f.over.append(lambda g: {p: v for p, v in cr.items()}); vx = f.vx; yield from pause(3)
    q = f.cell(); f.hidden = True; c.dust(f.x, f.y, 6, 1 if way >= 0 else -1)
    for px, mx, my in parts(q, n, 4): c.pieces.append(Bitten(px, f.x + mx, f.y + random.uniform(-2, 3), f.lift - my, way * 1.3 + mx * .13 + vx * .3, random.uniform(-.3, .4), up * random.uniform(.5, 1.5), spin=random.choice((-.2, .15, .2)), g=.3 + min(.3, f.lift * .012), rest=8, bounce=.25 if f.lift < 12 else 0))
    c.burst('steel', f.x, f.y, f.high + f.lift, 5, 1.8, lift=1.6, shape='shard', rest=8, streak=0, life=20)
def fallapart(c, f, way=1, slow=9):                  # the banger: cracks run over it, it stands a breath more, comes down lump by lump in front of everything, the horn last
    r = random.Random(7); cr = []; f.way = None; f.stunned = 60
    for q in range(6):
        x, y, a = r.uniform(-3, 3), -17 + r.uniform(-4, 4), q * 1.05 + r.random() * .6
        for i in range(13): x += math.cos(a); y += math.sin(a); a += r.uniform(-.7, .7); cr.append((i, (round(x), round(y))))
    t0 = c.t; f.over.append(lambda g: {p: ('W' if i > (c.t - t0) * 1.5 - 3 else 'k') for i, p in cr if i < (c.t - t0) * 1.5 and p[1] < -1}); f.shake = 1; yield from pause(slow); f.shake = 0
    f.over.clear(); q = f.cell(); f.hidden = True; horn = {p: v for p, v in q.px.items() if p[1] < -18}; body = Cell({p: v for p, v in q.px.items() if p not in horn}); c.jolt = max(c.jolt, 4)
    for j, (px, mx, my) in enumerate(sorted(parts(body, 8, 5), key=lambda p: p[2])): c.pieces.append(Bitten(px, f.x + mx, f.y + 3 + j % 3, -my, mx * .16 + way * random.uniform(.2, .8), random.uniform(0, .3), random.uniform(.4, 1.6), spin=random.choice((-.12, .1, .14)), rest=8, z=7))
    mx = round(sum(x for x, _ in horn) / len(horn)); my = round(sum(y for _, y in horn) / len(horn)); c.pieces.append(Bitten(ink({(x - mx, y - my): v for (x, y), v in horn.items()}), f.x + mx, f.y + 5, -my, way * .6, .1, 1.4, g=.32, spin=.1, rest=9, bounce=.4, z=8)); c.dust(f.x - 6, f.y, 9, -1); c.dust(f.x + 6, f.y, 9, 1); c.burst('steel', f.x, f.y, 14, 8, 2.2, lift=2.2, shape='shard', rest=14, streak=0, life=24)
def strike(me, wind, hit, f, blow='tap', n=(4, 1), go=4, vx=3, up=0, spin=0, limb='f', stop=3, lift=None, ang=0, size=1.0, hold=4, push=1, then=None, second=False, wmove=-2, bup=None, stun=20):
    """he winds up n[0] frames, is at the foe n[1] frames later; the frame he touches it is the frame it is white. second: the blow lands again five frames on, by itself, wider"""
    c = me.c; S_n = S[hit] if isinstance(hit, str) else hit; me.pose_name = hit if isinstance(hit, str) else me.pose_name; sm = limb
    yield from me.play(Key(S[wind], n[0], wmove, how='both', lift=lift), *([Key(S[wind].mix(S_n, .55), n[1], go * .6, how='line', smear=sm)] if n[1] else []))
    s = me.f; c.go(contact(c, f, vx * s, up, spin * s, stop, stun, push, then=None if second else then, jolt=2 if stop > 2 else 0)); bx = f.x - s * (f.w - 3); bu = f.lift + f.high + 3 if bup is None else bup
    fx(c, blow, bx, f.y, bu, me.level, ang, s < 0, size, only=0 if blow == 'twice' else None)
    if second: c.go(again(c, me, f, vx, up, spin, s, then, ang, size))
    yield from me.play(Key(S_n, 1, go * .4, how='line', smear=sm), Key(S_n.but(lean=S_n.lean + .04), hold, 1, how='out'))
def again(c, me, f, vx, up, spin, s, then, ang, size):
    yield from pause(4); fx(c, 'twice', f.x - s * 2, f.y, f.lift + f.high + 3, me.level, ang, s < 0, size, only=1); yield from contact(c, f, vx * s * 1.4, up, spin * s, 4, 24, 2, jolt=4, then=then)
def flown(c, f, n, way, up=1.2): yield from pause(n); yield from breakup(c, f, way, up)
def loose(c, f, n, way, up=1.2): yield from pause(n); yield from breakup(c, f, way, up, n=5)      # as flown, in fewer, larger parts
def until(fn, most=60):
    for _ in range(most):
        if fn(): return
        yield
def lure(c, f, l, dist=21, wait=0):                  # it goes for the one that stands there, strikes it, and has turned its back on him
    f.fooled = False; yield from pause(wait); yield from until(lambda: f.stunned <= 0); side = 1 if f.x > l.x else -1; f.way = lambda: (l.x + side * dist, l.y); yield from until(lambda: abs(f.x - l.x - side * dist) < 3); f.x = l.x + side * dist; f.y = l.y; yield from f.bite(l); f.fooled = True
def grip(c, l, f, n=60):                             # 3: ink out of the grass goes round what struck the shadow, and holds
    t0 = c.t; f.gripped = True
    def d(sc, t):
        k = t - t0
        if k > n or f.hidden or not f.gripped: return
        px = {}; dx = l.x - f.x; s = 1 if dx > 0 else -1; w = min(1, k / 6)
        for q, (y0, y1) in enumerate(((-3, -6), (-17, -12))):
            for i in range(round(abs(dx) * 2 * w) + 1): v = i / 2 / max(1, abs(dx)); x = dx * (1 - v) - s * 0; y = y0 + (y1 - y0) * v + math.sin(v * 7 + q * 2 + t * .3) * 1.3; [px.__setitem__((round(x), round(y) + j), 'k') for j in range(2 if v < .8 else 1)]
        if w >= 1:
            for q in (0, 2): [px.__setitem__((round(math.cos(a / 8) * 9), round(-6 - q * 4 + math.sin(a / 8) * 1.6)), 'k') for a in range(0, 26)]
        sc.put(Cell(px, True), f.x, f.y + 1, lift=f.lift, shadow=False, z=2)
    c.each.append(d)
def hang(f, x, up, n=4):                             # thrown up, it hangs a breath at the top, where he meets it
    x0, l0 = f.x, f.lift; f.vx = f.vu = 0
    for i in range(n): t = (i + 1) / n; f.x, f.lift, f.vu, f.vx = lerp(x0, x, t), lerp(l0, up, t), 0, 0; yield
def bow_out(c, me): [l.go() for l in me.lefts]; me.lefts = []
def new(level, x=48, y=64, seed=5): c = Stage(seed=seed); me = Swift(c, x, y, level); me.pose_name = 'jab'; return c, me
