# kindle_man.py: what the Kindled Palm wears and how he stands: sleeves rolled (1), red cloth wound to the elbow, its ends smoulder (2), arms
# charred to the elbow, palms white hot (3). his limbs never burn: fire is only ever between his palms, or where a blow put it
from kindle_load import *
PALM = {1: ('...o ..os .oo. .oo. ooow oouw .uuw ..u.', '...s ..oo .uo. .uo. uuow uoow .uuw ..u.'), 2: ('...o ..os .oo. .oo. ooor oour .uur ..u.', '...s ..oo .uo. .uo. uuor uoor .uur ..u.'), 3: ('...s ..ns .nn. .nn. nnoW nwsW .wnW ..k.', '...s ..nn .nw. .nw. nnoW nwsW .wnW ..k.')}      # the palm looks to the right, fingers up, bent over what they hold
FIST_ = {1: ('.ooo. osooo sooou oouuu .uuw.', '.uuu. uouuu ouuuu uuuuw .uww.'), 2: ('.ooo. osooo sooor oouuu .uuw.', '.uuu. uouuu ouuur uuuuw .uww.'), 3: ('.nnn. nnwns nwnnW wwwns .kkk.', '.nnn. nnwns nwnnW wwwns .kkk.')}
HANDS.setdefault('open', HANDS['palm'])                # the kit's bare puppet must know the word
class Palms(Gear):
    """ball: (x, y) his palms look at, None: they look along their arm. load: which body burns there (None: at rest a pilot flame), ends:
    points for the two cloth ends of level 2 and 3, each a chain from the elbow or None (they hang)"""
    fistless = (True, True)
    def __init__(s, level): s.level, s.t, s.ball, s.load, s.wind, s.ends, s.front = level, 0, None, None, 0, None, False; s.fore = {1: ('oou', 'uuw'), 2: ('rrw', 'rww'), 3: ('nnw', 'nww')}[level]; s.sleeve = ('ybbn', 'bnn')
    def hand(s, at, ang, which, man):
        e = man.elbow[which]; d = math.dist(e, at) or 1; u, v = (at[0] - e[0]) / d, (at[1] - e[1]) / d; q = {}; far = which; L = s.level
        if L == 1: bone(q, (e[0] + v * 2 + u, e[1] - u * 2 + v), (e[0] - v * 2 + u, e[1] + u * 2 + v), 2.4, 2.4, ('Wy', 'yb')[far])                        # the sleeve rolled up
        if L == 2:                                   # cloth bands: gaps across, a sand edge at the wrist, not one smooth red tube
            for k in (.14, .42, .7): bone(q, (e[0] + u * d * k + v * 1.6, e[1] + v * d * k - u * 1.6), (e[0] + u * d * (k + .1) - v * 1.4, e[1] + v * d * (k + .1) + u * 1.4), 1, 1, 'k' if k != .42 else 'w')
            c = (at[0] - u * 2.6, at[1] - v * 2.6); bone(q, (c[0] + v * 1.6, c[1] - u * 1.6), (c[0] - v * 1.6, c[1] + u * 1.6), 1.2, 1.2, 'so'[far])
        if L == 3:                                   # charred: the skin broken by a red line that runs to the palm
            for i in range(1, int(d)): z = (0, 1, 0, -1)[i % 4]; q[round(e[0] + u * i - v * z * .8), round(e[1] + v * i + u * z * .8)] = 'r' if (i + s.t // 5) % 3 else 'o'
        b = s.ball; mode = man.p.hands[which]
        if mode == 'fist': f = stamp(FIST_[L][far], at, ang)
        else: a = math.degrees(math.atan2(b[1] - at[1], b[0] - at[0])) if b else ang; a = round(a / 45) * 45 if mode != 'free' else a; r = PALM[L][far]; f = stamp(' '.join(reversed(r.split())) if a < -20 else r, at, a)
        out = {**{p: c for p, c in q.items()}}; out.update(ink(f)); return {p: c for p, c in out.items()} if q else out
    def cloths(s, man):                              # the loose ends of the winding, singed: they blow back behind his shoulders, never off his lap
        out = {}
        if s.level < 2: return out
        x0, y0 = man.shoulder[0]
        for n, c in enumerate(s.ends or (((-1, 1), (-5, 0), (-9, 3), (-13, 2)), ((-1, 2), (-4, 4), (-7, 5), (-9, 7)))):
            c = [(x0 + x, y0 + y + math.sin(s.t * .3 - i * 1.2 + n) * i * .5) for i, (x, y) in enumerate(c)]; q = {}; lick(q, c, 3.6, 1, .7 if n == 0 else .5, .5, 1, seam=None, tones='rrww' if s.level == 2 else 'nnwk', along=.2); x, y = map(round, c[-1])
            for d, e in ((0, 0), (1, 0), (0, 1)): q[x + d, y + e] = ('s' if d == 0 == e else 'o') if s.level == 2 else 'r'
            out.update(ink(q))
        return out
    def under(s, man): q = s.cloths(man); q.update(ink(move(s.load(s.t), *s.ball))) if s.load and s.ball and man.p.view == 'up' else None; return q
    def cheek(s, man):                               # from behind he looks over his shoulder at what he holds: one cheek, the brow's shade over it, the ear
        x, y = map(round, man.head); return grid('uuo. oooo oooo .oou .uo.', x + 4, y - 2)
    def on(s, man):
        if man.p.view == 'up': return s.cheek(man)
        if s.load is None or not s.ball: return {}
        return ink(move(s.load(s.t), *s.ball))
# where the ball is and where his hands are, a stage (0 the tap or the pilot, 1 to 5): ball middle, near palm (under), far palm (over)
HOLD = {0: ((18, -15), (15, -6), (19, -11)), 1: ((18, -15), (15, -6), (20, -12)), 2: ((17, -16), (15, -7), (12, -25)), 3: ((20, -15), (13, -6), (15, -25)), 4: ((31, -14), (16, -5), (16, -17)), 5: ((26, -16), (15, -6), (16, -24))}
STAND = ((-1, .02, (-5, 5)), (-1, .04, (-5, 5)), (-1, .02, (-6, 5)), (0, -.03, (-8, 5)), (1, -.1, (-9, 9)), (2, -.22, (-8, 13)))      # sink, lean, feet: tall as long as he masters it, braced at 4, thrown back by the heat at 5
# facing us he holds it out to one side at the height of his shoulder, from behind over that shoulder: never before his lap, never behind his hip
SIDE = {0: ((17, -16), (13, -8), (18, -12)), 1: ((17, -16), (13, -8), (19, -13)), 2: ((16, -17), (12, -10), (14, -25)), 3: ((18, -17), (12, -10), (14, -25)), 4: ((27, -17), (13, -8), (16, -18)), 5: ((23, -18), (13, -9), (16, -25))}
OVER = {0: ((17, -19), (13, -11), (18, -13)), 1: ((19, -19), (14, -11), (20, -14)), 2: ((15, -23), (7, -18), (18, -15)), 3: ((17, -23), (7, -18), (18, -13)), 4: ((27, -21), (9, -17), (18, -12)), 5: ((22, -25), (8, -20), (18, -12))}
def place(stage, view='right'): return (HOLD if view == 'right' else SIDE if view == 'down' else OVER)[stage]
def held(stage, view='right', **k):
    b, n, f = place(stage, view); sink, lean, (r, l) = STAND[stage]; turned = view != 'right'
    return Pose(**{**dict(sink=sink, lean=(-.02 - .025 * stage if turned else lean), view=view, near=n, far=f, feet=((r, 0), (l, 0)), hands='open', elbow=(1, -1), front=(1, 1, 1, 1) if view == 'down' else (0, 0, 0, 0) if view == 'up' else None), **k})
def pilot(t, level=1):                               # what is always between them: a flame (1), two that reach for each other (2), the air itself torn white (3)
    if level == 1: return grid(('...r. ..ro. ..o.. .os.. oWs.. .sWr. ..s..', '..r.. ..ro. ...o. .so.. .sWo. .Ws.. ..s..', '..r.. .r... .or.. .os.. rsW.. .Wso. .s...')[t // 4 % 3], -2, -4)
    if level == 2: return grid(('...s... ..sWs.. ..rso.. ...ro.. ..r.... .....r. ...or.. ..osr.. .rsWs.. ..sW...', '...s... ..sWs.. ..osr.. ..or... ....r.. ..r.... ...ro.. ..rso.. ..sWsr. ...Ws..')[t // 5 % 2], -3, -5)
    return grid(('..o.. .oW.. .WW.. oWWo. .WWs. ..o..', '.o... .Wo.. .WWo. .WWs. oWW.. ..o..', '...o. ..Wo. .oWW. .WWo. .sWWo ..o..')[t // 4 % 3], -2, -3)
O = dict(hands='open')
Q = dict(
    tap=Pose(sink=0, lean=.1, near=(-14, -8), far=(18, -12), feet=((-6, 0), (6, 0)), **O), strike=Pose(sink=1, lean=.22, near=(-17, -13), far=(20, -12), feet=((-11, 0), (8, 0)), **O),
    shove=Pose(sink=3, lean=.28, near=(18, -7), far=(18, -16), feet=((-13, 0), (8, 0)), **O), great=Pose(sink=1, lean=-.2, near=(13, -13), far=(13, -21), feet=((-5, 0), (11, 0)), **O),
    # a, Up With It: gathered low before him, up on the open palm, let go at the top, the rain
    low=Pose(sink=2, lean=.16, near=(15, -4), far=(-12, -14), feet=((-8, 0), (7, 0)), elbow=(1, -1), **O), up=Pose(sink=-3, lean=.06, near=(9, -27), far=(-8, -5), feet=((-5, 1), (6, -7)), knee=(-1, -1), front=(0, 1, 1, 0), **O),
    top=Pose(sink=-2, lean=-.05, near=(4, -28), far=(12, -13), feet=((-6, -1), (3, -3)), front=(0, 1, 1, 0), **O), rain=Pose(sink=1, lean=0, view='down', near=(-14, -13), far=(14, -13), feet=((-8, 0), (8, 0)), elbow=(-1, 1), **O),
    # b, Round With It: dropped on the heel, his back to it, the heel through, stood again
    heel=Pose(sink=-1, lean=.14, near=(-17, -16), far=(12, -15), feet=((-12, -7), (3, 0)), knee=(1, -1), elbow=(-1, 1), **O), away=Pose(sink=-1, lean=.24, view='up', near=(-8, -20), far=(14, -14), feet=((-19, -13), (3, -4)), front=(0, 0, 1, 0), **O),
    through=Pose(sink=-1, lean=-.3, view='down', near=(-15, -9), far=(-9, -16), feet=((19, -12), (-3, -5)), front=(1, 0, 1, 0), knee=(-1, -1), **O), stood=Pose(sink=0, lean=.02, near=(-13, -14), far=(14, -15), feet=((-6, 0), (7, 0)), **O),
    # c, Down With It: lifted over him, driven in, held under
    lift=Pose(sink=-2, lean=-.08, near=(-3, -27), far=(8, -27), feet=((-6, 0), (6, 0)), elbow=(-1, 1), front=(0, 0, 1, 0), **O), drive=Pose(sink=4, lean=.04, near=(13, 0), far=(-10, -13), feet=((-9, -1), (7, 0)), head=(1, -1), knee=(-1, -1), elbow=(1, 1), front=(1, 0, 1, 0), **O))
KICK = ((-2, .1, 1, 1), (3, -.12, -1, -2), (2, -.06, 0, -1), (1, -.02, 0, 0))                   # a load arrives: hands in, then thrown apart, trunk back, up on his toes, then he has it again
class Kindler(Him):
    """him in this style. me.take(stage, body) puts a load into his palms at once, me.press(n) starts loading n stages by itself while he does anything,
    me.drop() lets go of it; arms() is what his arms do this frame, me.wait, me.walk, me.slip move him with it. me.view: right, down, up"""
    AT = (0, 6, 14, 24, 36, 50)                      # the button's frames to a stage: a third of the buster's
    QUICK = (0, 5, 11, 20, 30, 42)                   # at 3 a little over a quarter, or five loads do not fit a clip
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level, Palms(level), tone='sor'); s.stage = 0; s.view = 'right'; s.t0 = None; s.birth = -9; s.top = 0; s.f0 = s.f; s.turning = 0; s.over_ = False; s.take(0)
    def rest_(s): return held(0, near=(15, -8), far=(-12, -8), sink=-1, elbow=(1, 1)) if s.level == 3 else held(0)
    def take(s, stage, body=None):
        s.stage = stage; s.gear.load = body or ((lambda t: pilot(t, s.level)) if stage == 0 else s.burning); s.gear.ball = place(stage, s.view)[0] if stage or s.level < 3 or s.view != 'right' else (15, -14); s.rest = held(stage, s.view) if stage or s.view != 'right' else s.rest_(); s.p = s.rest
    def burning(s, t): k = s.c.t - s.birth; return scaled(load(s.stage, t), (.85, .7, .85)[s.turning]) if s.stage > 2 and s.over_ else born(s.stage, k, t, s.gear.wind) if k < 4 else load(s.stage, t, s.gear.wind)
    def press(s, top): s.t0 = s.c.t; s.top = top; keys.press('light', top)
    def drop(s): s.gear.load = None; s.gear.ball = None; s.t0 = None
    def arrive(s, n):
        c = s.c; s.stage = n; s.birth = c.t; s.gear.load = s.burning; keys.stage(n); b = place(n, s.view)[0]; x, y, u = s.at(b)
        c.lit(x, s.y, 12 + 4 * n, 3 + n // 3); c.burst('ember', x, y, u, 2 + n, 1.2 + .25 * n, lift=1.4, life=12)
        if n > 2: c.burst('turf', s.x, s.y, 1, 2 + 2 * n, 1.2 + .2 * n, lift=1 + .15 * n, shape='leaf', rest=18, glow=False); c.dust(s.x - 9 * s.f, s.y, 2 + n, -s.f); c.jolt = max(c.jolt, n - 2)
    def arms(s, view=None):                          # the pose his arms and trunk want this frame, birth and strain in it
        v = view or s.view; n = s.stage; t = s.c.t; k = t - s.birth; h = held(n, v) if n or v != 'right' else s.rest_()
        if not n: return h
        a, l, z, up = KICK[k] if k < 4 and n else (0, 0, 0, 0); g = n / 4; br = math.sin(t * (.25 + .09 * n)) * (.3 + .2 * n)
        if n == 5: br += (t % 2) * 1.2 - .6
        return h.but(near=(h.near[0] + a * g * .5, h.near[1] + a * g + br), far=(h.far[0] + a * g * .3, h.far[1] - a * g + br * .7), lean=h.lean + l * g + (math.sin(t * .35) * .03 if n > 3 else 0), sink=h.sink + z + (up if n > 2 else 0) + (.5 if math.sin(t * .3) > .3 else 0))
    def shape_(s, want, k=.5):                       # he goes over into it, the ball with his hands; turning round he takes it over his chest, three frames
        g = s.gear
        if s.f != s.f0: s.f0 = s.f; s.turning = 3 if g.ball and s.view == 'right' else 0
        if s.turning:
            s.turning -= 1; s.over_ = True; q = 1 - (s.turning + 1) / 4; b = place(s.stage)[0]; x = lerp(-b[0], b[0], q); y = b[1] + (1 - abs(2 * q - 1)) * 8; g.ball = (x, y)
            s.p = want.but(view='down', lean=0, near=(x * .55 - 6, y + 5), far=(x * .55 + 8, y + 4), front=(1, 1, 1, 1), elbow=(1, -1), hands='open'); return
        s.over_ = False; s.p = s.p.mix(want, k)
        if g.ball: b = place(s.stage, s.view)[0] if s.stage or s.view != 'right' or s.level < 3 else (15, -14); w = (math.sin(s.c.t * .5) * .3 * s.stage, math.cos(s.c.t * .37) * .2 * s.stage) if s.stage > 2 else (0, 0); g.ball = (lerp(g.ball[0], b[0] + w[0], k), lerp(g.ball[1], b[1] + w[1], k))
    def wait(s, n):
        s.calm = False
        for _ in range(n): s.shape_(s.arms()); yield
    def till(s, n, hold=5):                          # until stage n stands in his palms, hold frames of it
        s.calm = False
        while s.stage < n or s.c.t - s.birth < hold: s.shape_(s.arms()); yield
    def walk(s, dx, speed=1.3, run=False, turn=True):         # as the kit's go, his arms keep what they carry; the first steps come up to speed
        s.calm = False; x1 = s.x + dx; k = 0; v = 0
        if turn: s.dir = 'right' if dx > 0 else 'left'
        way = 1 if (dx > 0) == (s.f > 0) else -1
        while abs(x1 - s.x) > speed:
            v = min(speed, v + speed * .34); s.x += v if dx > 0 else -v; k += v / (28 if run else 17) * math.tau; L = 10 if run else 6; ft = lambda a: (math.cos(a) * L * way - 1, min(0, math.sin(a) * (6 if run else 3))); h = s.arms()
            s.shape_(h.but(lean=h.lean * .4 + (.24 if run else .06) * way, sink=min(1, h.sink) + (abs(math.sin(k)) > .8)), .5); s.p = s.p.but(feet=(ft(k), ft(k + math.pi)))
            if run and int(k * 2) != int((k - v / 28 * math.tau) * 2): s.c.dust(s.x - 5 * s.f, s.y, 4, -s.f)
            yield
        s.x = x1
    def pace(s, dy, speed=1.4):                      # down or up the field, seen from before or behind, the load beside him
        s.calm = False; s.view = 'down' if dy > 0 else 'up'; y1 = s.y + dy; k = 0
        while abs(y1 - s.y) > speed: s.y += speed if dy > 0 else -speed; k += .55; h = s.arms(); s.shape_(h.but(sink=min(1, h.sink) + (abs(math.sin(k)) > .8), feet=((-5, min(0, math.sin(k) * 4)), (5, min(0, -math.sin(k) * 4))))); yield
        s.y = y1
    def coast(s, out, n, v):                         # let go in the run: his legs run on under the pose of the shot
        for i in range(n): s.x += v * (1 - i / n * .6) * s.f; k = i * .6 + 1; s.p = s.p.mix(out, .7 if i < 4 else .3).but(feet=((math.cos(k) * 10 - 1, min(0, math.sin(k) * 6)), (-math.cos(k) * 10 - 1, min(0, -math.sin(k) * 6)))); yield
    def slip(s, dx, n=8):                            # low and flat over the grass, the load held out before him
        s.calm = False; s.solid = False; back = (dx > 0) != (s.f > 0); x = s.x; s.c.dust(x, s.y, 8, 1 if dx < 0 else -1); s.c.burst('turf', x, s.y, 1, 5, 1.8, 0 if dx < 0 else 180, 60, lift=1, shape='leaf', rest=16, glow=False)
        for i in range(n):
            s.x = x + dx * EASE['out']((i + 1) / n); h = s.arms(); s.shape_(h.but(sink=4, lean=-.28 if back else .3, near=(h.near[0], h.near[1] + 2), far=(h.far[0], h.far[1] + 2), feet=((-13, -1), (8, 0)) if not back else ((-6, 0), (13, -1))), .6); s.smear = ' '
            if i % 2 == 0: s.c.dust(s.x - 6 * (1 if dx > 0 else -1), s.y, 3, -1 if dx > 0 else 1)
            yield
        s.smear = ''; s.solid = True
        yield from s.wait(3)
    def face(s, view='right', dir=None): s.view = view; s.dir = dir or s.dir
    def settle(s, n=7):
        s.view = 'right'; s.stage = 0; s.rest = s.rest_(); s.p = s.p.but(roll=(s.p.roll + 180) % 360 - 180); yield from s.play(Key(s.rest, n, how='both', lift=0)); s.calm = True
        if s.gear.load is None: s.kindle()
    def kindle(s):                                   # the pilot flame comes up again between his palms, small first
        t0 = s.c.t; s.t0 = None; s.stage = 0; s.take(0); s.gear.load = lambda t: scaled(pilot(t, s.level), min(1, .4 + (s.c.t - t0) * .2))
    def tick(s):
        if s.t0 is not None:
            for n in range(1, s.top + 1):
                if s.c.t - s.t0 == (s.AT if s.level < 3 else s.QUICK)[n]: s.arrive(n)
        super().tick(); g = s.gear; g.t = t = s.c.t; c = s.c; w = min(1, abs(s.vx) / 5); g.wind = lerp(g.wind, min(w, .25) if s.stage in (1, 3, 4, 5) else w, .5)
        if g.load is None: return
        x, y, u = s.at(g.ball); n = s.stage          # what comes off: soot flakes (1), coals off the cloth ends (2), white crumbs that rise and black ash that falls (3); the fuller the more
        if s.level == 1 and t % 6 == 0: c.bit(x + random.uniform(-3, 3), y, u + 8, -.15, 0, .55, 0, 26, 'nnyy', shape='chip', sway=.3)
        if s.level == 2 and t % 6 == 0: c.bit(s.x - 13 * s.f, y, 10 + random.uniform(-3, 3), -.5 * s.f, 0, .35, 0, 24, 'ssoorw', shape='shard', sway=.2)
        if s.level == 3 and t % 6 == 0: c.bit(x + random.uniform(-7, 7), y, u + 6, 0, 0, .8, 0, 20, 'WWsso', shape='shard', sway=.2)
        if n > 3 and t % 3 == 0: c.bit(x + random.uniform(-9, 9), y, u + 7, -.2 * s.f, 0, 1, 0, 16, 'soorr', shape='shard', sway=.3)
        if n == 5:                                   # the turf under it bends away and smokes
            if t % 4 == 0: c.burst('turf', x - 6 * s.f, s.y + 1, 1, 2, 1.5, 0 if t % 8 else 180, 50, lift=.7, shape='leaf', rest=12, glow=False)
