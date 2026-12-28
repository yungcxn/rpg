# w_held_him.py: him with The Held Ball. HOLD the two cupped palms and the ball between them in five stages, his hands of one size,
# one over it and one under, both arms seen, at his side at rib height; Palms what he wears; Holder the man: me.ball 0 to 5, me.ballat() its middle on the screen.
from w_held_art import *
from mane import stroke
SIZE = (1.9, 2.6, 3.5, 4.5, 5.6)                      # the ball's half width by stage; his hands never grow, they only part
HOLD = {n: (None, (-4 - SIZE[n - 1] * .55, -8.5), None) for n in range(1, 6)}      # the ball's middle, at his side at rib height
SLEEVE = (('ou', 'w'), ('ou', 'w'), ('yb', 'b'))      # his forearms: skin | skin | black to the wrist, the ball's light on them
HAND = (dict(s='W', o='y', u='b'), dict(s='W', o='s', u='o'), dict(s='W', o='W', u='y')); FORE = (('Wy', 'yb'), None, ('nk', 'nk')); LITUP = dict(k='k', w='u', u='o', o='s', n='b', b='y', y='W', r='o', g='l')      # one step up, only on the edge that looks at the ball
def hold(n, level, t=0):                             # the ball between his palms, stage n: {(x, y): letter}; one palm over it, one under, both arms seen across him
    r = SIZE[n - 1]; _, (bx, by), _ = HOLD[n]; B, px = {}, {}
    for x in range(-20, 6):
        for y in range(-22, 2):
            dx, dy = x - bx, y - by; d = math.hypot(dx, dy); turn_ = math.sin(math.atan2(dy, dx) * 2 + d * 1.4 - t * .4)
            if d <= r + .2: B[x, y] = 'W' if n < 2 or d < r - 1.1 and not (n > 2 and d > 1.2 and turn_ > .72) else 'y' if dx + dy < r * .4 else 'b'
    for e in range(3 if n > 2 else 2):               # torn points of light lick out of the side no hand covers
        A = math.pi + .8 * math.sin(t * .13 + e * 2.1); q = 1.2 + 2 * soft(t * .5, e * 9, 3) + n * .3
        for i in range(round(r), round(r + q) + 1): B.setdefault((round(bx + math.cos(A) * i), round(by + math.sin(A) * i)), 'W' if i < r + q * .5 else 'y')
    ux, uy, lx, ly = (round(v) for v in (bx + .3, by - r - .8, bx + .3, by + r + .8)); up = {(ux, uy): 'o', (ux + 1, uy): 'o', (ux, uy - 1): 's', (ux - 1, uy - 1): 's', (ux + 1, uy + 1): 'u', (ux - 2, uy - 1): 's', (ux + 1, uy - 1): 'o'}
    lo = {(lx, ly): 'o', (lx + 1, ly): 'o', (lx, ly + 1): 'o', (lx - 1, ly + 1): 's', (lx + 1, ly - 1): 'u', (lx - 2, ly + 1): 's', (lx + 1, ly + 1): 'u'}; tone = ''.join(SLEEVE[level - 1])
    for q in (stroke([(3, -9), (4, -6), (lx + 2, ly)], 2, 2, tone), stroke([(2, -11), (ux + 2, uy)], 2, 2, tone)): px.update({e: 'k' for e in ink(q) if e not in px}); px.update(q)
    px.update({e: 'k' for e in ink({p: c for p, c in B.items() if math.hypot(p[0] - bx, p[1] - by) <= r + .2}) if e not in B}); px.update(B)
    for q in (lo, up): px.update({e: 'k' for e in ink(q) if e not in B}); px.update(q)
    return px
HIP = P['hip'].but(sink=0, lean=.05, near=(-3, -6), far=(2, -6), hands=('hold', 'hold'), front=(0, 0, 1, 0), feet=((-8, 0), (8, 0))); CUP = HIP.but(lean=0, feet=((-3, 0), (4, 0)))      # the load in a wide stance | upright, only a spark
class Palms(Gear):
    """1 palms and forearms wound in sky cloth, the fingers bare | 2 bare, the lines of the palms lit | 3 palms white, seen when they open, the arms black to the wrist"""
    def __init__(s, level): s.level = level; s.fore = FORE[level - 1]; s.fistless = (False, False)
    def hand(s, at, ang, n, man):
        M = HAND[s.level - 1]; X, Y = math.floor(at[0]), math.floor(at[1]); kind = man.p.hands[n]
        if kind == 'hold': return {}
        if kind == 'push': q = {(0, 0): 'u', (0, -1): 'u', (1, 0): 'o', (1, -1): 'o', (2, -1): 'o', (2, -2): 's', (1, -3): 's', (2, 1): 's', (1, 2): 's', (2, 0): 'o', (1, 1): 'o', (1, -2): 'o'} if n == 0 else {(0, 0): 'u', (1, 0): 'u', (1, -2): 'o', (2, -4): 's', (3, -1): 'o', (3, 2): 's'}      # both palms out, heels together, fingers up and down
        elif kind == 'up': d = -1 if n == 0 else 1; q = {(0, 0): 'u', (d, 0): 'u', (0, 1): 'u', **{(d * i, -1): 's' if i > -1 else 'o' for i in range(-1, 4)}, (d * 2, 0): 'o'}     # bears it: flat under the weight
        elif kind == 'bear': q = {(0, 0): 'u', (1, 1): 'u', (1, 0): 'o', (1, -1): 'o', (2, -1): 's', (1, -2): 'o', (2, -2): 's', (2, -3): 's', (1, -4): 's'}      # one open palm ahead, its fingers up
        else: R = {'palm': ('so', 'oo', 'ou')}.get(kind, ('soo', 'soo', 'ouu') if math.dist(man._sh[n], man._ha[n]) > 7.5 else ('so', 'ou')); q = {(i, j - (len(R) > 2)): c for j, r in enumerate(R) for i, c in enumerate(r)}
        return {(X + a, Y + b): M[c] for (a, b), c in q.items()}
class Holder(Lad):
    ball = 0
    def __init__(s, c, x, y, level=3): super().__init__(c, x, y, level); s.worn = Palms(level); s.over += [s.rest_, s.lit_]
    def man(s): s.gear = Gear() if s.calm else s.worn; s.worn.fistless = tuple(q in ('up', 'hold') for q in s.p.hands); return super().man()
    def ballat(s): _, (x, y), _ = HOLD[max(1, s.ball)]; return s.x + x * s.f, s.y - s.lift + y + s.live().sink
    def lit_(s, me):                                 # the ball laid on him, and its light on chin, hide, thighs
        if s.calm or s.p.hands[0] != 'hold': return {}
        n = max(1, s.ball); q = {(x, y + round(s.p.sink)): c for (x, y), c in hold(n, s.level, s.c.t).items()}; _, (bx, by), _ = HOLD[n]; far = 2.5 + n * 1.9; px = me._m.px; e = {}
        for (x, y), c in px.items():                 # stage 1 hands and chin; then further over him by the stage, never the whole chest
            d = math.hypot(x - bx, y - by)
            if c in 'kr' or y < -17 or d > far + (x + y) % 2 + (4 if c in 'ous' and y < -11 else 0): continue
            if px.get((x + round((bx - x) / (d or 1)), y + round((by - y) / (d or 1))), 'k') == 'k' or (n > 3 and d < SIZE[n - 1] + 3): e[x, y] = LITUP.get(c, c)
        return {**e, **q}
    def rest_(s, me):                                # at rest only his hand tells: the wound cloth, the lit line, the black arm
        if not s.calm or s.step: return {}
        b = int(s.live().i % 8 in (3, 4, 5, 6)); on = s.c.t % 34 < 5; M = (dict(zip(((0, -6), (1, -6), (0, -5), (1, -5)), 'Wyyb')), {(1, -5): 'W'} if on else {(1, -5): 's'}, {(0, -7): 'n', (1, -7): 'k', (0, -6): 'n', (1, -6): 'k', **({(1, -5): 'W'} if on else {})})[s.level - 1]
        return {(x, y + b): c for (x, y), c in M.items()}
