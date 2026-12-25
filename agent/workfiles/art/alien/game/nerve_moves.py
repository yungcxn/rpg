# nerve_moves.py: the Nerve, One Nerve (cord.py, body_wire.py wirea) for game.py: only him. the nerve itself, its leap, the veins on a foe and the tongue of fire are the game's pen: nervepen_moves.py;
# flares, marks and flecks: nervefx_moves.py. his own light runs by itself (8 beats, a clock of its own) and he hangs from his head on springs: both are laid on the frames of the move, so a frame is one picture
# marks: root0 where the nerve leaves him with the first foe on the one side (right: behind him, down and up: the left of the picture), root1 on the other: between them it slides, .2 of the way a frame
# the scenes show the right side only: down and up are drawn new, front() turns a pose told from the side. tug_<way>: the way on the picture, for every facing (left mirrored: left and right change)
from game import *
import moves as _kit, scene, body_wire as bw, cord
from cord import GATHER, SEND, SOFT, PULL, FEED, PUSH, LETGO, PUMP
IDLE, STEP, TAIL = 32, 12, 8                         # frames: his eight beats at rest; a stride; back to rest
WALK, RUN = 2.2, 4.0                                # px a frame of two ticks; held_walk is drawn for 1.44
GAPS = (9, 8, 7); LUMPS = (3, 4, 5); SC = [1.0]
_step, _strings = bw.step, bw.strings
bw.step = lambda u, a, b, *k: _step(u, a * SC[0], b * SC[0], *k)            # the foot goes back as far as he goes ahead
bw.strings = lambda pairs, ph=0, loose=0.0, dark=0: _strings(pairs, ph * 36 / (6 * math.tau), loose, dark)      # the light on his threads closes with the eight beats
def arm(kind, level, f, hand, which, p):            # from the front and behind both elbows stand out, and never higher than his shoulder: there they lie over his eyes
    if f == 'right': return _arm(kind, level, f, hand, which, p)
    x, y = bw.SH[f][which]; y += round(p.sink); hand = alien.reach((x, y), hand, alien.ARM); el = bw.bent((x, y), hand, 5.7, 6.6, 1 if x < 0 else -1); el = el[0], max(el[1], y - .5); return bw.arm_px((x, y), el, hand, False, False, bw.lit(p, 'arm', which)), (math.floor(hand[0] + .5), math.floor(hand[1] + .5))
_arm = alien.arm; alien.arm = arm
def clear(p, f):                                     # from the front his head never sinks between his shoulders, there they cover his eyes: what it would sink his whole body sinks
    if f == 'down' and p.head[1] > 0: p.sink += min(1.5, p.head[1] * .5); p.head = p.head[0], 0
    return p
def face(f, hands, sink, head, wide=3, brace=0):       # a pose told as it is seen from the front or behind: hands and feet the same to both sides; brace: how far one foot stands nearer to where he looks
    H = [((1 if x > 0 else -1) * hands[0], hands[1]) for x, _ in bw.SH[f]]; d = 1 if f == 'down' else -1; p = P(sink=sink, head=(0, head), near=H[0], far=H[1], feet=((-wide, d * brace), (wide, -d * brace))); clear(p, f).seen = True; return p
def front(p, f):                                     # ahead is down or up the picture
    if getattr(p, 'seen', 0): return p
    d = 1 if f == 'down' else -1; q = copy.copy(p); n, r = p.near, p.far; wide = n and r and n[0] < 0 < r[0]; H = bw.HAND[f]
    def at(h, i):
        m = -1 if bw.SH[f][i][0] < 0 else 1
        return H[i] if not h else (m * abs(h[0]) * 1.1, h[1]) if wide else (m * (7.5 - .25 * h[0]), h[1] + d * .42 * (h[0] - 5))
    q.near, q.far = at(n, 0), at(r, 1); b = 15 * p.lean + p.head[0]; q.head = p.head[0] * .15, p.head[1] + d * .4 * b; q.lean = 0
    if p.feet: q.feet = tuple((m * 3, y + max(-1.2, min(2, d * .4 * (x - r_)))) for (x, y), m, r_ in zip(p.feet, (-1, 1), (-2, 3)))
    return clear(q, f)
class Him_(scene.Alien):
    rate_ = 8 / IDLE; beat_ = 0
    def tick(s):
        s.beat_ += s.rate_; super().tick(); w = bw.wire(s); w.beat = s.beat_ - s.c.t / 4; w.rate = 0; s.tremble = 0
    core = None                                      # (way 0 heart .. 1 middle of his head .. 2 both its ends, size): the light that is on its way out of him, seen from the front and behind
    def draw(s, sc):
        s.flash = 0; super().draw(sc)
        if s.core and f_(s): own = s.cell().px; sc.put(Cell(lump(s, own, *s.core), True), s.x, s.y, shadow=False, z=s.z + .6)
    def nv_pose(s, p): return p if s.side_ == 'right' else front(p, s.side_)
    def play(s, *ks):
        ks = [copy.copy(k) for k in ks]
        for k in ks: k.pose = s.nv_pose(k.pose)
        if s.side_ != 'right' and not s.p.near: s.p = front(s.p, s.side_)
        yield from super().play(*ks)
    def root(s, e): x, y = bw.cord(s, e); return s.f * x, round(y - s.lift - s.hover)
def lump(me, own, k, size):                          # white in, pink out; inside his glass it only lights it, on the bare threads it is a drop with an edge of its own
    p = me.p; top = -22 + p.sink + p.head[1]; at = [(0, lerp(-13 + p.sink, top, k))] if k < 1.3 else [(-9, top), (9, top)]; px = {}
    for a, b in at:
        w, h = (size, size * (1.25 if k < 1 else .8)); a += p.head[0] * min(1, k)
        for x in range(-7, 8):
            for y in range(-8, 9): m = 1 - math.hypot(x / w, y / h); m > 0 and px.__setitem__((round(a) + x, round(b) + y), 'W' if m > .42 else 'e' if m > .26 else 'i' if m > .12 else 'p')
    return {**{q: c for q, c in ink({q: c for q, c in px.items() if q not in own or own[q] != 'k' or c in 'We'}).items() if c != 'k' or q not in own}}
def make(c, x, y, level, f): SC[0] = 1.0; me = Him_(c, x, y, 'wirea', level, f); return me
def marks(me): a, b = ('behind', 'ahead') if me.side_ == 'right' else ('left', 'right'); return dict(root0=me.root(a), root1=me.root(b))
# ---- segments: name, script, how the light runs on it: a number of whole rounds of eight beats for one that repeats (played twice, the second is kept), None goes on as at rest
def chain(segs, l, f, go=False, keep=None):
    """{name: frames}; from the first frame of idle on, the last ends there"""
    info = _lens(segs, l, f); spans = {}; at = IDLE
    for (name, _, loop), n in zip(segs, info): at += n if loop else 0; spans[name] = (at, at + n); at += n
    def s(me):
        me.beat_ = -8 / IDLE; yield from me.stand(IDLE)
        for (name, g, loop), n in zip(segs, info):
            b = me.beat_ + me.rate_; last = name == segs[-1][0]
            r = 8 * loop / n if loop else (max(8 * math.ceil(b / 8 + 1e-6), 8 * round((b + n / 4) / 8)) - b) / n if last else .25
            for _ in range(2 if loop else 1): me.beat_ += me.rate_ - r; me.rate_ = r; yield from g(me)
    fr = film(make, s, l, f, his, marks, 0, go); return {n: fr[a:b] for n, (a, b) in spans.items()}
@functools.lru_cache(maxsize=None)
def _lens(segs, l, f):
    out = []
    for i in range(len(segs)):
        def s(me):
            for _, g, _ in segs[:i + 1]: yield from g(me)
        out.append(film(make, s, l, f, count=True) - sum(out))
    return out
def cut(gs, l, f, go=False):                         # one deed from rest to rest
    def g(me):
        for q in gs: yield from q(me)
    return chain((('all', g, None),), l, f, go)['all']
def rest(me): yield from me.play(Key(me.rest, TAIL, how='both')); me.p = me.rest; me.calm = True
def still(n):
    def g(me): me.p = me.rest; me.calm = True; yield from wait(n)
    return g
def gait(l, f, v, run, stop=False):
    dx, dy = dict(right=(1, 0), down=(0, 1), up=(0, -1))[f]; long = 46 if run else 25
    def g(me):                                       # one stride
        SC[0] = 1.15 if run else 1.2; me.calm = False
        for n in range(STEP): q = (n + me.n_) * long / STEP; me.p = P(**scene.GAIT['wirea'](me, n, q, 1, run)); me.x += dx * v; me.y += dy * v; yield
        me.n_ += STEP
    Him_.n_ = 0
    def two(me): yield from g(me); yield from g(me)
    def end(me): me.go_done(); yield from me.play(Key(P(sink=1, lean=-.1 if f == 'right' else 0, head=(-2, 1)), 3, 3, 'out'), Key(me.rest, 7, 0, 'both')); me.p = me.rest; me.calm = True; yield from wait(8)
    if not stop: return chain((('in', two, None), ('go', g, 2)), l, f)['go']
    return chain((('in', two, None), ('go', g, 2), ('out', end, None)), l, f, True)['out']
def pulse(me): me.calm = False; yield from me.play(Key(GATHER, 4, how='both')); yield; yield from me.play(Key(SEND, 2, how='snap'), Key(SEND, 4))
def soft_(me): yield from me.play(Key(SOFT, 5, how='both')); yield from rest(me)
def hauled(f, k, step=None):                         # taut from the front and behind: the nerve draws his head out toward them on its threads (k 0), he hauls it home with his whole weight, elbows out, legs braced (k 1)
    p = face(f, (lerp(4, 10.5, k), lerp(-13, -9, k)), lerp(0, 2.4, k), lerp(-5, 1, k) if f == 'up' else lerp(2, -4.5, k), 5.5, 1)
    if step: d = 1 if f == 'down' else -1; p.feet = tuple((m * 4.5, y + max(-1.2, min(2, d * .4 * x))) for m, (x, y) in zip((-1, 1), step))
    return p
def pull(me): me.calm = False; yield from me.play(Key(PULL if not f_(me) else hauled(me.side_, .5), 4, how='both'))
def haul(walk):
    n = 12 if walk else 16
    def g(me):                                       # no slack: he leans on it and gives, twice a stride; walking he sets his feet, back or ahead (the same frames the other way round)
        for i in range(n):
            u = i / n; k = .5 + .5 * math.sin(math.tau * u * (2 if walk else 1)); a, b = _step(u, 5.2, -5.2, .6, 2.6)[:2], _step(u + .5, 5.2, -5.2, .6, 2.6)[:2]
            if f_(me): me.p = hauled(me.side_, .5 + (k - .5) * (.5 if walk else .84), (a, b) if walk else None); yield; continue
            me.p = me.nv_pose(PULL.mix(P(sink=3, lean=-.2, head=(-9, 2), near=(11, -12), far=(13, -14), feet=((-4 + a[0], a[1]), (3 + b[0], b[1])) if walk else ((-6, 0), (4, 0))), k))
            if walk: me.p.feet = (-3 + a[0], a[1]), (3 + b[0], b[1])
            yield
    return g
f_ = lambda me: me.side_ != 'right'
def slack(me): yield from me.play(Key(SOFT, 4, how='both')); yield from rest(me)
WAYS = dict(right=(1, 0), left=(-1, 0), up=(0, -1), down=(0, 1))
def tug(way):                                        # from the side as cord.tug; from the front and behind he throws his head the way on the picture, his trunk swings after
    dx, dy = WAYS[way]
    def g(me):
        me.calm = False
        if not f_(me): a, b = P(sink=3, lean=.12 * (-1 if dx > 0 else 1), head=(-7 if dx > 0 else 6, 1 - 4 * (dy > 0)), near=(6, -14), far=(8, -12)), P(sink=1, lean=.22 * dx, head=(9 * dx, 5 * (dy > 0) - 6 * (dy < 0)), near=(-6, -10), far=(8, -9))
        else:
            s_ = 1 if me.side_ == 'down' else -1; hand = lambda x, y: ((-s_ * 7 + x, y), (s_ * 7 + x, y))
            a = P(sink=3 - (dy < 0), head=(-6 * dx, 1 - (4 if dy > 0 else 1.5) * dy)); a.near, a.far = hand(2 * dx, -13 + 4 * abs(dy)); b = P(sink=1, head=(9 * dx, 5 * (dy > 0) - 6 * (dy < 0))); b.near, b.far = hand(-3 * dx, -9 - 3 * dy); a, b = clear(a, me.side_), clear(b, me.side_)
        ks = Key(a, 6, how='both'), Key(b, 2, how='snap'), Key(SOFT if not f_(me) else front(SOFT, me.side_), 12, how='both')
        for i, k in enumerate(ks):
            for _ in scene.Alien.play(me, k): bw.wire(me).swayto = 2.8 * dx * (-1 if i == 0 else 1) if f_(me) and i < 2 else None; yield
            if i == 0: yield                         # the pick holds it a frame longer
        yield from rest(me)
    return g
def give(f, k): return face(f, (lerp(4.5, 9.5, k), lerp(-9, -21, k)), lerp(2.2, -1.5, k), lerp(0, -9, k), lerp(4, 3, k), .6 * (1 - k))      # the same from the front and behind: his hands go up beside the light
def fed(me):
    me.calm = False
    for i, _ in enumerate(me.play(Key(FEED if not f_(me) else give(me.side_, 0), 5, how='both'))): me.core = 0, 1.6 + .5 * i; yield
def feed(me):                                        # a lump: up out of his chest and on its way with both hands
    n = GAPS[me.level - 1]
    for i in range(n):
        u = i / n; k = EASE['both'](min(1, u * 2.2)) if u < .45 else 1 - EASE['both']((u - .45) / .55); me.p = FEED.mix(PUSH, k) if not f_(me) else give(me.side_, k)
        me.core = ((.12, 4.4), (.55, 4.6), (1, 4.6), (2, 3.6), (0, 1.2))[i] if i < 5 else (0, 1.2 + 2.6 * (i - 4) / (n - 5)); yield
def full(me):                                        # all is on its way, he holds on
    for i in range(14):
        w = math.sin(i / 7 * math.tau); me.p = FEED.mix(PUSH, .5 + .3 * w) if not f_(me) else give(me.side_, .6 + .15 * w)
        me.core = .5 + .07 * w, 4.6 + .5 * (i % 2); yield
def let(me):
    me.core = .8, 5; yield
    for i, _ in enumerate(me.play(Key(LETGO, 4, how='both'), Key(PUMP, 5, how='both'))): me.core = ((1, 5.4), (2, 5), (2, 3))[i] if i < 3 else None; yield
def burnt(me):
    p = me.p
    for i in range(16): me.p = p; yield
def back(me): yield from me.play(Key(SOFT, 8, how='both')); yield from rest(me)
def dash(me): yield from bw._thrown(me, 56); yield from still(4)(me)
def struck(me): yield from bw._cut(me, -1, 10); yield from still(4)(me)
GROUP = dict(light=((('light', pulse, None), ('light_end', soft_, None)), ('light', 'light_end')), held=((('held_in', pull, None), ('held', haul(False), 1), ('held_out', slack, None)), ('held_in', 'held', 'held_out')), walked=((('held_in', pull, None), ('held_walk', haul(True), 1), ('held_out', slack, None)), ('held_walk',)),
    feed=((('feed_in', fed, None), ('feed', feed, 1), ('full', full, 1), ('burst', let, None), ('burst_on', burnt, 1), ('burst_end', back, None)), ('feed_in', 'feed', 'full', 'burst', 'burst_on', 'burst_end')))
NAMES = ('idle', 'walk', 'run', 'halt', 'dash', 'hurt', 'light', 'light_end', 'held_in', 'held', 'held_walk', 'held_out', 'tug_right', 'tug_left', 'tug_up', 'tug_down', 'feed_in', 'feed', 'full', 'burst', 'burst_on', 'burst_end')
HITS = dict(light=(4, 'pulse'), feed=(2, 'lump'), burst=(2, 'burst'), dash=(4, 'thrown'), **{'tug_' + w: (7, 'tug') for w in WAYS})
@functools.lru_cache(maxsize=None)
def group(g, l, f): return chain(GROUP[g][0], l, f)
def moves(name, f, level):
    if name == 'idle': fr = chain((('idle', still(IDLE), 1),), level, f)['idle']
    elif name in ('walk', 'run'): fr = gait(level, f, RUN if name == 'run' else WALK, name == 'run')
    elif name == 'halt': fr = gait(level, f, RUN, True, True)
    elif name == 'dash': fr = cut((dash,), level, f, True)
    elif name == 'hurt': fr = cut((struck,), level, f, True)
    elif name[:4] == 'tug_': fr = cut((tug(name[4:]),), level, f)
    else: fr = group(next(g for g, (_, N) in GROUP.items() if name in N), level, f)[name]
    fr = [copy.copy(k) for k in fr]
    if name == 'burst' and level > 1: fr[8].hit = 'burst'      # fed full it runs into the next first
    elif name in HITS: fr[HITS[name][0]].hit = HITS[name][1]
    return fr
