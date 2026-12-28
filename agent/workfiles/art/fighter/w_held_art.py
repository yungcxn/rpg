# w_held_art.py: what The Held Ball is made of, drawn on the whole picture (a[y, x] the letters' numbers, lit the px no dark reaches):
# ball() turns and grows hooks | comet() a torn stream | strands() two ropes of light wound round each other | shell() plates that open off a white
# heart | slab(), block(), clump(), heap() the field on edge with light in the gaps | vanes() the wheel inside a foe | whorl(), laid() grass pressed
# down | turned() ploughed ground, sods and clods along both lips | pits() holes. tones: sky, white, navy.
from blaze import *
N = NUM
def edge(m):                                         # the px round a mask
    o = np.zeros_like(m); o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]; return o & ~m
def lay_(a, lit, m, tone, line='k'):                 # tone: numbers over the whole picture; line its outline
    if line: e = edge(m); a[e] = N[line]; lit[e] = True
    a[m] = tone[m]; lit[m] = True
def steps(v, ramp, cuts):                            # a value as flat tones: ramp[0] under cuts[0]
    out = np.full(v.shape, N[ramp[0]])
    for c, k in zip(ramp[1:], cuts): out[v > k] = N[c]
    return out
def ball(a, lit, cx, cy, r, t, hooks=3, wild=.34, line='n', seed=0):      # a turning weight of light: hooks on its rim, white where the light is, navy under
    dx, dy = XX - cx, YY - cy; d = np.hypot(dx, dy) + 1e-6; th = np.arctan2(dy, dx); s = ((th * hooks / math.tau + d / r * .55 - t * .11 + seed) % 1)
    big = .45 + .55 * hash_(np.floor(th * hooks / math.tau + d / r * .55 - t * .11 + seed).astype(int) % hooks, 0, seed + 5); rim = r * (.92 + wild * big * s ** 4.5); m = d < rim
    arm = np.sin(th * 2 + d / r * 5.2 - t * .5) * np.clip(d / r * 1.3, 0, 1); v = 1.0 - d / r * .8 - .3 * (dx * .5 + dy * .85) / r + .34 * arm; lay_(a, lit, m, steps(v, 'nbyW', (.14, .42, .74)), line)
def comet(a, lit, x0, x1, y, w, t, f=1, bow=lambda q: 0 * q, tail=.3, line='n', seed=1):      # from his palms at x0 to its head at x1, w half as high; its torn points trail back
    u, L = (XX - x0) * f, max(1, (x1 - x0) * f); q = np.clip(u / L, 0, 1); dy = YY - y - bow(q); up = dy < 0; h = w * (tail + (1 - tail) * q ** .55); v = np.abs(dy)
    lam = np.where(up, 23, 17); run = (u + 1.5 * (v - h) - t * 7 + np.where(up, 0, 9)) / lam; i = np.floor(run).astype(int); amp = .25 + .75 * hash_(i, up * 1, seed); H_ = h * (.82 + .62 * amp * (1 - (run - i)) ** 1.6)
    e = v / np.maximum(H_, .5); grain = noise((u - t * 9) / 15, dy / 1.7, seed + 3) - .5; lens = noise((u - t * 9) / 26, dy / 3.4, seed + 7) - .5; m = (u >= 0) & (u <= L) & (e < 1)
    lay_(a, lit, m, steps(1.1 - e - .22 * (dy > 0) + .55 * grain + .5 * lens, 'nbyW', (.14, .36, .62)), line)
SEEDS = ((-.72, -.38), (-.78, .34), (-.3, -.72), (-.28, -.05), (-.34, .66), (.14, -.42), (.12, .36), (.3, -.86), (.36, .84), (.56, -.1), (.68, -.56), (.7, .5))      # the middles of its plates on a ball of 1
def shell(a, lit, cx, cy, r, k, t, seed=2, f=1, part='all', only=None, cold=False):     # k 0 shut to 1 wide open: a cracked globe that still holds at its back and flies apart ahead, where the white tears out
    dx, dy = (XX - cx) * f, YY - cy; d = np.hypot(dx, dy) + 1e-6; th = np.arctan2(dy, dx)
    if part != 'plates':
        far = noise(th * 19 + 40, np.full_like(d, t * .35), seed) ** 2.4; long_ = .45 + .8 * noise(th * 5 + 11, np.full_like(d, 2.5), seed + 1); mouth = np.clip(1.15 - np.abs(th) / 1.0, 0, 1); R = r * (.86 + .5 * k * (1 - mouth) * far + mouth * k * (.12 + 3.1 * far * long_)); v = 1.0 - d / R; lay_(a, lit, v > 0, steps(v - .06 * (dy > 0) * (d > r), 'nbyW', (.05, .12, .24)), None)
    if part == 'heart': return
    jx, jy = (noise(XX / 4, YY / 4, seed + 7) - .5) * .16, (noise(XX / 4, YY / 4, seed + 8) - .5) * .16
    for i, (sx, sy) in sorted(enumerate(SEEDS), key=lambda q: -q[1][0]):
        if only is not None and i not in only: continue
        o = (sx + 1) / 2; ux, uy = sx + .75, sy * 1.25; g = math.hypot(ux, uy) or 1; go = r * k * (.03 + 1.05 * o ** 2.2) * (.8 + .5 * hash_(i, 3, seed)); rot = k * o ** 2 * (hash_(i, 5, seed) - .5) * 2.6; px, py = dx - ux / g * go - sx * r, dy - uy / g * go - sy * r; cr, sr = math.cos(rot), math.sin(rot); X, Y = (px * cr + py * sr) / r + sx, (-px * sr + py * cr) / r + sy
        mine = np.hypot(X + jx - sx, Y + jy - sy); near = np.min([np.hypot(X + jx - p, Y + jy - q) for j, (p, q) in enumerate(SEEDS) if j != i], axis=0); q2 = X * X + Y * Y; gap = near - mine; m = (q2 < 1) & (gap > .05 + .05 * k)
        z = np.sqrt(np.clip(1 - q2, 0, 1)); L = -.52 * X - .72 * Y + .5 * z + .1 * (noise(X * 6 + 9, Y * 6 + 9, seed) - .5); tone = steps(L, 'knnby' if cold else 'nnbyW', (-.45, .02, .42, .86)); lip = (gap < .05 + .05 * k + 1.7 / r) & (q2 < .9); tone[lip & (X + Y * .6 > sx + sy * .6)] = N['n']; tone[lip & (X + Y * .6 <= sx + sy * .6) & (L > -.3)] = N['b' if cold else 'W' if o > .3 else 'y']; lay_(a, lit, m, tone, 'k')
def slab(a, lit, cx, cy, w, h, ang, seed=0, to=None, grass=True):       # a piece of the field on edge: torn face of navy stone, turf along one side; to: where the light is, that edge glows
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); R = int(math.hypot(w, h) / 2 + 6); x0, x1, y0, y1 = max(0, int(cx - R)), min(W, int(cx + R) + 1), max(0, int(cy - R)), min(H, int(cy + R) + 1)
    if x0 >= x1 or y0 >= y1: return
    dull = grass == 'g'; grass = bool(grass)
    A, L = a[y0:y1, x0:x1], lit[y0:y1, x0:x1]; X, Y = XX[y0:y1, x0:x1] - cx, YY[y0:y1, x0:x1] - cy; u, v = X * c + Y * s, -X * s + Y * c; ju = (noise(v / 2.3, np.full_like(v, 1.5), seed) - .5) * 3.4; jv = (noise(u / 2.8, np.full_like(u, 7.5), seed + 1) - .4) * h * .5
    hw = w / 2 * (1 - .22 * np.clip((v + h / 2) / h, 0, 1)); face = (np.abs(u + ju) < hw) & (v > -h / 2) & (v < h / 2 + jv); iu = np.floor(u).astype(int); blade = grass & (np.abs(u) < w / 2 + 1) & (v <= -h / 2 + 2.2) & (v > -h / 2 - 1 - 3.4 * (hash_(iu, 0, seed + 2) - .45).clip(0)); m = face | blade
    n = (s, -c); lightup = -(n[0] * .5 + n[1] * .86) * -1; vv = (v + h / 2) / h; tone = np.full(A.shape, N['n']); tone[(vv < .55 + .3 * (noise(u / 3, v / 3, seed + 3) - .5)) & (n[1] < .35)] = N['b' if n[1] < -.25 else 'n']; tone[(np.abs(u - (seed % 7 - 3) * w * .09 - 3 * (noise(v / 3, np.full_like(v, 3.5), seed) - .5)) < .6) & (vv > .3)] = N['k']; tone[vv > .86] = N['k'] if n[1] < 0 else N['n']
    if to is not None: gx, gy = to[0] - cx, to[1] - cy; g = math.hypot(gx, gy) or 1; q = (X * gx + Y * gy) / g; far = np.where(face, q, -99).max(); near = face & (q > far - 2.4 - 1.5 * noise(u / 3, v / 3, seed + 5)); tone[near] = N['y']; tone[near & (q > far - 1.3)] = N['W']
    if grass: tone[blade] = N['g']; tone[blade & (v < -h / 2 + (.8 if n[1] < .2 else -.8)) & (not dull)] = N['l']
    e = np.zeros_like(m); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]; e &= ~m; A[e] = N['k']; L[e] = True; A[m] = tone[m]; L[m] = True
def print_(a, lit, px, x, y, f=1):                   # letters {(dx, dy): c} laid into the picture
    for (dx, dy), c in px.items():
        X, Y = round(x + dx * f), round(y + dy)
        if 0 <= X < W and 0 <= Y < H: a[Y, X] = N[c]; lit[Y, X] = True
def wreck_px(big, ang, dark=True):                   # a foe that is scrap: the game's own cell, turned, a step darker
    q = (BANG if big else CRAB)('hurt')[0]; h = 12 if big else 9; q = Cell({(x, y + h): v for (x, y), v in q.px.items()}); q = rot(q, ang) if ang else q; return {p: stage.NIGHT[c] if dark and c != 'k' else c for p, c in q.px.items()}
def block(a, lit, cx, cy, w, h, ang, seed, to=None, grass=True, deep=3):     # a slab with its dark side: thickness to the lower right
    A, L = a[:], lit[:]
    for e in range(deep, 0, -1): slab(A, L, cx + e, cy + e * .8, w, h, ang, seed, None, False); 
    slab(a, lit, cx, cy, w, h, ang, seed, to, grass)
def clump(a, lit, cx, cy, rx, ry, t, k=1.0, seed=3, wrecks=(), open_=0.0, size=17, round_=False):      # the raised thing: slabs of field crammed on edge, light in the gaps. k 0 to 1 grown, open_ how far it is burst; wrecks: (big, x, y, ang) in shares of rx, ry
    rnd = random.Random(seed); dx, dy = (XX - cx) / (rx * .9), (YY - cy) / (ry * .9); d = np.hypot(dx, dy); th = np.arctan2(dy, dx); v = 1.0 - d + .3 * (noise(th * 4 + 9, np.full_like(d, t * .15), seed) - .5); lay_(a, lit, v > 0, steps(v, 'byW', (.05, .16)), 'n'); S = []
    for i in range(900):                             # big ones first, small ones find the room between them
        z = size * (1.55 - 1.05 * min(1, i / 500)); A, q = rnd.uniform(0, math.tau), rnd.random() ** .5; x, y = math.cos(A) * q * rx, math.sin(A) * q * ry
        if all(math.hypot(x - p[1], (y - p[0]) * 1.1) > .47 * (z + p[2]) for p in S): S.append((y, x, z, rnd.uniform(-42, 42), rnd.randrange(999), rnd.random(), q))
    for y, x, z, off, sd, p, q in sorted(S, key=lambda e: e[0] + e[2] * .4):
        if q > k * 1.05: continue
        e = 1 + open_ * (.5 + p) * q; X, Y = cx + x * e, cy + y * e; ang = off + x / rx * 40 + open_ * 60 * (p - .5) if not round_ or q < .3 else math.degrees(math.atan2(y / ry, x / rx)) + 90 + off * 1.1; block(a, lit, X, Y, z * (.8 + .35 * p), z * (1.12 - .3 * p), ang, sd, (cx, cy + ry * .1) if q > .3 else (X, Y + 20), z > size * .7 and p > .2, 3 if z > 12 else 2)
    for big_, x, y, ang in wrecks: print_(a, lit, wreck_px(big_, ang), cx + x * rx * (1 + open_), cy + y * ry * (1 + open_))
def vanes(a, lit, cx, cy, R, t, n=5, q=.44, seed=4, lens=(1, .66, .88, .58, .8), turn_=2.1, back=None, tilt=.16, dark=2):     # the wheel inside a foe, seen a little from its edge: arms of torn strokes in three lengths, grass and earth torn along in them, the field seen between; arm `dark` is night. back True: only those behind it, False: before it
    dx = XX - cx; dy = (YY - cy + tilt * dx) / q; r = np.hypot(dx, dy) + 1e-6; th = np.arctan2(dy, dx); lw = 2.5 + R * .036
    for i in sorted(range(n), key=lambda i: math.sin(i / n * math.tau + t)):
        behind = math.sin(i / n * math.tau + t + 1.1) < 0
        if back is not None and behind != back: continue
        L = R * lens[i % len(lens)]; p = np.clip(r / L, 0, 1); c = i / n * math.tau + t + turn_ * p ** .8; o = ((th - c + math.pi) % math.tau - math.pi) * r; wide = R * .34 * np.sin(np.pi * np.clip(p * .9 + .1, 0, 1) ** .62) ** .8; lanes = max(2, round(R * .34 / lw))
        for j in range(lanes - 1, -1, -1):           # the first lane leads, longest and white; the last ones are shreds
            h = lambda k: float(hash_(i * 7 + j, k, seed)); long_ = (R * .62, R * .36, R * .2)[(i + j * 2) % 3] + 4; u = r + h(1) * long_ * 1.6 - t * 2.2 * (1 + h(2)); f = (u / (long_ * 1.32)) % 1 * 1.32; at = -(j + .35 + .3 * h(3)) * wide / lanes * 1.5 + 1.0 * np.sin(u / 5 + j * 2); body = np.clip(f, 0, 1) * (f < 1); half = (r > 3) * lw * (.34 + .42 * h(4)) * np.sin(np.pi * body ** .6) ** .8 * np.clip(r / (R * .22), .3, 1) * (1 + .5 * (noise(u / 3, o / 2, seed + j) - .5))
            m = (np.abs(o - at) < half) & (r < L * (1 - .3 * j / lanes * h(5))) & (f < 1) & (r > 1 + R * .11); kind = 'dark' if i % n == dark else 'turf' if j and (i * 3 + j) % 4 == 1 else 'light'
            v = 1 - j / lanes * .75 + .45 * (o - at) / np.maximum(half, .6) * .5 - .25 * (p > .8); R_ = dict(dark='knnb', turf='nggl', light='nbyW')[kind]; sh = np.zeros_like(m); sh[1:] = m[:-1]; sh &= ~m & (half > 1.1); a[sh] = N['k' if kind == 'dark' else 'n']; lit[sh] = True; a[m] = steps(v, R_, (.18, .42, .72))[m]; lit[m] = True
def whorl(a, cx, cy, r0, r1, n=150, q=.45, seed=3, way=1, tilt=.22):     # grass laid round: blades along the turn, drawn out of it a little
    rnd = random.Random(seed)
    for _ in range(n):
        r = r0 + (r1 - r0) * rnd.random() ** .7; A = rnd.uniform(0, math.tau); L = rnd.randint(5, 11); c = rnd.choice('gggy')
        for i in range(L):
            B = A + way * i / r; R = r + i * tilt; X, Y = round(cx + math.cos(B) * R), round(cy + math.sin(B) * R * q)
            if 0 <= X < W and 0 <= Y < H and a[Y, X] in (N['l'], N['g']): a[Y, X] = N[c if i < L - 2 else 'W' if c == 'y' else 'n']
def laid(a, x0, x1, y, w, seed=5, bow=lambda q: 0 * q):      # grass laid flat away from it: long blades, all one way, lying back and out on both sides
    rnd = random.Random(seed)
    for _ in range(round((x1 - x0) * w * .085)):
        x = rnd.uniform(x0, x1); q = (x - x0) / (x1 - x0); s = rnd.choice((-1, 1)); h = w * (.45 + .55 * q); o = (.35 + .8 * rnd.random() ** 1.3) * h; yy = y + float(bow(np.float64(q))) + s * o; L = rnd.randint(5, 10); c = rnd.choice('ggy')
        for i in range(L):
            X, Y = round(x + i), round(yy + s * i * .3)
            if 0 <= X < W and 0 <= Y < H and a[Y, X] in (N['l'], N['g']): a[Y, X] = N[c if i < L - 2 else 'W' if c == 'y' else 'n']
def pits(a, lit, L):                                 # where slabs were torn out, (x, y, w, h) on the ground: a shallow torn hole, its far wall navy earth with roots, a little night at its foot, grass hanging over the rim; no two alike
    for j, (x, y, w, h) in enumerate(L):
        sd = int(x * 7 + y) % 97; dx, dy = XX - x, YY - y; th = np.arctan2(dy * 2.2, dx); rim = .72 + .75 * (noise(th * 1.9 + 20, np.full_like(dx, 3.5), sd) - .3) + .3 * (noise(XX / 2, YY / 2, sd) - .5); d = np.hypot(dx / (w * .5), dy / (h * .62)) / rim; m = d < 1
        wall = m & ~np.roll(m, round(h * .5), 0); a[edge(m)] = N['g']; a[m] = N['k']; a[wall] = N['n']; a[wall & (noise(XX / 1.6, YY / 3, sd + 3) > .66)] = N['b']; low = m & ~np.roll(m, -2, 0); a[low] = N['n']; a[low & (noise(XX / 2, YY, sd + 5) > .5)] = N['g']; hang = m & ~np.roll(m, 1 + sd % 2, 0) & (hash_(XX.astype(int), 0, sd) > .45); a[hang] = N['g']
def strands(a, lit, x0, x1, y, w, t, f=1, bow=lambda q: 0 * q, seed=1):      # the held stream: long torn tongues of light, white and thick in its middle, thin and far apart outside with the field between; swellings run from his palms to its head, where it frays. it starts thin a hand before his palms
    u, L = (XX - x0) * f, max(1, (x1 - x0) * f); q = np.clip(u / L, 0, 1); born = np.clip(u / 20, 0, 1) ** .8; dy = YY - y - bow(q) - 1.8 * np.sin(u / 15 - t * .5) * born; swell = np.clip(np.sin((u - t * 8.5) / 11.5), 0, 1) ** 3; g = born * w * (.42 + .4 * q ** .6 + .5 * swell) + .6; T = 15
    for i in range(T - 1, -1, -1):
        h = lambda k: float(hash_(i, k, seed)); o_ = ((i + .6) / T) ** .62 * 1.12 * (1 if i % 2 else -1); long_ = (58, 34, 19)[i % 3] * (1.15 - .5 * i / T); gap = 1.12 + .9 * i / T; v = (u - t * (8.5 + 5 * h(1)) + 120 * h(2)) / (long_ * gap); k = v % 1 * gap; j = np.floor(v).astype(int); off = o_ * (.75 + .5 * hash_(j, i, seed + 1)) * g * (1 + .35 * np.sin(np.pi * np.clip(k, 0, 1))); thick = (.25 - .15 * i / T) * g * np.sin(np.pi * np.clip(k, 0, 1) ** .55) ** .75 * (.75 + .6 * noise((u - t * 9) / 4, np.full_like(u, i * 3.0), seed))
        end = L + (6 - 10 * abs(o_) + 9 * hash_(j, i + 20, seed)); m = (u >= 0) & (u <= end) & (k < 1) & (np.abs(dy - off) < np.maximum(thick, .5)); sh = np.zeros_like(m); sh[1:] = m[:-1]; sh &= ~m & (thick > .9); a[sh] = N['n']; lit[sh] = True; d = (dy - off) / np.maximum(thick, .5); tone = steps(1 - .42 * (d + .5) - .5 * i / T, 'nbyW', (.12, .34, .62)); a[m] = tone[m]; lit[m] = True
def turned(a, lit, pts, w0, w1, seed=1, gaps=.3, both=True, hot=0, lumps=1.0):      # ground that was ploughed: clods on edge, turf outward, thrown up along both lips; torn earth and grass between them. pts: (x, y, k 0 to 1, the way it runs in degrees)
    rnd = random.Random(seed); best = np.full((H, W), 9.0); S = []; run = 0; keep = True
    for i, (x, y, k, A) in enumerate(pts):
        w = w0 + (w1 - w0) * k
        if run <= 0: keep = rnd.random() > gaps; run = rnd.uniform(9, 20) + w if keep else rnd.uniform(4, 9)
        if i: d = math.dist((x, y), pts[i - 1][:2]); run -= d
        if not keep: continue
        X0, X1, Y0, Y1 = max(0, int(x - w - 2)), min(W, int(x + w + 3)), max(0, int(y - w - 2)), min(H, int(y + w + 3))
        if X0 < X1 and Y0 < Y1: b = best[Y0:Y1, X0:X1]; np.minimum(b, np.hypot(XX[Y0:Y1, X0:X1] - x, (YY[Y0:Y1, X0:X1] - y) * 1.9) / w, out=b)
        S.append((x, y, k, A, w))
    r = noise(XX / 3, YY / 1.9, seed) - .5; m = best + r * .9 < .9; a[m] = N['g']; a[m & (best + r * 1.3 < .55) & (noise(XX / 5, YY / 2, seed + 4) > .36)] = N['n']; a[m & (YY.astype(int) % 3 == 0) & (noise(XX / 4, YY, seed + 6) > .62)] = N['l']
    if hot: h_ = m & (best + r * 1.6 < .3 * hot) & (noise(XX / 6, YY / 3, seed + 2) > .5); a[h_] = N['y']; lit[h_] = True
    C = []; at = [None, None]; far = [0, 0]
    for n, (x, y, k, A, w) in enumerate(S):
        for e, sd in enumerate((-1, 1) if both else (-1,)):
            nx, ny = math.sin(math.radians(A)) * -sd, math.cos(math.radians(A)) * sd; px, py = x + nx * w * .95, y + ny * w * .58
            if n % 3 == e:                           # the lip itself: sods folded outward, long and short
                l = (2 + w * .75) * (.35 + 1.1 * hash_(n // 3, e, seed)); m_ = round(l)
                for q in range(m_ + 1):
                    g = q / max(1, m_); X, Y = round(px + nx * q * .9 + (k - .3) * q * .5), round(py + ny * q * .5 - q * .55 * (1 - g * .4))
                    for u in range(max(1, round((2.6 + w * .12) * (1 - g)))):
                        if 0 <= X + u < W and 0 <= Y < H: a[Y, X + u] = N['n' if g < .3 else 'g' if g < .75 or u else 'l']
            if at[e] is None: at[e] = (px, py); far[e] = rnd.uniform(4, 22)
            if math.dist(at[e], (px, py)) > far[e]: z = rnd.choice((6, 7, 9, 12)) * (.6 + .5 * k) * (w1 / 9) ** .5; o_ = rnd.uniform(.1, .8) * w; at[e] = (px, py); far[e] = z + rnd.uniform(7, 34); C.append((py + ny * o_ * .5, px + nx * o_, z, math.degrees(math.atan2(ny * .7 - .6, nx)) + 90 + rnd.uniform(-60, 60), rnd.randrange(999)))
    for py, px, z, ang, sd in sorted(q for q in C if hash_(q[4], 4, seed) <= lumps): block(a, lit, px, py - z * .15, z * (.8 + sd % 5 * .15), z, ang, sd, None, 'g', 2 if z > 7 else 1)
def heap(a, lit, cx, cy, t):                         # what is left of the raised thing glows from inside: rays out of its gaps over the grass, unequal
    dx, dy = XX - cx, (YY - cy) * 1.5; d = np.hypot(dx, dy) + 1e-6; th = np.arctan2(dy, dx); ray = noise(th * 7 + 30, np.full_like(d, 3.5), 5) ** 1.5; v = 1 - d / (26 + 52 * ray); m = (v > 0) & (noise(d / 5 - t * .4, th * 5 + 20, 8) > .22); a[m & (v < .25)] = N['y']; a[m & (v >= .25)] = N['W']; lit[m] = True
