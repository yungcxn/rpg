# stairs_stand.py: set b, The Foot Stays Up: he stands on one leg, the other foot never comes down. T the poses (near foot, far foot), and what they leave: the turf
# pressed in under the standing foot, the steps of turf that stand up, the torn ring of wind off his sole, the furrow of who is pushed. k: frames since birth
from stairs_air import *
# the foot is what this set is about: the leg comes in from the left at the heel, the toes up; at its end the sole, a pale plate, ball and heel apart
FEET_B = {1: '.nWW.\n.bnW.\n..nWW\n..nnW\n..bnw\n.bnnw\nsbbnW\n.sbnW\n..WW.\n.....\n.....', 2: '.yWW.\n.yyW.\n..yWW\n..rrW\n..rrw\n.rrrw\nrrrrW\n.rrwW\n..wWW\n.....\n.....', 3: '.sou.\n.oou.\n..oou\n..oou\n..oow\n.sooo\nsooou\n.ooou\n..uuu\n.....\n.....'}
SOLE_B = {1: '.WWW.\nWWWWW\nWWWWy\n.WWy.\n.yyy.\n.WWy.\n.yyy.', 2: '.rrr.\nryWWw\nrWWyw\n.rWw.\n.rww.\n.rWw.\n..ww.', 3: '.sso.\nsssoo\nssooo\n.uoo.\n.uoo.\n.soo.\n.oou.'}      # the leg points at us: the whole sole is seen
class Stander(Walker):
    """near leg: the one that never comes down, far leg: the one he stands on, straight. knee past 2.5: the leg is drawn up, the knee at his chest, the shin hanging, the foot below the knee, whole at 5. ang: how the sole is turned, whatever the shin does (flat on a foe)"""
    SOLES, FAR, HIPS = FEET_B, 29, ((2.5, -5), (-1.5, -5)); BONES, SHAFT = (5, 4, 3.6, 3), {1: .72, 2: .55, 3: .5}; WIND = 0, .34
    def __init__(s, level, p, gear=None, chains=None, ang=None):
        k = p.knee[0]; s.up_ = max(0, min(1, (abs(k) - 2.5) / 2.5)); s.ang = ang; super().__init__(level, p.but(knee=(max(-2.3, min(2.3, k)), p.knee[1])), gear, chains)
    def leg(s, n):
        F = s.footat[n]
        if n == 0 and s.up_:
            w = -1 if F[0] < 0 else 1; K = s.kneeat[0]; K = s.kneeat[0] = K[0] + (F[0] + 2.5 * w - K[0]) * s.up_, K[1] + (F[1] - 10 - K[1]) * s.up_; s.leg_ang[0] = math.degrees(math.atan2(F[1] - K[1], F[0] - K[0]))
        if n == 0 and s.ang is not None: s.leg_ang[0] = s.ang
        q = super().leg(n)
        if n == 0 and s.p.view == 'down' and abs(F[0] - s.hip[0][0]) < 6 and -26 < F[1] < -4: q.update(ink(stamp(SOLE_B[s.level], F, 0)))
        return q
STAY = (-1, 0)
def B_(view='right', feet=(9, -7), knee=-1.5, sink=-12, lean=-.1, stand=STAY, sk=.4, front=(0, 0, 1, 1), **k): return S_(sink=sink, lean=lean, view=view, feet=(feet, stand), knee=(knee, sk), front=(1, 0, 1, 0) if view == 'right' else front, **k)
HIGH = dict(shin=-9, belly=-19, head=-32, sky=-46); STOREY = ('shin', 'belly', 'head', 'sky')
T = dict(
    shin=B_(feet=(12, -9), knee=-1.6, lean=0), sweep=B_(feet=(24, -4), knee=-.5, sink=-9, lean=-.2),
    belly=B_(feet=(24, -19), knee=-1.2, lean=-.25), hold=B_(feet=(25, -17), knee=-1.2, lean=-.2), push=B_(feet=(26, -12), knee=-1.8, lean=-.2, sink=-10), chin=B_(feet=(17, -18), knee=-1.5, lean=-.3, sink=-8),
    tray=B_(feet=(16, -33), knee=1.6, lean=-.3), head=B_('up', (22, -32), .6, lean=-.4), sky=B_('down', (12, -46), 1, lean=-.25),
    down=B_(feet=(9, 0), knee=-.3, stand=(-7, 0), sk=-.3, sink=-11, lean=.05), hop=B_('up', (25, -19), -.8, lean=-.12, stand=(-3, -1)))
def fold(view='right', x=8, y=-12, **k): return B_(view, (x, y), -5 if view in ('right', 'up') else 5, **{**dict(sink=-11, lean=.06), **k})      # THE wind-up of the set: never the shoe at his face
def about(st, lean=0):                               # he turns on the ball of his foot, the other stays where it is: the leg ahead, at us, behind him, away from us
    x, y = T[st].feet[0]; p = T[st]; x = x if st != 'sky' else 12
    return (p, B_('down', (4, y), .8, lean=lean), B_('left', (-x, y), 1.2 if st == 'belly' else -.8, lean=.12, front=(0, 0, 1, 1)), B_('up', (-3, y), -.6, lean=lean, front=(0, 0, 0, 1)))
TALL = 7, 14, 22, 31; WIDE = 15, 14, 17, 15; GAP = 3, 4, 3, 3                 # the steps of turf, one a storey: how high, how wide, the grass between them
TILT = (.3, -.14, .2, -.1), (-.24, .26, -.12, .18)     # how each leans, on his way and on the other side
def slab(i, h, level, side=0):
    """step i, h px of it out of the ground: a torn piece of turf on edge. its top slants, its edges are broken in chunks, stones and roots stand out of the front, the grass on it is thin and hangs in strands. x 0 is its middle"""
    px = {}; sd = i * 13 + side * 57 + level * 5; N = lambda *q: noise2(q[0], q[1], sd + sum(q[2:]) * 7); t = TILT[side][i]; w = WIDE[(i + side) % 4] - (level == 1); slope = (.28, -.3, .24, -.36)[(i + side * 2) % 4] * (.7, 1, 1.35)[level - 1]; H = TALL[i] * 1.0
    inside = lambda x, y: (lambda v, q: -w / 2 * (1 - .22 * q) - (N(y // 3, 1) - .5) * 3 <= x - v * t <= w / 2 * (1 - .22 * q) + (N(y // 4, 2) - .5) * 3.4)(-y, -y / H) and -y <= h - (x - h * t) * slope + (N((x + 40) // 3, 3) - .5) * 3
    for x in range(-24, 25):
        for y in range(-h - 12, 1):
            if inside(x, y): px[x, y] = '.'
    top = {}
    for x, y in px: top[x] = min(top.get(x, 9), y)
    for x, y in px:
        d = y - top[x]; hang = (2, 2, 3, 3, 5, 7)[int(N(x, 5) * 5.99)]; u = x + y * t + (N(y // 3, 6) - .5) * 3 + y * .12
        px[x, y] = ('l' if d < 2 and N(x, 9) > .3 else 'g') if d < min(hang, h // 2 + 1) else 'k' if d == hang and N(x, 7) > .5 else 'u' if u < -w * .27 and N(x // 2, y // 3, 8) > .25 else 'w' if u < w * .16 or N(x // 3, y // 2, 11) > .86 else 'n' if (x + y) % 5 or N(x, y) > .5 else 'k'
    for j in range(1 + h // 13):                     # a crack goes slanting through it, a stone sits in it, a root hangs out of its side
        y0 = -h * (.62 - .4 * j); a = -w * .3 + j * 3
        for q in range(5 + level): p = round(a + q - y0 * t), round(y0 + q * (.7 if (i + j) % 2 else -.6)); p in px and px[p] not in 'gl' and px.update({p: 'k'})
        if h > 9: cx, cy = round(-(y0 + 4) * t + (w * .42 if (i + j) % 2 else -w * .3)), round(y0 + 4); px.update({(cx + a, cy + b): c for (a, b), c in {(0, 0): 'y', (1, 0): 'b', (2, 0): 'n', (-1, 1): 'b', (0, 1): 'b', (1, 1): 'n', (2, 1): 'k', (0, 2): 'n', (1, 2): 'k'}.items()})
    out = ink(px)
    for j in range(1 + (h > 13)):
        if h < 8: break
        z = 1 if (i + j) % 2 else -1; y = round(-h * (.45 - .22 * j)); e = [x for x, b in px if b == y]
        if e: x = max(e) if z > 0 else min(e); out.update({(x + z * q, y + round(q * q * .16)): 'u' if q < 3 else 'w' for q in range(1, 5 + j)})
    for x in top:                                    # single blades over its edge
        if N(x, 14) > .74: out.update({(x, top[x] - 1): 'g', (x + (t > 0), top[x] - 2): 'g'})
    return out
def edge_(i, h, side=0):
    """level 1: a slab on edge, dark, cut by the turf: narrow, leaning, its broken top slants, two long cracks; the grass only on the side it was torn from, hanging down it"""
    w, t, sl = ((8, .34, .5), (10, .2, -.45))[i % 2]; px = {}; N = lambda *q: noise2(q[0], q[1], 31 + i * 7); u = lambda x, y: x + y * t
    for x in range(-14, 22):
        for y in range(-h - 8, 1):
            a = u(x, y); r = (N(y // 4, 1) - .5) * 2.4; q = 1 - .25 * -y / h
            if -w * .5 * q + r <= a <= w * .5 * q + r * .6 and -y <= h - (a * sl) + (N((x + 20) // 3, 2) - .5) * 2: px[x, y] = '.'
    for x, y in px: a = u(x, y); px[x, y] = 'u' if (x - 1, y) not in px or (x, y - 1) not in px and N(x, 3) > .3 else 'w' if a < -w * .12 else 'k' if abs(a - w * .12 - (y // 5 % 2)) < .6 and N(y // 2, 5) > .25 else 'n'
    out = ink(px); R = {}
    for x, y in px: R[y] = max(R.get(y, -99), x)
    for y, x in R.items():
        if -y > h * .42: out.update({(x + j, y + (j > 1)): 'l' if j == 0 and N(y, 9) > .4 else 'g' for j in range(1 + (N(y // 2, 7) > .3) + (N(y // 2, 8) > .6))}); out[x + 3, y + 1] = 'k' if N(y // 2, 8) > .6 else out.get((x + 3, y + 1), 'k') if (x + 3, y + 1) in out else 'k'
    return out
def tall(level, i): return (11, 20)[i] if level == 1 and i < 2 else TALL[i]
def rises(k, i, n, stay=14):                         # how much of step i stands at frame k: up one after the other, over its height, then down in the same order
    j = k - i * 3
    if j < 0: return 0
    if j < 4: return (.45, 1.16, 1.08, 1)[j]
    return max(0, 1 - (j - stay) / 6) if j > stay else 1
def place(i, gap=12): return gap + sum(WIDE[q] + GAP[q] for q in range(i)) + WIDE[i] // 2        # where the middle of step i is ahead of his foot
def steps(level, k, n, gap=12, stay=14, side=0):     # -> [(x, y off his line, px)], the lowest beside his foot
    out = []
    for i in range(n):
        h = round(TALL[i] * rises(k, i, n, stay))
        if h > 1: out.append((place(i, gap) + side * (3, -2, 5, 1)[i], ((0, 3, -2, 1), (2, -2, 3, 0))[side][i], slab(i, h, level, side)))
    return out
def torn(level, k, n, gap=12):                       # the turf broken open at the feet of the steps: a black ragged cut, forks of it run out over the grass
    px = {}; x1 = min(place(n - 1, gap) + 9, gap + (k + 1) * 9)
    for x in range(7, x1 + 2):
        b = round(noise2(x // 3, level, 22) * 2.4) + (1 if x > gap else 0) - (x > x1 - 3); o = round((noise2(x // 5, level, 24) - .5) * 3)
        for y in range(1, 1 + max(1, b)): px[x, y + o] = 'k' if y < b else 'w'
        if x % 13 == 6 and x > gap: px.update({(x + j + (j > 3), 2 + b + o + (j + x // 11 % 2) // 3): 'k' for j in range(3 + 2 * level)})
    for j in range(4 + 3 * level): px[x1 + 1 + j, 1 + round((noise2(j // 3, level, 23) - .3) * 3)] = 'k'
    return px
FLAT_ = .3                                           # a round seen from the side is this flat
def ring(level, k, ang=0, R=27, free=0):
    """wind torn off his sole as he goes round: one strand, its head AT the sole (ang, radians: 0 ahead, half pi before him), the rest trails behind it, white and wide at the head, thin and dark at the end, torn through in two places. free: frames since it left the sole: it goes out, thinner. -> what lies behind him, what lies before him"""
    back, front = {}, {}; R = R + free * 5.5 - free * free * .22; long = min((3.4, 4.9, 5.7)[level - 1], k * .62) if not free else (3.4, 4.9, 5.7)[level - 1]; thin = max(.3, 1 - free / 9)
    if thin <= 0 or long <= 0: return back, front
    for z in range(1 + (level == 3)):
        r0 = R + z * 5; w = ((8, 9, 10)[level - 1] - z * 5) * thin ** .7; M = math.ceil(r0 + w)
        for x in range(-M, M + 1):
            for y in range(-math.ceil(M * FLAT_) - 1, math.ceil(M * FLAT_) + 2):
                r = math.hypot(x, y / FLAT_); a = math.atan2(y / FLAT_, x); q = ((ang - z * .5 - a) % math.tau) / long
                if q > 1 or any(abs(q - g) < .022 + free * .014 + (r0 - r) * .006 for g in (.3, .62)): continue
                t = w * (1 - q) ** .75 * min(1, .55 + q * 6) * (max(.0, min(1, (abs(x) - 9) / 12)) if y > 0 else 1); o = (r0 - r) * math.hypot(math.cos(a), FLAT_ * math.sin(a)) * (1 if y > 0 else 1.25); tooth = (q * long * r0 / 6.5) % 1
                if t > .9 and -t * (.5 if tooth > .4 else .22) <= o <= t * .5: (front if y > 0 else back)[x, y - z * 4] = 'W' if o > -t * .1 and q < .55 or q < .07 else 'y' if q < .72 else 'b'
    for i in range(2 + 2 * level):                   # blades of grass, bowed, thrown along
        a = ang - .5 - i * long / (2 + 2 * level); r = R * (1.12 + i % 3 * .1); x, y = math.cos(a) * r, math.sin(a) * r * FLAT_ - 1 - i % 3 * 2; w = 1 if math.sin(a) < 0 else -1
        if abs(x) > 13: (front if y > 0 else back).update({(round(x + j * w), round(y - j * (j - 1) * .2 * (1 if i % 2 else -1)) + e): 'g' for j in range(6) for e in ((1, 0) if 0 < j < 4 else (0,))})
    front = {p: c for p, c in front.items() if abs(p[0]) > 10}; back, front = (({p: c for p, c in q.items() if noise2(p[0] // 2, p[1] // 2, 8) > (.4, .72)[min(1, free - 7)]} if free > 6 else q) for q in (back, front)); low = lambda px: {**{(x, y + 1): 'k' for (x, y), c in px.items() if c != 'g'}, **px}
    return low(back), low(front)
def dent(level, k, seed=1):                          # the turf under the foot he stands on: pressed in, two torn swirls of grass laid round by its turning
    px = {}; r = 7 + level
    for x in range(-r, r + 1):
        for y in range(-2, 4):
            if (x / r) ** 2 + ((y - .5) / 2.7) ** 2 <= 1 + (noise2(x // 2, y, seed) - .5) * .5: px[x, y] = 'g'
    for x in range(-4, 6): px[x, 1 + (x in (-4, 5)) * -1] = 'k'; px[x, 2 - (x < -2)] = 'w'
    for i in range(1 + level):
        a0 = k * -.35 + i * math.tau / (1 + level)
        for j in range(12 + 2 * level): a = a0 + j * .11; q = r + 3 + i % 2 * 2 + j * .2; px[round(math.cos(a) * q), round(math.sin(a) * q * .36 + .5)] = 'k' if j < 5 else 'g'
    return px
def furrow(L, k=0, seed=3):                          # what the heels of a pushed foe plough: from x 0 to x L, two trenches, the turf heaped up at the end
    px = {}
    for row, y in enumerate((-2, 4)):
        for x in range(-1 + row * 3, L + row * 2):
            a = round((noise2(x // 4, row, seed) - .5) * 2); px.update({(x, y + a - 1): 'g', (x, y + a): 'k', (x, y + a + 1): 'w', (x, y + a + 2): 'u' if noise2(x // 2, row, seed + 1) > .5 else 'g'})
    return px
