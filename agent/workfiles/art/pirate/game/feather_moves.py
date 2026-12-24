# feather_moves.py: cutlass and pistol at once: his body moves for the game, the pattern of bare_moves.py. facing right the mockup itself is run
# (feather.py: light, third, walk_on, about, heavy) and every frame's pose taken as it stood; in betweens nobody sees apart share one body (THIN).
# down and up are drawn here as Fronts: written once in his own frame, x < 0 the sword's side facing us; from behind x mirrors, a blow's angle turns by 180
from game import *
import base, man, feather as F
from base import front, low, line, lay, ink
from moves import pistol
SEE = 0                                             # px that must change before an in between gets a body of its own
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'hurt', 'tired', 'light1', 'light2', 'light2_end', 'light3', 'light_held', 'about', 'home',
    'coin_throw', 'coin_known', 'hip_draw', 'hip_bones', 'hip_kick', 'hip_skull', 'blade_catch', 'blade_catch_end', 'whirl_in', 'whirl_bones', 'whirl_skull', 'whirl_out', 'whirl_home', 'blade_pull', 'blade_pull_end')
class Own(Pose):
    """a pose of the strip: his coat as the mockup draws it, long the arm's extra px, open his empty palm, view him seen from another side
    than the move's own (the whirl), turned the picture mirrored, front a Front instead of the pose"""
    def __init__(s, p, long=0, open=False, view=None, turned=False, front=None):
        s.__dict__.update(vars(p)); s.long, s.open, s.view, s.turned, s.front = long, open, view, turned, front
        for n, w in (('near', 0), ('far', 1)):       # the hand no farther than the arm: held here, so the marks read the same place
            h = getattr(s, n)
            if h: sh = SHOULDER.get(view, SHOULDER['right'])[w]; k = 0 if view in ('down', 'up') else s.lean; setattr(s, n, reach((sh[0] - sh[1] * k * .6, sh[1] + round(s.sink)), h, 12 + long))
PALM_ = {(x, y): v for y, r in enumerate(('o......', 'oo....o', '.oooooo', '.uuuuu.'), -2) for x, v in enumerate(r, -1) if v != '.'}
def own_cell(f, level, hatname, p, held_=None, off_=None):
    if not isinstance(p, Own): return man.cell(f, level, hatname, p, held_, off_)
    if f == 'up' and p.view: p = seen('up', copy.copy(p))                  # game.py has mirrored his hands: back
    if p.front: q = front(p.view, level, hatname, p.front)
    elif p.view in ('down', 'up'): q = man.cell(p.view, level, hatname, p)
    else:
        out_, over = F.clad(level, p, None, None); put_head(out_, 'right', level, hatname, p); [lay(out_, g) for g in over]; q = Cell(tidy(out_), True)
        if p.open: x, y = arm('right', level, p.near, 0, p)[2]; q.px.update(ink({(x + a, y + b): v for (a, b), v in PALM_.items()}))
    return q.flip() if p.turned else q
base.cell = own_cell
class Gun(float): "the angle of a pistol out of his coat, in either hand: the whirl's, not his blade's"
# the strip, run without being drawn: a Snap a frame he is seen in
class Snap:
    def __init__(s, me):
        s.pose = Own(me.live(), me.long, me.open, me.view, me.f < 0); s.wide = me.wide; s.hit = ''; s.tag = me.tag
        if me.view: s.ang, s.ang2 = ((Gun(g[1]) if g else None) for g in me.hold2)
        else: s.ang = me.scr(me.ang + me.pl * 2)[0] if me.show or me.sweeps else None; s.ang2 = me.ang2 if me.offhand else None
        if WANT is not None: WANT.append((me.level, s, naked(me)))
WANT = None                                         # a list: the strip's own body goes in beside each Snap (the proof)
def naked(me):
    keep = me.show, me.offhand, me.hold2, me.wide; me.show, me.offhand, me.hold2, me.wide = False, None, (None, None), 0; q = me.cell().px; me.show, me.offhand, me.hold2, me.wide = keep; return q
def tagged(me, tag, gen):
    me.tag = tag; yield from gen
def filmed(level, foes, *deeds):                    # deeds: (tag, fn(me, foes) -> script) one after the other
    c = F.Stage(seed=1); me = F.Rogue(c, 88, 70, level); L = [F.branded(F.Foe(c, x, y, big), c) for x, y, big in foes]; snaps = []; me.tag = 'idle'; me.sweeps = False; c.end = None
    def script():
        for tag, fn in deeds: yield from tagged(me, tag, fn(me, L))
        me.tag = None
    me.draw = lambda sc: me.tag and snaps.append(Snap(me)); c.run(script(), n=230); return snaps
def cut(snaps, *names):                             # names: (name, frames), the last takes the rest
    out_ = {}; i = 0
    for n, k in names: out_[n] = snaps[i:i + k] if k else snaps[i:]; i += k or 0
    return out_
def named(S, **at): [setattr(S[i], 'hit', n) for n, i in at.items()]; return S
@functools.lru_cache(maxsize=None)
def strip_(level):                                  # {move: [Snap, ..]} facing right
    tag = lambda S, t: [q for q in S if q.tag == t]; o = {}
    S = filmed(level, (), ('idle', lambda me, L: me.stand(48)), ('light1', lambda me, L: F.light(me)), ('home', lambda me, L: F.home(me, 6)), ('light2', lambda me, L: F.light(me, True)), ('light2_end', lambda me, L: F.home(me, 6)), ('light3', lambda me, L: F.third(me)), ('-', lambda me, L: F.home(me, 6)))
    for n in ('idle', 'light1', 'home', 'light2', 'light2_end', 'light3'): o[n] = tag(S, n)
    named(o['light1'], shot=6, cut=8); named(o['light2'], shot=6, cut=8); named(o['light3'], shot=9, cut=11)
    o['light_held'] = named(tag(filmed(level, (), ('light_held', lambda me, L: F.walk_on(me))), 'light_held')); H = o['light_held']; [setattr(H[i], 'hit', n) for i, n in ((5, 'shot'), (7, 'cut'), (14, 'shot'), (16, 'cut'), (27, 'shot'), (29, 'cut'))]
    o['about'] = named(tag(filmed(level, ((118, 70, True),), ('about', lambda me, L: F.about(me, L[0]))), 'about'), cut=8, shot=17)
    foe = lambda *x: tuple((88 + a, 70, True) for a in x); heavy = lambda face: lambda me, L: F.heavy(me, face); pull = ('blade_pull', lambda me, L: F.pulls(me))
    A = filmed(level, foe(52), ('heavy', heavy('tail')), pull, ('blade_pull_end', lambda me, L: F.home(me, 6))); o['blade_pull'], o['blade_pull_end'] = tag(A, 'blade_pull'), tag(A, 'blade_pull_end')
    o.update(cut(tag(A, 'heavy'), ('coin_throw', 19), ('coin_known', 3), ('hip_draw', 2), ('hip_bones', 4))); o['hip_bones'][0].hit = 'shot'; o['coin_known'][0].hit = 'known'; o['coin_throw'][5].hit, o['coin_throw'][8].hit = 'stuck', 'coin up'
    B = filmed(level, foe(52), ('heavy', heavy('head')), ('blade_catch_end', lambda me, L: F.home(me, 5))); o['blade_catch_end'] = tag(B, 'blade_catch_end'); B = tag(B, 'heavy')[24:]; o.update(cut(B, ('hip_kick', 2), ('hip_skull', 12), ('blade_catch', 0))); [setattr(o['hip_skull'][i], 'hit', 'shot') for i in (0, 3, 6, 9)]; o['blade_catch'][5].hit = 'cut'
    for face, move in (('tail', 'whirl_bones'), ('head', 'whirl_skull')):
        W = tag(filmed(level, foe(46, -46), ('heavy', heavy(face))), 'heavy')[21:]; n = 4; i = next(i for i, q in enumerate(W) if q.pose.view == 'down')
        if face == 'tail': o['whirl_in'] = W[:i]
        o[move] = W[i:i + (4 if level > 1 else 8)]; [setattr(q, 'hit', 'shot') for q in o[move][1::4]]
        if face == 'tail': o['whirl_out'] = [q for q in W[i + 4:] if q.pose.view == 'down'][-2:]; k = max(i for i, q in enumerate(W) if q.pose.view == 'down') + 1; o['whirl_home'] = W[k:k + 5]
    man.ARM = 16; return o
def far_apart(a, b): return sum(a.get(q) != b.get(q) for q in set(a) | set(b))
LAID, KEPT = {}, {}                                           # {level: [(pose, px), ..]} the bodies laid so far, in the order of NAMES
def thinned(level, S, loose=False):                 # an in between takes the nearest body already laid when less than SEE px part them; the first, the last and a blow keep theirs
    out_ = []; kept_ = KEPT.setdefault(level, [])
    for i, q in enumerate(S):
        px = own_cell('right', level, 'feather', q.pose).px; key = (q.hit or i in (0, len(S) - 1)) and not loose or q.pose.view or q.pose.turned; d, n = min(((far_apart(px, k[1]), j) for j, k in enumerate(kept_)), default=(999, 0))
        if d > (0 if key else SEE): n = len(kept_); kept_.append((q.pose, px))
        out_.append(Frame(kept_[n][0], 2, q.ang, q.ang2, False, q.pose.view is None and q.ang2 is not None, q.hit))
    return joined(out_)
def joined(L):                                      # equal frames are one that stands longer
    out_ = []; r = lambda v: None if v is None else round(v)
    for k in L:
        o = out_[-1] if out_ else None
        if o and o.pose is k.pose and r(o.ang) == r(k.ang) and r(o.ang2) == r(k.ang2) and not k.hit: o.ticks += k.ticks
        else: out_.append(copy.copy(k))
    return out_
# his base moves with both hands full, facing right: base.py's gaits, the hands of his stand swung as Rogue.go swings them
ST = F.STAND
def gait(level, i, run):
    v = math.sin(i / 8 * math.tau); p = stride('right', i, run); n, r = ST[level].near, ST[level].far; w = 11 if run else 6
    p.near, p.far = (n[0] + 1.4 * v - run, n[1] + p.sink), (r[0] - 1.6 * v, r[1] + p.sink); return Frame(Own(p), 3 if run else 5, -62 - 16 * run + w * v, -152 - 1.4 * w * v, False, True)
def based(level, name):
    if name in ('walk', 'run'): return [gait(level, i, name == 'run') for i in range(8)]
    n, _, pose = ACTS[name]; P = [pose('right', i) for i in range(n)]
    hand = dict(dash=(((-9, -7), (9, -8), 168, -14),) * 5, land=(((-8, -9), (9, -9), 190, -20), ((-9, -7), (9, -7), 196, -8), ((-8, -6), (9, -7), 190, -10), ((-2, -5), (3, -9), 230, -60), ((7, -6), (-6, -7), 290, -140), (ST[level].near, ST[level].far, 298, -152)),
        hurt=(((7, -15), (-9, -13), -30, 200), ((8, -10), (-8, -10), -20, 206), ((8, -5), (4, -6), 6, 60), ((8, -4), (4, -5), 10, 64), ((9, -6), (-6, -7), -36, 200)), tired=(((9, -5), (4, -4), 4, 72),) * 4)[name]
    out_ = []
    for p, (a, b, c, d) in zip(P, hand): p.near, p.far = a, b; out_.append(Frame(Own(p), dict(dash=3, land=4, hurt=4, tired=10)[name], c, d, False, True))
    return out_
# down and up: a pose is a dict (spec) in his own frame: S the sword hand, G the pistol hand as (x, y, elbow x, elbow y, 'back' when it lies behind his body),
# the rest a Front's; mixed on the way from one to the next, so every tick of a wind up and a blow has a body of its own
SOLE = ('.www.', 'wuuuw', 'wuuuw', 'wuuuw', '.kkk.', '.uuu.')
OPEN_ = ('......o.', 'o.....oo', 'oooooooo', '.uuuuuu.')            # held out flat, facing us to the picture's left: finger tips up at its end, the thumb by the wrist
class Kin(Front):
    """a Front with more to him. back: his coat closed where the head goes up the screen; boot (hip, foot, how): a leg flung out, how 'under' his coat,
    'over' it, or 'side': the boot itself seen from the side; palm: the sword hand open, a coin's width"""
    def own(s, level, f):
        px = front(f, level, 'feather', s).px; o = {}
        if s.boot and s.boot[2] != 'over': s.leg_(o)
        lay(o, px)
        if s.back:
            for y in range(low(-13, s.sink), low(-5, s.sink) + 1):
                for x in range(-8, 8): o.setdefault((x + round(s.x), y), 'w' if x > 5 or x in (-1, 0) else 'r')
        if s.boot and s.boot[2] == 'over': s.leg_(o)
        if s.palm:
            x, y = hands(f, level, s)[0]; o = {p: c for p, c in o.items() if not (c in 'ou' and max(abs(p[0] - x), abs(p[1] - y)) < 2)}
            lay(o, ink({(x + (i - 6 if f == 'down' else 5 - i), y + j - 2): c for j, r in enumerate(OPEN_) for i, c in enumerate(r) if c != '.'}))
        return base.sound(ink(o)).px
    def leg_(s, o):
        a, b, how = s.boot; px = {}; d = math.hypot(b[0] - a[0], b[1] - a[1]); u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; line(px, a, b, 4, 'bnnn'); line(px, (b[0] - u * 3, b[1] - v * 3), b, 5 if how == 'side' else 4, 'w')
        if how == 'side': line(px, (b[0], b[1] - 1), (b[0] + u, b[1] + 4), 3, 'wwu')
        else: px.update({(round(b[0]) - 2 + x, round(b[1]) + y): c for y, r in enumerate(SOLE) for x, c in enumerate(r) if c != '.'})
        lay(o, ink(px))
def bent(q, i, name):                               # from behind, over his knees
    b = q.sink - 2; q.bow = 0; q.sink = 3 + b; q.head = (0, 3); q.hat = (0, 0); return q
BLANK = dict(sink=0, head=(0, 0), hat=(0, 0), x=0, tilt=0, legs=((0, 0, ''), (0, 0, '')), tail=(0, 0), plait=(0, 0), swing=0, lift=0, wave=0, open=0, short=0, curl=0, skirt=0, back=0, boot=None, palm=0, fly=0)
def spec(S, G, **k): return dict(BLANK, S=(*S, '')[:5], G=(*G, '')[:5], **k)
def mix(a, b, k, **over):
    m = lambda u, v: (v if k >= .5 else u) if u is None or v is None or isinstance(u, str) else tuple(map(m, u, v)) if isinstance(u, tuple) else u + (v - u) * k
    o = {n: m(a[n], b[n]) for n in a}; o['skirt'], o['palm'], o['back'] = (a, b)[k >= .5]['skirt'], (a, b)[k >= .5]['palm'], a['back'] or b['back']; o.update(over); return o
def also(a, **over): return dict(a, **over)
def built(f, q):                                    # a spec stands on the picture: from behind his sides change places
    m = 1 if f == 'down' else -1; pair = lambda t: t if m > 0 else (t[1], t[0]); arm_ = lambda t: ('to', m * t[0], t[1], m * t[2], *t[3:]); o = Kin()
    o.__dict__.update({n: v for n, v in q.items() if n not in 'SG'}); o.arms = pair((arm_(q['S']), arm_(q['G']))); o.legs = pair(tuple((m * l[0], *l[1:]) for l in q['legs'])); o.head, o.hat = (m * q['head'][0], q['head'][1]), (m * q['hat'][0], max(-1, q['hat'][1]))      # never a big forehead
    o.x, o.tilt, o.swing = m * q['x'], m * q['tilt'], m * q['swing']; o.tail = pair(q['tail']); o.plait = tuple(m * p for p in pair(q['plait'])); o.boot = q['boot'] and (*((m * p[0] - (m < 0), p[1]) for p in q['boot'][:2]), q['boot'][2]); return o
WIDE_ = ((-2, 0, ''), (2, 1, '')); APART = ((-3, 0, ''), (3, 1, '')); LUNGE = ((-2, 0, 'far'), (1, 2, 'knee')); GONE = ((-1, -2, ''), (1, -1, 'far'))
# up the screen: the head goes 3 px up, his back stretches after it, the tails trail apart down the screen, between them the rear leg, its sole at us
UP = dict(sink=1, head=(1, -4), legs=GONE, lift=-1, skirt=1, back=1, plait=(-2, 2), boot=((3, -4), (5, 1), 'over'))
@functools.lru_cache(maxsize=None)
def specs(f):
    d = f == 'down'; o = {}; T = spec
    o['stand'] = T((-14, -9, -13, -6), (13, -10, 14, -6))
    # the first light: over his shoulder and down the way he looks
    o['w1'] = T((-12, -20, -14, -13), (9, -6, 13, -8), sink=1, head=(1, 0), x=-1, legs=WIDE_, plait=(-1, -1)) if d else T((-14, -13, -15, -8), (11, -16, 14, -10), sink=1, head=(1, 1), x=-1, legs=WIDE_, plait=(-1, -1), tail=(1, 1))
    o['s1'] = T((-3, -3, -11, -5), (12, -8, 14, -8), sink=3, head=(0, 3), hat=(0, -1), legs=LUNGE, tail=(6, 6), lift=5, plait=(-2, 2), short=1, open=1) if d else T((-14, -24, -15, -15), (15, -12, 13, -8), tail=(6, 6), **also(UP, head=(3, -4), tilt=.05))
    # the second: out of the low far hip, across and out to his side
    o['w2'] = T((3, -5, -9, -4), (17, -14, 14, -8), sink=4, head=(2, 2), x=1, legs=WIDE_, tail=(2, 1), plait=(1, 1), swing=1) if d else T((20, -7, 9, -5, 'back'), (13, -19, 15, -12), sink=3, head=(2, 1), x=1, legs=WIDE_, tail=(1, 2), plait=(1, 1), swing=1)
    o['s2'] = T((-16, -12, -13, -8), (9, -5, 13, -8), head=(-1, 0), hat=(1, -1), x=-1, legs=LUNGE, tail=(5, 3), lift=4, plait=(2, 3), open=1) if d else T((-16, -10, -13, -7), (10, -19, 14, -12), **also(UP, sink=0, head=(-1, -3), hat=(1, 0), x=-1, plait=(2, 3), swing=2, boot=((3, -4), (6, 1), 'over')), tail=(6, 4))
    # the third: both hands back, then both straight ahead
    o['w3'] = T((-15, -14, -14, -10), (14, -12, 14, -8), sink=3, legs=WIDE_, tail=(1, 1), plait=(1, -1)) if d else T((-15, -11, -15, -7), (15, -10, 15, -7), sink=3, head=(0, 1), legs=WIDE_, tail=(1, 1), plait=(1, -1))
    o['s3'] = T((-3, -1, -12, -5), (4, -1, 12, -5), sink=4, head=(0, 3), hat=(0, -1), legs=LUNGE, tail=(8, 8), lift=8, plait=(-3, 3), short=2, open=2) if d else T((-14, -24, -15, -15), (14, -23, 15, -14), **also(UP, head=(0, -4), plait=(-3, 3), lift=0), tail=(9, 9))
    # after the last shot of the light behind: he straightens under the kick, the gun up by his shoulder
    o['kick'] = T((-13, -7, -14, -8), (12, -14, 14, -8), sink=0, head=(-1, -1), hat=(0, -1), legs=WIDE_, tail=(2, 2), lift=1, plait=(1, 1)) if d else T((-14, -9, -14, -8), (13, -15, 14, -9), sink=1, head=(-1, 0), legs=WIDE_, tail=(2, 2), plait=(1, 1))
    # the coin: the blade goes into the turf beside him, up it goes off his thumb, he looks after it, the hand opens under it
    o['raise'] = T((-13, -21, -15, -14), (12, -8, 14, -7), legs=WIDE_, tail=(1, 1), lift=1)
    o['plunge'] = T((-14, -15, -14, -11), (12, -7, 14, -8), sink=2, head=(-1, 2), hat=(0, -1), x=-1, legs=WIDE_, tail=(2, 2), lift=2, plait=(1, -1))
    o['wide'] = T((-6, -9, -13, -7), (12, -7, 14, -8), head=(0, 1), legs=WIDE_) if d else T((-13, -11, -14, -8), (12, -7, 14, -8), legs=WIDE_)
    o['thumb'] = T((-15, -18, -15, -12), (12, -7, 14, -8), head=(1, -1), hat=(0, 1), tilt=.04, legs=WIDE_, tail=(1, 1), lift=1, plait=(1, 1)) if d else T((-15, -20, -15, -13), (12, -7, 14, -8), head=(1, 1), hat=(0, 1), legs=WIDE_, tail=(1, 1), lift=1, plait=(1, 1))
    o['palm'] = T((-17, -10, -14, -6), (13, -5, 14, -8), sink=1, head=(-1, 2), x=0, legs=WIDE_, tail=(1, 1), palm=1) if d else T((-18, -13, -14, -8), (13, -5, 14, -8), sink=1, head=(-1, 0), legs=WIDE_, tail=(1, 1), palm=1)
    # from the hip, the free hand over the hammer
    o['fan'] = T((-1, -8, -11, -6), (6, -5, 13, -7), sink=1, head=(0, 1), legs=WIDE_, tail=(3, 3), lift=2) if d else T((4, -18, -13, -13), (11, -17, 14, -11), sink=1, head=(-1, 0), legs=WIDE_, tail=(2, 2), lift=1)
    o['fanned'] = T((-12, -16, -14, -11), (9, -9, 14, -7), head=(0, -1), hat=(0, -1), legs=WIDE_, tail=(5, 5), lift=3, plait=(2, -2)) if d else T((-14, -14, -14, -9), (13, -13, 14, -8), head=(0, 1), hat=(0, -1), legs=WIDE_, tail=(4, 4), lift=2, plait=(2, -2))
    # the skull: his heel sends the blade up, then four ways to stand under the gun
    o['boot'] = T((-10, -20, -14, -14), (11, -7, 14, -7), sink=1, head=(2, 1), x=2, tilt=.07, legs=((9, 0, 'far'), (0, 1, '')), tail=(2, 4), lift=3, plait=(-3, -2), boot=((-5, -5), (-17, -7), 'side')) if d else T((-13, -19, -15, -13), (16, -16, 15, -9), sink=1, head=(1, -1), x=2, tilt=.07, legs=((9, -1, 'far'), (0, 0, '')), tail=(4, 2), lift=3, plait=(-3, -2), boot=((-4, -4), (-12, 0), 'over'))
    o['wild0'] = T((-13, -14, -14, -10), (7, -4, 13, -7), sink=2, head=(0, 3), hat=(0, -1), legs=LUNGE, tail=(7, 7), lift=6, plait=(-2, 2), short=1, open=1) if d else T((-16, -10, -14, -7), (13, -20, 15, -12), **also(UP, head=(0, -4)), tail=(7, 7))
    o['wild1'] = T((-14, -18, -15, -12), (13, -8, 14, -7), head=(-2, -1), hat=(-1, -2), x=-2, tilt=-.08, legs=((-1, 1, ''), (2, -2, 'knee')), tail=(4, 9), lift=7, plait=(4, 4), open=1) if d else T((-14, -17, -15, -12), (13, -17, 14, -11), head=(-2, 1), hat=(-1, -1), x=-2, tilt=-.08, legs=((-1, 1, ''), (2, -2, 'sole')), tail=(4, 8), lift=5, plait=(4, 4), open=1)
    o['wild2'] = T((-15, -9, -14, -7), (4, -3, 12, -5), sink=5, head=(1, 4), hat=(0, -1), x=1, legs=((-4, 0, ''), (4, 1, '')), tail=(10, 8), lift=8, plait=(-3, -2), short=1, open=3) if d else T((-15, -8, -14, -6), (12, -18, 14, -11), sink=4, head=(1, 0), x=1, legs=((-4, 0, ''), (4, 1, '')), tail=(8, 6), lift=6, plait=(-3, -2), open=3)
    o['wild3'] = T((-15, -13, -15, -9), (3, -7, 12, -7), sink=1, head=(2, 0), hat=(1, -1), x=2, tilt=.07, legs=((-2, -2, 'knee'), (1, 1, '')), tail=(8, 3), lift=6, plait=(-4, -3), open=1) if d else T((-16, -12, -15, -8), (14, -18, 15, -11), sink=1, head=(1, -1), hat=(1, 0), x=2, tilt=.07, legs=((-2, -2, 'sole'), (1, 1, '')), tail=(7, 3), lift=5, plait=(-4, -3), open=1)
    o['spent'] = T((-8, -17, -14, -12), (11, -11, 14, -7), sink=1, hat=(0, -2), legs=WIDE_, tail=(5, 5), lift=4, plait=(2, -2)) if d else T((-14, -18, -14, -12), (12, -12, 14, -8), sink=1, head=(0, 1), hat=(0, -2), legs=WIDE_, tail=(4, 4), lift=3, plait=(2, -2))
    o['catch'] = T((-11, -22, -15, -15), (12, -7, 14, -8), head=(1, -1), hat=(0, 1), legs=WIDE_, tail=(2, 2), lift=2, plait=(1, 1)) if d else T((-14, -22, -16, -14), (12, -7, 14, -8), head=(1, 1), hat=(0, 1), legs=WIDE_, tail=(2, 2), lift=2, plait=(1, 1))
    o['pull'] = T((-14, -14, -14, -10), (12, -9, 14, -7), sink=2, head=(-1, 2), x=-1, legs=WIDE_, plait=(1, 0), tail=(1, 1))
    # the whirl: both hands under the coat; then one arm down the screen, one up it
    o['coil'] = T((-4, -7, -12, -5) if d else (-9, -7, -14, -7), (4, -7, 12, -5) if d else (9, -7, 14, -7), sink=4, head=(0, 3), legs=WIDE_, plait=(1, -1), tail=(2, 2))
    o['draw'] = T((-8, -8, -13, -6), (8, -8, 13, -6), sink=2, head=(0, 1), legs=WIDE_, tail=(5, 5), lift=3)
    up_, dn_ = (-13, -20, -15, -13), (8, -4, 14, -7); o['ahead'] = T(up_ if d else (-8, -4, -14, -7), dn_ if d else (13, -20, 15, -13), sink=3, head=(0, 1), legs=APART, tail=(7, 7), lift=6, plait=(2, 2), open=2)
    o['shook'] = T((-15, -17, -15, -11) if d else (-15, -7, -15, -9), (11, -8, 14, -7) if d else (15, -17, 15, -11), sink=2, hat=(0, -1), legs=APART, tail=(6, 6), lift=5, plait=(3, 1), open=2, wave=3)
    o['flung'] = T((-16, -11, -13, -8), (16, -11, 13, -8), sink=2, legs=APART, tail=(6, 6), lift=5, open=2, plait=(-1, 1), wave=5)
    return o
FLAT = .68                                          # what lies flat along the field looks shorter up and down the screen
def flat(a): a = math.radians(a); return round(20 / math.hypot(math.cos(a), math.sin(a) / FLAT)) * 5
def laid(f, name, level):
    """a move facing down or up: [Frame, ..]. a blow's angles are written facing down and turned by 180 from behind; a thing held up at the kick of a shot
    points at the eye from the front (KICKED short), stands in the picture from behind"""
    P = specs(f); d = f == 'down'; o = []; turn = 0 if d else 180; rest_ = lambda a: a if d else -180 - a; rs, rg = -118, -52; behind = (not d, not d); over_ = (d, not d); kin = lambda q: built(f, P[q] if isinstance(q, str) else q)
    def fr(q, a=None, b=None, hit='', la=None, lb=None, n=1, back_=behind, seen_=False):     # la, lb: how long blade and pistol look, None: flat; seen_: the angles as they are on the picture
        t = 0 if seen_ else turn; w = lambda v: None if v is None else v + t; l = lambda v, k: 100 if v is None else flat(v) if k is None else k; o.append(Frame(q if isinstance(q, (Front, Own)) else kin(q), 2 * n, w(a), w(b), *back_, hit, long=l(a, la), long2=l(b, lb)))
    kicks_ = (35, 45, 55, 60, 65, 65, 65) if d else (100, 95, 90, 85, 80, 75, 70)
    def wound(p, q, n, A, B, deep=1, first=0, la=None, lb=None, back_=over_, way={}):     # out of p into the wind up q: four ticks or six on the way, then he sinks into it, the coat after him; first: the frames left out, way: his sword hand on the way, by frame
        if first: A, B, la, lb = (L and (L[0], L[0], *L[2:]) for L in (A, B, la, lb))
        on = (.4, .75, .95, 1, 1, 1, 1, 1, 1) if n > 6 else (.45, .85, 1, 1, 1, 1); w = P[q]; tl, pl = w['tail'], w['plait']; x = pl[0] or 1
        for i in range(first, n):
            k = on[i - first]; e = max(0, i - n + 3) / 2; z = mix(P[p], w, k); z['S'] = w['S'] if i and w['S'][4] else z['S']; z['sink'] += deep * e; z['S'] = way.get(i, z['S']); z['S'] = (z['S'][0], z['S'][1] + e * .6, *z['S'][2:]); late = (3, 4, 3, 2, 1, 1, 0, 1, 1)[i]
            z['tail'] = (tl[0] + late, tl[1] + late * .7); z['lift'] = w['lift'] + late * .5; z['plait'] = (pl[0] - x * (2.5 - i * .7 if i < 5 else -.8), pl[1] - x * (2.5 - i * .7 if i < 5 else -.8)); z['wave'] = i
            fr(z, A[i], B[i], la=la and la[i], lb=lb and lb[i], back_=back_)
    def settled(q, n, e=1.0, hand=(0, 0), off_=(0, 0)):      # n frames of a blow that stands: the cloth reaches its widest, falls and swings, he rises e px of it
        L = []; w = P[q] if isinstance(q, str) else q
        for i in range(n):
            k = i / max(1, n - 1); c = (0, 1, .4, -.6, -1.4, -2, -2.5)[round(k * 6) if n > 3 else i]; y = math.sin(i * 1.4)
            L.append(also(w, tail=tuple(max(2.0, t + c * (1 + t / 8) + s * y * .8) for t, s in zip(w['tail'], (1, -1))), lift=max(-2, w['lift'] + c * .7 * (1 if d else -.3)), plait=tuple(p * (1 - .7 * k) + y * .8 for p in w['plait']), wave=2 * i, swing=w['swing'] + y * (0 if d else 1.2),
                head=(w['head'][0], w['head'][1] + (-e if w['head'][1] > 0 else e) * k), S=(w['S'][0] + hand[0] * k, w['S'][1] + hand[1] * k, *w['S'][2:]), G=(w['G'][0] + off_[0] * k, w['G'][1] + off_[1] * k, *w['G'][2:])))
        return L
    aim_ = (-62, 78, 80, 82, 84, 87) if d else (60, 66, 72, 78, 83, 87); at_eye = (55, 30, 42, 54, 62, 68) if d else (90, 85, 80, 75, 70, 68)      # the muzzle comes past the eye
    flung_ = also(P['s1'], G=(18, -9, 14, -7, 'back') if d else (17, -6, 15, -9, '')); caught = settled(flung_, 5, 1.2, (-1, -1) if d else (-2, 3), (0, 1))      # the blade caught and brought down, the pistol's arm thrown back
    def light1(first=0, n=5):
        if d: wound('stand', 'w1', 6, (-114, -106, -98, -92, -87, -84), aim_, 1.4, first, (100, 95, 88, 80, 72, 68), at_eye)
        else: wound('stand', 'w1', 6, (-252, -265, -83, -85, -86, -84), aim_, 1.4, first, (75, 32, 35, 55, 66, 68), at_eye)      # back over his shoulder, its point past the eye
        fr(mix(P['w1'], P['s1'], .5, tail=(4, 4), lift=2, S=(-15, -13, -14, -10, '') if d else (-15, -15, -14, -9, '')), -165, 90, 'shot')
        for i, q in enumerate(settled('s1', 5, 1.2, (-1, -1) if d else (-2, 3), (0, -1))[:n]): fr(q, (-258, -266, -268, -269, -270)[i], (90, 84, 80, 76, 74)[i] if d else (78, 72, 68, 66, 64)[i], 'cut' if i == 1 else '', lb=kicks_[i])
    def light2(p='stand', first=0, n=5):
        held_ = p != 'stand'; A = ((84, 84, 66, 48, 32, 18) if held_ else (206, 168, 124, 72, 34, 18)) if d else (-282, -282, -308, -330, -344, -352) if held_ else (-274, -298, -318, -334, -345, -352)      # up: it goes round ahead of him to his other side
        wound(p, 'w2', 6, A, (90, 90, 89, 88, 88, 88) if d and held_ else aim_ if d else (70, 74, 78, 82, 86, 88), .6, first, None if d else (80, 75, 75, 90, None, None), (60, 60, 56, 52, 52, 55) if d and held_ else at_eye, back_=(False, False) if d else (True, True), way={} if d else {0: (-12, -9, -13, -7, ''), 1: (3, -11, -9, -8, 'back'), 2: (18, -10, 8, -7, 'back')})
        fr(mix(P['w2'], P['s2'], .55, tail=(4, 4), lift=2, S=(-8, -4, -13, -5, '') if d else (-14, -14, -14, -9, '')), 112 if d else 132, 90, 'shot', back_=(False, not d))
        for i, q in enumerate(settled('s2', 5, 2 if d else 1, (2, 3), (1, 0))[:n]): fr(q, (196, 212, 215, 217, 218)[i], (90, 84, 80, 78, 76)[i], 'cut' if i == 1 else '', lb=kicks_[i], back_=(False, not d))
    def third(p='stand', first=0, n=9, about_=False):
        held_ = p != 'stand'; A = (-122, -116, -110, -103, -96, -90, -86, -83, -81) if d else (-125, -112, -102, -95, -90, -86, -84, -82, -81) if held_ else (-254, -266, -84, -86, -88, -88, -86, -84, -81); la = (100, 96, 92, 88, 84, 80, 76, 74, 72) if d else (85, 78, 74, 72, 72, 72, 72, 72, 72) if held_ else (75, 32, 35, 55, 66, 72, 72, 72, 72)
        B = (44, 38, 32, 28, 26, 24, 23, 22, 22) if not d else (60, 46, 36, 30, 26, 24, 23, 22, 22) if held_ else (-34, -10, 8, 18, 22, 23, 23, 22, 22); pick = lambda L: L if n == 9 else L[3:] if d and L is A or L is la and d else (*L[:n - 1], L[-1])
        wound(p, 'w3', n, pick(A), pick(B), 1.6, first, pick(la), (100,) * n)
        fr(mix(P['w3'], P['s3'], .5, S=(-16, -9, -14, -8, ''), G=(10, -8, 14, -8, '') if d else (13, -17, 15, -11, '')), -185, 80, '' if about_ else 'shot')
        for i, q in enumerate(settled('s3', 9, 1.8, (-1, -1) if d else (-1, 2), (1, -1) if d else (1, 2))): fr(q, (-260, -267, -268, -269, -270, -270, -270, -270, -270)[i], 88, 'cut' if i == 1 else '', lb=None if about_ else (kicks_ + (68, 68))[i])
    if name == 'idle':                               # the breath first, coat and plaits 12 ticks after it, as from the side
        for n, y, late in ((18, 0, 0), (6, 1, 0), (12, 1, 1), (6, 0, 1), (6, 0, .5)): fr(also(P['stand'], head=(0, y), plait=(-late, late), open=late if d else 0, tail=(late, late), swing=0 if d else late), rest_(rs), rest_(rg), la=100, lb=100, n=n, back_=behind, seen_=True)
    if name in ('walk', 'run'):
        run = name == 'run'
        for i in range(8):
            v = math.sin(i / 8 * math.tau); q = stride(f, i, run); s = q.sink; m = 1 if d else -1; w = 11 if run else 6; S, G = ('to', m * (-14 + .6 * v), -8 - 1.6 * v, m * -13, -6), ('to', m * (13 + .6 * v), -9 + 1.6 * v, m * 14, -6)
            q.arms = (S, G) if d else (G, S); o.append(Frame(q, 3 if run else 5, rest_(rs + 14 * run * (1 if d else -1) - w * v), rest_(rg - 1.4 * w * v), not d, not d))
    if name in ('dash', 'land', 'hurt', 'tired'):
        n, _, pose = ACTS[name]; t = dict(dash=3, land=4, hurt=4, tired=10)[name]; m = 1 if d else -1
        A = dict(dash=(((-15, -10, -13, -7), (11, -6, 14, -7), -112, 80), ((-16, -9, -13, -7), (9, -3, 14, -6), -104, 84), ((-16, -10, -13, -7), (8, -2, 14, -5), -98, 86), ((-16, -9, -13, -7), (8, -2, 14, -5), -100, 86), ((-15, -9, -13, -7), (10, -4, 14, -6), -106, 82)) if d else (((-15, -6, -13, -8), (13, -14, 14, -9), 72, -108), ((-16, -5, -13, -8), (12, -18, 15, -11), 78, -102), ((-16, -4, -13, -8), (12, -19, 15, -12), 82, -100), ((-16, -5, -13, -8), (12, -19, 15, -12), 80, -98), ((-15, -6, -13, -8), (12, -16, 14, -10), 74, -104)),
            land=(((-15, -12, -13, -8), (14, -11, 13, -8), -132 if d else -208, 36 if d else -42), ((-14, -6, -14, -9), (13, -7, 14, -9), 196, -20), ((-14, -6, -14, -9), (13, -7, 14, -9), 190, -24), ((-14, -7, -14, -8), (13, -8, 14, -8), 214, -40), ((-14, -8, -13, -7), (13, -9, 14, -6), 236, -50), ((-14, -9, -13, -6), (13, -10, 14, -6), 242, -52)),
            hurt=(((-15, -16, -14, -10), (15, -17, 14, -10), -150, -30), ((-15, -11, -14, -9), (15, -12, 14, -9), -160, -20), ((-13, -5, -14, -8), (12, -5, 14, -8), 160, 24), ((-13, -4, -14, -8), (12, -4, 14, -8), 156, 28), ((-14, -7, -13, -7), (13, -8, 14, -6), 214, -30)), tired=(((-11, -4, -14, -8), (11, -4, 14, -8), 168, 40),) * 4)[name]
        for i in range(n):
            q = pose(f, i)
            if name == 'hurt' and i < 2: q.hat, q.tilt = (q.hat[0], 0), q.tilt * 1.7           # the hat tips on his head, it never leaves it
            if q.bow: q = bent(q, i, name)
            S, G, a, b = A[min(i, len(A) - 1)]; h = [('to', m * z[0], z[1], m * z[2], z[3]) for z in (S, G)]; q.arms = tuple(h if d else h[::-1])
            if name == 'dash': o.append(Frame(q, t, a, b, d, not d, long=flat(a) + 10, long2=flat(b)))      # the gun ahead of him, the blade trails
            else: o.append(Frame(q, t, rest_(a), rest_(b), not d, not d))
    if name == 'light1': light1()
    if name == 'light2': light2()
    if name == 'light3': third()
    if name == 'light_held': light1(1, 3); light2('s1', 1, 3); third('s2')
    if name == 'about':
        third(n=6, about_=True); k = P['kick']; last_ = settled('s3', 9, 1.8)[-1]
        fr(also(last_, G=(7, -4, 13, -7, '') if d else (14, -20, 15, -13, '')), -270, 90)
        for i, (u, a, b, lb) in enumerate(((.3, -268, 90, None), (.5, -262, 90, kicks_[0]), (.7, -254, 94, kicks_[1]), (.85, -248, 98, kicks_[2]), (1, -243, 102, 70), (1, -240, 106, 80), (1, -237, 110, 90), (1, -236, 112, 95))): fr(mix(last_, k, u, tail=(8 - i, 7 - .8 * i), lift=(6 - .7 * i) if d else 1, wave=2 * i, plait=(math.sin(i) * 2, 1 + math.sin(i) * 1.5)), a, b, 'shot' if i == 0 else '', lb=lb)
    if name == 'home':                               # angles as seen, each facing its own. out of a lunge, a cut to the side or the blade's pull: the first frame lies between them all
        A = zip((-262, -240, -205, -165, -132, -118), (64, 40, 4, -26, -44, -52), (75, 88, 100, 100, 100, 100), (75, 85, 100, 100, 100, 100)) if d else zip((-86, -82, -76, -69, -64, -62), (-112, -114, -118, -124, -127, -128), (75, 82, 90, 95, 100, 100), (85, 90, 95, 100, 100, 100)); a0 = P['s1']; s = P['stand']
        B = (mix(a0, s, .45, S=(-9, -6, -13, -7, ''), legs=WIDE_, tail=(5, 4), lift=3, plait=(2, 1)), mix(a0, s, .7, S=(-12, -7, -13, -7, ''), tail=(4, 3), lift=2, plait=(3, 2)), mix(a0, s, .85, S=(-13, -8, -13, -7, ''), legs=WIDE_, tail=(2, 2), lift=1, plait=(1, 1))) if d else \
            (mix(a0, s, .55, S=(-14, -19, -15, -12, ''), legs=((-1, 0, ''), (2, 1, 'sole')), tail=(4, 5), boot=None, back=1, skirt=0, lift=1, plait=(2, 1)), mix(a0, s, .8, S=(-14, -14, -14, -9, ''), legs=WIDE_, tail=(3, 3), boot=None, back=1, plait=(3, 2)), also(s, head=(0, 1), S=(-14, -10, -13, -7, ''), legs=WIDE_, tail=(2, 2), plait=(1, 1)))
        for q, (a, b, la, lb) in zip((*B, also(s, sink=.6, tail=(1, 1), plait=(-1, 0), open=1 if d else 0, swing=1), also(s, plait=(-1, -1), tail=(1, 0)), 'stand'), A): fr(q, a, b, la=la, lb=lb, seen_=True)
    if name in ('light2_end', 'blade_catch_end', 'blade_pull_end'):         # angles as seen
        a0, A = dict(light2_end=lambda: (settled('s2', 5, 2 if d else 1, (2, 3), (1, 0))[-1], zip((222, 238, 252, 250, 245, 242), (70, 60, 78, -64, -58, -54), (100,) * 6, (60, 45, 30, 50, 80, 100)) if d else zip((22, -8, -38, -58, -66, -62), (-106, -110, -116, -122, -126, -128), (90, 95, 100, 100, 100, 100), (75, 82, 90, 95, 100, 100))),
            blade_catch_end=lambda: (caught[-1], zip((112, 150, 196, 228, 240), (-50, -50, -51, -52, -52), (85, 95, 100, 100, 100), (80, 90, 100, 100, 100)) if d else zip((-86, -80, -72, -65, -62), (140, 165, 195, 220, 230), (75, 85, 95, 100, 100), (85, 100, 100, 100, 100))),
            blade_pull_end=lambda: (also(P['pull'], sink=1, S=(-14, -19, -15, -13, '')), zip((104, 128, 164, 206, 234, 241), (-26, -34, -42, -48, -51, -52), (100,) * 6, (100,) * 6) if d else zip((74, 48, 12, -28, -54, -61), (-154, -146, -138, -132, -129, -128), (100,) * 6, (100,) * 6)))[name]()
        A = list(A); s = P['stand']; n = len(A); S_ = dict(light2_end=((-15, -11), (-15, -14), (-15, -15), (-15, -13), (-14, -10)), blade_catch_end=((-8, -5), (-13, -7), (-15, -9), (-14, -9)) if d else ((-14, -19), (-14, -14), (-14, -11), (-14, -9)), blade_pull_end=((-14, -20), (-15, -18), (-16, -15), (-15, -12), (-14, -10)))[name]
        for i, (a, b, la, lb) in enumerate(A):
            k = (i + 1) / n; q = mix(a0, s, k ** .7, tail=tuple(max(0, t * (1 - k) + (1 - i % 2) * .8) for t in a0['tail']), plait=tuple(math.sin(i * 1.3 + j) * 3 * (1 - k) for j in (0, .4)), wave=2 * i, lift=a0['lift'] * (1 - k), legs=WIDE_ if i < n - 2 else s['legs'], open=1 if d and i < n - 1 else 0, boot=None, back=0 if d or i > 2 else 1, skirt=0)
            if i < n - 1: q['S'] = (*S_[i], -14, S_[i][1] / 2 - 2, '')
            fr(q if i < n - 1 else 'stand', a, b, la=la, lb=lb, seen_=True)
    if name == 'coin_throw':
        s, r, t, p = P['stand'], P['raise'], P['thumb'], P['palm']; say = lambda q, a, b, hit='': fr(q, None if a is None else rest_(a), rest_(b), hit, la=100, lb=100 if d else 90, seen_=True)
        say(mix(s, r, .5, tail=(2, 2)), -150, -10); say(also(r, tail=(3, 3), plait=(2, 1)), -190, 30); say(also(r, tail=(2, 3), plait=(2, 2), wave=2), -230, 56); say(also(r, tail=(1, 2), plait=(1, 1)), -250, 66); say(also(r, head=(0, -1), S=(-13, -22, -15, -14, '')), -256, 68); say('plunge', -262, 70, 'stuck')
        say(mix(P['plunge'], P['wide'], .6, tail=(4, 4), lift=2), None, 72); say(also(P['wide'], sink=.8, tail=(2, 2), plait=(-1, 1)), None, 73)
        for i in range(7): w = math.sin(math.pi * (i + 1) / 8); say(also(t, tail=(1 + 5 * w, 1 + 3.4 * w + i % 2), lift=1 + (2 if d else .9) * w, plait=(1 - 3 * w, 1 - 2 * w), wave=2 * i, tilt=t['tilt'] + (0, .03, .05, .05, .03, 0, -.02)[i], swing=0 if d else w, hat=(0, 1 if i in (0, 1, 2, 6) else 0)), None, 74, 'coin up' if i == 0 else '')
        for i, k in enumerate((.35, .7, 1, 1)): say(mix(t, p, k, tail=(4 - i, 3 - i), plait=(-2 + i, -1 + i), palm=i > 1, wave=8 + i), None, (76, 79, 82, 83)[i])
    if name == 'coin_known':
        for i, n in ((0, 1), (1, 2)): fr(also(P['palm'], plait=(1 - i, 1 - i), tail=(1 + i, 1)), None, rest_(84), 'known' if i == 0 else '', lb=100 if d else 90, n=n, seen_=True)
    if name == 'hip_draw': fr(mix(P['palm'], P['fanned'], .5, palm=0, tail=(2, 2), lift=1, plait=(-1, 1)), None, 86 if d else 156, lb=80, seen_=True); fr(mix(P['palm'], P['fanned'], 1, head=(0, 0), hat=(0, 0), tail=(3, 3), lift=2), None, 90 if d else 222, seen_=True)      # from behind the muzzle goes up the screen round his side
    if name == 'hip_bones': a = P['fanned']; fr('fan', None, 90, 'shot'); fr(also(a, head=(0, 0 if d else 1)), None, 88, lb=kicks_[0]); fr(mix(a, P['fan'], .3, S=a['S'], tail=(4, 4), wave=2, hat=(0, 0), plait=(1, -1)), None, 89, lb=kicks_[2]); fr(mix(a, P['fan'], .4, S=a['S'], tail=(3, 3), wave=4, hat=(0, 0), plait=(0, 0)), None, 90)
    if name == 'hip_kick': b = P['boot']; fr(b, None, 90 if d else 82); fr(mix(b, P['wild0'], .4, boot=((-5, -4), (-13, -3), 'side') if d else ((-4, -4), (-9, 0), 'over'), legs=b['legs'], tail=(2, 5), lift=4, plait=(-1, 1), skirt=0, S=(-13, -17, -15, -12, '')), None, 90 if d else 84)
    if name == 'hip_skull':
        a, b, c, e, z = (P[n] for n in ('wild0', 'wild1', 'wild2', 'wild3', 'spent')); k = dict(boot=None, skirt=0); up = lambda q, x=0, y=-3: (q['G'][0] + (x if d else x * .4), q['G'][1] + (y if d else y * .5), *q['G'][2:])
        L = (a, mix(a, z, .55, G=up(a, 3, -4), hat=(0, -2), tail=(6, 6), **k), mix(z, b, .4, tail=(6, 7), wave=2, plait=(1, 1)),
            b, also(b, head=(-3, b['head'][1] - 1), hat=(-1, -2), tilt=-.11, G=up(b, 1), S=(-13, -20, -15, -13, ''), tail=(5, 10), lift=b['lift'] + 1, wave=2, plait=(5, 5)), mix(b, c, .45, tail=(8, 8), wave=4, plait=(1, 1)),
            c, mix(c, z, .25, G=up(c, 4, -5), hat=(0, -2), tail=(9, 7), wave=2, plait=(-1, 0)), mix(c, e, .55, G=up(c, 5, -4), tail=(8, 6), wave=4, plait=(1, 1)),
            e, also(e, head=(3, e['head'][1] - 2), hat=(1, -2), tilt=.1, G=up(e, 4, -4), S=(-13, -17, -15, -12, ''), tail=(9, 4), lift=e['lift'] + 1, wave=2, plait=(-5, -4)), mix(e, P['catch'], .5, tail=(6, 4), wave=4, plait=(-1, 0)))
        for i, q in enumerate(L): fr(q, None, (90, 86, 89)[i % 3], '' if i % 3 else 'shot', lb=(None, kicks_[0], kicks_[2])[i % 3])
    if name == 'blade_catch':
        a = P['catch']; g = 80 if d else -120
        for i in range(3): fr(also(a, tail=(3 - .6 * i, 3 - .8 * i), plait=(2 - i, 2 - i), wave=2 * i, S=(a['S'][0], a['S'][1] - (i == 1), *a['S'][2:])), None, g, la=100, lb=70, seen_=True)
        fr(also(a, sink=1, S=(a['S'][0], a['S'][1] + 1, *a['S'][2:]), G=(12, -7, 14, -8, '') if d else (14, -8, 14, -8, ''), tail=(1, 1), hat=(0, 0)), -95, 82 if d else -145, la=100, lb=70 if d else 80, back_=over_ if d else (False, True), seen_=True); fr(mix(a, caught[0], .5, S=(-15, -14, -14, -10, ''), G=(16, -11, 15, -9, ''), tail=(4, 4), lift=2, legs=WIDE_, boot=None, skirt=0), -170 if d else -36, 5 if d else 178, la=100, lb=70, back_=(False, False), seen_=True)
        for i, q in enumerate(caught[1:]): fr(q, (98, 94, 92, 91)[i] if d else (-82, -86, -88, -89)[i], (-30, -40, -44, -45)[i] if d else (136, 128, 126, 126)[i], 'cut' if i == 0 else '', la=68, lb=80, back_=(False, d) if d else (True, False), seen_=True)
    if name == 'whirl_in': c = P['coil']; fr(mix(P['palm'], c, .7, palm=0), None, rest_(78), lb=80, seen_=True); fr(WHIRLED[f, 0], None, 100, seen_=True, lb=80, back_=(False, True)); fr(WHIRLED[f, 1]); fr(WHIRLED[f, 2])
    if name in ('whirl_bones', 'whirl_skull', 'whirl_out'):                 # his own pistol ahead, the sword hand's behind him; level 1 one a beat, 2 and 3 both at once
        skull = name == 'whirl_skull'; wide = dict(tail=(9, 9), lift=7, open=3, fly=0 if d else 6) if skull else {}; ahead, rear = (90, -90) if d else (-90, 90); shut_ = dict(S=(-9, -7, -14, -7, '')), dict(G=(9, -7, 14, -7, '')); put = lambda w, *a: tuple(None if v is None or i not in w else Gun(v) for i, v in enumerate(a))
        def r(q, w, a, b, hit='', kick=0):
            a, b = put(w, a, b); long_ = lambda v: 100 if v is None else flat(v) if not kick else 100 if v < 0 else 40; o.append(Frame(kin(q), 2, a, b, a is not None and a < 0, b is not None and b < 0, hit, long=long_(a), long2=long_(b)))
        cloth = lambda q, i, w: also(P[q], **(dict(wide, tail=(9 - i, 9 - i)) if skull else {}), **(shut_[1 - w[0]] if len(w) < 2 else {}), wave=2 * i + 3 * w[0])
        down_ = (128, 52) if d else (52, 128)
        if name == 'whirl_out': w = (0, 1) if level > 1 else (0,); r('draw', w, *down_); fr(mix(P['draw'], P['coil'], .6, tail=(4, 4), lift=2, plait=(2, -2)))
        else:
            for w in ((1,), (0,)) if level < 2 else ((0, 1),):
                r(cloth('draw', 0, w), w, *down_); r(cloth('ahead', 0, w), w, rear, ahead, 'shot'); r(cloth('shook', 1, w), w, rear, ahead, kick=1)
                r(also(P['flung'], **dict(wide, fly=0)), (), 0, 0) if skull else r(also(mix(P['ahead'], P['shook'], .3), wave=5, tail=(6, 6), plait=(1, 0), **(shut_[1 - w[0]] if len(w) < 2 else {})), w, rear, ahead)
    if name == 'whirl_home':
        for i, k in enumerate((.3, .6, .85, 1)): fr(mix(P['coil'], P['wide'], k, tail=(4 - i, 4 - i), lift=2 - .6 * i, plait=(2 - i, 1 - i), S=(-10 - i, -8 - i, -14, -8, '')), None, rest_((50, 30, 14, 10)[i]), lb=100, seen_=True)
    if name == 'blade_pull':
        for i, q in enumerate((mix(P['wide'], P['pull'], .6, S=(-14, -15, -14, -11, ''), plait=(-1, 0)), 'pull', also(P['pull'], sink=1.6, S=(-14, -16, -14, -11, ''), tail=(3, 3), lift=1, plait=(2, 1)))): fr(q, None, ((48, 12, -20) if d else (-140, -150, -157))[i], lb=(80, 90, 100)[i], seen_=True)
    return o
def view_(f, q): return Own(Pose(), view=f, front=built(f, specs(f)[q]))
SIDES_ = Own(F.kicked(F.COIL, tail=4, plait=-3), view='side'), Own(F.kicked(F.COIL, tail=10, plait=-5), view='side', turned=True)      # all the way round: his side, his other face, his other side
WHIRLED = {(f, i): q for f, g in (('down', 'up'), ('up', 'down')) for i, q in enumerate((SIDES_[0], view_(g, 'coil'), SIDES_[1]))}
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    if f == 'right':
        if level not in LAID: LAID[level] = {n: thinned(level, strip_(level)[n], n in ('light_held', 'about')) for n in ('idle', *NAMES[7:])}      # all at once: who shares with whom never hangs on the order they are asked for
        o = LAID[level].get(name) or based(level, name)
    else: o = laid(f, name, level)
    man.ARM = 16; return o
@functools.lru_cache(maxsize=None)
def tools(level): return F.scimitar(level), F.firearm(level)
def shorter(px, at, ang, long, L):                  # a pistol tipped to the eye or away: its grip and its muzzle whole, the barrel between them pressed together
    a = math.radians(ang); c, s = math.cos(a), math.sin(a); n = max(6, L * long / 100); out_ = {}
    for x in range(-20, 21):
        for y in range(-20, 21):
            u, v = x * c + y * s, -x * s + y * c; w = u if u < 3 else u + L - n if u > n - 3 else 3 + (u - 3) * (L - 6) / max(.01, n - 6); q = px.get((math.floor(w * c - v * s + .5) + at[0], math.floor(w * s + v * c + .5) + at[1]))
            if q: out_[x + at[0], y + at[1]] = q
    return ink(out_)
def held(level): return lambda at, ang, long=100: gun(level, at, ang, long) if isinstance(ang, Gun) else tools(level)[0](at, ang, 1, long / 100)
def off(level): return lambda at, ang, long=100: gun(level, at, ang, long) if isinstance(ang, Gun) else tools(level)[1](at, ang) if long > 97 else shorter(tools(level)[1](at, ang), at, ang, long, F.SIZE[level][1])
def gun(level, at, ang, long):                      # out of his coat; at level 2 the two barrels he carries anyway
    if level == 2: return off(2)(at, float(ang), long)
    q = pistol(at, ang, level == 3); return q if long > 97 else shorter(q, at, ang, long, 11 if level == 3 else 9)
