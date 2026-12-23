# hill.py: b, The Walking Hill: he sits down, the meadow grows over him in five steps, they walk on to him; the neck strikes out of the
# grass and the hill coughs a cloud of spores that puts the rest to sleep
from fight import *
import stage
c = Clip(208, 112, seed=9); c.prop('stump', 24, 100); g = Grass(c, 30, 108)
me = Him(c, 84, 82, 'right'); me.high = 20
A, B, C = (c.mob(BONE, x, y, 'left') for x, y in ((206, 78), (228, 84), (250, 96)))
TALL, BUSH, FLOWER = (stage.prop(n) for n in ('tall', 'bush', 'flower'))
def shroom(tall, w):  # a pale cap on a thin foot
    px = {(0, -y): 's' if y < tall - 1 else 'o' for y in range(tall)}
    for y, r in ((tall, w), (tall + 1, w - (w > 2)), (tall + 2, max(1, w - 2))):
        for x in range(-r, r + 1): px[x, -y] = 'W' if x < 0 and y > tall else 'e' if x <= 0 else 'i' if x < r else 'p'
    return Cell(ink(px))
def mound(n):  # turf that climbs over him from the ground: one round body, lit from the upper left, blades along its back
    R, H = ((16, 5), (17.5, 9), (18.5, 14), (19.5, 19), (20.5, 23), (21, 25))[n]; px = {}
    up = lambda x: H * max(0, 1 - (abs(x) / R) ** 2) ** .6
    for x in range(-22, 23):
        if abs(x) > R: continue
        blade = (0, 0, 2, 0, 1, 0, 0, 3, 1, 0, 0, 2, 0)[(x * 5 + n) % 13] if n > 1 else 0; tall = round(up(x)) + blade; foot = round(4 * max(0, 1 - (x / R) ** 2) ** .5)
        for y in range(-foot, tall + 1):
            k = y / H; lit = -x / R * .75 + k * .95 - .28 + (.16 if (x * 3 + y // 3) % 7 == 0 else 0)
            px[x, -y] = 'l' if lit > .12 or y > round(up(x)) else 'n' if x > R - 2.5 - (y % 3 == 0) and k < .4 or y < 1 - foot and x > 2 else 'g'
    for q in range(5 * n):  # the meadow's own hatch on it: short upright strokes
        x, y = round((h(q, 1) * 1.7 - .85) * R), round(h(q, 2) * H * .75)
        if y < up(x) - 4:
            for z in range(3): px[x, -y - z] = 'g' if px.get((x, -y - z)) == 'l' else 'l' if z and x < R * .3 else px.get((x, -y - z), 'g')
    return Cell(ink(px))
CAPS = ((-9, -12, 3, 3), (-13, -5, 2, 2), (11, -7, 3, 3), (3, -5, 2, 2), (15, -3, 2, 2))
def hill(n, sway=0, low=0, turn=12):
    """n 0 .. 5: bare, turf at his foot, half way up, caps, all over, a dead bush on top. his teeth stand out of it like pale stones"""
    s = shell(turn, low=.35 + low)
    if not n: return s
    parts = [s, moved(mound(n), 0, round(low * 5))]
    if n >= 3: parts += [Cell({q: v for q, v in tooth(x, y, x + a, y - l, 2.4).items() if q[1] <= y}) for x, y, a, l in ((-4, -15, -2, 7), (7, -14, 3, 6), (-15, -7, -4, 5))]
    if n >= 3: parts += [moved(shroom(t, w), x, y + round(low * 5)) for x, y, t, w in CAPS[:{3: 2, 4: 4, 5: 5}[n]]]
    if n >= 5: parts.append(moved(Cell({(a + (sway if b < -8 else 0), b): v for (a, b), v in BUSH.px.items()}), 2, -22 + round(low * 5)))
    return lay(*parts)
st = dict(n=0, sit=False, low=0, over=None)
def look(): a = hill(st['n'], (c.t // 14) % 2, st['low']); return lay(a, st['over']) if st['over'] else a
def walker(f, x, y, sp=1.6): f.pose = 'walk1'; yield from f.walk(x, y, sp); f.pose = 'walk1'
def first():  # stops right before him, looks about
    yield from A.stand(26); yield from walker(A, 122, 80)
    while True: yield
def second():  # walks up the hill as if it were one
    yield from B.stand(26); yield from walker(B, 112, 85)
    B.z = 4; x = B.x
    for i in range(24): B.x = x - (x - 88) * i / 23; B.lift = 26 * math.sin(min(1, i / 21) * 1.57); B.shadow = i < 3; B.steps += 1; B.pose = B.feet[B.steps // 5 % 2]; yield
    B.pose = 'walk1'; B.up = True
    while True: yield
def third():
    yield from C.stand(24); yield from walker(C, 146, 98)
    while True: yield
def him():
    yield from me.rest(10); yield from me.hold(4, lambda i: moved(body('right', 3, 0), 0, i // 2))
    me.look = look; st['low'] = .9; c.dust(me.x, me.y, 9); clod(c, me.x, me.y, 6, 3, 'guw', 14, 8)
    for i in range(8): st['low'] = max(0, .9 - i * .16); yield
    for n in range(1, 6):
        yield from [None] * 8; st['n'] = n; st['low'] = .25
        for q in range(3): clod(c, me.x + (-12, 2, 12)[q], me.y - 6 * q, 2, n * 9 + q, 'lgg', 5, 7, 12)
        for q in range(4): st['low'] = .25 - q * .08; yield
    yield from until(lambda: B.up)
    for i in range(10): yield
    for i in range(8): st['low'] = .06 * i; me.jolt = 1 + i % 2; B.shake = i > 2; yield    # a breath the one on top can feel
    B.shake = 0
    for i, (x, op) in enumerate(((16, 1), (30, 1), (33, 1), (33, 0), (33, 0), (32, 0), (30, 0))):  # the neck, out of the grass: 78 thousandths in the real one
        st['over'] = long(9, -9, x - 5, -13, bool(op), r=(4.6, 3.6)); st['low'] = 0
        if i == 2: A.hurt(me, 4, blood=False); c.spark(A.x - 3, A.y - 12)
        if i == 3: A.die_ = True; A.hidden = True
        yield
    gone = A.x; B.shadow = True                                          # shakes it to bits, throws the other off
    for i in range(12):
        y = (-13, -17, -10, -16, -9, -15, -12, -12, -12, -11, -10, -10)[i]; st['over'] = long(9, -9, 25 - i * .6, y, False, r=(4.6, 3.6)); me.jolt = 1 if i < 6 else 0
        if i in (1, 3, 5): clod(c, me.x + 38, me.y - 8, 5, i, 'Wsu', 12, 12, 14)
        if i == 2: B.z = 0; B.flash = 2; B.thrown = True
        yield
    A.x, A.y, A.hidden, A.dead, A.pose = me.x + 46, me.y - 3, False, True, 'dead'
    for i in range(6): st['over'] = long(9, -9, 20 - i * 2, -10, False, r=(4.6, 3.6)); st['low'] = .06 * i; yield
    st['over'] = None; st['n'] = 4; clod(c, me.x, me.y - 20, 8, 91, 'lgu', 22, 20, 20); c.live.append((c.t, 74, spores)); st['low'] = .4
    for i in range(5): st['low'] = .4 - i * .08; yield
    for i in range(60): yield
PUFF = [(math.radians(a), d, z, w) for a, d, z, w in ((8, 1, 11, 0), (-24, .8, 9, 2), (38, .9, 11, 1), (168, .95, 11, 1), (205, .75, 9, 3), (142, .85, 10, 2), (90, .7, 11, 0), (64, 1.15, 9, 4), (116, 1.1, 9, 5), (-6, .55, 10, 2), (184, .5, 10, 3), (24, .62, 10, 1), (156, .6, 10, 2), (52, .5, 10, 0), (124, .5, 10, 1), (10, 1.25, 7, 6), (170, 1.2, 7, 6))]
def fold(r, seed, turn):  # one roll of haze: four lobes, light from the upper left, its rim dark
    px = {}; L = [(.62 * math.cos(turn + j * 1.57 + seed), .42 * math.sin(turn + j * 1.57 + seed), .5 + .12 * h(seed, j)) for j in range(4)] + [(0, -.1, .62)]
    for a, b, w in sorted(L, key=lambda q: q[1]):
        X, Y, q = a * r, b * r - r * .55, w * r
        for x in range(int(X - q * 1.45) - 1, int(X + q * 1.45) + 2):
            for y in range(int(Y - q) - 1, int(Y + q) + 2):
                d = math.hypot((x - X) / 1.45, (y - Y) * 1.5) / q
                if d <= 1: s_ = x * .55 + (y + r * .55) * .85 + (d - .6) * r * .3; px[x, y] = 'e' if s_ < -r * .62 else 'i' if s_ < r * .05 else 'p'
    return px
def spores(t):  # coughed out from under him: heavy folds that roll over the ground, are eaten into holes and leave grains
    bank = {}
    for j, (a, d, z, w) in sorted(enumerate(PUFF), key=lambda q: math.sin(q[1][0]) * q[1][1]):  # one low bank, the folds before cover those behind
        q = t - w
        if q < 0 or q > 60 + j % 3 * 5: continue
        far = 64 * d * out(q / 30) + q * .1; r = z * min(1, .45 + q * .1); eat = max(0, q - 24) / 38; px = fold(r, j, q * .05)
        px = {p: v for p, v in px.items() if (math.sin(p[0] * .7 + j * 2) + math.sin(p[1] * .9 + p[0] * .3 + j)) * .25 + .5 > eat * 1.05}
        bank.update({(round(math.cos(a) * far) + x, round(math.sin(a) * far * .42) + y): v for (x, y), v in px.items()})
    for x, y in list(bank):
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): bank.setdefault(q, 'n')
    for up in (0, 1): c.sc.put(Cell({p: v for p, v in bank.items() if (p[1] > 2) == bool(up)}), me.x + 4, me.y + 3, shadow=False, z=14 * up - 9 * (1 - up))
    px = {(round(math.cos(j * 2.4) * (12 + (t * 1.1 + j * 7) % 74)), round(math.sin(j * 2.4) * (6 + (t * .5 + j * 5) % 30) - 12 - (t * .4 + j * 3) % 14)): 'e' if j % 3 else 'W' for j in range(26) if t < 62 or j % 2}
    c.sc.put(Cell(px), me.x + 4, me.y, shadow=False, z=30)
    for f in (B, C):
        if t == 14 + (8 if f is C else 0): f.sleepy = c.t
def sleeper(f, g_):  # its own script till he is thrown or the haze reaches him; then it sways and lies down
    for _ in g_:
        if getattr(f, 'thrown', False) or getattr(f, 'sleepy', 0): break
        yield
    if getattr(f, 'thrown', False): yield from f.leap('heap', 15, 136, 70, 16); f.pose = 'heap'; yield from until(lambda: getattr(f, 'sleepy', 0)); yield from f.stand(6)
    x = f.x
    for i in range(20): f.x = x + 2 * math.sin(i * .5); f.pose = 'walk1' if i < 14 else 'heap'; yield
    f.x = x; f.pose = 'heap'
    while True: yield
B.up = False
if __name__ == '__main__': c.run(him(), first(), sleeper(B, second()), sleeper(C, third()), n=222); wide(c, 'b_hill', [18, 30, 44, 56, 70, 82, 96, 108, 118, 122, 126, 134, 144, 156, 190])
