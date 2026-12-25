# colonybead_moves.py: the beads and their trades. a trade is taken down from the picked scene's own function (colony.py), once, and laid three ways: ticks, hits and pictures are the same in all, the heads
# seen from the front and from behind are colonyview_moves.py. layers: bead, us1..us4 its smears (the picture gone by, thinner each time). mark goal: the foe's feet
# all px lie round the bead's own middle; mark bead: where that is from his feet with a foe 46 px ahead and 9 high
# moves of a kind: <kind> one light trade from the frame he winds up; _on the next round while light is held; _back level 2, through them again; _miss nobody there; _grow heavy: the rest go in;
# _big the great trade; _big_on once more, for every other of its kind; _spot _last heavy held levels 1 2, one bead and the last one; _line _head heavy held level 3 by the way it goes
# _turn: north and south, it comes home: from the way it struck back to its profile, before the springs have it; every trade begins with the same two the other way round
# num: way <s> <g> <along> <s> <g> <high> <across>: along = s start + g goal + a, high the same with the foe's middle: so it aims at whom it is sent. then size, turn, jaws, face and what it hits with
from game import *
import colony, colony3, colonyview_moves as view
STILL = ('vulture', 'skeleton', 'kite')              # front and back are as at rest, or it spins: no turning
KINDS = ('sting', 'grazer', 'crab', 'collie', 'kite', 'imp', 'wolf', 'vulture', 'skeleton'); AIMED = ('crab', 'collie', 'wolf', 'vulture')
WAYS = dict(right=(1, 0), down=(0, 1), up=(0, -1)); GOAL, HIGH = 46, 9
START = lambda l, side: dict(right=(23 - colony.SHIFT['drift', l] + 2, colony.FREE[l][0][1], 1), down=(-15, 9, 1), up=(-21, 31, -1))[side]       # where the first in line rests: px, height, y
def _none(*a): yield
colony.landing = _none                               # whom the sail threw up falls by the game's own rule, and that is its blow
def _falls(c, o): yield from colony.nap(8); o.hurt(2, 0, r=14)
colony.landing_on = _falls
class Dummy:                                         # who is struck: stands still, writes down what lands on him
    big = hidden = dying = held_ = shake = False; lift = vx = vu = burn = stunned = near_ = 0; kind = 'grazer'; tint = grip = None; w = 12; dir = 'left'; hp = 99
    def __init__(s, c, x, y, high): s.c, s.x, s.y, s.high = c, x, y, high; s.log = []
    def hurt(s, dmg=1, vx=0, up=0, stun=16, r=8, ang=None, vy=0): s.log.append((dmg, r))
def seat(kind, l, k, S, G, H, foe=True):             # a stage without a picture: him, the bead first in line, one foe
    c = Tape(); me = c.me = Alien(c, 24, 75, 'drift', l, 'right'); co = colony.Colony(c, me, [kind] + ['sting'] * (colony.N[l] - 1)); b = co.beads[0]; o = Dummy(c, 24 + G, 75, H); c.foes = [o] if foe else []
    b.x, b.up, b.y, b.ang, b.op, b.vx = 24 + S, 15, 76, 0, colony.IDLE.get(kind, 12), 0; return c, me, co, b, o
@functools.lru_cache(maxsize=None)
def taken(kind, l, what, k=1, S=23, G=GOAL, H=HIGH, U=15):
    c, me, co, b, o = seat(kind, l, k, S, G, H, not what.endswith('miss')); b.up = U; out = []; n = len(co.beads); b.R = colony.R1[l]; top = round((7.5 + .75 * co.n) * colony.BIG[kind], 2)
    if what in ('light', 'miss'): g = colony.both(colony.grow(c, b, 6), after(3, colony.DEED[kind](c, b, False, k)))
    elif what == 'back': b.R = 6; b.x = o.x; b.up = H + 2; b.op = 4; g = colony.homeward(c, b)
    elif what == 'grow':
        T = 6 + n; r0 = b.R
        def g_():
            for t, _ in enumerate(colony.fly(c, b, me.x + 24, 18, T, 'both', me.y + 1, ang=-10, op=24)): b.R = max(b.R, *[lerp(r0, top, (i + 1) / (n - 1)) if (t + 1 - i) / 6 >= 1 else 0 for i in range(n - 1)]); yield
            yield; yield
        g = g_()
    elif what in ('big', 'bigmiss'): b.R = top; b.x = me.x + 24; b.up = 18; b.ang = -10; b.op = 24; g = colony.DEED[kind](c, b, True, k)
    elif what in ('spot', 'last'): g = spot(c, b, l, o, what == 'last', k, top)
    for t, _ in enumerate(g):
        out.append((b.x - me.x, b.up, b.y - me.y, b.R, b.ang, b.op, b.face or 1, tuple(o.log), b.back)); o.log.clear(); o.dying = False; c.t += 1
        if o.lift > 0 and not o.grip and not o.held_: o.vu -= .5; o.lift = max(0, o.lift + o.vu)
        for h in list(c.scripts):
            try: next(h)
            except StopIteration: c.scripts.remove(h)
        assert t < 200, (kind, what)
    if o.log and out: out[-1] = (*out[-1][:7], out[-1][7] + tuple(o.log), out[-1][8])
    return out
def spot(c, b, l, o, end, side, top):                # one() of one_spot (1) and of juggle (2): side 1 beyond the foe, -1 on this side; height as H says
    f = c.me.f; x, m = o.x, o.high; s_ = side if not end else -1; b.free = True; b.face = -s_; R = 6.5 if not end else ((10, 11, 13)[l - 1] if l == 1 else 13) * colony.BIG[b.kind]; c.scripts.append(colony.grow(c, b, R, 5)); next(c.scripts[-1])
    if l == 1:
        yield from colony.fly(c, b, x + s_ * (28 if not end else 24), m + 14, 6 if not end else 9, 'both', c.me.y + 2, arc=8, op=34, ang=20); yield from colony.fly(c, b, x + s_ * (b.R * 1.2 + 3), m + 2, 2, 'into', op=4, ang=0); o.hurt(20 if end else .1, r=17 if end else 10)
        if end: yield from colony.nap(9)
        else: yield from colony.nap(3); yield from colony.fly(c, b, x + s_ * 20, m + 26, 4, 'line', op=20)
    else:
        yield from colony.fly(c, b, x + s_ * (24 if not end else 32), m - 12, 7, 'both', c.me.y + 2, arc=3, op=34, ang=-40 if not end else 0); yield from colony.fly(c, b, x + s_ * (12 if not end else b.R * .9), m + (0 if not end else 3), 2, 'into', op=4); o.hurt(20 if end else .1, r=21 if end else 9)
        if end: yield from colony.nap(9)
        else: yield; yield from colony.fly(c, b, x + s_ * 6 + f * 4, m + 18, 3, 'out', op=20, ang=-60)
def linear(kind, l, what, k):                        # each frame as start, goal and what is left: from three takings, exact for all that is laid between two places
    a = taken(kind, l, what, k); s = taken(kind, l, what, k, S=33); g = taken(kind, l, what, k, G=GOAL + 8); h = taken(kind, l, what, k, H=HIGH + 10); u = taken(kind, l, what, k, U=25); assert len(a) == len(s) == len(g) == len(h) == len(u), (kind, what); out = []
    for i, A in enumerate(a):
        cs, cg = (s[i][0] - A[0]) / 10, (g[i][0] - A[0]) / 8; us, uh = (u[i][1] - A[1]) / 10, (h[i][1] - A[1]) / 10; out.append(((cs, cg, A[0] - cs * 23 - cg * GOAL), (us, uh, A[1] - us * 15 - uh * HIGH), A))
    return out
def ghost(px, got, big):                             # Colony.smear: the picture once gone by, twice, three times: thinner, darker, torn
    return lambda l: {(a, e): (('W', 'y', 'b') if l < 3 else ('y', 'b', 'n'))[min(2, got - 1)] if v in 'Wso' else 'y' if v == 'y' and got < 2 else 'b' for (a, e), v in px.items() if v != 'k' and soft(a + got * 3, e * 2, got) > .3 + got * .13 + .2 * big}
def at(px, x, y): return {(a + round(x), b + round(y)): c for (a, b), c in px.items()}
CLEAR = dict(collie=14, kite=12, imp=14)               # north: px further off, clear of his float, that would hide what is done close to him (south: the imp 8, the great sail 14: over the middle, for fire and wind go straight, and clear of his face)
EDGE = dict(sting=(1, .8), grazer=(2, 1.6), crab=(1.1, 1.4), collie=(2.1, .9), wolf=(1.9, 1), imp=(1.6, 1.2), kite=(1.75, 1.3), skeleton=(1, 1))      # south: how far a bead goes up from its middle and to its side, in R
TALL = dict(crab=0, collie=-.3, wolf=-.3)                 # north: how much of it may stand behind his float: a snout, a claw reaches up out of there
def clear(f, kind, R, x, cs, up, side=-1):                    # north and south: a bead near him goes round him on our left, not behind his float, not before his face (side 1: on our right, for one that starts there, the second of two); x where it would be, cs what is left of its start, up its middle over his feet on the picture
    if f == 'up': k, w = (42 + TALL.get(kind, .8) * R - up) / 26, 21 + .9 * R
    elif f == 'down': k, w = (up + EDGE[kind][0] * R - 6) / 8, 9 + EDGE[kind][1] * R
    else: return x
    k = max(0, min(1, k)); k = k * k * (3 - 2 * k); return side * lerp(max(x * side, w * k), x * side, cs ** 8)
def turning(kind, l, f, i, R=5.5):                   # from the profile it rests in to the way it strikes, and back as it comes home: a third, two thirds, then colonyview's front or back
    return colony.bead(kind, l, R, (24, 60)[i] * WAYS[f][1], round(colony.IDLE.get(kind, 12) / 6) * 6)
def lay_out(kind, l, f, rows, spot_=False, wound=False, leave=-1):      # what was taken down, laid the way he faces; wound: it begins at rest, so it turns first
    out = []; wx, wy = WAYS[f]; sx, su, sy = START(l, f); way = []; flat = f != 'right' and (spot_ or kind == 'vulture')
    for (cs, cg, a), (us, uh, h), A in rows:
        al, ac = (cg * GOAL + a, A[2]); hi = us * su + uh * HIGH + h
        if f == 'down' and kind == 'vulture' and hi > 20: us, uh, h = us * .35, uh * .35, h * .35 + 13; hi = us * su + uh * HIGH + h      # south: it hangs between the two, not before his face
        R, ang, op, face = A[3:7]
        if f == 'down' and kind == 'vulture': d = max(0, hi - ac - max(0, 11 - 1.1 * A[3])) * (1 - cs ** 8) * (1 - cg); hi, h = hi - d, h - d      # under his chin, never over his face
        if f == 'right': x, y = cs * sx + al, ac
        elif flat: x, y = cs * sx + a, wy * cg * GOAL + ac          # from above, from his left and right: the same whichever way he stands
        else: x, y = cs * sx + (ac if f == 'up' else -ac), cs * sy + wy * al
        far = (CLEAR.get(kind, 0) * (1 - cs - cg * (.5 if kind == 'collie' else 1)) if f == 'up' else dict(imp=8, kite=14 * max(0, min(1, (A[3] - 5.5) / 2.5))).get(kind, 0) * (1 - cs - cg * (kind == 'imp')) if f == 'down' else 0) * (not flat); y += wy * far; x = x if flat else clear(f, kind, round(R * 2) / 2, x, cs, hi - y)
        px = turning(kind, l, f, len(out)) if wound and f != 'right' and len(out) < 2 and kind not in STILL else view.seen(kind, l, R, ang, op, 'right' if flat else f, face); L = {'bead': px}; p = (x, y - hi); way.append((p, px)); last_, got = p, 0; big = R > 8
        for q, old in way[-2:-8:-1]:
            if math.dist(q, last_) < (11 if big else 7): continue
            got += 1; last_ = q; g = ghost(px, got, big)(l)
            if g: L[f'us{got}'] = at(g, round(q[0]) - round(p[0]), round(q[1]) - round(p[1]))
            if got >= (1 if big else l + 1): break
        hit = max((r for _, r in A[7]), default=0)
        out.append(Frame(L, 2, dict(bead=(round(p[0]), round(p[1])), goal=(wx * GOAL, wy * GOAL)), hit='' if not hit else 'hit' if hit < 12 else 'hard', num=(f'way {cs:.3f} {cg:.3f} {a + far:.1f} {us:.3f} {uh:.3f} {h:.1f} {A[2]:.1f} size {round(R * 2) / 2:g} turn {round(ang / 12) * 12} jaws {round(op / 6) * 6} face {face}' + ''.join(f' hit {d:g},{r:g}' for d, r in A[7]) + (' behind' if A[8] else '') + (' leave' if len(out) == leave else ''),)))
    return out
def by_way(kind, l, f, head):                        # heavy held, level 3: the beast. frames 0..8 its nose from 48 up to 48 down, shut, 9..17 open; facing up and down: going so
    R = dict(grazer=8, kite=9, skeleton=9).get(kind, 12) if head else dict(grazer=5, kite=5.5).get(kind, 6.5); O = (4, 18 if head else 36); A = range(-48, 49, 12) if f == 'right' else (0,)
    return [Frame({'bead': view.seen(kind, l, R, a, o, f)}, 2, dict(bead=(0, 0)), num=(f'turn {a} jaws {o} size {R}',)) for o in O for a in A]
def resting(kind, l, first):                         # first: before him, turned 24 12 0 -12 -24 as it falls or climbs, then its jaws 6 less and 6 more. small: awake, awake open, asleep, the oldest of a full line (grey, holed)
    if not first: return [Frame({'bead': colony.bead(kind, l, 0, 0, o, d, h)}, 2, dict(bead=(0, 0))) for o, d, h in ((0, 0, False), (20, 0, False), (0, 1, False), (0, 1, True))]
    m = colony.IDLE.get(kind, 12); q = lambda o: round(o / 6) * 6; return [Frame({'bead': colony.bead(kind, l, round(colony.R1[l] * 2) / 2, a, o)}, 2, dict(bead=(0, 0))) for a, o in [(-24, q(m)), (-12, q(m)), (0, q(m)), (12, q(m)), (24, q(m)), (0, q(m - 6)), (0, q(m + 6))]]
PATH = colony.curve(colony.WAY); FAR_ = [0]; [FAR_.append(FAR_[-1] + math.dist(a, b)) for a, b in zip(PATH, PATH[1:])]; GAP, SPEED, WIDE = 17, 8.5, 1.45
def place(d, f):                                     # px d along the beast's way round him: x, y from his feet. north and south the ring stands upright and is wider, he is taller than broad
    i = min(len(PATH) - 1, __import__('bisect').bisect(FAR_, max(0, min(FAR_[-1], d)))); x, y = PATH[i]; return (x, y + 1) if f == 'right' else (-y * WIDE if f == 'down' else y * WIDE, x * WAYS[f][1] + 1)
def beast(l, f, row, t):                             # beast() of colony.py, frame t: each bead on it, first to last
    out = []; d = SPEED * (t + 1); sx, su, sy = START(l, f)
    for i, kind in enumerate(row):
        e = d - GAP * i - (5 if i else 0)
        if e < -24 or e > FAR_[-1]: continue
        k = max(0, min(1, (e + 24) / 24)); x, y = place(e, f); p, q = place(e + 5, f), place(e - 3, f); dx, dy = p[0] - q[0], p[1] - q[1]
        if f == 'right' or abs(dx) * 1.2 >= abs(dy): side, face, ang = 'right', 1 if dx >= 0 else -1, max(-50, min(50, math.degrees(math.atan2(dy, abs(dx) + 1.5))))
        else: side, face, ang = 'down' if dy > 0 else 'up', 1, 0
        out.append(dict(kind=kind, head=i == 0, x=lerp(sx, x, k), y=lerp(sy, y, k), up=lerp(su, (13 if i == 0 else 10) + 3 * math.sin(e * .07), k), side=side, face=face, ang=ang, op=(34 if i else 20) if int(e / 17) % 2 else 4))
    return out
def beast_px(l, f, b): R = (dict(grazer=8, kite=9, skeleton=9).get(b['kind'], 12) if b['head'] else dict(grazer=5, kite=5.5).get(b['kind'], 6.5)); return view.seen(b['kind'], l, R, b['ang'], (18 if b['head'] else 36) if b['op'] > 4 else 4, b['side'], b['face'])
ALTER = ('grazer', 'wolf')                           # they go there and back: a round is two
def left_(kind, l, w):                               # (rounds _on holds, the frame of the first round it leaves at: word leave; none: after its last)
    m = 1 + (kind in ALTER[:1 + (w == 'light')]); a, b = taken(kind, l, w, 1), taken(kind, l, w, 1 + m); return m, next((i for i, (p, q) in enumerate(zip(a, b)) if p != q), len(a))
def moves(name, f, l):
    kind, _, what = name.partition('_'); L = lambda w, k=1: linear(kind, l, w, k); lay_ = lambda rows, **k: lay_out(kind, l, f, rows, **k)
    def first(w): return lay_(L(w), wound=w == 'light', leave=left_(kind, l, w)[1])
    def more(w): m, d = left_(kind, l, w); a, b = len(taken(kind, l, w, 1)), L(w, 1 + m)[d:]; return lay_(b, leave=len(b) - (a - d))
    if what in ('first', 'small'): return resting(kind, l, what == 'first')
    if not what: return first('light')
    if what == 'on': return more('light')
    if what == 'turn': return [] if f == 'right' or kind in STILL else [Frame({'bead': turning(kind, l, f, i)}, 2, dict(bead=(0, 0))) for i in (1, 0)]
    if what == 'back': return lay_(L('back')) if l == 2 and kind in colony.HOME else []
    if what == 'miss': return lay_(L('miss'), wound=True) if kind in AIMED else []
    if what == 'grow': return lay_(L('grow'), wound=True)
    if what == 'big': return first('big')
    if what == 'big_on':
        if kind == 'vulture': return []              # the great beak takes one more up instead
        return more('big')
    if what in ('spot', 'last'): return [] if l == 3 else lay_out(kind, l, f, L(what, -1 if what == 'spot' else 1), True)
    if what == 'spot2': return [] if l == 3 else lay_out(kind, l, f, L('spot', 1), True)
    return by_way(kind, l, f, what == 'head') if l == 3 else []
NAMES = tuple(k + w for k in KINDS for w in ('', '_on', '_back', '_miss', '_grow', '_big', '_big_on', '_spot', '_spot2', '_last', '_line', '_head', '_first', '_small', '_turn')); ONLY = {k + w: ('right',) for k in KINDS for w in ('_first', '_small')}
