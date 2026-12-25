# swap_moves.py: the change of weapon for game.py (swap.py a, Each Its Own Way), for the seven he has. off_<weapon>: how it leaves him, on_<weapon>: how it comes; any on_ may follow any
# off_: both begin or end in the bare stand of base_moves.py. layers as in the weapon's own file (jaw0, tree0, bone0, night). what falls off him are sprites of their own, feet of the cell =
# where he stood: left_<weapon> falls, tears and sinks into the grass; loose_<weapon> is a piece a frame, where it was on him: the game throws them. clods, holes, blood, sparks, breath: code
from game import *
import types
import swap as W, body as him, claws as C, voice as V, show, base_moves as base, claws_moves, night_moves, jaw_moves, tree_moves, bone_moves, howl_moves
from swap import REACH, HEAVE, DIG, FULL, CALL
from body import CROUCH
ARMS_ = ('claws', 'night', 'jaw', 'tree', 'bone', 'howl', 'ring')
NAMES = tuple(f'{w}_{a}' for a in ARMS_ for w in ('off', 'on')) + ('left_jaw', 'left_bone', 'loose_claws', 'loose_tree', 'loose_howl')
CELLS = 208, 104, 124                                # the spine swings wide, as in bone_moves.py
# ---- how much of the weapon shows: None all of it, else a front that runs over him
def front(tone, l):                                  # -> fn(place, letter there with the weapon) -> letter, None: the bare body there, '-': nothing
    kind, h = tone
    if kind == 'upto': return W.upto(h, l)
    if kind == 'ground': return lambda q, v: v if q[1] <= h + (soft(q[0], 3, 2) > .5) else None
    return lambda q, v: (v or '-') if math.hypot(q[0] + 2 * (h > 0), q[1] + 18) < h + (soft(*q, 4) - .5) * 8 else None
WHOLE = ('claws_', 'night', 'howl')                  # these change the body itself: the bare one is drawn beside it
def wear(level, st, f, pose):
    (name, state), tone, breath, cl = st; props, draw = WEAR[name](level, state, f, pose)
    if tone is None or name not in WHOLE: return props, draw
    def both(px, F, S, dep): draw and draw(px, F, S, dep); px['bare'] = beast.cell_(f, COAT or level, pose, breath, cl=cl)[0]
    return props, both
def finish(px, k, f, level, at):
    (name, state), tone, *_ = k.kit[1]; bare = px.get('bare'); px = {q: c for q, c in px.items() if q != 'bare'}; k = copy.copy(k); k.kit = (name, state)
    L = FINISH[name](px, k, f, level, at) if name in FINISH else {'': px}
    L.pop('dark', 0)
    if tone is None: return L
    t = front(tone, level)
    if bare is None: return {n: {q: c for q, v in p.items() if (c := t(q, v))} if n else p for n, p in L.items()}
    full = L['']; out = dict(bare)
    for q in {*bare, *full}:
        if full.get(q) == bare.get(q): continue
        v = t(q, full.get(q))
        if v == '-': out.pop(q, 0)
        elif v: out[q] = v
    return {'': out, **{n: {q: c for q, c in p.items() if out.get(q) == full.get(q)} for n, p in L.items() if n}}
WEAR['swap'], FINISH['swap'] = wear, finish
@functools.lru_cache(maxsize=None)
def paws(level, r, l): m = claws_moves.Paws(Stage(8, 8), 0, 0, level); m.n = dict(r=r, l=l); return m
WEAR['claws_'] = lambda level, n, f, pose: ((lambda B, F: paws(level, *n)._grow(B, F, paws(level, *n))), (lambda px, F, S, dep: paws(level, *n)._ink(px, F, S, dep, paws(level, *n))))
KIT = dict(claws=lambda me: ('claws_', (me.n['r'], me.n['l'])), night=night_moves.kit, jaw=lambda me: ('jaw', ((0, jaw_moves.state(me)),)), tree=lambda me: ('tree', ((0, tree_moves.state(me)),)),
    bone=lambda me: ('bone', ((0, bone_moves.shot(me)),)), howl=lambda me: ('howl', howl_moves.state(me)))
MAKE = dict(claws=claws_moves.Paws, night=night_moves.Nox, jaw=jaw_moves.Worn, tree=tree_moves.Bite, bone=bone_moves.Nip, howl=howl_moves.Him)
def with_(weapon, level, f, script):                 # frames of the weapon's own actor; me.tone: how much of it shows
    def s(me): me.tone = None; me.calm = False; yield from script(me)
    random.seed(5); fr = filmed(MAKE[weapon], level, s, f, lambda me: ('swap', (KIT[weapon](me), me.tone, me.breath, base.cl(me.p, f, level))))
    for k in fr: k.smear = ({}, {}); k.cl = claws_moves.CL if weapon == 'claws' else k.cl
    return fr
def bare(level, f, a, *keys):                        # the body alone, from pose a on
    def s(me): me.p = a; yield from me.play(*keys)
    return capture(level, s, f)
def ready(me, weapon, pose):                         # on him from the first frame on, nothing swings in
    me.p = pose; me.calm = False
    if weapon == 'jaw': me.notch, me.to, me.open, me.glow, me.big, me.breathes = 0, jaw_moves.TO[0], jaw_moves.TO[0], 0, 1, False; me.raw()
    if weapon == 'tree': me.T.load = 0; me.T.fat = 0.; me.turned(); me.T.t = 0
    if weapon == 'bone': me.st = 0; [me.tick() for _ in range(12)]
    if weapon == 'night': me.more = 0
STAND = P()
def stand_of(weapon, level): return dict(jaw=jaw_moves.M.HEAD[level], bone=bone_moves.B.CARRY).get(weapon, STAND)
# ---- off
DROP = P(tilt=7, squat=1, chest=(0, 1, -2), pitch=26, jaw=1, mane=1.2)      # his head goes down and lets go
def off_claws(level, f):                             # they drop off his paws, one after the other
    def s(me):
        ready(me, 'claws', STAND)
        for k in (2, 1, 0):
            me.n = dict(r=k, l=k); me.p = STAND.mix(P(REACH, jaw=0, pitch=0), (.1, .16, .1)[k]); yield; yield
    return with_('claws', level, f, s) + bare(level, f, STAND.mix(P(REACH, jaw=0, pitch=0), .1), Key(STAND, 3, how='both'))
def off_night(level, f):                             # it runs down his arms and into the grass
    def s(me):
        ready(me, 'night', STAND)
        for i in range(6): me.tone = 'upto', 26 * (1 - (i + 1) / 7); yield
    return with_('night', level, f, s) + bare(level, f, STAND, Key(STAND, 1))
def off_jaw(level, f):                               # its spring lets go, he bows and it falls off his head
    def s(me): ready(me, 'jaw', stand_of('jaw', level)); me.to = 1; yield from me.play(Key(P(DROP, pitch=8, tilt=3), 4, how='both'))
    return with_('jaw', level, f, s) + bare(level, f, P(DROP, pitch=8, tilt=3), Key(DROP, 2), Key(STAND, 6, how='both'))
def off_tree(level, f):                              # his jaws open, it falls apart
    def s(me): ready(me, 'tree', STAND); yield
    return with_('tree', level, f, s) + bare(level, f, STAND, Key(P(tilt=-5, pitch=-8, jaw=1, chest=(0, -1, 1)), 3, how='snap'), Key(STAND, 5, how='both'))
LET = P(CALL, pitch=14)
def off_bone(level, f):
    def s(me): ready(me, 'bone', stand_of('bone', level)); yield from me.play(Key(LET, 3))
    return with_('bone', level, f, s) + bare(level, f, LET, Key(STAND, 6, how='both'))
def off_howl(level, f):                              # one breath out, the collar breaks off him
    def s(me): ready(me, 'howl', STAND); yield
    return with_('howl', level, f, s) + bare(level, f, STAND, Key(P(tilt=4, chest=(0, 2, -1), pitch=4, jaw=1, mane=1.4), 4), Key(STAND, 5, how='both'))
def off_ring(level, f): return bare(level, f, STAND, Key(P(jaw=.5, pitch=-6, mane=1.4), 2), Key(STAND, 3, how='both'))
# ---- on
OUT = dict(right=REACH, down=P(tilt=-24, squat=3, chest=(0, -1, 1), rh=(9, 10, 9), lh=(9, 11, 10), rf=(5, -6, 0), lf=(5, -2, 0), pitch=14, jaw=.6, mane=1.5), up=P(tilt=-24, squat=3, chest=(0, -1, 1), rh=(15, 4, 12), lh=(15, 4, 13), rf=(5, -6, 0), lf=(5, -2, 0), mane=1.6))      # flat on the ground his paws hide them from the front and behind
def on_claws(level, f):                              # driven out of the bare paws, blow for blow
    REACH = OUT[f]
    def s(me):
        me.p = REACH
        for k in (1, 2, 3):
            me.n = dict(r=k, l=k)
            for j in range(3): me.p = P(REACH, squat=REACH.squat + (1.5, .6, 0)[j], jaw=(1, .7, .3)[j]); yield
        yield from me.play(Key(STAND, 6, how='both'))
    return bare(level, f, STAND, Key(REACH, 4)) + with_('claws', level, f, s)
def on_night(level, f):                              # his arms go into the shade at his feet and come out black
    def s(me):
        ready(me, 'night', REACH)
        for i, _ in enumerate(me.play(Key(HEAVE, 5, how='out'), Key(STAND, 6, how='both'))): me.tone = ('upto', 4 + 42 * (i + 1) / 11) if i < 9 else None; yield
    return bare(level, f, STAND, Key(REACH, 6, how='both'), Key(REACH, 2)) + with_('night', level, f, s)
SNOUT = P(REACH, tilt=15, squat=4, chest=(0, 1, -4), pitch=16, head=(0, 1, -1), jaw=.2); NEAR = P(SNOUT, tilt=9, squat=2, chest=(0, 0, -2), head=(0, 0, 1), pitch=8)
def on_jaw(level, f):                                # it lies open in the grass, he puts his snout in, it shuts on him, he tears it out
    def s(me):
        ready(me, 'jaw', NEAR); me.open = me.to = 1; me.tone = 'ground', -1; yield from me.play(Key(SNOUT, 4, how='into')); me.to = jaw_moves.TO[0]; me.snap(); yield
        for j in range(4): me.p = P(SNOUT, squat=5 - j * .4, jaw=0); yield
        me.tone = None; yield from me.play(Key(P(HEAVE, jaw=.4), 4), Key(stand_of('jaw', level), 7, how='both'))
    return bare(level, f, STAND, Key(NEAR, 5, how='both')) + with_('jaw', level, f, s)
BITE = P(REACH, pitch=24, jaw=.6)
def on_tree(level, f):                               # his teeth in the turf, three pulls, it comes out root and crown
    def s(me):
        ready(me, 'tree', BITE); me.tone = 'ground', 1; end = me.home()[2]
        for i, p in enumerate((BITE.mix(HEAVE, .22), BITE.mix(HEAVE, .5), P(HEAVE, jaw=.6))): yield from me.play(tree_moves.K(p, 5, how='out', el=end + (0, 5, 12)[i]))
        me.tone = None; yield from me.settle(8)
    return bare(level, f, STAND, Key(BITE, 4)) + with_('tree', level, f, s)
def on_bone(level, f):                               # he digs it up, his head in the hole, and jerks it out
    def s(me): me.held = False; me.loose = 'in'; me.p = DIG(-1); bone_moves.has(me, -30); me.az = me.home() if f != 'right' else 0; me.tone = 'ground', 0; yield from me.play(Key(DIG(.2), 2)); me.tone = None; yield from me.play(Key(HEAVE.mix(FULL, .5), 4, how='out')); yield from bone_moves.settle(me)
    return bare(level, f, STAND, *(Key(DIG(k), 3, how='both') for k in (1, -1, 1, -1))) + with_('bone', level, f, s)
def on_howl(level, f):                               # one long breath in, his chest breaks it out of him, one howl
    def s(me):
        ready(me, 'howl', IN); me.want = 1.6
        for i in range(6): me.tone = 'round', 34 * (i + 1) / 6; yield
        me.tone = None; me.want = 0; yield from me.play(Key(CALL, 3), Key(CALL, 5)); yield from me.play(Key(STAND, 7, how='both'))
    IN = P(FULL, jaw=.2, chest=(0, -1, 1)); return bare(level, f, STAND, Key(IN, 7, how='both')) + with_('howl', level, f, s)
def on_ring(level, f): return bare(level, f, STAND, Key(P(FULL, jaw=.6), 5, how='both'), Key(P(FULL, jaw=.6), 10), Key(STAND, 6, how='both'))      # he calls; they come by themselves: hound_moves.py watch, walk
# ---- what lies where he stood
@functools.lru_cache(maxsize=None)
def things(weapon, level, f):                        # its px on him in the frame he lets go; the jaw, bone and tree whole, not cut out by his head
    kept = []
    def s(me):
        if weapon == 'jaw': ready(me, 'jaw', stand_of('jaw', level)); me.p = P(DROP, pitch=8, tilt=3); me.open = me.to = 1; yield
        elif weapon == 'bone': ready(me, 'bone', stand_of('bone', level)); me.p = LET; yield
        else: ready(me, weapon, STAND); yield
        kept.append(me)
    if weapon == 'howl':
        k = off_howl(level, f)[0]; px, F = body((f, level, k.pose, k.breath, k.cl, k.kit)); b = beast.cell_(f, level, k.pose, k.breath, cl=k.cl)[0]; return {q: c for q, c in px.items() if q != 'bare' and b.get(q) != c}
    if weapon == 'tree': tree_moves.steep(f)
    with_(weapon, level, f, s); me = kept[0]
    if weapon == 'jaw': px, me.F = beast.cell_(f, level, me.p); me.F.yaw = beast.YAW[f] % 360; me.dep = {}; return ink({q: c for q, (c, z) in jaw_moves.M.trap.cast(me.parts(), me.S).items()})
    if weapon == 'bone': return {q: c for q, (c, z) in me.px().items()}
    me.T.tw = tree_moves.turn(f, me.az); return {q: c for q, (c, z) in tree_moves.R.inkz(me.T.drawn(me.grip_(), me.az, me.el, beast.YAW[f], me.gr, 0)[0]).items()}
N_ = 15
def left(weapon, level, f, i):                       # it falls, then it tears and the grass takes it
    px = things(weapon, level, f); low = max(y for _, y in px); d = (3 if f == 'right' else 5) - low
    if i < 3: return {(x, y + round(max(0, d) * (.2, .6, 1)[i])): c for (x, y), c in px.items()}
    k = (i - 2) / N_; floor = max(low, low + d); return {(x, y + max(0, d) + round(k * k * 14)): c for (x, y), c in px.items() if soft(x, y, 5) > k * 1.1 - .2 and y + max(0, d) + round(k * k * 14) <= floor}
def lumps_(cell, n, seed): return [(howl_moves.whole(px), x, y) for px, x, y in show.parts(cell, n, seed) if len(howl_moves.whole(px)) > 7]      # no crumbs: dust is the game's
def loose(weapon, level, f, i):
    if weapon == 'claws':
        px, F = beast.cell_(f, level, STAND); x, y = F.at['rh']; a = dict(right=60, down=90, up=-90)[f]; g = C.lone(level, i, a, .75); e = dict(right=(3 * i + 3, 3), down=(3 * i - 3, 6), up=(3 * i - 3, -3))[f]; return {(round(x) + p + e[0], round(y) + q + e[1]): c for (p, q), c in g.items()}
    got = lumps_(Cell(things(weapon, level, f)), dict(tree=6, howl=5)[weapon], 3); return {(x + got[i][1], y + got[i][2]): c for (x, y), c in got[i][0].items()} if i < len(got) else {}
WEAR['lost'] = lambda *a: (None, None)
FINISH['lost'] = lambda px, k, f, level, at: {'': k.kit[1][0](*k.kit[1][1:3], f, k.kit[1][3])}
def lost(fn, weapon, level, n, ticks): return [Frame(P(), ticks, kit=('lost', (fn, weapon, level, i))) for i in range(n)]
HIT = dict(on_claws=4, on_jaw=9, on_tree=14, on_bone=14, on_howl=7, on_night=8, off_jaw=4, off_tree=1, off_bone=3, off_howl=1, off_claws=0, off_night=0)      # the frame the weapon changes: what the game sets off
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    a, b = name.split('_')
    if a == 'left': return lost(left, b, level, 3 + N_, 2)
    if a == 'loose': return [k for k in lost(loose, b, level, dict(claws=3, tree=6, howl=5)[b], 1) if k.kit[1][0](b, level, f, k.kit[1][3])]
    fr = globals()[name](level, f)
    if name in HIT: fr[HIT[name]].hit = name
    return fr
