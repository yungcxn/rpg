# cup.py: The Last Cup, drunken fist. the angle of his body is the state: tip(deg) leans the whole man over his planted feet, toward the foe.
# gear: 1 gourd, 2 jar, 3 cask, all high on the back; what slops out of them is the smear, what burns is the burst. shapes sheet: cup_shapes.py
from scene import *
VESSEL = {
1: ('....ss...', '....sk...', '...rrw...', '..errww..', '..rrrww..', '...rrw...', '..sssoo..', '.rrrrwww.', '.errrrww.', 'eerrrrwww', 'errrrrwww', 'rrrrrrwww', '.rrrrwww.', '..rwwww..'),
2: ('...rrrrr...', '..rrrrrrw..', '...srsrs...', '...Wyyb....', '.WWWWyyybb.', 'WWWWWyyybbb', 'WWWWyyyybbb', '.ssssssooo.', '.WWyyyybbb.', '.WWyyyybbn.', '..Wyyybbn..', '..WWyybbb..', '..nnnnnnn..'),
3: ('..uuuuwww..', '.sssssooou.', '.uuwuuwwkw.', 'uuuwuuwwkww', 'uuuwuuwwkww', 'ssssssoooou', 'uuuwuuwwkww', 'uuuwuuwwkww', 'ssssssoooou', 'uuuwuuwwkww', '.uuwuuwwkw.', '.sssssooou.', '..uuuwwww..')}
LIMP = ('.oo.\nosoo\noosu\n.oou\n.ou.\n.o..', '.uu.\nuouu\nuuow\n.uuw\n.uw.\n.u..')     # the hand hangs off a high wrist: always straight down, whatever he leans
OPEN = ('...WyyWb...', '...y...b...', '...Wyyb....') + VESSEL[2][3:]      # the cloth is off: he drinks
FIRE = {1: 'Wsor', 2: 'Wsor', 3: 'Wybp'}
PLACE = {1: (-11, -16), 2: (-15, -14), 3: (-15, -13)}
def lick(px, at, ang, l, w, tones, curl=0, seed=0):     # one tongue of flame: fat a third up, thin at the end, its tip bent; tones hot to cold
    a = math.radians(ang); n = max(2, round(l * 2)); ca, sa = math.cos(a), math.sin(a)
    for i in range(n + 1):
        q = i / n; h = w * (math.sin(min(1, q * 1.5 + .22) * math.pi * .5) * (1 - q) ** .75) * 1.25; o = curl * q * q * l * .5; cx = at[0] + ca * q * l - sa * o; cy = at[1] + sa * q * l + ca * o
        for j in range(-round(h * 2), round(h * 2) + 1):
            v = j / 2
            if abs(v) > h: continue
            m = q * .85 + abs(v) / (h + .01) * .45; p = (round(cx - sa * v), round(cy + ca * v)); c = min(len(tones) - 1, int(m * len(tones) * .86))
            if p not in px or tones.find(px[p]) > c: px[p] = tones[c]
    return px
class Vessel(Gear):
    """swing: degrees off its place on the back. hang: he has it by the cord in his near hand, degrees from straight down (+ behind him):
    a plumb line beside the leaning man. full: a gulp is in his cheeks. gone: smashed"""
    def __init__(s, level, swing=0, gone=False, t=0, hang=None, full=False, cord=6, open=False): s.level, s.swing, s.gone, s.t, s.hang, s.full, s.l, s.open = level, swing, gone, t, hang, full, cord, open
    def hand(s, at, ang, which, man):
        return stamp(LIMP[which], (at[0], at[1] + 1), 0) if man.p.hands[which] == 'limp' else {}
    def spot(s, m):
        x, y = PLACE[s.level]; x = {'right': x, 'left': -1 - x, 'down': x + 2, 'up': 0}[m.p.view]; y += {'up': 3}.get(m.p.view, 0); return m.tf((x + m.p.lean * 8, y))
    def draw(s, m):
        if s.gone: return {}
        R = VESSEL[s.level]; at = s.spot(m); ang = m.p.roll + s.swing; px = stamp('\n'.join(R), at, ang); a = math.radians(ang)
        if s.level == 3:                             # the bung is at the top: it burns away from him, upward
            top = (at[0] + math.sin(a) * 6, at[1] - math.cos(a) * 6); f = {}; j = s.t // 4 % 3
            for x, g, l, w, c in ((1, -96, (13, 15, 14)[j], 2.7, -.6), (-3, -122, (10, 8, 11)[j], 2, .7), (4, -74, (7, 9, 6)[j], 1.6, -.6)): lick(f, (top[0] + x, top[1] + 1), g, l, w, 'WWyb', c)
            f = ink(f); f.update(ink(px)); return f
        return px
    def held(s, m):
        a = math.radians(s.hang); h = m.handat[0]; l = s.l; R = OPEN if s.open else VESSEL[s.level]; d = (-math.sin(a), math.cos(a)); px = {}; bone(px, h, (h[0] + d[0] * l, h[1] + d[1] * l), 1.4, 1.4, 's'); px = ink(px); n = l + len(R) / 2 - 1; b = m.tf((8 + m.p.head[0], -13 + m.p.head[1])); px.update(ink({(round(h[0] + (b[0] - h[0]) * i / 9 + (i in (3, 4, 5)) * 1) + j, round(h[1] + (b[1] - h[1]) * i / 9)): 'Wy'[j] for i in range(10) for j in (0, 1)})) if s.open else None; px.update(ink(stamp('\n'.join(R), (h[0] + d[0] * n, h[1] + d[1] * n), s.hang))); return px
    def cord(s, m):                                  # from the vessel's neck over his shoulder
        px = {}; a, b = s.spot(m), m.shoulder[0]; bone(px, (a[0], a[1] - (0, 0, 4, 2)[s.level]), (b[0] + 1, b[1] - 3), 1.4, 1.4, 's' if s.level < 3 else 'o'); return px
    def back(s, m): return s.hang is None or s.level == 3
    def under(s, m):
        if s.gone: return {}
        if not s.back(m): return s.held(m)
        return {**ink(s.cord(m)), **ink(s.draw(m))} if m.p.view != 'up' else {}
    def on(s, m):
        px = s.draw(m) if m.p.view == 'up' and s.back(m) else {}
        if s.full and m.p.view == 'right': px = {**px, **stamp('.eo.\neooo\n.oou', m.tf((6 + m.p.head[0] + 10 * m.p.lean, -14 + m.p.head[1])), m.p.roll)}
        return px
HANDS['limp'] = ('.', '.')
def tip(deg, near, far, feet=((-3, 3), (2, 3)), **k): return Pose(roll=deg, near=near, far=far, feet=feet, **k)     # all in his own axes: a straight man, turned
def plant(p, n=0): x, y = turn(p.feet[n], p.roll) if p.roll else p.feet[n]; return -x, -y       # what brings that foot onto the spot: (ahead, down)
def hang(deg, n, l=13, dx=0): u, v = turn((dx, l), -deg, (0, 0)); return SHOULDER[n][0] + u, SHOULDER[n][1] + v      # an arm that hangs straight down in the world
LEAN = (0, 22, 44, 66)
Q = dict(
    lean0=Pose(sink=-1, lean=-.1, near=(-12, -14), far=(12, -14), feet=((-4, 0), (3, 0)), hands=('fist', 'limp')),
    lean1=tip(22, (-14, -9), (13, -12), ((-4, 7), (1, 6)), hands=('fist', 'limp')),
    lean2=tip(44, (-14, -4), hang(44, 1, 9, 7), ((-3, 9), (6, 3)), hands=('fist', 'limp')),
    lean3=tip(66, (-11, -2), hang(66, 1, 7, 8), ((-3, 11), (2, 10)), hands=('fist', 'limp')),
    shoulder=tip(28, (-15, -7), (3, -4), ((-9, 8), (5, 1)), head=(-2, 1)),
    elbow=tip(46, (5, -18), (-12, -4), ((-4, 10), (7, 0)), elbow=(1, 1), front=(1, 0, 1, 0)),
    back=tip(62, (-12, -20), (-13, -4), ((9, 1), (1, 10)), view='left', head=(2, 0)),
    fall=tip(90, (-15, -12), (11, -21), ((-6, 8), (6, 7)), view='down', hands=('fist', 'palm')),
    risen=tip(-9, (-9, 0), (8, 0), ((-3, 6), (3, 2)), head=(3, -2)),
    gulp=tip(-24, (13, -22), (-15, -6), ((-3, 7), (6, 3)), head=(-1, 0), hands=('fist', 'limp')),
    spit=tip(24, (15, -14), (-14, -4), ((-9, 8), (6, 2)), head=(1, 0)),
    slide=tip(-70, (-9, 0), (10, -22), ((-2, 12), (8, 4))))
def wash(d0, d1, r, k, level=2, seed=1):                # the way of the lean round his feet, d0 to d1 degrees: 1 one torn sliver of air, 2 liquor in three strands that part from one another, 3 the strands burn, and burn upward
    px = {}; T = (None, 'Wso', 'Wyb', 'Wybp')[level]; D = d1 - d0
    for z, (o, a, b, w) in enumerate((((0, 0, 1, 4.6),), ((-9, .3, .96, 3), (5, .18, .9, 3.2), (-2, 0, 1, 5)), ((-10, .3, .94, 3), (-2, 0, 1, 5.4)))[level - 1]):
        a, b = ((a + b) / 2, b) if k == 0 else (a + (b - a) * .42, b) if k == 2 else (a, b); n = round((b - a) * abs(D) * r / 28)
        for i in range(n + 1):
            q = i / n; h = w * (.75 if k != 1 else 1) * max(0, math.sin(math.pi * q ** 1.7)) ** .8 / 2; g = math.radians(d0 + D * (a + (b - a) * q)); R = r + o + math.sin(q * 7 + z * 2) * 1.1 + (1 - q) ** 2 * o * .8
            for j in range(-8, 9):
                v = j / 8
                if h < .35 and j: continue
                p = (round(math.sin(g) * (R + v * h)), round(-math.cos(g) * (R + v * h))); c = T[0] if v > .1 and .2 < q < .95 else T[1] if v > -.55 else T[2]
                if p[1] <= 2 and (p not in px or v > -.6): px[p] = c
        if level == 3:
            for q, l in ((.22, 6), (.42, 10), (.58, 7), (.76, 12)):
                g = math.radians(d0 + D * (a + (b - a) * q)); lick(px, (math.sin(g) * (r + o), -math.cos(g) * (r + o)), -90 - 24, l * (.6, 1, .8)[k] * (1 if z else .6), 1.9, T if k < 2 else T[1:], .5)
        if level == 2 and k and z < 2:
            g = math.radians(d0 + D * (a - .1)); x, y = round(math.sin(g) * (r + o * 1.8)), round(-math.cos(g) * (r + o * 1.8)); px.update({(x, y): 'W', (x + 1, y): 'y', (x, y + 1): 'y', (x + 1, y + 1): 'b', (x - 1, y + 1): 'b'})
    return px
def coil(k, level=2, turns=2.2, h=44, t=0):             # held heavy: he comes up out of the fall and the drink goes up wound round him, burning from its head back. (behind him, before him), feet of the coil at 0,0
    back, front = {}, {}; F = FIRE[level]; n = 260; lo, hi = ((0, .45), (0, 1), (.45, 1))[k]
    for i in range(n + 1):
        q = i / n
        if not lo <= q <= hi: continue
        a = q * turns * math.tau + 2.6 + t * .5; R = (7 + 11 * math.sin(math.pi * min(1, q * .8 + .12)) ** 1.0) ; z = math.sin(a); x = math.cos(a) * R; y = -q * h + z * R * .26; w = (1 + 2.6 * math.sin(math.pi * min(1, q * .85 + .1))) * (.8 + .35 * z) * (1 if k < 2 else .8); burn_ = q > ((.7, .42, .3)[k] if level > 1 else 9); px = front if z > .1 else back
        for j in range(-8, 9):
            v = j / 8
            if abs(v) * w / 2 > w / 2: continue
            p = (round(x), round(y + v * w / 2)); c = ('Wyb' if not burn_ else F[:3])[0 if v < -.15 else 1 if v < .5 else 2]
            if z < .1: c = dict(W='y', y='b', b='n', s='o', o='r', r='w').get(c, c)
            px[p] = c
        if burn_ and i % 17 == 0 and k: lick(px, (x, y), -90 - math.sin(a + 1.5) * 34, 5 + 5 * q, 1.7, F if z > .1 else F[1:], .4)
    return back, front
def splash(k, ang, level=2, size=1.0, seed=2):          # where he lands on the foe. 1 knocked out dust, 2 liquor that parts over and under him, 3 blue fire that wraps upward
    rnd = random.Random(seed); px = {}; T = (None, 'Wso', 'Wyb', 'Wybp')[level]; far = lambda a: .55 + .45 * abs(math.cos(math.radians(a - ang) / 2)) ** 2
    if level == 2:                                   # (angle off the blow, how long, how fat, bend)
        J = ((-150, 9, 2, .9), (-112, 15, 2.6, .9), (-70, 22, 3.4, .8), (-32, 24, 3.6, .5), (4, 17, 3.2, -.1), (38, 22, 3.2, -.6), (82, 13, 2.4, -.9), (150, 8, 2, -.9))
        for a, l, w, c in J:
            a += ang; l *= size * (.5, 1, 1.2)[k]; u, v = math.cos(math.radians(a)), math.sin(math.radians(a))
            if k < 2: lick(px, (0, 0), a, l, w * size * (.8, 1)[k], T, -c)
            elif l > 14: lick(px, (u * l * .62, v * l * .62), a - c * 28, l * .42, w * .55, T, -c); x, y = round(u * l * 1.05 - v * c * 5), round(v * l * 1.05 + u * c * 5); px.update({(x, y): 'W', (x + 1, y): 'y', (x, y + 1): 'y', (x + 1, y + 1): 'b'})
    else:
        A = (-165, -120, -88, -60, -35, -12, 14, 45, 110) if level == 3 else (-150, -95, -40, -8, 24, 75, 140)
        for a in A:
            l = (8, 17, 21)[k] * size * far(a) * rnd.uniform(.65, 1.2); u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); c = (-.8 if u > 0 else .8) if level == 3 else 0
            if k < 2: lick(px, (0, 0), a, l, (2.4, 3.6 if level == 3 else 2.8)[k] * size, T, c)
            elif rnd.random() < .75: lick(px, (u * l * .7, v * l * .7), a - 25 * (1 if u > 0 else -1) * (level == 3), (7, 0, 9)[level - 1] * size, (.8, 0, 1.5)[level - 1], T[1:], c)
    return px
def breaker(k, level=2, size=1.0):                      # b's showpiece: the mouthful goes over the fist as liquor and rises as a wave of fire that breaks over the foe. root at the knuckle
    px = {}; F = FIRE[level]; z = size
    if k == 0:
        for a, l, w, c in ((-30, 15, 2.6, .5), (-10, 21, 3, .1)): lick(px, (0, 0), a, l * z, w, F, c)
        lick(px, (0, 1), 4, 17 * z, 1.8, 'Wyb', -.2)
    elif k == 1:
        for at, a, l, w, c in (((2, -1), -80, 20, 3, .8), ((4, -2), -66, 31, 4.4, 1), ((6, -1), -52, 42, 5.6, 1.15), ((8, 0), -38, 44, 5.4, 1), ((10, 0), -22, 38, 4.6, .55)): lick(px, (at[0] * z, at[1] * z), a, l * z, w * z, F, c)
        for at, a, l, w, c in (((0, 0), 3, 36, 2.4, -.25), ((0, 2), 11, 27, 1.8, -.4)): q = {}; lick(q, at, a, l * z, w, 'Wyb', c); px.update(q)
    else:
        for at, a, l, w, c in (((14, -22), -40, 15, 2.6, 1), ((26, -27), -14, 16, 2.8, 1.1), ((36, -16), 40, 12, 2.4, .9), ((8, -12), -80, 10, 2, .7), ((22, -9), -60, 11, 2.2, .9), ((40, -4), -100, 8, 2, .5)): lick(px, (at[0] * z, at[1] * z), a, l * z, w * z, F[1:], c)
        lick(px, (22, 3), 5, 13 * z, 1.4, 'yb', -.4)
    return px
def blaze(w, h, tones, k=1, t=0, seed=3):               # fire that stands on a line of w px: tongues grown together at the foot, no two as high, tips torn off
    px = {}
    for x in range(-w - 3, w + 4):
        for y in range(-h - 4, 1):
            z = -y / h; X = x + z * z * 4 + math.sin(z * 5 + t * .5) * .8; e = 1 - (X / w) ** 2
            if e <= 0: continue
            u = (X + w) / 5.5 + seed; i = int(u); v = 1 - abs(u - i - .5) * 2; top = h * e ** .4 * (.28 + .72 * v ** .85 * (.3 + .7 * noise2(i, t // 4, seed))); p = -y / max(1, top)
            if p > 1 or (k == 2 and soft(x, y + t, 6) < .45): continue
            c = p * .75 + (1 - v) * .3 * z + (.25 if k == 2 else 0); px[x, y] = tones[0] if c < .16 and v > .3 else tones[1] if c < .42 else tones[2] if c < .72 else tones[3]
    return px
def puddle(k, level=2, t=0, seed=3):                    # (floor px, [(x, y, inked fire)] back to front): it burns in places, not as a wall
    L = (9, 23, 21)[k]; H = (3, 6, 5)[k]; fl = {}; fire = []
    for x in range(-L - 5, L + 6):
        for y in range(-H - 3, H + 4):
            d = math.hypot(x / L, y / H) + (soft(x * .5 + seed, y * 1.1, seed) - .5) * .75
            if d < 1 and not (k == 2 and soft(x, y, 8) < .42): fl[x, y] = 'y' if .4 < d < .62 and y < 1 and x < 8 else 'b' if d < .8 else 'n'
    for i, (x, y, w, h) in enumerate((((-1, 0, 5, 10),), ((-12, -3, 6, 14), (6, -4, 8, 21), (-3, 2, 5, 9), (16, 2, 4, 8)), ((-9, -2, 3, 6), (7, -3, 4, 10), (15, 2, 3, 5)))[k]):
        q = blaze(w, h, FIRE[level] if k < 2 else FIRE[level][1:] + 'w', 1, t + i * 7, seed + i * 3); foot = lambda a: round(-1.6 * (a / w) ** 2); q = {(a, b + foot(a)): c for (a, b), c in q.items()}; fire.append((x, y, {p: c for p, c in ink(q).items() if c != 'k' or p[1] < foot(p[0]) - 1}))
    return fl, fire
SHARD = {1: ('..ss.\n.rrw.\n.rrww\n..ss.', 'errw\nerrrw\n.rrww\n..ww.', 'err.\n.rrw', 'rw\nrw'), 2: ('.rrrrr.\nrrrrrrw\n.srsrs.\n.Wy..b.\n.W.....', 'WWW....\nWWWyy..\nWWWyyyb\n.sssooo\n..Wyybb\n....bb.', '.WWy\nWWyb\nyyb.', 'yybb\n.bbn'), 3: ('sssssooo\nuuuwuuww\nuuuwuuww', 'suuuuusuu\nowwwwwoww', 'uuuuuusu\nwwwwwwow', '..yyyy..\n.yy..yb.\nyy....bb\ny......b')}
def shards(k, level=2, seed=6):                         # the vessel breaks: together, flying, lying
    px = {}; S = SHARD[level]; at = (((-4, -4), (4, -5), (0, -10), (5, 0), (-6, 0)), ((-13, -12), (12, -14), (0, -22), (19, -5), (-20, -3)), ((-14, 0), (3, 2), (-5, -3), (14, -1), (-22, 2)))[k]
    for i, (q, turn_) in enumerate(zip(at, (0, 90, 180, 0, 90) if k < 2 else (0, 0, 0, 0, 0))): px.update(ink(stamp(S[(0, 1, 2, 3, 2)[i]], q, turn_)))
    return px
def dent(k, l=17, seed=5):                              # where he fell: the turf is pressed open along him, torn to its ends
    px = {}; L = l * (.6, 1, 1)[k]
    for x in range(-round(L) - 4, round(L) + 5):
        for y in range(-7, 8):
            d = math.hypot(x / L, y / 4.2) + (soft(x * .8 + seed, y * 1.4, seed) - .5) * .7
            if d < 1 and not (k == 2 and soft(x + 5, y, 4) < .5): px[x, y] = 'k' if d < .4 and k < 2 else 'w' if d < .72 else 'u' if y > 0 else 'g'
    return px
