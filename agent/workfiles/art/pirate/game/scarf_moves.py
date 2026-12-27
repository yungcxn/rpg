# scarf_moves.py: captain of the seas, the trident. right: the mockup's own scripts (captain.py) run on an empty stage, what he is each
# frame kept; down and up: SCRIPT below, a blow written once in his own space and seen from both sides, on the same frames. rules in ticks: scratch/pirate/game/scarf.txt
# at rest the pole stands in his other hand (off, ang2), in a blow in his sword hand (held, ang). steer_left and _right are his own sides
import contextlib, io
import captain
from scene import EASE
from game import *
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'hurt', 'tired', 'stab', 'swing', 'butt', 'glass', 'glass_hold', 'glass_let', 'tap', 'call', 'steer', 'steer_ahead', 'steer_back', 'steer_left', 'steer_right', 'order', 'let')
TICKS = dict(idle=8, walk=5, run=3, dash=3, land=4, hurt=4, tired=10); SAME = 0           # two bodies that differ by fewer px than this are one
class Glass(float): """the angle of the spyglass: his other hand holds it, not the pole. 90: it looks at us (long 30: lens())"""
# facing right: the strip
def strip(level, script, n0=6):
    c, me, _ = captain.deck(level, ()); c.scripts = []; captain.Ship(c, level); me.aim = captain.Aim(c, me, level); out_ = []
    def run(g, keep):
        for _ in g:
            me.tick(); c.t += 1
            if keep: p = me.live(); p.hip = me.pl; out_.append((p, me.ang, me.p.near is None, me.ang2 if me.offhand else None))
    with contextlib.redirect_stdout(io.StringIO()): run(me.stand(n0), False); run(script(c, me), True)
    return out_
def after_(first, then_):                           # both run, only the second is kept: cut() drops the first
    return lambda c, me: (y for g in (first, then_) for y in g(c, me))
LIFT = captain.LIFTED
def begin(c, me): yield from me.play(captain.Key(captain.P(sink=5, lean=-.1, near=(1, -9), far=(6, -11), feet=((8, 0), (-8, 0)), tail=1), 5, -114, -2, 'both')); yield from me.play(captain.Key(LIFT, 4, -86, 1, 'out', True))
def lean(dx, dy, n): return lambda c, me: captain.sway(me, me.aim, n, dx, dy)
def end(c, me): yield from me.play(captain.Key(captain.P(sink=3, lean=.14, near=(8, -11), far=(-6, -9), feet=((8, 0), (-7, 0))), 5, -50, 1, 'out')); yield from me.settle(5)
def blow(g, n): return lambda c, me: (y for h in (lambda: g(me), lambda: me.settle(n)) for y in h())
STRIP = dict(stab=(blow(captain.stab, 4), 0, 19), swing=(blow(captain.wave, 4), 0, 21), butt=(blow(captain.butt, 5), 0, 23), glass=(lambda c, me: captain.glassed(c, me, 1, 0, 9), 0, 6),
    glass_hold=(lambda c, me: captain.glassed(c, me, 1, 0, 9, 40), 6, 16), glass_let=(lambda c, me: captain.glassed(c, me, 1, 0, 9, 23), 35, 42), tap=(lambda c, me: captain.tapped(c, me, c.ship, 1), 0, 24), call=(begin, 0, 9),
    steer=(after_(begin, lean(0, 0, 50)), 13, 45), steer_ahead=(after_(begin, lean(1, 0, 40)), 9, 41), steer_back=(after_(begin, lean(-1, 0, 40)), 9, 41), steer_left=(after_(begin, lean(0, -1, 40)), 9, 41), steer_right=(after_(begin, lean(0, 1, 40)), 9, 41),
    order=(after_(after_(begin, lean(0, 0, 6)), lambda c, me: captain.order(me, 1)), 15, 25), let=(after_(after_(begin, lean(0, 0, 6)), end), 15, 25))
HITS = dict(stab={6: 'ball called', 8: 'stab'}, swing={7: 'arm called', 10: 'swing'}, butt={4: 'leaves the ground', 11: 'butt, arms called'}, tap={5: 'bow called', 13: 'points'}, call={0: 'ship called', 5: 'fire lit'}, order={0: 'salvo called', 5: 'thrown up'}, let={0: 'ship leaves'})
@functools.lru_cache(maxsize=None)
def raw(name, level):                               # what the strip does, a frame each
    script, a, b = STRIP[name]; return strip(level, script)[a:b]
def differ(a, b): return sum(a.get(q) != b.get(q) for q in a.keys() | b.keys())
@functools.lru_cache(maxsize=None)
def pool():                                         # the bodies kept, the same at every level: the blows first and as they are, then every frame that no kept one is near to
    level = 1; kept, use = [], {}; q = [(n, i, p) for n in STRIP for i, (p, *_) in enumerate(raw(n, level))]; far = lambda a, b: max((max(abs(u[0] - v[0]), abs(u[1] - v[1])) if u and v else 0 if u is v else 9) for u, v in zip((a.near, a.far), (b.near, b.far)))
    for n, i, p in sorted(q, key=lambda v: (v[1] not in HITS.get(v[0], {}))):
        px = body_cell('right', level, 'scarf', p); near_ = [(differ(px, k[1]), j) for j, k in enumerate(kept) if far(p, k[0]) < 1.6]; best = min(near_, default=(999, 0))
        if best[0] > SAME: kept.append((p, px, (n, i))); best = (0, len(kept) - 1)
        use[n, i] = kept[best[1]][2]
    return use
def right(name, level):
    out_ = []; body_ = lambda i: raw(pool()[name, i][0], level)[pool()[name, i][1]][0]
    for i, (p, ang, far, glass) in enumerate(raw(name, level)):
        ang = (ang + 180) % 360 - 180; k = Frame(body_(i), 2, None if far else ang, ang if far else Glass(glass) if glass is not None else None, False, True, HITS.get(name, {}).get(i, ''))
        if out_ and vars(out_[-1].pose) == vars(k.pose) and not k.hit and all((a is None) == (b is None) and (a is None or abs(a - b) < 2.5) for a, b in ((out_[-1].ang, k.ang), (out_[-1].ang2, k.ang2))): out_[-1].ticks += 2; continue
        out_.append(k)
    return out_
REST_ = lambda i=0, **k: Pose(i=i, far=(10, -9), **k)
def base_right(name, i):                            # his own gaits with the pole where the strips carry it
    if name == 'idle': return Frame(REST_(i), 8, None, -88, behind2=True)
    if name in ('walk', 'run'): p = stride('right', i, name == 'run'); p.far = (10, -9); return Frame(p, TICKS[name], None, -88, behind2=True)
    if name == 'dash': p = dash('right', i); p.near, p.far = (((-3, -14), (6, -9)), ((-5, -10), (9, -7)), ((-5, -10), (9, -7)), ((-5, -10), (9, -7)), ((4, -11), (8, -8)))[i]; return Frame(p, 3, (-125, -155, -170, -170, -135)[i])
    if name == 'land':                              # the pole's foot bites with his boots, he rises along it
        p = land('right', i); p.near, p.far = (((4, -11), (8, -9)), ((9, -9), (10, -13)), ((9, -9), (10, -12)), ((8, -10), (10, -13)), (None, (10, -10)), (None, (10, -9)))[i]; a = (-100, -84, -86, -87, -88, -88)[i]; return Frame(p, 4, a if i < 4 else None, None if i < 4 else a, behind2=True)
    if name == 'hurt': p = hurt('right', i); p.near, p.far = (((6, -12), (9, -13)), ((5, -8), (10, -11)), ((5, -5), (10, -9)), ((5, -5), (10, -9)), (None, (10, -9)))[i]; return Frame(p, 4, None, (-62, -70, -84, -86, -88)[i], behind2=True)
    p = tired('right', i); b = (0, -1, 0, 1)[i]; p.near, p.far = (9, -9 + (b > 0)), (10, -13 + (b > 0)); return Frame(p, 10, -84 + b, None)
    if f == 'down': return Front(arms=(s, o), legs=legs, **k)
    return Front(arms=(o, s), legs=legs, **k)
T = lambda *a: ('to', *a)
# a blow is written once, in his own space, and seen from the front or from behind. a: px to his sword side, u: up, f: ahead of him.
# a ground px ahead is FLAT px on the screen; the pole is a direction in the same space, so its angle and how long it looks come out by themselves
FLAT = .6
def spot(f, h): a, u, d = h; return (-a, -u + FLAT * d) if f == 'down' else (a - 1, -u - FLAT * d)
def along(tip, side): t, r = math.radians(tip), math.radians(side); return math.sin(r), math.cos(t) * math.cos(r), math.sin(t) * math.cos(r)      # tip: from upright to ahead; side: to his sword side
def aimed(f, tip, side):                            # the pole on the screen: angle, long. end on it keeps to up or down, never lies out to a side
    a, u, d = along(tip, side); x = -a if f == 'down' else a; y = -u + (FLAT if f == 'down' else -FLAT) * d; n = math.hypot(x, y); v = math.degrees(math.atan2(y, x)); up = -90 if y < 0 else 90; free_ = 12 + 60 * min(1, max(0, (n - .3) / .3))
    if n < .6: v = up + max(-free_, min(free_, v - up))
    n = min(100, max(30, round(n * 20) * 5)); return v, n if n < 95 else 100
def bent(s, sink, h, out=1):                        # the elbow: out and down from the line of shoulder and hand
    x0, y0 = s * 8, -10 + min(1, max(0, sink)); y1 = h[1] + sink; dx, dy = h[0] - x0, y1 - y0; n = max(.1, math.hypot(dx, dy)); k = math.sqrt(max(0, 49 - n * n / 4)) if n < 14 else 0; c = [(x0 + dx / 2 + m * -dy / n * k * .85, y0 + dy / 2 + m * dx / n * k * .85) for m in (-1, 1)]
    x, y = max(c, key=lambda p: p[0] * s * out + p[1] * .5); return max(-16, min(15, x)), min(-3, y) - sink
class Key:
    """hold: which hand has the pole (s, o), grip: where, tip and side: how it points; other: the second hand, a spot or px along the pole from the grip.
    head: (side, down, ahead); coat: (off his back, hem up, to his sword side); fling: his plaits apart; step: which foot goes ahead; eye: the glass at it"""
    def __init__(s, n=0, how='both', hold='o', grip=(-13, 9, 0), tip=0, side=-2, other=(10, 4, 0), sink=.5, x=0, head=(0, 0, 0), coat=(1, 0, 0), fling=0, sway=0, step='', open=0, short=0, tilt=0): s.__dict__.update({k: v for k, v in locals().items() if k != 's'})
REST = Key(); UP = Key(4, 'out', 's', (10, 20, 1), 2, 2, (-15, 15, 0), -1, coat=(5, 3, 0), fling=2, open=1)
def key(base, n, how='both', **k): o = Key(); o.__dict__.update({**vars(base), 'n': n, 'how': how, **k}); return o
PASS = Key(2, 'both', 'o', (-6, 11, 4), 6, -8, -5, 1.5, head=(0, 0, 1))
COCK = Key(2, 'out', 's', (10, 19, -3), -38, 35, -7, 3, 1, (1, 0, -4), (1, 0, 0), -1, 2, tilt=.05)
SEEK = Key(4, 'both', 's', (11, 11, 0), -6, 16, (-9, 14, 3), 2.5, head=(0, 0, 1))
SCRIPT = dict(
    stab=(REST, key(PASS, 2, grip=(-9, 9, 4), tip=62, side=-12), Key(3, 'both', 's', (10, 9, -5), 88, -10, 10, 3, 1, (1, 0, -5), (1, 0, 0), -1, 1), Key(1, 'both', 's', (11, 9, -7), 90, -10, 11, 3.5, 1, (1, 0, -6), (0, 0, 0), -1, 1),
        Key(3, 'line', 's', (4, 10, 12), 92, -3, (-14, 11, -9), 1.5, 0, (0, 0, 6), (7, 6, 0), 3, 0, 's', 2, 1), Key(2, 'out', 's', (3, 10, 14), 93, -2, (-15, 13, -10), 1.5, 0, (0, 0, 7), (8, 6, 0), 3, 0, 's', 2, 1),
        Key(4, 'both', 's', (-6, 9, 7), 78, -12, -5, 2, 0, (0, 0, 2), (3, 1, 0), 0, 0, '', 1), key(REST, 4)),
    swing=(REST, PASS, Key(3, 'both', 's', (9, 17, -1), -20, 20, -7, 2.5, 1, (0, 0, -2), (1, 0, 0), 0, 1), COCK,
        Key(4, 'line', 's', (2, 11, 11), 88, -4, -6, 1, -1, (-1, 0, 4), (6, 5, 1.5), 3, -2, 'o', 2, 1), Key(2, 'out', 's', (-2, 9, 11), 94, -32, -6, 1.5, -2, (-2, 0, 5), (5, 4, 2), 2, -3, 'o', 2, 1, -.04),
        Key(4, 'both', 's', (-5, 10, 5), 40, -26, -5, 1.5, -1, (-1, 0, 2), (2, 1, 2), 0, -1, '', 1), key(REST, 4)),
    butt=(REST, Key(2, 'both', 'o', (-14, 12, 1), 0, -2, (12, 6, 2), 2.5, head=(0, 0, 1)), Key(2, 'out', 'o', (-14, 10, 1), 0, -2, (13, 5, -3), 3.5, 0, (0, 0, 1), (0, 0, 0), 0, 0), Key(3, 'out', 'o', (-14, 17, 1), 0, -1, (14, 13, 0), -1, 0, (0, -1, 0), (3, 1, 0), -1, 0, 'air'),
        Key(3, 'out', 'o', (-14, 19, 1), 2, 0, (13, 17, 1), -1, 0, (0, -1, 0), (5, 4, 0), 2, 0, 'air', 1), Key(2, 'line', 'o', (-14, 12, 1), 0, -2, (13, 12, 1), 2, 1, (0, 0, 0), (7, 7, 0), 4, 0, '', 2), Key(2, 'out', 'o', (-13, 10, 1), 0, -2, (9, 3, 4), 2.5, 1, (1, 0, 0), (4, 3, 0), 1, 1, '', 2), Key(5, 'both', 'o', (-13, 10, 1), 0, -2, (9, 5, 4), 2, 0, (0, 0, 1), (1, 0, 0), 0, 0, '', 1), key(REST, 5)),
    glass=(REST, PASS, SEEK), glass_let=(SEEK, Key(3, 'both', 's', (11, 14, -1), -12, 24, (-6, 9, 4), 2, 0, (0, 0, 0), (1, 0, 0)), key(COCK, 4, 'both')),
    tap=(REST, PASS, Key(3, 'both', 's', (9, 13, -2), -28, 14, (-9, 9, 4), 3.5, 1, (1, 0, -2), (0, 0, 0), -1, 1), Key(5, 'out', 's', (9, 22, 1), 2, 2, (-13, 13, 1), -1, 0, (0, 0, 0), (4, 3, 0), 2, 0, '', 1),
        Key(3, 'line', 's', (11, 11, 9), 84, 8, (-13, 20, 0), .5, 1, (1, 0, 2), (5, 4, -2), 2, 1, 's', 1), Key(5, 'out', 's', (11, 11, 11), 88, 6, (-14, 22, 0), 0, 1, (1, 0, 3), (4, 2, -2), 1, 1, 's', 1), Key(3, 'both', 's', (-6, 9, 7), 74, -12, -5, 1.5, 0, (0, 0, 1), (2, 1, 0), 0, 0), key(REST, 3)),
    call=(REST, PASS, Key(3, 'both', 's', (7, 11, 4), 14, 8, -5, 4, 0, (0, 0, 2), (1, 0, 0), -1, 0), UP),
    order=(UP, Key(3, 'out', 's', (10, 14, 1), -16, 10, (-11, 11, 3), 3.5, 0, (0, 0, 1), (1, 0, 0), 0, 0, '', 1), Key(2, 'both', 's', (9, 23, 3), 12, -2, (-14, 20, 1), -2, 0, (0, -1, 0), (8, 6, 0), 3, 0, '', 1), key(UP, 5, 'both')),
    let=(UP, Key(2, 'out', 's', (9, 13, 2), 14, 4, (-9, 10, 3), 3, 0, (0, 0, 2), (3, 2, 0), 0, 0), Key(3, 'both', 's', (-4, 11, 4), 18, -10, -5, 2.5, 0, (0, 0, 1), (1, 0, 0), 0, 0), key(REST, 5)))
# from behind too the pole goes from hand to hand before him: a moment it stands behind his hat, both hands on it. a blow goes past the hat, never out of it
OVER = Key(2, 'both', 'o', (-5, 13, 7), 3, -3, -6, 1.5, 0, (0, 0, 1), (2, 1, 0), 1, 0)
BACK = Key(2, 'both', 'o', (-9, 12, 5), 3, -3, -4, 1.5, 0, (0, 0, 1), (3, 1, 0), 1, 0)
FORE = Key(3, 'both', 's', (6, 13, 7), 6, -6, -5, 1.5, 0, (0, 0, 1), (3, 1, 0), 1, 0)
SPY = key(SEEK, 4, grip=(14, 13, 0), other=(-8, 15, 3))
OWN = dict(down=dict(
    swing=(*SCRIPT['swing'][:6], Key(3, 'both', 's', (-5, 10, 6), 63, -10, -5, 1.5, -1, (-1, 0, 2), (2.5, 2, 2), 1, -1, '', 1), Key(1, 'both', 's', (-6, 10, 5), 31, -9, -5, 1.5, 0, (0, 0, 1), (2, 1, 1), 0, 0, '', 1), key(REST, 4)),
    tap=(*SCRIPT['tap'][:4], *(key(k, k.n, k.how, other=o) for k, o in zip(SCRIPT['tap'][4:6], ((-14, 8, -4), (-15, 9, -6)))), *SCRIPT['tap'][6:])), up=dict(
    stab=(REST, OVER, Key(3, 'both', 's', (15, 8, -5), 82, 14, (-13, 9, 2), 3, 1, (-2, 0, -3), (1, 0, 0), -1, 1, tilt=-.04), Key(1, 'both', 's', (15, 7, -7), 84, 14, (-13, 10, 3), 3.5, 1, (-2, 0, -4), (0, 0, 0), -1, 1, tilt=-.04),
        Key(3, 'line', 's', (13, 14, 12), 72, 3, (-15, 8, -9), 1, 0, (-3, 0, 5), (7, 6, 0), 3, -1, 's', 2, 1, -.08), Key(2, 'out', 's', (13, 15, 14), 72, 2, (-16, 9, -10), 1, 0, (-3, 0, 6), (8, 6, 0), 3, -1, 's', 2, 1, -.08),
        key(FORE, 3, open=1), key(BACK, 2), key(REST, 3)),
    swing=(REST, OVER, Key(3, 'both', 's', (12, 17, -1), -20, 24, (-12, 10, 2), 2.5, 1, (0, 0, -2), (1, 0, 0), 0, 1), COCK,
        Key(4, 'line', 's', (13, 17, 7), 62, -14, (-14, 11, -4), 1, -1, (-2, 0, 4), (6, 5, 1.5), 3, -2, 'o', 2, 1), Key(2, 'out', 's', (11, 19, 9), 58, -46, (-14, 14, -2), 1.5, -2, (-2, 0, 5), (5, 4, 2), 2, -3, 'o', 2, 1, -.04),
        key(FORE, 2, open=1), key(BACK, 2), key(REST, 4)),
    glass=(REST, OVER, SPY),
    tap=(REST, OVER, Key(3, 'both', 's', (15, 14, -2), -28, 12, (-12, 9, 4), 3.5, 1, (1, 0, -2), (0, 0, 0), -1, 1), Key(5, 'out', 's', (12, 22, 1), 2, 2, (-14, 11, 1), -1, 0, (0, 0, 0), (4, 3, 0), 2, 0, '', 1),
        Key(3, 'line', 's', (13, 11, 9), 84, 8, (-15, 9, -5), .5, 1, (-1, 0, 2), (5, 4, -2), 2, 1, 's', 1), Key(5, 'out', 's', (13, 11, 11), 86, 6, (-15, 10, -6), 0, 1, (-1, 0, 3), (4, 2, -2), 1, 1, 's', 1), key(FORE, 2), key(BACK, 1), key(REST, 3)),
    glass_let=(SPY, key(SCRIPT['glass_let'][1], 3, grip=(13, 15, -1)), key(COCK, 4, 'both')), order=(UP, Key(3, 'out', 's', (13, 16, 1), -16, 8, (-12, 11, 3), 2.2, 0, (0, 0, 1), (1, 0, 0), 0, 0, '', 1), Key(2, 'both', 's', (11, 23, 3), 12, -2, (-14, 20, 1), -2, 0, (0, 0, 0), (8, 6, 0), 3, 0, '', 1), key(UP, 5, 'both')),
    call=(REST, OVER, Key(3, 'both', 's', (12, 13, 3), 14, 10, (-13, 9, 3), 4, 0, (0, 0, 2), (1, 0, 0), -1, 0), UP),
    let=(UP, key(FORE, 2, 'both', sink=3), key(BACK, 3, sink=2.5), key(REST, 5))))
STEER = dict(steer=UP, steer_ahead=key(UP, 4, grip=(8, 18, 7), tip=24, side=0, other=(-14, 16, 5), sink=1.5, head=(0, 1, 7), coat=(6, 5, 0), step='s', short=1), steer_back=key(UP, 4, grip=(11, 20, -3), tip=-18, side=4, other=(-13, 9, 4), sink=1.5, head=(0, 0, -5), coat=(2, 0, 0), fling=-1, open=0),
    steer_left=key(UP, 4, grip=(6, 20, 1), tip=0, side=-28, other=(-16, 12, 0), sink=.5, x=-2, head=(-2, 0, 0), coat=(4, 2, 3), sway=-2, fling=0, tilt=-.05), steer_right=key(UP, 4, grip=(12, 18, 1), tip=0, side=28, other=(-12, 18, 1), sink=.5, x=2, head=(2, 0, 0), coat=(4, 2, -3), sway=2, fling=0, tilt=.05))
STEER_UP = dict(steer_left=key(STEER['steer_left'], 4, grip=(12, 20, 1)),      # from behind his fist stays beside the hat; ahead he lies into it: low, pole and free hand out before him, the coat off his legs
    steer_ahead=key(STEER['steer_ahead'], 4, grip=(12, 15, 9), tip=70, side=4, other=(-13, 14, 9), sink=3, head=(0, 1, 8), coat=(9, 9, 0), fling=3))
def mix(a, b, t): return tuple(mix(p, q, t) for p, q in zip(a, b)) if isinstance(a, tuple) else a + (b - a) * t
def second(k):                                      # where the second hand is: a spot, or on the pole
    if isinstance(k.other, tuple): return k.other
    return tuple(g + d * k.other for g, d in zip(k.grip, along(k.tip, k.side)))
def swapped(k): return key(k, k.n, k.how, side=k.side * (.45 if isinstance(k.other, tuple) else 1), hold='so'[k.hold == 's'], grip=second(k), other=-k.other if not isinstance(k.other, tuple) else k.grip)
def tween(a, b, t):
    if a.hold != b.hold: a = swapped(a)
    o = key(b, b.n, b.how); [setattr(o, n, mix(getattr(a, n), getattr(b, n), t)) for n in ('grip', 'tip', 'side', 'sink', 'x', 'head', 'coat', 'fling', 'sway', 'open', 'short', 'tilt')]
    if not isinstance(a.other, tuple) and not isinstance(b.other, tuple): o.other = mix(a.other, b.other, t)
    else: o.other = mix(second(key(o, 0, other=a.other)), second(key(o, 0, other=b.other)), t)
    o.step = (a.step if t < .3 else b.step) if a.step != b.step else b.step; o.half = t if a.step != b.step and b.step else 1 - t if a.step != b.step else 1; return o
def played(ks):                                     # a Key a strip frame. coat and plaits run after what the key asks, and past it
    a = ks[0]; flat = lambda k: [*k.coat, k.fling, k.sway]; now, v = flat(a), [0] * 5; out_ = []; was = a.head[1] + a.sink
    for b in ks[1:]:
        for i in range(b.n):
            o = tween(a, b, EASE[b.how]((i + 1) / b.n)); goal = flat(b)
            for j in range(5): v[j] = v[j] * .55 + (goal[j] - now[j]) * .3; now[j] += v[j]
            o.coat, o.fling, o.sway = (max(0, now[0]), max(0, now[1]), now[2]), now[3], now[4]; h = o.head[1] + o.sink; o.late = max(-1.4, min(1, (was - h) * .6)); was = h; o.wave = len(out_) * 1.3; out_.append(o)
        a = b
    return out_
def seen_(f, k, eye=False):                         # his body as a Front, the way he looks
    d = f == 'down'; m = -1 if d else 1; st = getattr(k, 'half', 1); hs = {k.hold: k.grip, 'so'[k.hold == 's']: second(k)}; arms = {}
    for w, h in hs.items():
        s = m if w == 's' else -m; rest_ = w == 's' and math.dist(h, REST.other) < 1.5; x, y = spot(f, h); y = max(-25, y); e = bent(s, k.sink, (x, y)); e = (s * 15, -8) if eye and w == 'o' else e
        arms[w] = (0, 0, '') if rest_ else ('to', x, y, *e, *(['back'] if (h[2] < -5 and abs(h[0]) < 12 if d else h[2] > 5 and h[1] < 16) else []))
    wide = min(2, max(0, k.sink * .6)); lead = {'s': 0, 'o': 0}; how = dict(s='', o=''); out = {'s': m * wide, 'o': -m * wide}
    if k.step == 'air':
        lead = dict(s=-2, o=-1) if st > .5 else dict(s=-1, o=0)
        if st > .5: how = dict(s='knee' if d else 'sole', o='far' if d else 'sole')
    elif k.step:
        r = 'so'[k.step == 's']; big = st > .45
        if d: lead[k.step], lead[r] = (2, -1) if big else (1, 0); how = {k.step: 'knee' if big else '', r: 'far' if big else ''}
        else: lead[k.step], lead[r] = (-1, 1) if big else (0, 1); how = {k.step: '', r: 'sole' if big else ''}
        out[k.step] *= .3
    legs = {w: (out[w], lead[w], how[w]) for w in 'so'}; pair = lambda q: (q['s'], q['o']) if d else (q['o'], q['s']); t, up, c = k.coat; hd = (m * k.head[0], k.head[1] + FLAT * k.head[2] * (1 if d else -1)); sw = m * k.sway; hd = hd if d else (hd[0], max(hd[1], -2 - k.sink))      # from behind a gap opens at his neck past that
    return Front(sink=k.sink, x=m * k.x, head=hd, hat=(-.3 * hd[0], getattr(k, 'late', 0)), tilt=m * k.tilt, plait=(sw - k.fling, sw + k.fling), arms=pair(arms), legs=pair(legs), tail=(max(0, t + c), max(0, t - c)) if d else (max(0, t - c), max(0, t + c)), lift=up if d else min(3.2, up), wave=getattr(k, 'wave', 0), swing=m * c * .5, open=k.open, short=k.short if d else 0)
def framed(f, k, ticks, hit='', eye=False):
    s = f == 'up'; v, long = aimed(f, k.tip, k.side); past = k.tip > -12 if s else k.tip < -12; p = seen_(f, k, eye); mine = k.hold == 's'; g = Glass((90, -95)[s]) if eye else None
    return Frame(p, ticks, v if mine else None, g if mine else v, past if mine else False, (s if eye else False) if mine else past, hit, long if mine else 100, ((30, 60)[s] if eye else 100) if mine else long)
def steered(name, f, ref):                          # frames 0 to 3 he leans into it, then a round: he gives and takes, the hem runs, the free hand feels the wind
    out_ = []; t = 0; first = 0 if name == 'steer' else 4; whole_ = sum(k.ticks for k in ref[first:])
    for i, k in enumerate(ref):
        w = 0 if i < first else 2 * math.pi * (t + k.ticks / 2) / whole_; t += k.ticks if i >= first else 0; o = tween(UP, STEER_UP.get(name, STEER[name]) if f == 'up' else STEER[name], min(1, (i + 1) / 4)) if first else key(UP, 0); s1, s2, c2 = math.sin(w), math.sin(2 * w), math.cos(2 * w) - 1
        o.half = 1 if o.step and i > 1 else .4; o.sink += .5 * s2; o.side += 2.5 * s1; o.tip += 2 * s2; a, u, d = o.other; o.other = (a + .8 * s1, u + 1.6 * s2, d); a, u, d = o.grip; o.grip = (a, u - .5 * s2, d); T_, L_, C = o.coat
        o.coat = (T_ + .9 * s2, max(0, L_ + .4 * c2), C + 1.1 * s1); o.sway += 1.2 * math.sin(2 * w - 1); o.fling += .5 * c2; o.wave = i * 1.2 if i < first else 12 * w / math.pi; out_.append(framed(f, o, k.ticks))
    return out_
def faced(name, f, level):
    ref = right(name, level)
    if name in STEER: return steered(name, f, ref)
    if name == 'glass_hold':                        # he breathes, the glass goes along what he looks at
        out_ = []; t = 0; whole_ = sum(k.ticks for k in ref)
        for k in ref: w = 2 * math.pi * (t + k.ticks / 2) / whole_; t += k.ticks; o = key((SEEK, SPY)[f == 'up'], 0, sink=2.5 + .6 * math.sin(w), side=16 + 3 * math.sin(w), coat=(1.6 + math.cos(w), 0, .8 * math.sin(w)), sway=.9 * math.sin(w - 1)); o.wave = 8 * w / math.pi; out_.append(framed(f, o, k.ticks, '', True))
        return out_
    w = played(OWN[f].get(name, SCRIPT[name])); out_ = []; at = 0
    for k in ref: m = at + k.ticks // 2 - 1; at += k.ticks // 2; out_.append(framed(f, w[m], k.ticks, k.hit, name == 'glass' and m > 1))
    return out_
def back_of(f, v): return f == 'up' and (v + 180) % 360 - 180 < 8      # from behind: what points up the screen lies past him
def base_faced(name, f, i):
    s = f == 'up'; a = (-88, -92)[s]
    if name == 'idle': return Frame(Front(i=i, sink=(0, 0, 0, 1, 1, 1, 0, 0)[i], hat=(0, (0, 0, 0, -1, 0, 0, 1, 0)[i]), arms=(('to', -14, -9, -14, -6), (0, 0, ''))) if s else Front(i=i, hat=(0, (0, 0, 0, -1, 0, 0, 1, 0)[i]), arms=((0, 0, ''), T(13, -9, 14, -6))), 8, None, a, behind2=s)
    if name in ('walk', 'run'): p = stride(f, i, name == 'run'); y = -9 - round(p.sink) * (name == 'walk'); h = T(13, y, 14, -6) if not s else T(-14, y, -14, -6); p.arms = (p.arms[0], h) if not s else (h, p.arms[1]); return Frame(p, TICKS[name], None, a, behind2=s)
    if name == 'dash':
        p = dash(f, i); h = (T(13, -12, 14, -8), T(14, -14, 14, -9), T(14, -14, 14, -9), T(14, -14, 14, -9), T(14, -13, 14, -8))[i] if not s else (T(-14, -11, -14, -7), T(-14, -17, -14, -11), T(-14, -18, -14, -12), T(-14, -18, -14, -12), T(-14, -15, -14, -10))[i]
        v = (-74, -62, -57, -59, -70)[i] if not s else (-114, -150, 170, 166, -158)[i]; p.arms = (p.arms[0], h) if not s else (h, p.arms[1]); return Frame(p, 3, None, v, behind2=s)
    if name == 'land':                              # the pole's foot bites with his boots, he rises along it
        p = land(f, i); y = (-13, -15, -15, -14, -11, -9)[i]; h = T(13, y, 14, y + 4) if not s else T(-14, y, -14, y + 4); p.arms = (p.arms[0], h) if not s else (h, p.arms[1]); return Frame(p, 4, None, ((-82, -87, -88, -88, -88, -88), (-114, -96, -92, -92, -92, -92))[s][i], behind2=s)
    if name == 'hurt':
        p = hurt(f, i); m = -1 if s else 1; p.hat = ((m, -1), (m, -1), (m, -1), (0, s), (0, 0))[i]; p.head = p.head if s or i not in (2, 3) else (0, 1); p.tilt = (.1 * m, .12 * m, .05 * m, 0, 0)[i]; p.sink, p.head, p.bow = ((p.sink, p.head), (p.sink, p.head), (3.5, (0, 0)), (4, (0, 1)), (2, (0, 0)))[i] + (0,) if s else (p.sink, p.head, 0); h = [(15, -16, 14, -10), (14, -11, 14, -8), (12, -11, 14, -8), (12, -11, 14, -8), (13, -10, 14, -6)][i]; v = (-58, -68, -82, -84, -88)[i]; h = T(*h) if not s else T(-1 - h[0], h[1], -h[2], h[3]); v = v if not s else -180 - v
        p.arms = (p.arms[0], h) if not s else (h, p.arms[1]); return Frame(p, 4, None, v, behind2=s)
    p = tired(f, i); b = (0, -1, 0, 1)[i]; p.sink, p.head, p.bow = (3.5 + .8 * b, (0, 1), 0) if s else (p.sink, p.head, 0); h = T(12, -12 - b, 14, -8) if not s else T(-14, -11 - b, -14, -7); p.arms = (p.arms[0], h) if not s else (h, p.arms[1]); return Frame(p, 10, None, (-86, -94)[s] + b, behind2=s)
@functools.lru_cache(maxsize=None)
def moves_(name, f, level):
    if name in TICKS: return [base_right(name, i) if f == 'right' else base_faced(name, f, i) for i in range(ACTS[name][0])]
    return right(name, level) if f == 'right' else faced(name, f, level)
def moves(name, f, level): return moves_(name, f, level)
@functools.lru_cache(maxsize=None)
def tool(level):                                    # long: hundredths of it that show; the shaft gives way, fork and fist stay whole
    c, me, _ = captain.deck(level, ()); me.tick(); L, B = captain.LONG, captain.BACK_
    def draw(at, ang, long=100):
        if isinstance(ang, Glass): return lens(at) if long < 50 else tube(at) if long < 100 else captain.glass(at, ang)
        if long == 100: return me.weapon(at, ang)
        if long < 40: return points(level, at)
        captain.LONG, captain.BACK_ = tuple(max(12, round(n * long / 100)) for n in L), tuple(max(4, round(n * long / 100)) for n in B)
        try: w = captain.pole(level)[0]; w.me = me; return w(at, ang)
        finally: captain.LONG, captain.BACK_ = L, B
    return draw
EYE = ('.kkkkk.', 'kksssok', 'ksWyyok', 'ksyybok', 'ksybbok', 'koooouk', '.kkkkk.')
def lens(at): return {(at[0] - 9 + x, at[1] - 3 + y): c for y, r in enumerate(EYE) for x, c in enumerate(r) if c != '.'}      # it looks at us: a brass ring on his eye, sky in it
ENDS = {1: ('..yy..', '.yWWy.', 'yWWWWb', '.yWWb.', '..bb..'), 2: ('..s..........o.', '.ss...yy....rr.', 'yWy..yWWb..yWy.', 'yWb..yWWb..yWb.', '.bbybbWWbbybb..', '......bb.......'), 3: ('..s............o..', '.sss...sWs....rrr.', 'sWWo..sWWWo..sWWo.', 'sWWo..sWWWo..sWWo.', '.sWo...WWo...sWo..', '..ossooWWoosooo...', '.......oo.........')}
def points(level, at):                              # the pole looks at us: its three points in a row under the fist, the bar between them
    r = ENDS[level]; return ink({(at[0] - len(r[0]) // 2 + x, at[1] + 3 + y): c for y, l in enumerate(r) for x, c in enumerate(l) if c != '.'})
TUBE = ('yWb', 'sWs', 'www', 'swu', 'www', 'sss', 'wkw')
def tube(at): return ink({(at[0] - 1 + x, at[1] - 9 + y): c for y, r in enumerate(TUBE) for x, c in enumerate(r)})      # from behind: brass, dark rings, the far rim with a glint
def dress(px, f, level, p):                         # the black bottle at his hip (captain.py belt), over all but his back and an arm laid across it
    if f == 'up' or f == 'down' and isinstance(p, Front) and p.arms[0][0] == 'to' and p.arms[0][1] > -4: return px
    x, y = (round(3 + getattr(p, 'hip', 0) * .3), -4 + round(p.sink)) if f == 'right' else (-7 + round(getattr(p, 'x', 0)), -5 + round(min(1, p.sink)))
    q = dict(px); q.update({(a, b): c for (a, b), c in ink({(x + a, y + b): v for b, r in enumerate(('.o', 'by', 'bn', 'nn')) for a, v in enumerate(r) if v != '.'}).items()}); return q
def held(level): return tool(level)
off = held
