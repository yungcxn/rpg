# shard_moves.py: Shard, It Learns: the Shoal himself (shard.py, metal_scale.py, body_scale.py) for game.py. layers: body is him, never with a thing in his hand; shape what the hand holds on this frame
# (cut where he covers it); the loose scales of level 3 are the pen's (rule swim), drawn while he holds nothing in reserve (else his schools swim there). carried (idle walk run dodge hurt) no shape lies in the sheet: the game hangs shardshape's hold_<kind> on the mark hand, turned to nothing, its angle a facing is fixed (REST_).
# the pen (shardpen_moves.py: rules, constants, test data) draws all that swims: schools, motes, smear, trail, stream. numbers a frame in shard_<level>.num.txt, px round his feet, y down:
#   shape <hand x y> <angle> <length px> <hot 0 1> <vis 0..1>        px <what the pen draws on this frame, none twice, none under him> <the same as rows of one letter>
#   swim <x y> <lean> <sink> <drag> <away> <hand x y> <head x y>, level 3: his own place and pose, the inputs of the rule swim
# the scenes show the right side only. down and up are new: a pose told from the side is turned to where he looks (faced), the blade sweeps in over his outer side and ends ahead (turned_)
from game import *
import scene, alien, shard, metal_scale as ms, body_scale as bs
import functools, random, copy
from shard import SHAPES, G, out_
LIFE = 48; WARM = 72; GAIT_ = dict(walk=(2.2, 48, 25 / 26.4), run=(4.0, 40, 38 / 40)); TAIL = 4      # frames of a round, px a frame, his step stretched so that the round closes
_faced_rest = {}
HAND_ = {(2, 'down'): (-15, -8)}; REST_ = {(2, 'down'): 225}      # new: at level 2 he is as broad as his mane: seen from the front his hand is out past it and what it holds leans away from him
rest_ = lambda level, d: REST_.get((level, d), 248 if d == 'down' else -68)
# one clock for all, frame 0 of every move on its 0: his light and breath go round in 48 frames, the light on a held thing in 60 (it went 57.5), his schools in 120 (115), so all in 240. his mane and tail sway by it too
START = 144; ms.LOOP[0] = 120; _plates, _tail, _mane, _tail_up, _ruff_up, _light = ms.plates, bs.tail, bs.mane, bs.tail_up, bs.ruff_up, bs.LIGHT; SWAY = math.tau / 24; sway_t = lambda w: bs.STATE['t'] * SWAY / w
ms.plates = lambda M, t, hot=False, light=(46, 46 / 60 * (1 + 1e-9)): _plates(M, t, hot, light); bs.LIGHT = lambda i, t: _light(i, bs.STATE['t'])
bs.tail = lambda level, p, d, t: _tail(level, p, d, sway_t(.32)); bs.mane = lambda level, p, up, d, t: _mane(level, p, up, d, sway_t(.3))
bs.tail_up = lambda level, p, st, t, sway: _tail_up(level, p, st, sway_t(.27), sway); bs.ruff_up = lambda level, up, t, fold=0: _ruff_up(level, up, sway_t(.3), fold)
_tongue, _draw = ms.tongue, ms.draw; DEEP = 84      # DEEP / 2 is ten rows of the smear: its pattern stays
def tongue(level, at, ang, tg, t, big=1.0, *a, **k):      # with nothing learnt his blade ends in a few loose scales: they too are back where they were after 60 frames
    L, F = ms.way(level, at, ang, tg, big, 0)
    if ms.ST['hot'] or ms.ST['small'] or ms.ST['name'] not in ms.HOMES or L <= 12: return _tongue(level, at, ang, tg, t, big, *a, **k)
    fish, ms.fish = ms.fish, lambda *a: None
    try: px = _tongue(level, at, ang, tg, t, big, *a, **k)
    finally: ms.fish = fish
    F = ms.slim(F, (.9, .72, .5)[level - 1]); m = 2 + 2 * level; t %= 60; w = t * math.tau / 60
    for i in range(m): q = (i / m + t / 60) % 1; k_ = .46 + .4 * q; x, y, (u, v), p, s = F(k_); o = max(1.6, (p + s) * .62) * (1 - .5 * q) * math.sin(i * 2.4 + w); fish(px, x - v * o, y + u * o, math.degrees(math.atan2(v, u)) + 16 * math.cos(i * 2.4 + w), 4.4 if q < .7 else 3.2, i * 1.3 + w)
    return ink(px)
def draw(s, sc, t):                                  # the smear is cut at his feet's ground; seen from the front the blade strikes down the picture, past them: there it is whole
    me = getattr(s.c, 'me', None)
    if not me or me.side_ != 'down': return _draw(s, sc, t)
    for m in s.motes: m.draw(sc)
    way, motes = s.way, s.motes; s.way, s.motes = [(q[0], q[1] - DEEP, *q[2:]) for q in way], []
    try: _draw(s, type('Low', (), dict(put=lambda _, c, x, y, z=0, **k: sc.put(c, x, y + DEEP, z=z - DEEP, **k)))(), t)
    finally: s.way, s.motes = way, motes
ms.tongue, ms.draw = tongue, draw
class Him_(shard.Cast):
    back = after = None                              # back (frames he holds the end of a blow, share a frame he then goes home by): else what he holds would spin back within the last 4 frames
    deedk = 0.0; deed = ending = False; kind_ = None; calls = False; callk = 0.0; rise = .34; struck_ = None      # calls: he holds it up; callk how far his arm is up, for the front and behind (new)
    def side(s): return s.side_ == 'right'
    def tick(s):
        s.callk = min(1.0, s.callk + .2) if s.calls else max(0.0, s.callk - .15); s.after = 0 if s.smearing else s.after + 1 if s.after is not None else None; home = s.back and s.after is not None and s.after > s.back[0]; s.deedk = max(0.0, s.deedk - s.back[1]) if home else max(0.0, s.deedk - .25) if s.ending or not s.deed else min(1.0, s.deedk + s.rise); a, s.ang = s.ang, s.turned_()
        super().tick(); s.ang = a
    def turned_(s):                                  # ahead is down or up the picture: what comes from over his head comes in over his outer side
        if s.side(): return s.ang
        a = 90 - s.ang if s.dir == 'down' else -90 - s.ang; a = lerp(a, 254 if s.dir == 'down' else -74, EASE['both'](s.callk)); return lerp(rest_(s.level, s.dir), a, s.deedk)
    def live(s):
        p = super().live()
        if s.side(): return p
        p = copy.copy(p); d = 1 if s.dir == 'down' else -1; k = s.deedk; near, far = p.near, p.far; r = _faced_rest[s.level, s.dir]
        if k > 0 and near:
            m = -1 if d > 0 else 1; at = lambda h, m: (m * max(5, 13 - abs(h[0]) * .35), h[1] + d * h[0] * .55 + (4 if d < 0 else 2)); q = at(near, m); p.near = tuple(lerp(u, v, k) for u, v in zip(r.near, q))
            if far: q = at(far, -m); p.far = tuple(lerp(u, v, k) for u, v in zip(bs.FAR_UP[s.level] if d < 0 else (11, -8), q))
            if s.callk: w = EASE['both'](s.callk); y = bs.SH[s.dir][s.level][0][1]; p.near = lerp(p.near[0], m * 17, w), lerp(p.near[1], y - 6, w)
        elif not s.gaiting: p.near = r.near; p.far = r.far
        if not s.gaiting: p.head = p.head[0] * .3, p.head[1] + d * (max(0, p.head[0]) * .5 + p.lean * 3 * (d > 0)); p.feet = p.feet and tuple((x_ * 3, min(0, y) + d * x * .22) for (x, y), x_ in zip(p.feet, (-1, 1))); p.tilt *= .4
        if d > 0 and s.lift > 0 and s.p.feet: w = min(1, s.lift / 7); p.head = 0, p.head[1] + 3 * w; p.near, p.far = ((q[0], lerp(q[1], y, w)) for q, y in ((p.near, -3), (p.far, -4))); p.feet = tuple((m * lerp(3, 6, w), -7 * w) for m in (-1, 1)); p.sink = 1.5
        if d > 0: p.sink += p.lean * 4 * (not s.gaiting); p.lean = 0
        if s.struck_ is not None and 0 <= s.c.t - s.struck_ < 12:      # struck, seen from the front or behind (new): his arms fly out, his head goes under between them, then he has himself again
            n = s.c.t - s.struck_; w = min(1, (n + 1) / 2) * (1 - EASE['both'](max(0, n - 3) / 9)); m = -d; y = bs.SH[s.dir][s.level][0][1]; out = lambda q, m: q and (lerp(q[0], m * 19, w), lerp(q[1], y + 2, w)); p.near = out(p.near, m); p.far = out(p.far or (-m * 11, -8), -m); p.head = p.head[0] + 2 * w, p.head[1] + 3 * w; p.sink += 2.5 * w; p.tilt += 7 * w
        return p
    gaiting = False; ran = None                      # ran: the tick his run's round began on: 40 frames hold his whole round of 48, else the light jumps in it
    def play(s, *ks):
        if not s.side(): ks = [k if k.how in EASE else (lambda q: (setattr(q, 'how', 'into'), q)[1])(copy.copy(k)) for k in ks]
        yield from super().play(*ks)
    def settle(s, n=6): s.ending = True; yield from super().settle(n)
    def go(s, *a, **k): s.gaiting = True; yield from super().go(*a, **k); s.gaiting = False
    def cell(s):                                     # him without the thing; the thing is what the whole picture has more
        t = s.c.t if s.ran is None else (s.c.t - s.ran) * 6 // 5; p = s.live(); p.i = t // 6; st = bs.STATE; st['t'] = t // 3 * 3; st['up'] = round(st['up'] * 4) / 4; st['drag'] = round(st['drag']); st['holds'] = st['holds'] and s.level == 3
        p.sink = round(p.sink * 2) / 2; p.head = tuple(map(round, p.head)); p.lean = round(p.lean * 25) / 25; near = tuple(round(v, 1) for v in p.near or (0, 0)); p.near = p.near and tuple(map(round, p.near)); p.far = p.far and tuple(map(round, p.far)); a = s.turned_(); put = []
        s.pose_ = p.lean, p.sink, st['drag'], round(st.get('away', 0), 2), *(near if s.dir == 'right' else (0, 0)); p.hide = (*p.hide, 'shoal'); body = alien.cell(s.kind, s.level, s.side_, p, lambda at: put.append(at) or {}, None); s.at = put[-1] if put else s.hand(); h = st.get('head') or {(0, 0)}; s.head_ = min(x for x, _ in h), min(y for _, y in h); s.pose_ = s.pose_ if s.dir == 'right' else (*s.pose_[:4], *(st.get('hand') or (11, -8) if s.dir == 'up' else (0, 0))); got = s.held(s.at, a, s) if s.shown_ else {}
        whole = alien.cell(s.kind, s.level, s.side_, p, lambda at: got, None).px if got else body.px; s.shape = {q: c for q, c in whole.items() if body.px.get(q) != c}
        if s.dir == 'up' and s.deedk > .5 and math.sin(math.radians(a)) < -.5: s.shape = {q: c for q, c in got.items() if q not in body.px}      # it points away from us: he stands before it
        return body
    shape = {}; at = (0, 0); shown_ = True
    def draw(s, sc):
        if s.hidden: return
        f, s.flash = s.flash, 0; q = s.cell(); up = s.lift; sc.put(q, s.x, s.y, lift=up, shadow=False, z=.5); s.flash = f; w = sc.who; sc.who = 'shape'; s.shape and sc.put(Cell(s.shape, True), s.x, s.y, lift=up, shadow=False, z=.51); sc.who = w
def make(c, x, y, level, f, shape='home', know=()):
    ms.wear(level); random.seed(5); S = shard.STANCE; c.t += START
    for d in ('down', 'up'): _faced_rest[level, d] = q = copy.copy(S[d][0]); q.near = HAND_.get((level, d), q.near)
    m = shard.Metal(c, level, shape); m.busy = m.away = 0; m.lit = 0; m.still = True; m.kept = lambda *a: {}; c.metal = m
    me = Him_(c, x, y, ms.KIND, level, f, S['right'][0], lambda at, a, me: m.px(at, a, me.f), None, ang=S['right'][1]); m.c = c; me.shade = 12
    if shape != 'home': shard.know(m, *know, shape)
    ms.schools(c, me, m); ms.trail(c, me); me.shown_ = shape != 'home' or m.name in ms.HOMES
    for i in range(24): c.t += 1; m.tick(me)
    m.way.clear(); return me
PEN = ('schools', 'Mote', 'trail', 'draw')
def part(r, me): return '' if r.who is me and not r.flat else r.who if r.who == 'shape' else None
def marks(me): return dict(hand=(round(me.at[0]), round(me.at[1] - me.lift)))
def numbers(me, recs, aside):
    m = me.c.metal; ox, oy = aside; hot = int(me.smearing or m.hot > 0); swims = [r for r in recs if r.who not in (me, 'shape') and not r.flat and any(n in r.name for n in ('schools', 'trail', 'draw', 'Metal', 'stream', 'double'))]
    him = {q for r in recs if r.who is me and not r.flat for q in r.px}; U = {}; [U.update(r.px) for r in swims]; know = {n for n in m.know if n != m.name}
    if me.level == 3 and not me.hidden and not know:
        import shardpen_moves as pen; low, high = pen.swim(me.c.t, me.dir, *me.pose_, *me.head_); up = round(me.lift); U = {**{(x, y - up): v for (x, y), v in low.items()}, **U}
    U = {q: v for q, v in U.items() if q not in him}
    if me.level == 3 and not me.hidden and not know: U.update({(x, y - up): v for (x, y), v in high.items()})
    pose = [f'swim {ox} {oy - round(me.lift)} ' + ' '.join(f'{v:g}' for v in (*me.pose_, *me.head_))] if me.level == 3 and not me.hidden else []
    return (*pose, f'shape {me.at[0] + ox:.0f} {me.at[1] - me.lift + oy:.0f} {me.turned_() % 360:.0f} {m.len():.1f} {hot} {getattr(m, "vis", 1):.2f}', f'px {len(U)} {sum(U.get((x - 1, y)) != v for (x, y), v in U.items())}')
def rolled(script, level, f, warm=WARM, mk=make, **k): return faced(film(mk, script, level, f, part, marks, warm, num=numbers, **k), f)
def faced(fr, f): [setattr(k, 'facing', f) for k in fr]; return fr
def rest(me, n): me.p = me.rest; me.calm = True; me.deed = False; yield from wait(n)
def ahead(me, g):                                    # the scripts step along x: seen from the front or behind that way is down or up the picture
    if me.side(): yield from g; return
    x0 = said = me.x; d = 1 if me.dir == 'down' else -1
    while True:
        me.x = said
        try: next(g)
        except StopIteration: me.x = x0; return
        me.y += (me.x - said) * d; said = me.x; me.x = x0; yield
def acted(gs, level, f, mk=make, shown=True, hits=True, word='light', back=None):      # from rest to rest; the hit is the frame after each strike
    H = []
    def s(me):
        me.shown_ = shown; yield from rest(me, WARM); me.rise = .2 if shown and mk is make else .34; me.deed = True; me.ending = False; me.back = back; me.after = None; was = False
        for g in gs:
            for _ in ahead(me, g(me)):
                if was and not me.smearing: H.append(me.c.t)
                was = me.smearing; yield
        me.ending = True; p0, a0 = me.p, me.ang
        for _ in range(TAIL): q = EASE['both']((_ + 1) / TAIL); me.p = p0.mix(me.rest, q) if q < 1 and math.dist(p0.near, me.rest.near) > 3 else me.rest; me.ang = lerp(a0, me.restang, q); me.soft *= .5; me.softv *= .5; me.up_ = getattr(me, 'up_', 0) * (_ < TAIL - 2); yield
    fr = rolled(s, level, f, mk=mk); T0 = START + 24 + WARM + 1
    if hits:
        for t in H: fr[min(len(fr) - 1, t - T0)].hit = word
    return fr
def gait(n, level, f):
    v, N, w = GAIT_[n]; run = n == 'run'; K = scene.GAIT[ms.KIND]
    def s(me):
        me.shown_ = False; me.gaiting = True; me.ran = me.c.t + 2 * N - 24 % N if run else None; i = 0; g = shard.P(near=(14, -7 if run else -9)); d = 1 if f != 'up' else -1
        while i < 3 * N:
            i += 1; h = K(me, i, i * v * w, 1, run); me.calm = False
            if f == 'right': h['near'] = (14, -7 if run else -9); me.ang = 4 if run else -12
            elif f == 'down': x, y = HAND_.get((level, 'down'), (-11, -8)); h['near'] = (x, y + 1 + 2 * math.sin(i * v * w * math.tau / (38 if run else 25)))
            else: h['near'] = _faced_rest[level, 'up'].near
            me.p = shard.P(**{k: q for k, q in h.items() if q is not None}); me.x += v * (f == 'right'); me.y += v * d * (f != 'right'); me.x -= 0; yield
    fr = film(make, s, level, f, part, marks, 2 * N - 24 % N, num=numbers, go=True); fr = faced(fr[-N:], f)
    for k in fr: k.go = v
    return fr
def hew(q):                                          # nothing learnt: a_light's plain cuts, one after the other
    def g(me): m = me.c.metal; yield from shard.blow(me, m, *((-150, 20), (58, -40), (-120, 8))[q], n=(5, 3, 3, 6), key=None)
    return g
def heavy(me): m = me.c.metal; yield from shard.blow(me, m, -168, 26, n=(9, 4, 5, 8), go=9, big=1.35, key=None); m.big = 1
def call(n):                                         # heavy held: he draws up, a stage a shape
    def g(me):
        me.calls = True; UP = P(sink=0, lean=-.14, near=(13, -19), head=(-2, -1), hang=G(-20)); yield from me.play(Key(UP, 6, how='both', ang=-76))
        for i in range(n): yield from me.play(Key(UP, 8 if i == n - 1 else 4))
        me.calls = False; yield from me.play(Key(P(sink=3, near=(12, -14)), 3, how='into', ang=-50))
    return g
def dodge(me):                                       # toward us (new): the same spring, claws and face first, his hind legs thrown up behind him
    if me.dir == 'up': me.deed = False; me.gaiting = True
    yield from scene.LEAP[ms.KIND](me, 56, (0, 1) if me.dir == 'down' else (1, 0))
def hurt(me): me.struck_ = me.c.t; yield from me.struck(-1)
def learn(me):
    m = me.c.metal; f = shard.Mob(me.c, me.x + 44, me.y, 'crab', 'left'); f.hidden = False; f.free = True
    yield from ms.learn(me.c, me, m, f); f.hidden = True
def hold(f, level):                                  # his own blade alone, its hand at 0,0, hung on the mark hand of idle walk run dodge hurt call while nothing is learnt
    c = Tape(); me = make(c, 88.0, 50.0, level, f); c.me = me; out = []; c.t = 240
    for i in range(20): px = {(round(x), round(y)): v for (x, y), v in c.metal.px((0, 0), me.turned_(), 1).items()}; out.append(Frame({'shape': px}, 6, dict(hand=(0, 0)), num=(f'shape 0 0 {me.turned_() % 360:.0f} {c.metal.len():.1f} 0 1',))); c.t += 3
    return faced(out, f)
def still(fr, f, most=18):                           # from the front and behind a picture that differs from the one before by a few px is that one
    last = {}
    for k in fr if f != 'right' else ():
        for n, px in k.L.items():
            o = last.get(n)
            if o and sum(px.get(q) != o.get(q) for q in {*px, *o}) <= min(most, .05 * len(px)): k.L[n] = o
            else: last[n] = px
    return fr
NAMES = ('hold_home', 'idle', 'walk', 'run', 'dodge', 'hurt', 'learn', 'light1', 'light2', 'light3', 'heavy', 'call')
# his tail is a layer of its own, over him, in the moves he has with any thing in hand: the imp's grown one (shardshape3_moves.py) hangs at the mark root in its place
PARTED = ('idle', 'walk', 'run', 'dodge', 'hurt', 'learn', 'call')
def tailless(name, f, level):
    def mk(*a, **k):
        me = whole_(*a, **k); live_ = me.live
        def live(): p = live_(); p.hide = (*(p.hide or ()), 'tail'); me.posed = p; return p
        me.live = live; return me
    def root(me):
        p = me.posed
        if f == 'up': q = p.feet or scene.alien.LEGS_AT; x, y = max(-1, min(1, (q[1][1] - q[0][1]) / 2.4)) * -1.2, p.sink - .2 * max(-2.4, min(4, p.lean * 9))
        else: x, y = bs.go_(p, f)(-13)
        return {**marks_(me), 'root': (round(x), round(y - me.lift))}
    G = globals(); whole_, marks_ = G['make'], G['marks']; fns = (acted, rolled); was = [fn.__defaults__ for fn in fns]
    try:
        for fn in fns: fn.__defaults__ = tuple(mk if v is whole_ else v for v in fn.__defaults__)
        G['make'], G['marks'] = mk, root; return whole(name, f, level)
    finally:
        G['make'], G['marks'] = whole_, marks_
        for fn, d in zip(fns, was): fn.__defaults__ = d
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    F = whole(name, f, level)
    if name not in PARTED: return F
    for k, bare in zip(F, tailless(name, f, level), strict=True):
        him, k.L[''] = k.L[''], bare.L['']; tail = {q: c for q, c in him.items() if k.L[''].get(q) != c}
        if tail: k.L['tail'] = tail
        k.marks['root'] = bare.marks['root']
    return F
def whole(name, f, level):
    if name == 'idle':
        def s(me): me.shown_ = False; yield from rest(me, WARM + LIFE)
        return rolled(s, level, f)
    if name in GAIT_: return gait(name, level, f)
    if name == 'hold_home': return hold(f, level)
    if name[:5] == 'light': return still(acted((hew(int(name[5]) - 1),), level, f, back=(3, .12)), f)
    if name == 'heavy': return still(acted((heavy,), level, f, word='heavy', back=(6, .1)), f)
    if name == 'call': return still(acted((call(level),), level, f, shown=False, hits=False), f)
    if name == 'learn': return still(acted((learn,), level, f, shown=False, hits=False), f)
    return still(acted((dict(dodge=dodge, hurt=hurt)[name],), level, f, shown=False, hits=False), f)

def loose(k, i, level):                              # for the look: the scales that swim round him, as the pen draws them
    import shardpen_moves as pen; q = next((n.split() for n in k.num if n[:5] == 'swim '), None)
    if not q: return {}
    x, y, *v = map(float, q[1:]); f = k.facing; low, high = pen.swim(i, f, *v); him = shown(k); return {(a + round(x), b + round(y)): c for Q in (low, high) for (a, b), c in Q.items() if Q is high or (a + round(x), b + round(y)) not in him}
