# arms_moves.py: Red Arms, The Coal (arms3.py) for game.py. pictures: him alone (trunk, head, collar, the fire in his skull). his arms and legs reach for any place, so the game draws them with
# its pen (limbpx, integ, tentacle, Legs.tick); here they are numbers, a line a limb a frame in arms_<level>.num.txt, px round his feet, height up:
#   arm <j> <root x, height> <heading> <bend> <curl> <length> <side 1 -1> <wave> <drag> <aimed 0..1> <aim x, height> <bow px> <front 1: over him, 0: behind> <smears 1>
#   face <x, y>: an arm over him leaves an ellipse of 7.6 x 8.4 px round it free. fire <j>: the arm that holds it now
#   leg <j> <hip x, y> <foot x, y> <height> <over him 1> <led 1: swung or dragged, not standing: it may be drawn down to his own ground> <near 1: the light tones>
#   ground <y of his own ground> <0..1 how far the ring stands>
# the fire he holds is loose, at the end of arm 1 or 2: mark fire1, fire2, or back1, back2 while that arm is behind him. down and up blows are drawn new in the manner of the picked right ones
from game import *
import arms as base, arms3 as A3
from arms import COIL, REACH, TALL, FIST, WIDE, STAND, LOOK, integ, lash
from arms3 import Coal3, Held3, CALM, RING, LEGS, RISE
WALK, RUN, RINGED, DASH = 2.2, 4.0, 1.6, 56          # px a frame of two ticks: 1.1 and 2.0 a tick as the pirate and the vampire, .8 in the ring; the dodge in px to all four sides
ROUND = 10; LIFE = 30; IDLE = 90                      # frames: a round of his legs, of what lives on him (three rounds of the legs), of his sway at rest
STEP = {1: (0, .5, .6, .1), 2: (0, .4, .8, .6, .2), 3: (0, .5, .57, .07, .43, .93)}      # where in the round each leg is
HIT = {1: 34, 2: 42, 3: 50}                          # px ahead of his feet where a blow ends
STAGES = 3; NAMES = ('idle', 'walk', 'run', 'halt', 'dash', 'land', 'hurt', 'hurt_end', 'tired', 'light1', 'light1_end', 'light2', 'light2_end', 'twin', 'twin_end', 'heavy',
    'feed_in', *(f'feed{k + 1}' for k in range(STAGES)), 'burst', 'held_in', 'held', 'held_out')
TAU = math.tau; way = lambda me: dict(right=(me.f, 0), left=(-1, 0), down=(0, 1), up=(0, -1))[me.dir]
def swath_(a, l, t, bare=False):                     # the kit's smear, but on the way out only: home it was a fan of bare lines, where the picked fights have the fire's own tail (comet);
    if getattr(a, 'home', False): return {}          # and its ghosts begin a third of their way out: torn from the root on they were single px under his body
    H = a.H; M = [(p, q) for p, q in zip(H, H[1:]) if q[1] and t - q[2] <= 2]; px = {}
    if not M: return px
    age = t - M[-1][1][2]; bare = bare or age > 0      # the ghosts stand only while the arm flies; when it holds, the tail at its end is gone in two frames
    P_ = [([(lerp(u[0], v[0], .45), lerp(u[1], v[1], .45)) for u, v in zip(p[0], q[0])], i * 2) for i, (p, q) in enumerate(reversed(M[-2:]))] + [(p[0], i * 2 + 1) for i, (p, q) in enumerate(reversed(M[-1:]))]
    for pts, k in () if bare else sorted(P_, key=lambda q: -q[1]):
        i0 = min(6, 3 + k); w = base.LOOK[l]['w'][0] * (.62, .46, .32)[min(2, k)]; c = base.GHOST[l][min(2, k)]; way = curve([(x, -y) for x, y in pts[i0:]]); N = len(way)
        for i, (x, y) in enumerate(way):
            h = lerp(w, .8, i / N) / 2; g = i / N
            for v in range(-2, 3):
                if g > .3 and abs(v) <= h + .3 and soft(x, y + v, 5 + k) > .55 - g * 1.1: px[round(x), round(y + v)] = c
    E_ = curve([(M[0][0][0][9][0], -M[0][0][0][9][1])] + [(q[0][9][0], -q[0][9][1]) for _, q in M]) if len(M) > 1 else base.line_(M[0][0][0][9], M[0][1][0][9]); E_ = E_[-round((18, 22, 25)[l - 1] * (1, .55, .25)[age]):]; N = len(E_); T = base.TAIL[l]; st = {}
    for i, (x, y) in enumerate(E_):
        g = (N - i) / N; h = (1 - g) ** .6 * (1.1 + .35 * l)
        for u in range(-2, 3):
            for v in range(-2, 3):
                if math.hypot(u, v) <= h and (g < .5 or soft(x + u, y + v, 3) > g - .35): st[round(x) + u, round(y) + v] = T[min(len(T) - 1, int((g + math.hypot(u, v) * .1) * len(T)))]
    return {**px, **base.edged(st, 'w' if l < 3 else 'n')}
base.swath = swath_
class Rig_(base.Rig):
    """his arms, their sway a round of its own: beat = (frames of a round, slow turns, wave turns in it, how far the slow ones go); no fire drawn, no scraps"""
    beat = (IDLE, 1, 2, 1); away = False            # away: he strikes up the picture, the arm is behind him all the way
    def pts(s, a):
        me = s.me; t = s.c.t - me.t_; n, slow, fast, k = s.beat; u, wv = t * TAU * slow / n, t * TAU * fast / n; side = me.side_ == 'right'; x, y, h, b, c = STAND[s.l][a.j]; o = a.ov or {}; f = me.f if side else (-1 if a.j % 2 else 1); w = me.p; low = round(w.sink)
        want = [o.get('h', h), o.get('bend', b + 6 * k * math.sin(u + a.j * 2)), o.get('curl', c + (46 if c > 0 else -46) * k * math.sin(u + a.j * 1.7)), o.get('L', 1) * s.K['L'] * a.vis, f]
        a.q = want if a.q is None else [p + (q - p) * (.3 if a.ov else .2) for p, q in zip(a.q, want)]; h, b, c, L = a.q[:4]
        up = me.lift + me.hover; F_ = integ(0, 0, h, b, c, max(.1, L), 24, wv + a.j * 1.3); a.slid = lerp(getattr(a, 'slid', 0), 10 if me.deep and me.dir == 'down' and a.j == 2 == me.set.j else 0, .4); rx, ry = me.x + f * (x + (y + 7) * -w.lean) + a.slid, -y - low + up; v = me.vx if side else 0; a.dr = getattr(a, 'dr', 0) * .7 + max(-14, min(14, -v * 2.6)) * .3
        a.num = [rx, ry, h, b, c, max(.1, L), f, wv + a.j * 1.3, a.dr, a.k if a.at else 0, 0, 0, 0]
        P_ = [(rx + f * p + a.dr * (i / 9) ** 1.4, ry + q) for i, (p, q) in enumerate(F_)]
        if a.k > .01 and a.at:
            e = a.at() if callable(a.at) else a.at; a.e = e if a.e is None or a.tight else (lerp(a.e[0], e[0], .75), lerp(a.e[1], e[1], .75)); d = math.dist(a.e, (rx, ry)) or 1; far = s.K['far'] * 1.15; ex, ey = a.e if d < far else (rx + (a.e[0] - rx) * far / d, ry + (a.e[1] - ry) * far / d); ux, uy = -(ey - ry) / d, (ex - rx) / d
            if uy < 0: ux, uy = -ux, -uy
            sl = max(a.bow * d, math.sqrt(max(0, (s.K['L'] * .8) ** 2 - d * d)) * .55) if a.bow >= 0 else a.bow * d
            a.num[10:13] = ex, ey, sl * math.dist((ex, ey), (rx, ry)) / d
            for i in range(10): g = i / 9; q = math.sin(g * math.pi) * sl + math.sin(g * 6.3 + 2 * (wv + a.j * 1.3)) * 1.2 * math.sin(g * math.pi); q = (rx + (ex - rx) * g + ux * q, ry + (ey - ry) * g + uy * q); P_[i] = lerp(P_[i][0], q[0], a.k), lerp(P_[i][1], q[1], a.k)
        else: a.e = None
        return [(p, q if a.k > .01 and a.num[11] < -3 else max(-3 if a.front else 0, q)) for p, q in P_]      # aimed under his own ground: a blow toward the view goes down the picture
    def aim(s, j, at, bow=.2, rate=.62): super().aim(j, at, bow, rate); s.T[j % s.n].home = False
    def tick(s):
        if s.away: s.T[s.me.set.j].front = False
        super().tick()
    def draw(s, sc):
        hot = [a.hot for a in s.T]
        for a in s.T: a.hot = 0
        s.flecks.clear(); super().draw(sc); [setattr(a, 'hot', h) for a, h in zip(s.T, hot)]
    def bowed(s, sc, t): pass
class Legs_(A3.Legs):
    """his legs in a round: gait = (px a frame, share of the round a foot stands, frames of the round, how high it goes); else they step as picked"""
    gait = None
    def tick(s):
        if not s.gait: return super().tick()
        me = s.me; v, stand, n, high = s.gait; s.x, s.y = me.x, me.y; t = s.c.t - me.t_; dx, dy = way(me); go = v * n * stand
        for a in s.A:
            hx, hy = s.home(a); u = (t / n + (a.j / len(s.A) * 2 if s.ring else STEP[s.l][a.j])) % 1; q = .5 - u / stand if u < stand else EASE['both']((u - stand) / (1 - stand)) - .5; a.up = 0 if u < stand else high * math.sin((u - stand) / (1 - stand) * math.pi); a.x, a.y, a.step = hx + dx * go * q, hy + dy * go * q, 0
    def draw(s, sc):
        me = s.me
        if me.hidden or not me.legs_on: return
        for a in sorted(s.A, key=lambda a: a.y):
            sc.put(Cell(s.px(a), True), me.x, me.y, shadow=False, z=(.62 if a.y >= me.y else .3) if me.side_ != 'up' else .3)
class Coal_(Coal3):
    def on(s, n=4):                                  # Coal.on, but only arm 1 and 2 ever hold it: both ends meet low before him, on the side he looks to
        me, R = s.me, s.R; a, b = s.j, 3 - s.j; dx, dy = way(me); low = lambda q, h: (lambda: (me.x + 17 * dx + (q if dy else 1.5 + q * .75), h - 6 * dy)); R.aim(a, low(-2, 15), .35, .6); R.aim(b, low(2, 13), -.4, .6); R.T[a].home = R.T[b].home = True; R.T[a].front = R.T[b].front = me.dir != 'up'
        yield from me.play(Key(COIL.mix(me.rest, .3), n, how='both')); s.j = b; s.show(); yield; R.free(a, b, rate=.25); yield from me.play(Key(COIL.mix(me.rest, .7), 2, how='both'))
class Him_(A3.Tall):
    deep = False; t_ = 0; pace = 1
    def __init__(s, *a, **k): super().__init__(*a, **k); s.legs.__class__ = Legs_
    def draw(s, sc): f, s.flash = s.flash, 0; super().draw(sc); s.flash = f
    def tick(s): s.t0 = s.c.t - (s.c.t - s.t_) * s.pace; super().tick()
def make(c, x, y, level, f): me = Him_(c, x, y, 'skirt', level, f); Rig_(me).still = True; me.set = Coal_(me); return me
def part(r, me):
    return '' if r.who is me and not r.flat and r.z < 2.9 else None      # over 2.9: the fire knocked out of his skull, the game's embers
def marks(me):
    R, L = me.rig, me.legs; out = {('fire' if R.T[j].front else 'back') + str(j): ((R.T[j].H[-1][0][9][0] - me.x), -R.T[j].H[-1][0][9][1]) for j in (1, 2)}
    if me.level == 2 and me.calm: q = R.T[0].H[-1][0][9]; out['thing'] = q[0] - me.x, -q[1]
    if L.ring: out.update({('u' if RING[me.level][a.j][1] < 0 else 'p') + str(a.j): (a.x - me.x, a.y - me.y - a.up) for a in L.A})
    return {k: (round(x), round(y)) for k, (x, y) in out.items()}
PEN = {}                                             # (level, move, facing) -> px of limbs and smears a frame
def limb_px(recs): return [r for r in recs if isinstance(r.who, (Rig_, Legs_)) and not r.flat]
def hip(me, a): return (a.ox * .36 * me.f if not me.legs.ring else (a.x - me.x) * .12) + me.f * 2 * me.p.lean, -8.5 + me.p.sink - me.lift - me.hover
def numbers(me, recs, aside):
    R, L, (ox, oy) = me.rig, me.legs, aside; n1 = lambda *v: ' '.join(f'{q:.1f}'.replace('-0.0', '0.0') for q in v); out = []
    for a in R.T:
        x, y, *q, k, ex, ey, bow = a.num
        if a.vis > .15: out.append(f'arm {a.j} {n1(x - me.x + ox, y - oy, *q[:5])} {q[5] % TAU:.2f} {q[6]:.1f} {k:.2f} {n1(*((ex - me.x + ox, ey - oy) if k > .01 else (0, 0)))} {bow:.1f} {int(a.front)} {int(a.H[-1][1] and not a.home and not R.clean)}')
    if me.legs_on: out += [f'leg {a.j} {hip(me, a)[0] + ox:.2f} {n1(hip(me, a)[1] + oy, a.x - me.x + ox, a.y - me.y + oy, a.up)} {int(a.y >= me.y and me.side_ != "up")} {int(bool(a.put))} {int(a.y >= me.y)}' for a in L.A]
    out.append(f'ground {n1(oy)} {L.ring or 0:.2f}'); out.append(f'face {n1(me.f * (1 + 13 * me.p.lean + me.p.head[0]) + ox, -20 + me.p.sink + me.p.head[1] - me.lift - me.hover + oy)}'); out += [f'fire {a.j}' for a in R.T if a.hot]
    return out + [f'px {sum(len(r.px) for r in limb_px(recs))}']
def bits(px):                                        # what hangs loose of him, few px and no fire: the ends of the hidden skirt
    left = set(px); out = []
    while left:
        todo = [left.pop()]; c = set(todo)
        while todo:
            x, y = todo.pop(); near_ = {(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)} & left; left -= near_; c |= near_; todo += near_
        if len(c) < 9 and not {px[q] for q in c} & set('sorW'): out += c
    return out
def rolled(script, level, f, warm=0, **k):
    fr = film(make, script, level, f, part, marks, warm, num=numbers, **k)
    for k_ in fr: b = bits(k_.L.get('', {})); k_.L = {n: {q: c for q, c in px.items() if n or q not in b} for n, px in k_.L.items()} if b else k_.L
    return fr
def rest(me, n=IDLE): me.p = me.rest; me.calm = True; yield from wait(n)
def ready(me):                                        # as he stands on the first frame of idle: the sway has run a round before it
    me.t_ = me.c.t + IDLE; yield from rest(me)
@functools.lru_cache(maxsize=None)
def told(script, level, f): return film(make, script, level, f, count=True)
def acted(script, level, f, tail=0, **k):            # from the first frame of idle; the sway of the whole deed closes in whole turns, so that its end is that first frame again
    n = told(script, level, f) + tail
    def s(me): yield from ready(me); me.rig.beat = (n, 0, max(1, round(n / 34)), 1); me.pace = LIFE * max(1, round(n / LIFE)) / n; yield from script(me); yield from rest(me, tail)
    return rolled(s, level, f, IDLE, **k)
def gait(level, f, run, n, warm=60, ring=False):
    v = RUN if run else WALK; dx, dy = dict(right=(1, 0), down=(0, 1), up=(0, -1))[f]
    def s(me): yield from paced(me, v, run, warm + n)
    return rolled(s, level, f, warm, go=False)
def paced(me, v, run, n):
    me.calm = False; me.legs.gait = (v, ((.6, .4) if me.side_ == 'right' else (.5, .3))[run], ROUND, 7 if run else 6); me.rig.beat = (LIFE, 1, 1 + run, .33); dx, dy = way(me); me.t_ = me.c.t if not getattr(me, 'paced_', 0) else me.t_; me.paced_ = 1
    for i in range(n): w = (me.c.t - me.t_) * TAU / ROUND; me.p = P(sink=1 + .8 * math.sin(w), lean=.2 if run else .08, hang=dict(collar=dict(turn=10, wave=1))); me.x += dx * v; me.y += dy * v; yield
def after_gait(level, f, run, k, n, how):            # out of frame k of the round: the feet that are not home yet step there one after the other
    def s(me): yield from paced(me, RUN if run else WALK, run, 60 + k); me.legs.gait = None; me.rig.beat = (IDLE, 0, 0, 1); me.t_ = me.c.t; me.pace = 0; yield from how(me); yield from rest(me, n)
    return rolled(s, level, f, 60 + k)
def stop(me): yield from me.play(Key(P(sink=3, lean=-.16, head=(-1, 1), tilt=-6, hang=dict(collar=dict(turn=-12))), 3, 7, 'out'), Key(P(sink=3.5, lean=-.1, head=(0, 1), tilt=-3), 3, 3), Key(me.rest, 5, 0, 'both'))
# ---- the blows
def spot(me, ahead=1, r=None, high=9):               # a place r px ahead of his feet, high px over the ground, as an arm takes it
    r = r or HIT[me.level]; dx, dy = way(me); return lambda: (me.x + dx * r * ahead + (3 if dy else 0), high - dy * r * ahead)
def blow(me, j, up):                                 # Coal.light without its foe: the arm that holds the fire lashes, then hands it on. down: each arm goes out at its own side round his legs, never across them
    me.deep = me.dir == 'down'; R = me.rig; s = me.set; s.j = j; s.show(); R.away = me.dir == 'up'
    yield from lash(me, j, spot(me), None, wind=6, hold=3, go=4, bow=-.3 if me.deep else .7 if up else -.3 if me.dir == 'up' else -.2, windp=TALL if up else COIL, back=dict(h=100, bend=20, curl=60, L=1.2) if up else dict(h=196, bend=-40, curl=-200, L=.95), pose=FIST if up else REACH)
    yield from s.on(); me.deep = R.away = False
def light1(me): yield from blow(me, 1, False)
def light2(me): yield from blow(me, 2, True)
def home(n): return lambda me: rest(me, n)
def both(me):                                        # Coal.twin: to both sides at once
    R = me.rig; s = me.set; a, b = 1, 2; me.deep = me.dir in ('down', 'up'); fwd = me.dir != 'up'; two = [(a, 1, dict(h=100, bend=30, curl=80, L=.9)), (b, -1, dict(h=80, bend=-30, curl=-80, L=.9))]
    for j, _, back in two: R.coil(j, **back); R.T[j].front = True
    yield from me.play(Key(TALL, 7, how='both'))
    for j, w, _ in two: R.aim(j, spot(me, w), -.3 if (me.dir == 'down') == (w > 0) and me.deep else .3, .75); R.T[j].front = me.dir == 'right' or (w > 0) == fwd
    yield from me.play(Key(WIDE, 2, how='snap'), Key(WIDE, 6)); R.free(a, b); s.j = 1; me.deep = False; yield from s.on()
def throw(me):                                       # Coal.throw without what flies
    me.deep = me.dir == 'down'; R = me.rig; dx, dy = way(me); R.coil(1, h=140, bend=40, curl=80, L=1.25); R.T[1].front = False; yield from me.play(Key(TALL, 7, -3, 'both')); R.aim(1, (me.x + dx * 27 + 3 * abs(dy), 22 - dy * 22), .3, .8); R.T[1].front = me.dir != 'up'; yield from me.play(Key(REACH, 2, 5, 'snap')); R.T[1].hot = 0; yield from me.play(Key(REACH, 5)); R.free(); me.deep = False; me.set.show(); yield from me.settle(6)
def lifted(me):                                      # feed: all his ends go up under the one fire
    H = (36, 42, 47)[me.level - 1]; R = me.rig; [setattr(a, 'hot', 0) for a in R.T]
    for j in range(R.n): g = (j + .5) / R.n * 2 - 1; R.aim(j, lambda g=g: (me.x + g * 11, H - 1 + 2 * abs(g)), -.3 if g > 0 else .3, .35); R.T[j].front = False; R.T[j].home = True
    yield from me.play(Key(WIDE.mix(TALL, .5), 8, how='both')); me.calm = False
def feeding(k):
    def s(me):
        yield from lifted(me); me.t_ = me.c.t; me.rig.beat = (20, 0, .5, 1); yield from me.play(Key(WIDE.mix(TALL, .5 + .25 * k), 12, how='both')); me.calm = False
        for i in range(40): me.p = WIDE.mix(TALL, .5 + .25 * k + (.05 + .03 * k) * math.sin(i * TAU / 10)); yield
    return s
def burst(me):
    l = me.level; R = me.rig; yield from lifted(me); yield from me.play(Key(WIDE.mix(TALL, 1), 8, how='both')); me.cut_ = True; R.whirl(0, (30, 38, 44)[l - 1], 14, .4, 360 / R.n); [a.H.clear() for a in R.T]
    yield from me.play(Key(P(sink=4, near=(-10, -10), far=(13, -10), hang=dict(collar=dict(turn=26))), 2, how='snap'), Key(WIDE, 10))
    if l == 2: R.whirl(90, 40, 12, .4, 360 / R.n); yield from me.play(Key(WIDE, 6))
    R.whirl(); R.free(rate=.16); yield from me.play(Key(WIDE, 4)); yield from me.settle(6)
def dash(me): dx, dy = way(me); yield from me.set.vault(DASH * dx, DASH * dy)
def planted(me): h = Held3(me.set); me.set.j = 1; me.h_ = h; yield from h.down(); me.legs.ring = .2
def ringed(me, n):
    L = me.legs
    for a in L.A: a.hot = 3
    for q in range(n): L.ring = lerp(L.ring, 1, .3) if q < n - 1 else 1; me.p = me.p.mix(CALM, .2); me.p.sink = 1.5 + .8 * math.sin(q * .2); yield
def held_in(me): yield from planted(me); yield from ringed(me, 14)
def hedge(walk):
    def s(me):
        yield from held_in(me); L = me.legs; L.ring = 1; me.t_ = me.c.t; me.rig.beat = (LIFE, 1, 1, 1); v = RINGED if walk else 0; dx, dy = way(me); L.gait = (v, .6, 12, 6 if walk else 0)
        for i in range(120): me.p = P(**{**vars(CALM), 'sink': 1.5 + .8 * math.sin(i * TAU / LIFE)}); me.x += v * dx; me.y += v * dy; yield
    return s
def held_out(me): yield from held_in(me); yield from me.h_.up()
def slump(me):                                       # tired: the legs give, all arms lie out on the turf, his head hangs; the flanks go
    R = me.rig; me.low = True; me.rig.beat = (LIFE, 0, 1, 1)
    for a in R.T: x = STAND[me.level][a.j]; fore = x[2] < 90; R.coil(a.j, h=(28 if fore else 152) + 7 * (a.j % 3), bend=-60 if fore else 60, curl=(-60 if fore else 60) * (1 - .7 * (a.j % 2)), L=.8)
    for i in range(30 + LIFE): b = math.sin(i * TAU / LIFE); me.p = P(sink=4.5 + b, lean=.12, head=(1.4, 2 + .5 * b), tilt=9 + 2 * b, hang=dict(collar=dict(turn=14 + 4 * b))); me.calm = False; yield
def landed(me): me.lift = 0; me.p = P(sink=6, head=(0, 2)); me.low = True; yield from me.play(Key(P(sink=6.5, head=(1, 2), hang=dict(collar=dict(turn=20))), 3)); me.low = False; yield from me.play(Key(me.rest, 6, how='both'))
DARK = {2: (13, 4), 3: (17, 5)}                       # frames the fire in his skull is out after a blow: the kit's, ours. it stands again when the blow's own 14 frames are over
def struck(me):
    me.flash = 1; g = me.struck(-1, 14); i = 0
    for _ in g:
        yield; i += 1
        if me.level > 1 and i == DARK[me.level][1]: me.nu.hurt = DARK[me.level][0] - 1
CUT = dict(light1=(light1, 0, 18), light1_end=(light1, 18, None), light2=(light1, light2, 18, 36), light2_end=(light1, light2, 36, None), twin=(both, 0, 22), twin_end=(both, 22, None), hurt=(struck, 0, 14), hurt_end=(struck, 14, None))
LANDS = dict(light1=8, light2=8, twin=9, heavy=9, burst=1, dash=3)      # the frame a blow lands, the fire leaves his hand, stands on the turf
TAIL = 14
@functools.lru_cache(maxsize=None)
def chain(gs, level, f):
    def s(me):
        for g in gs: yield from g(me)
    return acted(s, level, f, TAIL)
def moves(name, f, level):
    fr = made(name, f, level)
    if name in LANDS and fr: fr[LANDS[name]].hit = name
    return fr
def every(fr, n): out = fr[::n]; [setattr(k, 'ticks', 2 * n) for k in out]; return out
def made(name, f, level):
    if name == 'idle':
        def s(me): yield from ready(me); yield from rest(me, IDLE)
        return rolled(s, level, f, IDLE)
    if name in ('walk', 'run'): return gait(level, f, name == 'run', LIFE)
    if name[:4] == 'halt': return after_gait(level, f, True, 1, 10, stop)
    if name in CUT:
        if name.startswith('twin') and level < 3: return []
        *gs, a, b = CUT[name]; return [copy.copy(k) for k in chain(tuple(gs), level, f)[a:b]]
    if name[:4] == 'feed' and name != 'feed_in': return rolled(feeding(int(name[4:]) - 1), level, f, 40)[:20]
    if name == 'feed_in': return acted(lifted, level, f)
    if name == 'burst': return acted(burst, level, f, TAIL)[16:]
    if name == 'held_in': return acted(held_in, level, f)
    if name == 'held': return rolled(hedge(False), level, f, told(held_in, level, f) + 60)[:LIFE]
    if name == 'held_out': n = told(held_in, level, f); return acted(held_out, level, f, TAIL)[n:]
    if name == 'tired': return rolled(slump, level, f, 30)
    return acted(dict(dash=dash, land=landed, heavy=throw)[name], level, f, TAIL if name != 'land' else 6)
def loose(k, i, level):                              # for look: what the game lays, the fire he holds and the posts'
    import armsfx_moves as fx
    out = {}; him = shown(k)      # without the limbs: those are the pen's
    for n, (x, y) in k.marks.items():
        h = (10 if n[-1] == '1' else 0) if n[0] in 'fb' else 8 + 2 * level if n[0] in 'pu' else 0
        if h and not (n[0] in 'fb' and 'p3' in k.marks): out.update({(a + x, b + y): c for (a, b), c in fx.fire(h, i % 12).items() if n[0] not in 'bu' or (a + x, b + y) not in him})
    return out
