# fx.py: blood, dust, the player with his own colours by night
from pen import *
def lit(c): return Cell(c.px, True)
def me(act, dir, i=0): return lit(player(act, dir, i))
def smooth(t): t = min(1, max(0, t)); return t * t * (3 - 2 * t)
def out(t): t = min(1, max(0, t)); return 1 - (1 - t) ** 3
RIM = (0, .2, -.06, .08, -.16, .24, .02, -.14, .16, -.02, -.18, .26, -.1, .06, .2, -.17, .04, .22, -.08, -.02, .12, -.15, .18, -.1, .05)
def pool(w, seed=1, flat=.27):  # one flat puddle with a ragged rim, its lower lip wine, two long glints
    if w < 4: return Cell({}, True)
    n = len(RIM); body = set(); rx, ry = w / 2, max(w / 2 * flat, 1.2)
    for y in range(-int(ry * 1.4) - 1, int(ry * 1.4) + 2):
        for x in range(-int(rx * 1.3) - 1, int(rx * 1.3) + 2):
            a = math.atan2(y / ry, x / rx) / 6.283 * n + seed * 3.7; i = math.floor(a); u = a - i
            if math.hypot(x / rx, y / ry) <= .92 + .7 * (RIM[i % n] * (1 - u) + RIM[(i + 1) % n] * u): body.add((x, y))
    body = {(x, y) for x, y in body if ((x - 1, y) in body or (x + 1, y) in body) and ((x, y - 1) in body or (x, y + 1) in body)}
    o = {(x, y): 'w' if (x, y + 1) not in body or (w > 40 and (x, y + 2) not in body) else 'r' for x, y in body}
    for gx, gy, l in ((-.55, -.3, .3), (.12, -.45, .16)) if w > 24 else ():
        for i in range(int(l * rx)):
            q = (round(gx * rx) + i, round(gy * ry))
            if o.get(q) == 'r': o[q] = 'i'
    return Cell(o, True)
FLECK = [Cell({(x - 4, y): c for y, r in enumerate(rows.split()) for x, c in enumerate(r) if c != '.'}, True) for rows in (
    '.rr..... rrrrrr.. .wwrrrrr ....ww..', '..rrr.... rrrrrrrr. ww.wwwrrr', 'rrr.. wrrrr .www.', '.rrrr... rrrrrrrr www.www.')]
def streak_of(px, x, y, vx, vy, t, L, g=.45):  # blood in flight: two px thick, the head heavy, the tail torn thin
    at = lambda u: (x + vx * u, y + vy * u + g * u * u / 2); run, far, u = [at(t)], 0, t
    while u > 0 and far < L: u = max(0, u - .1); q = at(u); far += math.hypot(q[0] - run[-1][0], q[1] - run[-1][1]); run.append(q)
    q = at(t); s = at(t + .3); flat = abs(s[0] - q[0]) >= abs(s[1] - q[1]); red = set()
    for i, (a, b) in enumerate(run):
        a, b = round(a), round(b)
        if b >= 0: continue
        red.add((a, b))
        if i < len(run) * .65: red.add((a, b + 1) if flat else (a + 1, b))
    for a, b in red: px[a, b] = 'r'
    for a, b in red:
        if (a, b + 1) not in red and flat and abs(a - q[0]) < L * .45 and b + 1 < 0: px.setdefault((a, b + 1), 'w')
        elif not flat and (a + 1, b) not in red and abs(b - q[1]) < L * .45: px.setdefault((a + 1, b), 'w')
def lands(y, vy, g=.45): return (-vy + math.sqrt(vy * vy + 2 * g * -y)) / g
class Blood:  # one blood: short unequal streaks in the blow's direction, flat torn flecks where they fall, one pool
    def __init__(s): s.j, s.p = [], []
    def hit(s, f, x, y, gy, side, n=5, v=3.4, up=.75, long=1):  # y the height over the ground (minus is up), side the blow's way
        for i in range(n):  # thrown as a fan, no two alike in speed or length
            a = .12 + up * ((i * 3) % n) / n * 1.35; q = v * (.62 + .38 * ((i * 5 + 2) % 7) / 6)
            s.jet(f + i % 2, x, y + (i * 2 % 5 - 2), gy, side * q * math.cos(a), -q * math.sin(a) * 1.15, (9, 5, 7, 4, 10, 6, 8)[i % 7] * long)
    def jet(s, f, x, y, gy, vx, vy, L=7):
        T = lands(y, vy); i = len(s.j); gy += (i * 5) % 9 - 3; s.j.append((f, x, y, gy, vx, vy, T, L)); s.p.append((f + T, x + vx * T, gy, 0, i, 0))
    def pool(s, f, x, y, w, over, seed=1): s.p.append((f, x, y, w, seed, over))
    def draw(s, S, f):
        for t0, x, y, w, seed, over in s.p:
            if f >= t0 and not w: S.flat(FLECK[seed % 4] if seed % 3 else FLECK[seed % 4].flip(), x, y)
        for t0, x, y, w, seed, over in s.p:
            if f >= t0 and w: S.flat(pool(w * out((f - t0 + 1) / over), seed), x, y)
        for t0, x, y, gy, vx, vy, T, L in s.j:
            if t0 <= f <= t0 + T: px = {}; streak_of(px, x, y, vx, vy, f - t0 + .6, L); px and S.put(Cell(px, True), 0, gy, shadow=False, z=5)
def dust(t, w=8):  # two low rolls of earth pushed out to the sides
    p = Pen(); u = out(t); r = 2.6 * (1 - t)
    if r < .8: return None
    for s in (-1, 1): p.disc('u', s * w * u, -2 - 2 * u, r * 1.2, r); p.disc('u', s * (w * u - r), -1.5, r, r * .8)
    return Cell(ink(p.px), True)
def write(path, cells):  # drawn cells as letters, in the format cells() reads back
    with open(path, 'w') as o:
        for name, c in cells.items():
            xs, ys = [x for x, _ in c.px], [y for _, y in c.px]; x0, y0 = min(xs), min(ys)
            o.write(f'cell {name} at {-x0} {-y0} noink{" glow" if c.glow else ""}\n')
            for y in range(y0, max(ys) + 1): o.write(''.join(c.px.get((x, y), '.') for x in range(x0, max(xs) + 1)) + '\n')
