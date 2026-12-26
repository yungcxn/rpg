# cup.py: The Last Cup, drunken fist. the angle of his body is the state: tip(deg) leans the whole man over his planted feet, toward the foe.
# gear: 1 gourd, 2 jar, 3 cask, all high on the back; what slops out of them is the smear, what burns is the burst. shapes sheet: cup_shapes.py
from scene import *
VESSEL = {
1: ('....ss...', '....sw...', '...rrw...', '..errww..', '.errrrww.', '.rrrrwww.', '..rrwww..', '...sso...', '..rrrwos.', '..rrrwwos', '.errrwwws', 'eerrrrwww', 'errrrrwww', 'rrrrrwwww', '.rrrrwww.', '..rwwww..'),
2: ('...rrrrr...', '..rrrrrrw..', '...srsrs...', '...Wyyb....', '.WWWWyyybb.', 'WWWWWyyybbb', 'WWWWyyyybbb', '.ssssssooo.', '.WWyyyybbb.', '.WWyyyybbn.', '..Wyyybbn..', '..WWyybbb..', '..nnnnnnn..'),
3: ('..uuuuwww..', '.sssssooou.', '.uuwuuwwkw.', 'uuuwuuwwkww', 'uuuwuuwwkww', 'ssssssoooou', 'uuuwuuwwkww', 'uuuwuuwwkww', 'ssssssoooou', 'uuuwuuwwkww', '.uuwuuwwkw.', '.sssssooou.', '..uuuwwww..')}
LIMP = ('.oo.\nosoo\noosu\n.oou\n.ou.\n.o..', '.uu.\nuouu\nuuow\n.uuw\n.uw.\n.u..')     # the hand hangs off a high wrist: always straight down, whatever he leans
OPEN = ('...WyyWb...', '...y...b...', '...Wyyb....') + VESSEL[2][3:]      # the cloth is off: he drinks
FIRE = {1: 'Wsor', 2: 'Wsor', 3: 'Wybp'}
PLACE = {1: (-12, -15), 2: (-15, -14), 3: (-15, -13)}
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
def whole(px, least=5):                                 # no lone crumbs: islands of fewer px go
    left = set(px); out = {}
    while left:
        q = [left.pop()]; isle = []
        while q: p = q.pop(); isle.append(p); near_ = [(p[0] + a, p[1] + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if (p[0] + a, p[1] + b) in left]; left.difference_update(near_); q += near_
        if len(isle) >= least: out.update({p: px[p] for p in isle})
    return out
def wash(d0, d1, r, k, level=2, seed=1):                # the way of the lean round his feet, d0 to d1 degrees: 1 a torn sliver of air, 2 a sheet of liquor that rips into strands behind, 3 the sheet burns along its whole back
    px = {}; T = (None, 'WWy', 'Wyb', 'Wybp')[level]; w0 = (0, 3.6, 12, 8)[level]; D = d1 - d0; lo = (.5, 0, .4)[k]; R = math.ceil(r + 10)
    for x in range(-R, R + 1):
        for y in range(-R, 3):
            d = math.hypot(x, y); q = (math.degrees(math.atan2(x, -y)) - d0) / D
            if not lo <= q <= 1: continue
            u = (q - lo) / (1 - lo); w = w0 * (1, 1, .85)[k] * (.25 + .75 * u ** .7) * min(1, (1 - q) * 9 + .35); v = (d - (r + (2 if level == 2 else 0) - w)) / w       # v 0 inside, 1 the outer rim
            if not 0 <= v <= 1: continue
            along = q * D * r / 57; slit = soft(along * .22 + seed, v * w * .95 + seed * 3, seed)
            if level > 1 and slit < (.62 - u * .62 + (.12 if k == 2 else 0)): continue
            if level == 1 and u < .3 and slit < .4: continue
            px[x, y] = T[0] if v > .74 and u > .25 or (level == 2 and .4 < v < .52 and u > .5) else T[1] if v > .3 else T[2]
    if level == 3:
        n = max(3, round((1 - lo) * abs(D) * r / 57 / 6.5))
        for i in range(n):
            q = lo + (1 - lo) * (i + .6) / n; g = math.radians(d0 + D * q); lick(px, (math.sin(g) * (r - 2), -math.cos(g) * (r - 2)), -90 - 34, (7, 17, 10)[k] * (.35 + .85 * noise2(i, 4, seed)) * (.6 + .5 * q), 2.5, T if k < 2 else T[1:], .6)
    return whole(px)
def coil(k, level=2, h=39, t=0, seed=2):                # held heavy: he comes up out of the fall and the drink goes up wound round him, burning from its head back. (behind him, before him), its foot at 0,0; no pass crosses his face
    back, front = {}, {}; F = FIRE[level]; n = 420; lo, hi = ((0, .5), (0, 1), (.4, 1))[k]
    for i in range(n + 1):
        q = lo + (hi - lo) * i / n; e = i / n; a = q * 2.15 * math.tau + 2.6 + t * .5; R = 6 + 11 * math.sin(math.pi * min(1, q * .8 + .14)); z = math.sin(a); x = math.cos(a) * R; y = -q * h - 13 * q ** 5 + z * R * .5
        w = 6.2 * (.35 + .65 * min(1, e * 1.4)) * math.sin(math.pi * min(1, e * .86 + .07)) ** .7 * (.75 + .3 * z) * (.4 + .6 * min(1, abs(z) * 1.7)) * (1 if level > 1 else .8); hot = level > 1 and q + (soft(i * .2, 4, seed) - .5) * .16 > (.5, .4, .3)[k]; C = F[:3] if hot else 'Wyb'
        for j in range(-10, 11):
            v = j / 10; p = (round(x), round(y + v * w / 2))
            if abs(v) > .55 and soft(i * .16, v * 2 + 5, seed) < .5 or (.0 < v < .35 and w > 4.5 and soft(i * .09 + 30, 2, seed) < .3): continue
            c = C[0 if v < -.35 else 1 if v < .4 else 2]
            if z < .3: back[p] = dict(W='y', y='b', b='n', s='o', o='r', r='w').get(c, c) if z < -.2 else c
            if z > -.3: front[p] = c
        if hot and i % 22 == 0 and k: lick(front if z > 0 else back, (x, y), -90 - math.cos(a + 1.57) * 40, (5 + 9 * q) * (.6 + .7 * noise2(i, 1, seed)) * (.5 if z > 0 and q > .6 else 1), 2, F if z > 0 else F[1:], .5)
    return whole(back), whole(front)
def splash(k, ang, level=2, size=1.0, seed=2):          # where he lands on the foe. 1 knocked out dust, 2 liquor that parts over and under him, 3 blue fire that wraps upward
    rnd = random.Random(seed); px = {}; T = (None, 'Wso', 'Wyb', 'Wybp')[level]; far = lambda a: .55 + .45 * abs(math.cos(math.radians(a - ang) / 2)) ** 2
    if level == 2:                                   # (angle off the blow, how long, how fat, bend)
        J = ((-138, 7, 1.8, .6), (128, 7, 1.8, -.6), (-86, 13, 2.2, .9), (-60, 21, 2.8, .7), (-41, 14, 2.2, .4), (-24, 26, 3, .35), (-7, 17, 2.4, 0), (9, 24, 3, -.2), (27, 15, 2.2, -.4), (46, 21, 2.8, -.7), (76, 12, 2.2, -.9))
        for i, (a, l, w, c) in enumerate(J):
            a += ang; l *= size * (.5, 1, 1.15)[k]; q = {}; lick(q, (0, 0), a, l, w * size * (.9, 1.15, 1)[k], 'yyb' if k and i % 3 == 0 else T, -c)
            px.update({p: o for p, o in q.items() if (k < 2 or math.hypot(*p) > l * .5) and (math.hypot(*p) < 8 or soft(p[0] * .9 + 3, p[1] * .9, seed) > (0, .3, .4)[k]) and not (px.get(p) == 'W' and o != 'W')})
    else:
        A = (-165, -120, -88, -60, -35, -12, 14, 45, 110) if level == 3 else (-150, -95, -40, -8, 24, 75, 140)
        for a in A:
            l = (8, 17, 21)[k] * size * far(a) * rnd.uniform(.65, 1.2); u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); c = (-.8 if u > 0 else .8) if level == 3 else 0
            if k < 2: lick(px, (0, 0), a, l, (2.4, 3.6 if level == 3 else 2.8)[k] * size, T, c)
            elif rnd.random() < .75: lick(px, (u * l * .7, v * l * .7), a - 25 * (1 if u > 0 else -1) * (level == 3), (7, 0, 9)[level - 1] * size, (.8, 0, 1.5)[level - 1], T[1:], c)
    return whole(px)
def breaker(k, level=2, size=1.0):                      # b's showpiece: the mouthful goes over the fist as liquor and rises as a wave of fire that breaks over the foe. root at the knuckle
    px = {}; F = FIRE[level]; z = size
    if k == 0:
        for a, l, w, c in ((-30, 15, 2.6, .5), (-10, 21, 3, .1)): lick(px, (0, 0), a, l * z, w, F, c)
        lick(px, (0, 1), 4, 17 * z, 1.8, 'Wyb', -.2)
    elif k == 1:
        for at, a, l, w, c in (((2, 0), -92, 21, 2.8, 1.3), ((4, 0), -78, 35, 4, 1.55), ((6, 0), -63, 46, 5, 1.6), ((9, 0), -46, 44, 5, 1.35), ((11, 0), -26, 33, 4.4, .6)): lick(px, (at[0] * z, at[1] * z), a, l * z, w * z, F, c)
        for at, a, l, w, c in (((0, 0), 3, 36, 2.4, -.25), ((0, 2), 11, 27, 1.8, -.4)): q = {}; lick(q, at, a, l * z, w, 'Wyb', c); px.update(q)
    else:
        for at, a, l, w, c in (((12, -26), -52, 16, 2.6, 1.3), ((27, -34), -8, 17, 2.8, 1.3), ((43, -23), 52, 12, 2.4, .9), ((8, -12), -84, 11, 2, .9), ((24, -14), -50, 13, 2.4, 1.3), ((42, -5), -96, 9, 2, .7)): lick(px, (at[0] * z, at[1] * z), a, l * z, w * z, F[1:], c)
        lick(px, (22, 3), 5, 13 * z, 1.4, 'yb', -.4)
    return whole(px)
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
    for i, (x, y, w, h) in enumerate((((-1, 0, 5, 10),), ((-16, -2, 6, 16), (-5, -4, 5, 11), (10, -4, 7, 22), (2, 3, 5, 8), (18, 2, 4, 9)), ((-9, -2, 3, 6), (7, -3, 4, 10), (15, 2, 3, 5)))[k]):
        q = blaze(w, h, FIRE[level] if k < 2 else FIRE[level][1:] + 'w', 1, t + i * 7, seed + i * 3); foot = lambda a: round(-1.6 * (a / w) ** 2); q = {(a, b + foot(a)): c for (a, b), c in q.items()}; fire.append((x, y, {p: c for p, c in ink(q).items() if c != 'k' or p[1] < foot(p[0]) - 1}))
    return fl, fire
SHARD = {1: ('..ss..\n.errw.\n.errww\n..rrw.\n.sssso', 'err...\nerrrww.\nerrrrww\n.rrrrww\n..rwww.', 'err.\n.rrw', 'rw\nrw'), 2: ('.rrrrr.\nrrrrrrw\n.srsrs.\n.Wy..b.\n.W.....', 'WWW....\nWWWyy..\nWWWyyyb\n.sssooo\n..Wyybb\n....bb.', '.WWy\nWWyb\nyyb.', 'yybb\n.bbn'), 3: ('sssssooo\nuuuwuuww\nuuuwuuww', 'suuuuusuu\nowwwwwoww', 'uuuuuusu\nwwwwwwow', '..yyyy..\n.yy..yb.\nyy....bb\ny......b')}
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
