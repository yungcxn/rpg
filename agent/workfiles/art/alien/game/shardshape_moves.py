# shardshape_moves.py: what he has learnt, one shape a mob, for game.py. layers as in shard_moves.py: body him, shape the thing in his hand; both in step, so a move is played whole from here
#   hold_<mob>   the thing alone, its hand at 0,0, 20 pictures of 6 ticks: hung on the mark hand of idle walk run dodge hurt (shard sheet), layers ushape and uhole: before he is laid. up_<mob> the same, raised in the call
#   light_<mob>  the blow with it; demon, demon2, demon3 with 0 1 2 lit, each begins where the one before ends. heavy_<mob> the mob's own way; what leaves him lies in shardfx, hit names it on the frame it leaves
#   tail_<mob>   level 3: the oldest shape as it strikes behind him, one picture, its root at 0,0; its way: behind() in shardfx_moves.py
#   layer hole: the dark inside of the box, left out while someone is in it (mark meal: whom it holds). marks fl0 fl1 fl2: where flames stand (shardfx flame0 flame1, horn0 horn1). end: the thing's tip
# numbers: shape as in shard_moves.py, reach <px ahead that is struck> <dy>, stands <y>: this one is hung by the hand's x and this y, it stands on the turf
from game import *
import scene, random, shard, metal_scale as ms, shard_moves as sm
from shard import P, G
KINDS = ('crab', 'grazer', 'ogre', 'cobra', 'collie', 'banger', 'tripod', 'kite', 'pigeonhole', 'suit', 'demon'); DONE = KINDS
_calm, _grazer = ms.calm, ms.FORMS['grazer']
def grazer_(m, at, ang, *a):                                  # seen from the front or behind the bar of blades turns all the way with his hand, else it never points ahead
    ms.calm = _calm if m.c.me.side_ == 'right' else lambda ang, k, more=0: ang
    ang = dict(down=max(97, ang), up=max(-83, ang)).get(m.c.me.side_, ang)      # past the upright the blades would jump to its other side
    try: return _grazer(m, at, ang, *a)
    finally: ms.calm = _calm
ms.FORMS['grazer'] = grazer_
_sleeve = ms.D.sleeve; ms.D.sleeve = lambda a, b, *k, **q: _sleeve(a, b if math.dist(a, b) > .1 else (b[0] + .1, b[1]), *k, **q)      # his hand right on his elbow: once, the sail thrown up the picture
CASE_ = '''
.....kkkkkkk.....
....kyWWyyybk....
....kykkkkkbk....
..kkkkkkkkkkkkk..
.kyWWyyyyyyyyybk.
kybbbbbkkkbbbbbnk
kkkkkkkkWkkkkkkkk
kybbbbbkWkbbbbbnk
kybbbbbkkkbbbbnnk
kybbbbbbbbbbbbbnk
kybbbbbbbbbbbbnnk
kbnnnnnnnnnnnnnnk
.kkkkkkkkkkkkkkk.'''[1:].split('\n')      # the suit's case, the same from every side (picked on page 6): broad side on: a handle, a clasp over the line where it opens, flat planes and one light edge
GLINT = 4                                            # the light goes over it once a round, else it lies still
def case_(t):
    i = int(float(t) % 60 // 5); px = {(x - 8, y): c for y, w in enumerate(CASE_) for x, c in enumerate(w) if c != '.'}
    if i < GLINT: px.update({q: 'y' if c == 'b' else 'W' for q, c in px.items() if c in 'by' and q[1] > 3 and 0 <= q[0] + 8 + q[1] - i * 6 < 4})
    return px
shard.CASE = lambda level, t=0: {(x - 1, y - 1): c for (x, y), c in case_(t).items()}      # the same case from the right (picked on page 6), where the scene's own stood: its foot at y 11
def upright(kind, out, stub, hang):                  # box and case never turn over: they stay level and stand out along his hand's line, from behind far enough to be seen over him; at rest the case hangs from his hand
    was = ms.FORMS[kind]
    def f(m, at, ang, k, t, hot):
        me = m.c.me
        if me.side_ == 'right': return was(m, at, ang, k, t, hot)
        px = case_(t) if hang else {q: c for q, c in was(m, (0, 0), 0, k, t, hot).items() if q[0] >= stub * k - 1}      # without the arm it has at its side: from here his hand is behind it
        cx = (min(x for x, _ in px) + max(x for x, _ in px)) / 2; cy = (min(y for _, y in px) + max(y for _, y in px)) / 2; high = cy - min(y for _, y in px); wide = cx - min(x for x, _ in px); a = math.radians(ang)
        held = me.side_ == 'up' and me.callk > 0; r = lerp(wide, max(wide, out[me.side_]) if not held else wide, max(0, math.sin(a) * (1 if me.side_ == 'down' else -1))); x, y = at[0] + math.cos(a) * r, at[1] + math.sin(a) * r + cy * abs(math.cos(a)) * (not hang)
        if hang: w = me.deedk * (1 - abs(math.cos(a)) * .7); x, y = lerp(at[0] + math.cos(a) * 4, x, w), lerp(at[1] + high - 1, y, w)
        if hang and held: x, y = at[0] + 5, at[1] + high - 1
        elif hang and me.side_ == 'up': x = max(x, 22 * me.deedk) if getattr(me, 'sets', False) else x + 5 * me.deedk      # set down it goes past his shoulder, never behind him
        if hang and me.side_ == 'down' and me.deedk > 0 and y - high < -19: x = min(x, -9 - wide)      # never before his face
        return {(u + round(x - cx), v + round(y - cy)): c for (u, v), c in px.items()}
    ms.FORMS[kind] = f
upright('pigeonhole', dict(down=16, up=20), 10, False); upright('suit', dict(down=9, up=17), -99, True)
_tripod = ms.FORMS['tripod']
def tripod_(m, at, ang, k, t, hot): x = (-14 if m.c.me.level == 2 else -11) * (1 - m.c.me.deedk * m.stab ** 2) if m.c.me.side_ == 'down' else 0; return _tripod(m, (at[0] + x, at[1]), ang, k, t, hot)      # it stands at his side, not before his face
ms.FORMS['tripod'] = tripod_
HOLD = 20                                            # the light on a held thing goes round in 60 frames, a picture each third
OUTER = 34, 22, 10                                   # the demon's bone: where a flame stands on it, the one lit first is the outermost
_demon, _box = ms.FORMS['demon'], ms.FORMS['pigeonhole']
class Tick(float):                                   # a clock on which a thing's own sway closes with the light on it, in 60 frames: speeds of the kit -> as many rounds
    def __new__(cls, v, to): t = float.__new__(cls, v); t.to = to; return t
    def __mul__(s, k): return float(s) * s.to.get(k, k)
class Clock:                                         # the scene as a form sees it, its t a Tick
    def __init__(s, c, to): s.c, s.to = c, to
    def __getattr__(s, n): return getattr(s.c, n)
    @property
    def t(s): return Tick(s.c.t, s.to)
def rounds(kind, to):
    was = ms.FORMS[kind]
    def f(m, at, ang, k, t, hot):
        c = m.c; m.c = Clock(c, to)
        try: return was(m, at, ang, k, Tick(t, to), hot)
        finally: m.c = c
    ms.FORMS[kind] = f
rounds('grazer', {.2: math.tau / 30}); rounds('tripod', {.12: math.tau / 60}); rounds('collie', {.8: 46 / 60}); rounds('suit', {.8: 44 / 60})
def horn(m, at, ang, L, f):                          # the horn without its fire: that lies on the mark fl0
    flame = shard.flame; shard.flame = lambda px, x, y, *a: (setattr(m, 'fl', [(x, y)]), px)[1]
    try: return _horn(m, at, ang, L, f)
    finally: shard.flame = flame
_horn = shard.EXTRA['banger']; shard.EXTRA['banger'] = horn
def demon_(m, at, ang, k, t, hot):                   # no flame is in the picture: the game lays them on the marks fl0 fl1 fl2, as many as are lit, a small one while none is
    lit, m.lit, flame = m.lit, 3, shard.flame; at_ = []; shard.flame = lambda px, x, y, *a: at_.append((x, y))
    try: return _demon(m, at, ang, k, t, hot)
    finally: m.lit, shard.flame = lit, flame; m.fl = at_
ms.FORMS['demon'] = demon_
def box_(m, at, ang, k, t, hot):                     # its dark inside is a layer of its own, hole, laid while it is empty; full, whom it holds shows through the frame. its px carry a ? until the film is done
    lit = m.lit; m.lit = 0; full = _box(m, at, ang, k, t, hot); m.lit = 1; frame = _box(m, at, ang, k, t, hot); m.lit = lit; return {q: c if frame.get(q) == c else '?' + c for q, c in full.items()}
def opened(L):
    q = L.get('shape', {}); hole = {p: c[1] for p, c in q.items() if c[0] == '?'}
    if hole: L['shape'] = {p: c for p, c in q.items() if c[0] != '?'}; L['hole'] = hole
    return L
ms.FORMS['pigeonhole'] = box_
def maker(kind, room=False): return lambda c, x, y, *a: sm.make(c, 52.0 if room else x, y, *a, shape=kind)      # room: the scenes' ways end at the walls of their small stage
def whole(px): return {(round(x), round(y)): v for (x, y), v in px.items()}
def still(kind, f, level, ang=None, big=1.0, warm=24):       # an actor who stands and holds it, his hand at 0,0
    c = Tape(); me = sm.make(c, 88.0, 50.0, level, f, kind); c.me = me; me.shown_ = True; m = c.metal; m.big = big
    for i in range(warm): c.step(); c.t += 1
    if ang is not None: me.deedk = 1.0; me.deed = True; me.ang = ang
    return c, me, m
def extras(m): return {f'fl{i}': (round(x), round(y)) for i, (x, y) in enumerate(m.fl)} if m.name in ('demon', 'banger') and getattr(m, 'fl', None) else {}
def under(L): return {'u' + n: L[n] for n in ('hole', 'shape') if n in L}      # carried it is laid before he is: his hand, arm and head lie over it, as in the scenes
def in_hand(m, me, move, i):                         # round his hand. the tripod stands on the turf: its legs are as long as his hand is high in that move, there it is hung by the hand's x and that height
    h = sm.moves(move, me.dir, me.level)[i].marks['hand'] if m.name == 'tripod' else (0, 0); m.fl = None; px = m.px(h, me.turned_(), 1); m.fl = m.fl and [(x - h[0], y - h[1]) for x, y in m.fl]; return whole({(x - h[0], y - h[1]): c for (x, y), c in px.items()}), h[1]
def hold(kind, f, level):
    c, me, m = still(kind, f, level); out = []
    for i in range(HOLD * 3):
        if i % 3 == 0: px, high = in_hand(m, me, 'idle', 0); out.append(Frame(under(opened({'shape': px})), 6, dict(hand=(0, 0), **extras(m)), num=(f'shape 0 0 {me.turned_() % 360:.0f} {m.len():.1f} 0 1', *([f'stands {high}'] if high else []))))
        c.step(); c.t += 1
    return out
def raised(kind, f, level):                          # in the call, over his head
    c, me, m = still(kind, f, level, -76, .8); me.callk = 1.0; px, high = in_hand(m, me, 'call', 8)
    if high and f != 'right': top = min(y for _, y in px); px, high = {(x, y - top - 5): c for (x, y), c in px.items()}, 0      # seen from the front or behind his arm is up: he lifts it off the turf by its head
    return [Frame(under(opened({'shape': px})), 2, dict(hand=(0, 0), **extras(m)), num=(f'shape 0 0 {me.turned_() % 360:.0f} {m.len():.1f} 0 1', *([f'stands {high}'] if high else [])))]
def struck_behind(kind, f, level):                   # the oldest shape, for its own blow behind him: one picture, all lit, its root at 0,0
    if level < 3: return []
    c, me, m = still(kind, f, level); me.deedk = 1.0; m.stab = 1; a = dict(right=180, down=-90, up=90)[f]; u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); was = dict(ms.ST); f_ = ms.FORMS.get(kind); ms.ST['hot'] = True
    try: return [Frame(opened({'shape': whole(ms.small(m, kind, (0, 0), a, .74))}), 2, extras(m))]
    finally: ms.ST.update(was)
def grab(me):                                        # the claw has one: shut, held 4 frames, swung up over him in 6, down in 3, it opens and lets fly. whom it holds hangs .72 of its length along its angle from the mark hand
    m = me.c.metal; A = P(sink=2, lean=-.18, near=(7, -14), hang=G(-14)); R = shard.out_((19, -12))
    for i in range(4): me.p = me.p.mix(A, .55); m.open = 6 * (i + 1); me.ang += (0 - me.ang) * .5; yield
    yield from me.play(Key(R, 3, 4, 'snap', ang=0, smear=True)); m.open = 4; yield; m.open = -5
    for i in range(4): yield
    me.smearing = True
    for i in range(6): me.p = me.p.mix(P(sink=0, lean=-.2, near=(9, -18), hang=G(-20)), .3); me.ang = -96 * ((i + 1) / 6) ** 1.5; yield
    for i in range(3): me.ang = -96 + 84 * (i + 1) / 3; me.p = me.p.mix(R, .5); yield
    me.smearing = False; m.open = 26; yield; yield from me.settle(6); m.open = 0
def curl(me):                                        # he curls up (4), the shell shuts over him (6, shardfx shut), he is hidden while the game rolls the ball (one frame here, hit roll), it opens (5), he stands
    m = me.c.metal; yield from me.play(Key(P(sink=4, lean=-.1, near=(8, -9), hang=G(-10)), 4, -3, 'both', ang=-60)); m.hide = True; p0 = me.p; C = P(sink=6, lean=-.05, head=(-3, 5), near=(4, -9), hang=G(-10))
    for i in range(6): me.p = p0.mix(C, (i + 1) / 6); yield
    me.hidden = True; me.smearing = True; yield; me.smearing = False; me.hidden = False; me.p = C
    for i in range(5): yield
    m.hide = False; yield from me.settle(7)
def ogre(me): m = me.c.metal; yield from shard.ogre(me.c, me, m, True, 1.0, 'auto')
def spit(me):                                        # what he caught is in the box: he throws it back out. whom it holds stays the game's (mark meal)
    m = me.c.metal; f = shard.Mob(me.c, me.x + 400, me.y, 'crab', 'left'); f.hidden = True; m.lit = 1; m.meal = f; yield from shard.pigeonhole(me.c, me, m, True, 1.0, None); f.hidden = True
def flames(n):                                       # a blow each, n lit before it; where one ends the next begins. each may end in his rest
    def g(me):
        m = me.c.metal
        for i in range(n + 1): m.lit = i; me.cut = me.c.t; yield from shard.demon(me.c, me, m, False, 1.0, None)
        if n < 2: yield from me.settle(5)
    return g
def hurls(me): m = me.c.metal; m.lit = 2; yield from shard.demon(me.c, me, m, True, 1.0, None)
def blow(kind, big):
    if big == 'grab': return grab
    if big and kind in ('crab', 'ogre', 'pigeonhole'): return dict(crab=curl, ogre=ogre, pigeonhole=spit)[kind]
    def g(me): m = me.c.metal; fn = getattr(shard, kind); yield from fn(me.c, me, m, bool(big), 1.0, None, **(dict(at_=me.x + 64) if big and kind == 'collie' else {}))
    return g
def mowed(fr): fr[8].hit, fr[23].hit = 'heavy', 'last'; return fr      # he mows from the one to the other, each foe once
LEAVES = {'crack.<locals>.d': 'crack', 'cobra.<locals>.glob': 'glob', 'pool.<locals>.d': 'pool', 'collie.<locals>.<lambda>': 'hound', 'cone.<locals>.d': 'cone', 'tripod.<locals>.d': 'tripod', 'kite.<locals>.d': 'sail', 'suit.<locals>.d': 'case', 'hurled.<locals>.d': 'flame'}      # what leaves him: the frame that shows it first is its hit
LANDS = dict(collie='heap', tripod='burst')          # and where it lands on its own, while he waits
class Turning(sm.Him_):                              # his hand comes round from his side to where he looks in as many frames as he winds up
    swing = .34
    def tick(s):
        home = s.back and (0 if s.smearing else -1 if s.after is None else s.after + 1) > s.back[0]
        if s.ending and not home: s.deedk += .25 - .11
        elif s.deed and not home: s.deedk = s.deedk - .34 + s.swing if s.deedk < 1 else 1.0
        super().tick(); s.deedk = max(0.0, min(1.0, s.deedk))
BACK = dict(light=(3, .12), light_demon=(2, .12), grab=(5, .15), heavy=(3, .1), heavy_ogre=(9, .09), heavy_banger=(9, .08), light_pigeonhole=(3, .14), heavy_grazer=(3, .1))      # frames he holds the end of a blow, share a frame his hand goes home by
def played(g, kind, f, level, word='light', big=False):
    base, marks, seen, own = sm.numbers, sm.marks, {}, []
    def num(me, recs, aside):
        new = [LEAVES[r.name] for r in recs if r.who is not me and r.name in LEAVES and seen.setdefault(r.who, me.c.t) == me.c.t]; m = me.c.metal; new and kind == 'banger' and setattr(me, 'after', 0); own.append((list(dict.fromkeys(new)) or me.c.stop * [LANDS.get(kind, '')], me.smearing)); return (*base(me, recs, aside), f'reach {16 + m.len():.0f} 14')
    def mk_(me):
        m = me.c.metal; at = me.at; a = math.radians(me.turned_()); M = marks(me); w = m.len(); up = me.lift
        if not m.hide: M.update({k: (x, round(y - up)) for k, (x, y) in extras(m).items()})
        if big and not m.hide: M['end'] = round(at[0] + math.cos(a) * w), round(at[1] + math.sin(a) * w - up)
        if big and kind == 'pigeonhole': M['meal'] = round(at[0] + math.cos(a) * w * .8), round(at[1] + math.sin(a) * w * .8 - up)
        return M
    def mk(*a): me = maker(kind, big)(*a); me.__class__ = Turning; me.sets = big and kind == 'suit'; me.swing = .34 if kind == 'demon' and word == 'light' else .17 if word != 'heavy' else .13; return me
    try: sm.numbers, sm.marks = num, mk_; fr = sm.acted((g,), level, f, mk=mk, hits=False, back=BACK.get(f'{word}_{kind}', BACK.get(word)))
    finally: sm.numbers, sm.marks = base, marks
    own = own[-len(fr):]
    for k, (new, hot), (_, was) in zip(fr, own, [([], False), *own]):       # a blow lands on the frame after its smear
        opened(k.L)
        if big and new and new[0]: k.hit = new[0]
        elif was and not hot and (not big or kind == 'pigeonhole'): k.hit = word
    if kind == 'pigeonhole' and big:                 # it is out: from here on the box is empty again
        q = next(i for i, k in enumerate(fr) if k.hit); [k.marks.pop('meal', None) for k in fr[q:]]; [k.L.pop('hole', None) for k in fr[:q]]; fr[q].hit = 'spit'
    return fr
STOOD = 23, 4                                        # its foot as it stands, from the right: CASE_AT in shardfx_moves.py
def set_down(fr, q):                                 # from the right: his hand on its handle it comes down where it will stand, and when it is shut (34 frames) it goes up into his hand in 4
    def case_at(k): px = k.L['shape']; return max(((t, x, y) for t in range(0, 25, 5) for x in range(8, 28) for y in range(-20, 4)), key=lambda v: sum(px.get((a + v[1], b + v[2])) == c for (a, b), c in case_(v[0]).items()))
    up = q + 34; to = STOOD[0], STOOD[1] - 12; P = {i: case_at(fr[i]) for i in (*range(1, q), *range(up, up + 3))}
    for k in fr[q:up]: k.L.pop('shape', None)
    for i, (t, x, y) in P.items():
        g = EASE['both'](i / (q - 1)) if i < q else 1 - (i - up + 1) / 4; h = fr[i].marks['hand']; hold = {p for p in fr[i].L[''] if math.dist(p, h) < 4.5}; fr[i].L['shape'] = {p: c for p, c in {(a + round(lerp(x, to[0], g)), b + round(lerp(y, to[1], g))): c for (a, b), c in case_(t).items()}.items() if p not in hold}
    return fr
def moves(name, f, level): return thin(made(name, f, level), 16 if f == 'right' else 22)
def made(name, f, level):
    w, _, kind = name.partition('_')
    if w in ('hold', 'up', 'tail'): return dict(hold=hold, up=raised, tail=struck_behind)[w](kind, f, level)
    if kind[:5] == 'demon' and w == 'light': n = int(kind[5:] or 1) - 1; fr = played(flames(n), 'demon', f, level); q = [i for i, k in enumerate(fr) if k.hit]; return fr[q[n - 1] + 2 if n else 0:]
    if kind == 'demonmore': fr = played(hurls, 'demon', f, level, 'heavy', True); a, b = [i for i, k in enumerate(fr) if k.hit]; return fr[a + 1:b + 1]      # 6 frames that go in after the flame has left, once for each flame more
    if name == 'heavy_suit':                        # set down it is the case of shardfx, whole from that frame on: none in his hand till it is shut again
        fr = played(blow(kind, 1), kind, f, level, w, True); q = next(i for i, k in enumerate(fr) if k.hit)
        if f == 'right': return set_down(fr, q)
        [k.L.pop('shape', None) for k in fr[q:q + 4]]; return fr
    if name == 'heavy_grazer': return mowed(played(blow(kind, 1), kind, f, level, w))
    return played(blow(kind, {'heavy': 1, 'grab': 'grab'}.get(w, 0)), kind, f, level, w, w == 'heavy' and kind != 'crab')
def thin(fr, most=16):                               # a picture that differs from the one before by a few px is that one
    last = {}
    for k in fr:
        for n, px in k.L.items():
            o = last.get(n)
            if o and sum(px.get(q) != o.get(q) for q in {*px, *o}) <= min(most, .05 * len(px)): k.L[n] = o
            else: last[n] = px
    return fr
NAMES = (*(f'{w}_{k}' for k in KINDS for w in ('hold', 'light')), 'light_demon2', 'light_demon3', 'grab_crab', *(f'heavy_{k}' for k in KINDS), 'heavy_demonmore', *(f'{w}_{k}' for k in KINDS for w in ('up', 'tail')))
