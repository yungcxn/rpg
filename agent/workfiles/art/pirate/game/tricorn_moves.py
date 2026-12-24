# tricorn_moves.py: the black and gold flag's body moves as the game takes them, and prove(): how many px they lie off the strips.
# facing right the mockup's own scripts run without a stage (tricorn.py wide over round_ point charge called raised hop) and their
# poses are kept; down and up are drawn here as Fronts on the same frames. a frame is 2 ticks. rules: scratch/pirate/game/tricorn.txt
import types
from game import *
import tricorn as T
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'hurt', 'tired', 'light1', 'light1_end', 'light2', 'light2_end', 'light3', 'light3_end', 'light4', 'light4_end',
    'charge_in', 'charge', 'charge_end', 'tap', 'hold_up', 'hold1', 'hold2', 'hold3', 'hold_go', 'hop')
KEYED = None                                         # None: every level its own bodies and marks, as each strip was picked; 1 2 3: that level's for all
NEAR = 0                                             # frames in a row whose px differ by no more share one body; 0 is the strip px for px
HIT = dict(light1=(10, 'light'), light2=(5, 'light'), light3=(11, 'light'), light4=(8, 'heavy'), charge=(0, 'heavy'), tap=(8, 'skull'), hold_go=(5, 'skull'))
class Stub:                                          # the flag as his scripts ask for it, no cloth
    def __init__(s, l): s.level, s.L, s.H, s.back, s.full, s.red, s.jaw, s.grow, s.hot, s.P, s.air, s.last, s.c = l, (35, 41, 45)[l - 1], (13, 21, 24)[l - 1], (9, 12, 14)[l - 1], 0, 0, 0, 1, 0, None, (0, 0), (0, 0, 0, 1), types.SimpleNamespace(me=types.SimpleNamespace(lift=0))
    def drive(s, x, y, a, sh, f, smear=False): s.last = (x, y, a, sh)
    def at(s, k, j): return s.last[0], s.last[1] - 30
@functools.lru_cache(maxsize=None)
def strip(l):
    """{move: [(pose, screen angle, how short the pole lies, px he went, lift)]} by the mockup's own scripts, in the order of its scenes"""
    out_ = {}
    def stage():
        c = T.Stage(seed=20 + l); me = T.Cap(c, 50, 78, 'tricorn', l); fl = Stub(l); T.bear(me, fl); T.Crew(c, me, fl); me.p = me.rest; me.ang = me.restang; c.scripts = []; return c, me, fl
    def run(c, me, name, g):
        for _ in g:
            x = me.lastx; me.tick(); a, sh = me.scr(me.ang); p = me.live(); p.i %= 8; c.t += 1; name and out_.setdefault(name, []).append((p, a, sh, me.x - x, me.lift))
    blows = (T.wide, T.over, T.round_, T.point); shown_ = ((0, 3), (0, 1, 3), (0, 1, 2, 3))[l - 1]        # what a level taps; the blows it lacks run in the whole chain
    def tapped(k, c, me, fl, name): run(c, me, name, blows[k](c, me, fl, on=lambda: None))
    def ends(k, me): d, m2, _ = stage(); m2.p, m2.ang = copy.copy(me.p), me.ang; run(d, m2, f'light{k + 1}_end', m2.settle(9))
    if l < 3:
        c, me, fl = stage(); run(c, me, '', me.stand(8))
        for k in (0, 1, 2): miss = k not in shown_; tapped(k, c, me, fl, f'light{k + 1}' if miss else ''); ends(k, me) if miss else None
    c, me, fl = stage(); run(c, me, '', me.stand(8))
    for k in shown_: tapped(k, c, me, fl, f'light{k + 1}'); ends(k, me) if k < 3 else None
    run(c, me, 'light4_end', me.settle(9)); run(c, me, '', me.stand(8)); run(c, me, '_charge', T.charge(c, me, fl, max(20, 112 - me.x))); run(c, me, '_charge_rest', me.settle(9))
    c, me, fl = stage(); run(c, me, '', me.stand(3)); run(c, me, 'tap', T.called(c, me, fl))
    c, me, fl = stage(); run(c, me, '', me.stand(9)); run(c, me, '_hold', T.raised(c, me, fl, 3, 8, 8)); c, me, fl = stage(); run(c, me, 'hop', T.hop(me)); run(c, me, 'hop', me.settle(6))
    q = out_.pop('_charge'); n = next(i for i, k in enumerate(q) if i > 10 and k[3] < 3) if l else 0; out_['charge_in'] = q[:10]; loop = q[10:n]; out_['_loop'] = loop; out_['charge_end'] = q[n:] + out_.pop('_charge_rest')
    step = {}; [step.setdefault(k[0].feet, k) for k in loop[6:] + loop]
    for a, b, sink, *_ in T.RUN:                     # at the speed of level 1 and 2 the strip steps over a pose: it is laid in
        if (a, b) not in step: k = loop[-1]; q = copy.copy(k[0]); q.feet, q.sink = (a, b), sink + 1; step[a, b] = (q, *k[1:])
    out_['charge'] = [step[a, b] for a, b, *_ in T.RUN]
    q = out_.pop('_hold'); out_['hold_up'] = q[:8]; [out_.__setitem__(f'hold{k + 1}', q[8 + 8 * k:16 + 8 * k]) for k in range(3)]; out_['hold_go'] = q[32:]
    if l < 3:                                        # their strips hold to their own last stage, 7 and 9 frames long, after a tap whose swing is still in the plaits
        n = (7, 9)[l - 1]; c, me, fl = stage(); run(c, me, '', me.stand(3)); run(c, me, '', T.called(c, me, fl)); run(c, me, '', me.stand((40, 14)[l - 1])); run(c, me, '_own', T.raised(c, me, fl, l, 8, n)); q = out_.pop('_own')
        out_['hold_up'] = q[:8]; out_['hold_go'] = q[8 + l * n:]
        for k in range(l): out_[f'hold{k + 1}'][:n] = q[8 + k * n:8 + k * n + min(8, n)]
    return out_
def exact(p, l):                                     # as the strip draws it: base.py's sound() takes a loose px of ink here, shuts a gap there. level 3 stays as it was handed over
    if l < 3: p = copy.copy(p); q = copy.copy(p); p.own = lambda level, f: cell('right', level, 'tricorn', q).px
    return p
def off_by(a, b): return sum(a.get(q) != b.get(q) for q in set(a) | set(b))
@functools.lru_cache(maxsize=None)
def right(name, l):
    fr = [(exact(k[0], l), *k[1:]) for k in strip(l)[name]]; px = [body_cell('right', l, 'tricorn', k[0]) for k in fr]; i = 0; out_ = []
    if name[-4:] == '_end' and name[:6] in ('light1', 'light2', 'light3'): return [(fr[i // 3 * 3 + 1][0], k[1]) for i, k in enumerate(fr)]      # no strip shows these: three bodies do
    while i < len(fr):                               # a row of all but equal bodies is drawn as the one nearest to all of them
        j = i + 1
        while j < len(fr) and j != HIT.get(name, (-1,))[0] and all(off_by(px[v], px[j]) <= NEAR for v in range(i, j)): j += 1
        best = min(range(i, j), key=lambda v: sum(off_by(px[v], px[w]) for w in range(i, j))); out_ += [(fr[best][0], k[1]) for k in fr[i:j]]; i = j
    return out_
# his base moves with the pole laid into both hands: near and far fist, the pole's angle
def based(name, l):
    r = REST_(l); a, b = r.near, r.far; w = T.RANG[l - 1]; n, _, pose = ACTS[name]; out_ = []; at = lambda p, u, v, ang: (setattr(p, 'near', u), setattr(p, 'far', v), (p, ang))[2]
    for i in range(n):
        p = pose('right', i); s = round(p.sink)
        if name == 'idle': p = copy.copy(r); p.i = i; out_.append((p, w))
        elif name in ('walk', 'run'): out_.append(at(p, (a[0] - (name == 'run'), a[1] + s), (b[0] - (name == 'run'), b[1] + s), w + (8 if name == 'run' else 2) * math.cos((i - 1) * math.pi / 4)))
        elif name == 'dash': out_.append(at(p, *(((8, -6), (10, -9), -100), ((-2, -8), (6, -11), -150), ((-9, -9), (-3, -12), -164), ((-9, -9), (-3, -12), -168), ((-6, -9), (1, -12), -152))[i]))
        elif name == 'land': out_.append(at(p, *(((2, -9), (8, -12), -130), ((8, -7), (11, -10), -84), ((8, -6), (11, -9), -80), ((9, -6), (11, -9), w), (a, b, w), (a, b, w))[i]))
        elif name == 'hurt': out_.append(at(p, *(((6, -12), (8, -15), -112), ((6, -9), (9, -12), -104), ((8, -5), (10, -8), -74), ((8, -5), (10, -8), -72), ((9, -5), (11, -9), w))[i]))
        else: out_.append(at(p, (10, -3 + (i == 3)), (12, -7 + (i == 3)), -84))
    return out_
def REST_(l): return copy.copy(T.REST[l - 1])
# from the front (f down) and from behind (up). a state is laid out for facing us: h the sword fist, g the other one: a place, None at his
# side, or a number: so many px down the pole from h (less than 0: ahead of h), always on it. from behind x is mirrored
SIDE = (13, -4)                                       # where the free hand hangs
REST_AT = dict(h=(-11, -10), g=None, sink=0, x=0, head=(0, 0), hat=(0, 0), tilt=0, plait=(0, 0), legs=((0, 0, ''), (0, 0, '')), tail=(0, 0), lift=0, swing=0, open=0, short=0)
def hold(f, h, g, back=None, **k):
    u = f == 'up'; m = -1 if u else 1; back = u if back is None else back
    def limb(p, s):                                 # the elbow: out and under the line from the shoulder; an arm across his chest hangs, his face is free
        if p is None: return (0, 0, '')
        x0, y0 = s * 8, -10; dx, dy = p[0] - x0, p[1] - y0; cross = (p[0] * s) < 2; ex = x0 + dx * .45 + (0 if cross else s * 3); ey = max(y0, p[1]) + 1.5 if cross else y0 + dy * .45 + (3 if dy > -6 else 1); return ('to', p[0], p[1], ex, ey)
    a, b = limb(h, -1), limb(g, 1); flip = lambda q: (('to', -q[1] - 1, q[2], -q[3], q[4]) if q[0] == 'to' else (-q[0], *q[1:]))
    if u: a, b = flip(b), flip(a)                    # the picture's left arm is now the other hand's
    if back: a, b = [(*q, 'back') if q[0] == 'to' else q for q in (a, b)]
    for n in ('x', 'tilt', 'swing'): k[n] = k.get(n, 0) * m
    for n in ('head', 'hat'): k[n] = (k[n][0] * m, k[n][1]) if n in k else (0, 0)
    if u: k['plait'] = tuple(-v for v in k.get('plait', (0, 0))[::-1]); k['tail'] = k.get('tail', (0, 0))[::-1]; k['legs'] = tuple((-dx, y, 'sole' if how == 'knee' else how) for dx, y, how in k.get('legs', ((0, 0, ''),) * 2)[::-1])
    if u:                                            # from behind his flung tails are wings of red cloth beside him; a wide hem under a short back was a gold stick
        t, n = k.get('tail', (0, 0)), k.get('lift', 0)
        if max(t) > 3.4: k['fly'] = 1.5 + n
        else: k['lift'] = min(n, 1.9); k['tail'] = tuple(min(2.6, v) for v in t)
    return Front(arms=(a, b), dive=1, **k)           # dive: his head lies over his arms
WIDE = ((-2, 0, ''), (2, 0, '')); STEP_ = ((-1, -1, 'far'), (1, 2, 'knee')); FEET = ((-1, 0, ''), (1, 0, ''))
# move: what it follows, {frame: state}. what a key does not name goes back to rest; up: what differs from behind. between keys all of it eases
KEYS = dict(
    light1=('', {3: dict(h=(-12, -14), g=7, x=-1, hat=(0, -1), legs=WIDE, tail=(2, 1), swing=-1, plait=(1, 1)), 6: dict(h=(-14, -9), g=7, sink=3, x=-2, head=(-1, 0), legs=WIDE, tail=(4, 2), lift=1, swing=-2, plait=(-2, -2)), 8: dict(h=(-7, -5), g=5, sink=3, x=0, head=(0, 1), legs=WIDE, tail=(3, 6), lift=3, swing=-2, plait=(-4, -4), open=1, up=dict(h=(-13, -12))),
        10: dict(h=(3, -4), g=5, sink=3, x=2, head=(1, 2), legs=STEP_, tail=(7, 5), lift=4, swing=2, plait=(-2, -2), open=2, up=dict(h=(-12, -15), head=(2, 0))), 13: dict(h=(5, -5), g=5, sink=3, x=2, head=(1, 1), legs=STEP_, tail=(3, 4), lift=1, swing=3, plait=(3, 3), open=1, up=dict(h=(-11, -8), g=-24, head=(1, 0)))}),
    light2=('light1', {3: dict(h=(-3, -3), g=5, sink=4, head=(0, 2), legs=WIDE, tail=(2, 2), open=1, up=dict(h=(-10, -6), g=-22, head=(2, 1))), 4: dict(h=(-7, -7), g=6, sink=2, head=(0, 1), legs=WIDE, tail=(3, 4), lift=2, plait=(1, 1), up=dict(h=(-12, -13), g=6, head=(1, 0))), 5: dict(h=(-10, -12), g=6, sink=0, hat=(0, -1), legs=((-1, 0, ''), (1, -1, 'far')), tail=(5, 6), lift=4, plait=(2, -2), open=1, up=dict(h=(-13, -20), g=9, tail=(3.5, 3.5), lift=2, legs=((-1, 0, ''), (1, -1, 'knee')))),
        7: dict(h=(-13, -17), g=10, sink=0, x=1, head=(0, -1), legs=FEET, tail=(5, 4), lift=5, plait=(-1, 3), open=1, up=dict(h=(-12, -16), g=11, sink=1, x=-1, head=(1, 0), tail=(3.5, 3.5), lift=1, legs=WIDE)), 11: dict(h=(-13, -15), g=10, sink=1, x=1, legs=FEET, tail=(1, 1), plait=(1, -1), up=dict(h=(-11, -13), g=11, sink=2, x=-1, head=(1, 0), legs=WIDE))}),
    light3=('light2', {3: dict(h=(-11, -9), g=6, sink=3, x=-1, legs=WIDE, tail=(2, 3), swing=-1, plait=(-1, -1)), 12: dict(h=(1, -4), g=5, sink=3, x=0, head=(0, 1), legs=STEP_, tail=(6, 4), lift=3, plait=(-3, -3), swing=-2, open=1, up=dict(h=(-14, -12), sink=4, head=(3, 0), tail=(8, 9), lift=5)), 16: dict(h=(4, -5), g=5, sink=3, x=1, head=(1, 1), legs=STEP_, tail=(2, 2), lift=.5, plait=(2, 2), swing=1, open=1, up=dict(h=(-13, -11), head=(2, 0), tail=(4, 4), lift=1))}),
    light4=('light3', {5: dict(h=(-8, -11), g=-9, sink=1, x=-1, head=(0, -1), legs=((-1, 0, ''), (2, 0, 'far')), tail=(1, 1), plait=(1, -1), up=dict(h=(-10, -4), g=-6, sink=3, head=(0, 1), legs=WIDE)), 7: dict(h=(-3, -2), g=5, sink=3, head=(0, 3), legs=STEP_, tail=(7, 7), lift=6, short=1, open=2, plait=(-2, 2), up=dict(h=(-8, -17), g=9, sink=2, head=(0, -1))),
        9: dict(h=(-3, -1), g=5, sink=4, head=(0, 2), legs=STEP_, tail=(8, 7), lift=5, short=1, open=2, plait=(-3, 3), up=dict(h=(-8, -18), g=9, sink=3, head=(0, -1))), 13: dict(h=(-3, -2), g=5, sink=3, head=(0, 2), legs=STEP_, tail=(3, 2), lift=1, plait=(1, -1), up=dict(h=(-8, -17), g=9, sink=3, head=(0, 0)))}),
    charge_in=('', {4: dict(h=(-11, -9), g=6, sink=3, x=-1, head=(0, 0), legs=WIDE, tail=(1, 1), plait=(1, -1)), 6: dict(h=(-10, -8), g=5, sink=3, head=(0, 1), legs=WIDE, tail=(2, 2), lift=1, plait=(1, -1)), 9: dict(h=(-4, -7), g=5, sink=2, head=(0, 2), legs=STEP_, tail=(5, 4), lift=3, plait=(-1, 1), up=dict(h=(-12, -9), g=6))}),
    charge_end=('charge', {2: dict(h=(-8, -8), g=5, sink=4, head=(0, -1), hat=(0, 1), legs=((-2, 1, ''), (2, 1, '')), tail=(3, 3), lift=1, plait=(-3, 3), open=2, up=dict(h=(-12, -9))), 7: dict(h=(-10, -9), g=5, sink=4, head=(0, 1), legs=((-2, 1, ''), (2, 1, '')), tail=(1, 2), plait=(2, -2), open=1), 11: dict(h=(-11, -9), g=5, sink=2, legs=FEET, tail=(1, 0), plait=(-1, 0)), 15: dict()}),
    tap=('', {3: dict(h=(-12, -14), g=8, sink=0, x=-1, head=(0, -1), legs=FEET, tail=(1, 1), plait=(1, 1), up=dict(h=(-13, -15), g=(14, -8))), 6: dict(h=(-13, -16), g=9, sink=1, x=-2, head=(-1, -1), legs=((-1, 0, ''), (2, -1, 'far')), tail=(2, 2), lift=1, plait=(2, 1), up=dict(h=(-13, -16), g=(15, -13), sink=3, head=(1, 0), legs=WIDE)), 8: dict(h=(-6, -5), g=(14, -10), sink=3, x=1, head=(0, 3), legs=STEP_, tail=(6, 7), lift=6, short=1, open=2, plait=(-3, 2), up=dict(h=(-15, -20), g=(15, -7), sink=1, head=(0, -1))),
        10: dict(h=(-5, -3), g=(15, -9), sink=4, x=1, head=(0, 3), legs=STEP_, tail=(7, 6), lift=5, short=1, open=2, plait=(-2, 3), up=dict(h=(-15, -17), g=(15, -5), sink=3, head=(0, 0))), 13: dict(h=(-6, -4), g=(13, -7), sink=4, head=(0, 2), legs=STEP_, tail=(3, 2), lift=1, open=1, plait=(1, -2), up=dict(h=(-14, -13), g=(13, -5), head=(0, 0))), 17: dict(h=(-11, -8), g=6, sink=2, head=(0, 1), legs=FEET, tail=(1, 1), plait=(-1, 1)), 21: dict()}),
    hold_up=('', {4: dict(h=(-12, -13), g=8, sink=2, legs=WIDE, hat=(0, 0), tail=(1, 1)), 7: dict(h=(-13, -15), g=10, sink=0, legs=WIDE, hat=(0, -1), tail=(2, 2), lift=1)}),
    hop=('', {1: dict(h=(-11, -8), g=6, sink=4, head=(0, 1), legs=WIDE, tail=(1, 1), plait=(-1, 1)), 3: dict(h=(-11, -9), g=6, sink=0, head=(0, -1), hat=(0, -1), legs=((-1, -1, 'knee'), (1, -2, 'knee')), tail=(5, 5), lift=5, plait=(2, -2), open=1), 6: dict(h=(-11, -10), g=(13, -14), sink=0, head=(0, 0), hat=(0, -1), legs=((-2, -2, 'knee'), (1, -1, 'knee')), tail=(7, 6), lift=7, short=1, plait=(3, -3), open=2), 8: dict(h=(-11, -9), g=(13, -11), sink=1, head=(0, 1), legs=((-2, 0, ''), (2, -1, 'knee')), tail=(6, 6), lift=5, plait=(1, -1), open=1),
        10: dict(h=(-11, -7), g=(12, -6), sink=5, head=(0, 2), legs=WIDE, tail=(3, 3), lift=1, plait=(-2, 2), open=2), 12: dict(h=(-11, -8), g=6, sink=3, legs=WIDE, tail=(1, 1), plait=(-1, 1), open=1), 17: dict()}))
REST_END = {4: dict(h=(-11, -8), g=5, sink=2, legs=FEET, tail=(1, 2), plait=(-1, -1), swing=-1), 6: dict(h=(-11, -9), g=(8, -5), sink=1, plait=(1, 1), tail=(1, 0), swing=1), 8: dict()}
for k_ in (1, 2, 3, 4): KEYS[f'light{k_}_end'] = (f'light{k_}', REST_END)
KEYS['light1_end'] = ('light1', {**REST_END, 4: dict(REST_END[4], up=dict(h=(-13, -12)))})
KEYS['light2_end'] = ('light2', {3: dict(h=(-11, -13), g=8, sink=1, legs=FEET, plait=(-1, 1)), 6: dict(g=(8, -5), sink=1, plait=(1, -1)), 8: dict()})
KEYS['hold_go'] = ('hold_up', {k - 3: v for k, v in KEYS['tap'][1].items() if k > 3 and k != 21}); KEYS['hold_go'][1][19] = dict()
# the pole by its own keys: frame: (screen angle, how long it looks, 'tip': it falls past the eye instead of swinging round)
POLE = dict(
    down=dict(rest=(-98, 100), charge=(90, 78), light1={3: (-126, 100), 6: (-160, 96), 7: (-202, 92), 8: (-238, 82), 9: (-262, 77), 10: (-274, 76), 13: (-296, 80)}, light2={3: (-268, 62), 4: (-250, 80), 5: (-218, 99), 6: (-160, 99), 7: (-114, 97), 11: (-97, 86)},
        light3={3: (-164, 99)}, light4={5: (96, 36, 'tip'), 6: (92, 66), 7: (90, 97), 8: (90, 95), 13: (89, 88)}, charge_in={6: (92, 36, 'tip'), 9: (90, 76)}, charge_end={7: (94, 56), 15: (-98, 100, 'tip')},
        tap={6: (-108, 76), 8: (94, 62, 'tip'), 9: (92, 72), 13: (93, 64), 21: (-98, 100, 'tip')}, hold_up={7: (-92, 100)}, hop={1: (-93, 74), 7: (-97, 96), 10: (-92, 80), 17: (-98, 100)}),
    up=dict(rest=(-82, 100), charge=(-90, 78), light1={3: (-50, 100), 6: (14, 94), 7: (-12, 96), 8: (-48, 92), 9: (-76, 86), 10: (-92, 84), 11: (-112, 86), 12: (-135, 90), 13: (-156, 92)}, light2={2: (-178, 94), 3: (170, 92), 4: (-150, 95), 5: (-116, 99), 6: (-78, 99), 7: (-50, 97), 9: (-41, 94), 11: (-44, 92)},
        light3={3: (-18, 99)}, light4={5: (-86, 42), 6: (-88, 72), 7: (-90, 99), 8: (-90, 97), 13: (-89, 90)}, charge_in={6: (-86, 58), 9: (-90, 76)}, charge_end={7: (-85, 58), 15: (-82, 100)},
        tap={3: (-48, 94), 6: (36, 72), 7: (-22, 84), 8: (-68, 98), 9: (-74, 92), 13: (-74, 80), 21: (-82, 100)}, hold_up={7: (-88, 100)}, hop={1: (-88, 72), 7: (-83, 96), 10: (-88, 78), 17: (-82, 100)}))
for f_, q in POLE.items():
    for k_ in (1, 2, 3, 4): q[f'light{k_}_end'] = {8: (*q['rest'], 'tip' if f_ == 'down' else '')}
    q['hold_go'] = {k - 3: v for k, v in q['tap'].items() if k != 21}; q['hold_go'][19] = q['tap'][21]
    a_ = 176 if f_ == 'down' else -4                 # light3: once round him on the field's plane, the blow ahead; it lies shorter towards us and away
    for i_ in range(9): p_ = math.radians(a_ - 64 * min(i_, 7) + (2 if i_ == 7 else 0) - 8 * (i_ == 8)); s_ = .72 * math.sin(p_); q['light3'][4 + i_] = (math.degrees(math.atan2(s_, math.cos(p_))), 96 * math.hypot(math.cos(p_), s_))
    q['light3'][16] = (64, 80) if f_ == 'down' else (-110, 84)
POLE['up']['light1_end'] = {4: (-104, 97), 8: (-82, 100)}      # home over his right side, off the hat soon
KEYS['light4', 'up', 1] = ('light3', {2: dict(h=(-13, -13), g=5, sink=2, head=(1, 0), legs=WIDE, tail=(2, 2), plait=(-1, 1)), **KEYS['light4'][1]}); POLE['up']['light4', 1] = {2: (-102, 88), **POLE['up']['light4']}      # at level 1 it follows light1: round his right side first, never a spearhead on the hat
def mixed(a, b, k):
    if isinstance(a, dict): return {n: mixed(a[n], b[n], k) for n in a}
    if isinstance(a, str): return b if k >= .5 else a
    if isinstance(a, tuple): return tuple(mixed(u, v, k) for u, v in zip(a, b))
    return a + (b - a) * k
def before(name, l): return f'light{l}' if name == 'light4' else KEYS[name][0]      # a level's last blow follows the one it taps before
def leaned(a, b, k, how):                            # the pole between two keys
    if how != 'tip': d = (b[0] - a[0] + 180) % 360 - 180; return a[0] + d * k, a[1] + (b[1] - a[1]) * k
    e = [math.asin(max(-1, min(1, math.sin(math.radians(q[0])) * q[1] / 100))) for q in (a, b)]; y = 100 * math.sin(e[0] + (e[1] - e[0]) * k); x = [math.cos(math.radians(q[0])) * q[1] for q in (a, b)]; x = x[0] + (x[1] - x[0]) * k
    if abs(y) < 28: return math.copysign(90, y), 30  # it turns as a rod does, past the eye: here its end is seen round
    x = max(-.4 * abs(y), min(.4 * abs(y), x)); return math.degrees(math.atan2(y, x)), max(31, min(100, math.hypot(x, y)))
@functools.lru_cache(maxsize=None)
def pole_at(name, f, i, l):
    q = POLE[f].get((name, l), POLE[f].get(name))
    if name in ('', 'charge') or q is None: return POLE[f]['charge' if name == 'charge' else 'rest']
    if i < 0: p = before(name, l); return pole_at(p, f, frames_of(p) - 1, l)
    ks = [-1, *q]; b = next((k for k in ks if k >= i), ks[-1]); v = q[b]
    if b <= i: return v[:2]
    a = max(k for k in ks if k < i); u = pole_at(name, f, -1, l) if a < 0 else q[a]; k = (i - a) / (b - a); return leaned(u, v, k if b - a < 4 else ease(k), v[2] if len(v) > 2 else '')
def frames_of(name): return len(strip(3)[name]) if name and name != 'charge' else 1
@functools.lru_cache(maxsize=None)
def state(name, f, i, l):
    full = lambda s: {**REST_AT, **{k: v for k, v in s.items() if k != 'up'}, **(s.get('up', {}) if f == 'up' else {})}
    def fist(s, i): g = s['g']; h = s['h']; a, n = pole_at(name, f, i, l); a = math.radians(180 - a if f == 'up' else a); return SIDE if g is None else (h[0] - math.cos(a) * g * max(.55, n / 100), h[1] - math.sin(a) * g * max(.55, n / 100)) if not isinstance(g, tuple) else g
    if name == '': return {**REST_AT, 'g': SIDE}
    if name == 'charge': h = (-12, -8) if f == 'up' else (-4, -7); return {**REST_AT, 'h': h, 'g': fist(dict(h=h, g=5), 0), 'sink': 0, 'head': (0, 2), 'legs': STEP_, 'tail': (5, 5), 'lift': 4}
    if i < 0: p = before(name, l); return state(p, f, frames_of(p) - 1, l)
    q = KEYS.get((name, f, l), KEYS[name])[1]; ks = [-1, *q]; b = next((k for k in ks if k >= i), ks[-1]); v = full(q[b]); v['g'] = fist(v, i)
    if b <= i: return v
    a = max(k for k in ks if k < i); u = full(q[a]) if a >= 0 else dict(state(name, f, -1, l)); u['g'] = fist(u, i) if a >= 0 else u['g']; k = (i - a) / (b - a); return mixed(u, v, k if b - a < 4 else ease(k))
def ease(k): return k * k * (3 - 2 * k)
def fronts(name, f, l):                              # [(Front, angle, how long, behind)] a frame, as many as facing right
    u = f == 'up'; m = -1 if u else 1; n = 0 if name in TICKS or name == 'charge' else frames_of(name); out_ = []
    for i in range(n):
        if name[:-1] == 'hold':                      # the jolt of a stage and the sway after it: the side's own numbers (tricorn.py raised)
            k = int(name[-1]); s = state('hold_up', f, 7, l); d = 1.5 * k * math.exp(-i * .35); a, long = pole_at('hold_up', f, 7, l); s = {**s, 'sink': max(0, d + .5 * math.sin(i * .8)), 'tail': (1.5 + k * .7 + math.sin(i * .7),) * 2, 'lift': .4 + k * .8, 'plait': (math.sin(i * .5) * k, -math.sin(i * .5) * k), 'open': .5 * k, 'hat': (0, -1 if 0 < i < 3 and k > 1 else 0)}
        else: s = state(name, f, i, l); a, long = pole_at(name, f, i, l)
        behind = u and not (name == 'light2' and i > 6 or name == 'light2_end' or name == 'light3' and i < 1)      # light2 ends with the pole laid over his back
        if name == 'light3' and 4 <= i <= 11:        # the pole goes round him, and his hands with it; behind him where the field is farther than he
            c = math.cos(math.radians(a)) * m; w = math.sin(math.radians(a)); behind = w < -.05; h = (10 * c - (c > 0), -8 + (4 if w > 0 else 7) * w); g = (h[0] - 5 * c, h[1] - 5 * w); b = i - 4
            s.update(h=h, g=g, sink=(1, 2, 3, 2, 1, 1, 2, 3)[b], x=round(1.4 * c), head=(0, (0, 1, 1, 0, 0, 0, 1, 1)[b]), legs=(WIDE, WIDE, STEP_, STEP_, WIDE, WIDE, STEP_, STEP_)[b], tail=(5 + 3 * c, 5 - 3 * c), lift=(3, 5, 5, 6, 6, 5, 5, 5)[b], swing=-3 * w, plait=(4 * w * m, 4 * w * m), open=2)
            if u and i == 11: s.update(h=(-14, -12), g=(-12, -8), x=1, sink=4, head=(3, 1), tail=(9, 10), lift=7, legs=((-3, 0, ''), (2, 1, 'knee')))      # the hit: beside his hat, never out of it
        if s['g'] == SIDE: s['g'] = None              # at rest the drawn sleeve
        p = hold(f, back=behind if name == 'light3' else None, wave=1.3 * i, **s); p.over = u and not behind; turn = name == 'light3' and 4 <= i < 11; p.grip = u and behind and name != 'light4' and not turn; p.fist = 'eye' if long == 30 else not turn and not (u and name == 'light4' and i > 1); out_.append((p, a, long, behind))
    if n: return out_
    low_ = dict(h=(-11, -10), g=None); long = 100
    if name == 'charge': ps = [stride(f, i, True) for i in (0, 1, 3, 4, 5, 7)]; a, long = POLE[f]['charge']; s = state('charge', f, 0, l); low_ = dict(h=s['h'], g=s['g']); ang = [a] * 6; longs = [long] * 6
    else:
        n, _, pose = ACTS[name]; ps = [pose(f, i) if name != 'idle' else Front(i=i) for i in range(n)]
        ang = [-98 + (5 * math.cos((i - 1) * math.pi / 4) if name == 'run' else 2 * math.cos((i - 1) * math.pi / 4) if name == 'walk' else 0) for i in range(n)] if name in ('idle', 'walk', 'run', 'tired') else dict(dash=(-100, -94, -92, -92, -96), land=(-92, -92, -94, -98, -98, -98), hurt=(-122, -114, -102, -100, -98))[name]
        if u: ang = [-180 - a for a in ang]
        longs = dict(dash=(100, 84, 70, 70, 84), land=(92, 100, 100, 100, 100, 100)).get(name, (long,) * n)
        if u and name == 'dash': ang, longs = (-78, 90, 74, 72, 78), (64, 30, 62, 68, 40)      # it trails behind him: at us
        if u and name == 'land': ang[0], longs = -88, (52, 88, 100, 100, 100, 100)
    for i, p in enumerate(ps):                       # only his sword arm changes; the other swings on
        q = low_; p.hat = (p.hat[0], max(-1, p.hat[1])); p.dive = max(p.dive, name == 'charge')
        if name == 'dash' and i: q = dict(h=(-13, -11), g=None)
        if name == 'hurt': q = dict(h=((-14, -14), (-13, -10), (-12, -8), (-12, -8), (-11, -10))[i], g=None)
        if name == 'tired': q = dict(h=(-11, -9), g=None)
        r = hold(f, back=u and name == 'charge', **q); s = 1 if u else 0; o = p.arms[1 - s]; p.arms = r.arms if name == 'charge' else (r.arms[0], o) if s == 0 else (o, r.arms[1]); p.grip = u and (name == 'charge' or bool(p.bow))
    return [(p, a, v, u and (name == 'charge' or name != 'dash' and any(q[-1] == 'back' for q in p.arms))) for p, a, v in zip(ps, ang, longs)]
TICKS = dict(idle=8, walk=5, run=3, dash=3, land=4, hurt=4, tired=10)
def moves(name, f, level):
    l = KEYED or level; fr = fronts(name, f, l) if f != 'right' else [(p, a, 100, False) for p, a in (based(name, l) if name in TICKS else right(name, l))]; out_ = []; at, what = HIT.get(name, (-1, ''))
    for i, (p, a, long, behind) in enumerate(fr):
        a = (a + 180) % 360 - 180; t = TICKS.get(name) or ((2, 1) * 3)[i] if name in TICKS or name == 'charge' else 2
        out_.append(Frame(p, t, a, None, behind, f == 'up', what if i == at else '', long=round(long)))
    return out_
END = ((' uuu ', 'uWWyu', 'uWyyu', ' uuu '), ('  sss  ', ' sWWWs ', 'yyWWyyy', ' sWyys ', '  sss  '), ('s  sss  s', ' ssWWWss ', '  sWWso  ', ' ooWsooo ', 'o  ooo  o'))
def held(level):                                     # pointed at us the butt goes under his arm, never over his face; shortened (long) it shortens along itself, its head whole
    s = Stub(level); back = s.back; whole_ = T.shape # down to 42; under that the head shortens too, and at 30 it points at the eye: its end, round, beside the fist
    def pole(at, ang, long=100):
        low_ = math.sin(math.radians(ang)); s.back = 5 if low_ > .5 else back if long == 100 or low_ < -.1 else 6; s.back = max(3, s.back * long / 100) if long < 100 and low_ < -.1 else s.back
        if long <= 30: e = END[level - 1]; x0, y0 = at[0] - len(e[0]) // 2, at[1] + round(4 * low_) - len(e) // 2; return ink(T.tinted({(x0 + i, y0 + j): c for j, r in enumerate(e) for i, c in enumerate(r) if c != ' '}, T.SK().pole[level - 1]))
        n, k = s.L * long / 100, min(1, .45 + .55 * (long - 30) / 12); T.shape = lambda fn, *a: whole_(lambda u, v: fn(u if u <= n else n + (u - n) / k, v), *a)
        try: return T.Flag.poled(s, at, ang, long / 100)
        finally: T.shape = whole_
    return pole
def off(level): return None
def red_back(px, sink):                              # Cap.cell (tricorn.py 46): the picked strips draw the coat's back red where the shared body has it brown
    k = round(sink); px = dict(px); px.update({v: 'r' for v in [(x, y) for y in range(-7 + k, -1) for x in range(-9, -3) if px.get((x, y)) == 'w' and x != -6 and px.get((x - 1, y)) in ('r', 'k', 'w')]}); return px
def dress(px, f, level, p):
    if f == 'right': return red_back(px, p.sink)
    if f == 'up' and getattr(p, 'over', False):      # the turn takes the pole over his back: both arms lie on the coat
        px = dict(px); [lay(px, move(flung(level, s, a, p.sink), round(p.x), 0)) for s, a in zip((-1, 1), p.arms) if a[0] == 'to']
    if f == 'up' and getattr(p, 'grip', False):      # what he holds behind him he holds beside him: the arm outside his back lies over the coat's wings
        px = dict(px); [lay(px, {q: c for q, c in move(flung(level, s, a, p.sink, True), round(p.x), 0).items() if (q[0] + .5 - p.x) * s > 8}) for s, a in zip((-1, 1), p.arms) if a[0] == 'to' and (s > 0 or not p.bow)]
    if getattr(p, 'fist', True):                     # the fist on the pole lies over all beside his head: base.py's coat, cuffs and the shade under his hat eat it
        s = 1 if f == 'up' else -1; a = p.arms[f == 'up']; x, y = hands(f, level, p)[0] if a[0] == 'to' else (0, 0)
        if ((x + .5 - p.x) * s > 8 or getattr(p, 'fist', 0) == 'eye') and sum(px.get((x + i, y + j)) in ('o', 'u') for i in (-1, 0, 1) for j in (-1, 0, 1)) < 6: px = dict(px); lay(px, ink({(x + i, y + j): 'u' if i > 0 and j > -1 else 'o' for i in (-1, 0, 1) for j in (-1, 0, 1)}))
    if f == 'up' and getattr(p, 'bow', 0):           # bent over, his plaits still hang down his back (base.py's bowed back leaves them out)
        px = dict(px); top = min(y for x, y in px if px[x, y] == 'r' and abs(x) < 4) + 1; [lay(px, move(swing(t, d), round(p.x + p.head[0]) - 2 * s, top + 13)) for s, t, d in zip((-1, 1), plaits(level, f), p.plait)]
    return px
def prove(levels=(3, 2, 1)):
    """the real films run; every body they draw, without the pole, against ours"""
    global NEAR
    seen_ = []; draw = T.Cap.draw
    def spy(s, sc): show = s.show; s.show = False; seen_.append((s.cell().px, copy.copy(s.live()))); s.show = show
    T.Cap.draw = spy
    for l in levels:
        for scene in ('a_light', 'a_heavy'):
            seen_.clear(); T.SCENES[scene](l); film_ = list(seen_); names = [n for n in ('light1', 'light2', 'light3', 'light4', 'light4_end', 'charge_in', 'charge_end') if l > 2 or n not in ('light2', 'light3')] if scene == 'a_light' else ['tap', 'hold_up', 'hold1', 'hold_go'] + ['hold2', 'hold3'] * (l == 3)
            for n in names:
                for near in sorted({0, NEAR}):
                    old, NEAR = NEAR, near; right.cache_clear(); fr = moves(n, 'right', l); NEAR = old; mine = [body_cell('right', l, 'tricorn', k.pose) for k in fr]; red = [red_back(b, k.pose.sink) for b, k in zip(mine, fr)]
                    if near == 0: best = min(range(len(film_) - len(fr) + 1), key=lambda a: sum(off_by(film_[a + i][0], red[i]) for i in range(0, len(fr), 2)))
                    d = [off_by(film_[best + i][0], b) for i, b in enumerate(red)]; e = [off_by(film_[best + i][0], b) for i, b in enumerate(mine)]; print(f'level {l} {n}: {[(i, v) for i, v in enumerate(d) if v]} film frame {best}, near {near}: px off sum {sum(d)} worst {max(d)}; before the red back {sum(e)}; bodies {len({frozenset(b.items()) for b in mine})}/{len(fr)}')
    T.Cap.draw = draw
if __name__ == '__main__': prove()
