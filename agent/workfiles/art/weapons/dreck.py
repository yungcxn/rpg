# dreck.py: Dreck, the never washed knife, three sets: a Strings, b Wiped On You, c Hangs On. all filth is one wet matter a level (MAT):
# a set of px made of cord() disc() drip(), painted by wet(); gush() throws it, Clot is a drop of it, stain() leaves it flat in the ground.
# places are world px: x, y the ground line, up the height
from arms import *
import keys
MAT = {1: dict(d='k', m='w', h='u', p='w', a='u', g='w'), 2: dict(d='k', m='w', h='o', p='k', a='o', g='w'), 3: dict(d='k', m='k', h='l', p='w', a='l', g='k')}   # dark, body, wet glint (a few px), patch, accent, ground
DIRS = dict(right=(1, 0), left=(-1, 0), up=(0, -1), down=(0, 1)); BASE = dict(right=0, left=0, up=-90, down=90)
R = random.Random(4)
def lay(sc, px, y, z=0, glow=False): px and sc.put(Cell({(x, b - round(y)): v for (x, b), v in px.items()}, glow), 0, y, shadow=False, z=z)
def bez(a, b, c, n=40): return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]) for t in (i / n for i in range(n + 1))]
def sagged(A, B, sag, n=30): return [(lerp(A[0], B[0], k / n), lerp(A[1], B[1], k / n) + sag * 4 * k / n * (1 - k / n)) for k in range(n + 1)]
def disc(S, x, y, r, tall=1.0):
    q = math.ceil(r * tall) + 1; X, Y = round(x), round(y)
    if r < .8: S.add((X, Y)); return
    for a in range(-q, q + 1):
        for b in range(-q, q + 1):
            if (X + a - x) ** 2 + ((Y + b - y) / tall) ** 2 <= r * r: S.add((X + a, Y + b))
def cord(S, P, wid):                                    # a round thing along a path, wid(0..1) its half width
    n = len(P) - 1
    for i in range(n):
        (x0, y0), (x1, y1) = P[i], P[i + 1]; m = max(1, math.ceil(math.hypot(x1 - x0, y1 - y0)))
        for q in range(m): t = q / m; disc(S, lerp(x0, x1, t), lerp(y0, y1, t), wid((i + t) / n))
def drip(S, x, y, long, r, sway=0):                     # it hangs: thin where it is stretched, round and heavy at its end
    if long < 1: return
    cord(S, [(x + sway * (j / 8) ** 2, y + long * j / 8) for j in range(9)], lambda u: max(.5, r * .6 * (1 - u * 3)) if u < .8 else .7); disc(S, x + sway, y + long, r * min(1, .5 + long / 12), 1.25)
def wet(S, L, seed=0, line=True):                       # paints a set of px as filth: dark body, darker patches below, a glint on a few px of the upper edge
    M = MAT[L]; out = {}
    for x, y in S:
        up, lo = (x, y - 1) not in S, (x, y + 1) not in S or (x, y + 2) not in S
        out[x, y] = M['h'] if up and (x - 1, y - 1) not in S and soft(x, y, seed) > (.63, .74, .63)[L - 1] else ('W' if L == 3 else 's') if L > 1 and not up and (x, y - 2) not in S and noise2(x // 2, 8, seed) > .9 else M['d'] if lo else M['p'] if soft(x, y, seed + 1) > (.62, .56, .7)[L - 1] else M['m']
    return ink(out) if line else out
class Clot:                                             # one thrown drop with a tail; it lands as a flat blot
    def __init__(s, c, x, y, up, vx, vy, vu, r, L, rest=38, g=.24, leaf=None): s.x, s.y, s.up, s.vx, s.vy, s.vu, s.r, s.L, s.g, s.rest, s.c, s.seed, s.down = x, y, up, vx, vy, vu, r, L, g, rest, c, R.randrange(99), False; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.down: return
        s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g
        if s.up <= 0: s.down = True; s.rest and mark(s.c, s.x, s.y, s.r * 1.6, s.L, 0 if s.vx >= 0 else 180, s.rest); return
        S = set(); v = math.hypot(s.vx, s.vu) or 1; l = min(6, v * 1.7); disc(S, s.x, s.y - s.up, s.r); cord(S, [(s.x, s.y - s.up), (s.x - s.vx / v * l, s.y - s.up + s.vu / v * l)], lambda u: max(.5, s.r * .8 * (1 - u))); lay(sc, wet(S, s.L, s.seed), s.y, 1)
FLAT = .42                                              # a circle on the ground is this high for the camera
def stain(c, E, L, life=52, n=1, fn=None):              # filth flat on the ground: lobes E (x, y, r, k when they come 0..1) melt into one wet skin, its rim alone has thickness; dries from the rim in
    t0 = c.t; seed = R.randrange(99); M = MAT[L]; seen = {}; x0, x1 = min(e[0] - e[2] * 1.6 for e in E), max(e[0] + e[2] * 1.6 for e in E); y0, y1 = min(e[1] - e[2] for e in E), max(e[1] + e[2] for e in E); F = {}
    for x in range(math.floor(x0), math.ceil(x1) + 1):
        for y in range(math.floor(y0), math.ceil(y1) + 1): F[x, y] = [(r * r / max(.3, (x - a) ** 2 + ((y - b) / FLAT) ** 2), k) for a, b, r, k in E if abs(x - a) < r * 3]
    def d(sc, t):
        k = t - t0
        if k > life: return
        g = min(1, (k + 1) / n); old = round(max(0, (k - life + 18) / 18) * 6); key = g, old
        if key not in seen:
            S = {p for p, f in F.items() if (v := sum(w for w, q in f if q <= g)) > 1.0 + old * .14 and (not old or soft(*p, seed + 3) > old * .13)}; px = {}
            for x, y in S:
                rim = (x, y + 1) not in S; top = (x, y - 1) not in S
                px[x, y] = M['h'] if rim and soft(x, 3, seed) > .72 and not old else ('w' if L == 3 else 'u') if rim else M['d'] if top else ('n' if L == 3 else 'u') if soft(x * .5, y * 1.6, seed + 1) > .7 else M['m']
                if L < 3 and top and not rim: px[x, y] = 'w'
            for x, y in S: px.setdefault((x, y + 1), 'g' if c.place != 'sand' and c.place != 'beach' else 'u')
            seen.clear(); seen[key] = Cell(px)
        sc.flat(seen[key], 0, 0)
    c.each.append(d)
def mark(c, x, y, r, L, way=0, life=42, wide=1.0):      # one blot: two or three lobes, a drop beside a big one
    f = -1 if 90 < way % 360 < 270 else 1; E = [(x, y, r, 0)]
    if r > 1.8: E += [(x + f * r * R.uniform(.7, 1.2) * wide, y + R.uniform(-.3, .3) * r, r * R.uniform(.5, .7), 0), (x - f * r * R.uniform(.5, .9) * wide, y + R.uniform(-.3, .3) * r, r * R.uniform(.35, .6), 0)]
    if r > 4: E += [(x + f * r * R.uniform(1.9, 2.5), y + R.uniform(-.5, .5) * r, r * .3, 0)]
    stain(c, E, L, life, 3)
def band(c, x0, x1, y, L, w, life=56, n=5, bub=(), y1=None):   # a long flat smear on the ground: broad and wet, waisted, its end breaks into drops; bub: radii of the blisters that rise in it
    y1 = y if y1 is None else y1; l = math.hypot(x1 - x0, y1 - y); m = max(4, round(l / (w * .8))); E = []
    for i in range(m + 1): u = i / m; E.append((lerp(x0, x1, u * .82), lerp(y, y1, u * .82) + R.uniform(-.28, .28) * w, w * R.uniform(.62, 1.0) * (1 - .45 * u), u))
    for u, r in ((.9, .5), (.96, .36), (1.03, .3)): E.append((lerp(x0, x1, u), lerp(y, y1, u) + R.uniform(-.4, .4) * w, w * r, .9))
    stain(c, E, L, life, n)
    for i, r in enumerate(bub): u = .1 + .7 * i / max(1, len(bub) - 1); blister(c, lerp(x0, x1, u), lerp(y, y1, u) + (i % 3 - 1) * 1.8, L, r, n + 2 + (i * 5) % 12, 13 + int(r))
def fling(c, x, y, up, n, L, way=0, wide=60, power=2.4, lift=2.2, r=2.0, rest=38):    # way 0 right, 180 left; the first pieces are the big ones
    for i in range(n): a = math.radians(way + (i / max(1, n - 1) - .5) * wide + R.uniform(-8, 8)); p = power * R.uniform(.45, 1.1); Clot(c, x, y + R.uniform(-1, 2), max(1, up), math.cos(a) * p, math.sin(a) * p * .4, lift * R.uniform(.55, 1.2), max(.9, r * (1.15 - .6 * i / n) * R.uniform(.85, 1.1)), L, rest)
def gush(c, x, y, up, L, way=-60, size=1.0, z=3, rest=38, side=0):   # out of the wound: a whip of heavy lobes on one thread, it bends down, tears between the lobes, every lobe falls for itself
    t0 = c.t; m = (3, 4, 5)[L - 1] + (size > 1.2); G = .32; N = []; seed = R.randrange(99)
    for q in range(2 if size > 1.1 else 1):
        a0 = way + (q * 46 - (14 if size > 1.1 else 0)) * (1 if math.cos(math.radians(way)) >= 0 else -1); N.append([])
        for i in range(m): a = math.radians(a0 + (i - m / 2) * 15 * (1 if math.cos(math.radians(way)) >= 0 else -1) + R.uniform(-7, 7)); p = (2.5 + .35 * L) * size ** .5 * (1 - i * .15) * (.8 if q else 1); N[-1].append([math.cos(a) * p, -math.sin(a) * p, (1.3, 1.7, 2.1)[L - 1] * size ** .4 * R.choice((.55, .8, 1.1, 1.35)) * (1.15 - .1 * i), False])
    def d(sc, t):
        k = t - t0 + 1
        if k > 26: return
        S = set()
        for chain in N:
            last = None
            for i, n in enumerate(chain):
                if n[3]: last = None; continue
                X, U = x + n[0] * k, up + n[1] * k - .5 * G * k * k
                if U <= 0:
                    n[3] = True; last = None; t == c.t and (i % 2 == 0 or size > 1.2) and mark(c, X, y + 1 + side * k, n[2] * 1.7, L, 0 if n[0] >= 0 else 180, rest); continue
                p = X, y - U + side * k; vu = n[1] - G * k; v = math.hypot(n[0], vu) or 1; disc(S, *p, n[2], 1.1); cord(S, [p, (p[0] - n[0] / v * (n[2] * 2 + 2), p[1] + vu / v * (n[2] * 2 + 2))], lambda u: max(.5, n[2] * .85 * (1 - u)))
                if last: g = math.hypot(p[0] - last[0], p[1] - last[1]); g < 10 and cord(S, [last, ((p[0] + last[0]) / 2, (p[1] + last[1]) / 2 + 1), p], lambda u: n[2] * (.8 - g / 10 * .75 * math.sin(u * math.pi) ** .6))
                last = p
            if last and k < 5: cord(S, [last, (x, y - up)], lambda u: max(.6, chain[-1][2] * (.9 - k * .14)))
        S and lay(sc, wet(S, L, seed), y, z)
    c.each.append(d)
def spurt(c, x, y, up, L, way=0, size=1.0, n=None, z=3): gush(c, x, y, up, L, way, size, z, 30)
def tongue(h, n=3, long=None):                          # the stab's own smear: no arc, a short blade of light and filth from the hand to the point, always before him; it runs out into the wound
    t0 = h.c.t; L = h.L; R_ = h.weapon.reach + 4; W = (2.6, 3.4, 4.2)[L - 1]; T = (('W', 'y', 'u'), ('W', 'o', 'w'), ('W', 'l', 'k'))[L - 1]
    def d(sc, t):
        k = t - t0
        if k >= n or not h.held: return
        a0 = (0, .3, .62)[min(2, k)] * R_; hx, hy = h.hand(); a = h.turned(h.ang)
        def f(u, v):
            if not a0 <= u <= R_: return None
            q = (u - a0) / (R_ - a0); w = W * (1 - k * .2) * (q / .55 if q < .55 else (1 - q) / .45) ** .7; e = v / max(.5, w)
            return None if abs(e) > 1 else T[0] if abs(e) < .34 else T[1] if e < 0 else T[2]
        lay(sc, ink({(x + round(h.x), y + round(h.y - h.lift)): v for (x, y), v in shape(f, a, (R_ + 1, 6), (hx, hy)).items()}), h.y, .4 if h.dir == 'up' else 1.4)
    h.c.each.append(d)
def ribbon(P, wid, L, seed=0, torn=.4, brush=0, gone=0, tones=None):   # P: screen points; wid(k) half width; brush: how much it is hairs of a brush; gone 0..1 it falls to holes
    M = MAT[L]; out = {}; n = len(P); s = 0; d, m, h = tones or (M['d'], M['m'], M['h'])
    for i in range(n - 1):
        (x0, y0), (x1, y1) = P[i], P[i + 1]; l = math.hypot(x1 - x0, y1 - y0) or 1e-6; nx, ny = -(y1 - y0) / l, (x1 - x0) / l; nx, ny = (nx, ny) if ny > 0 or (ny == 0 and nx > 0) else (-nx, -ny)
        for q in range(max(1, math.ceil(l * 1.5))):
            t = q / max(1, math.ceil(l * 1.5)); k = (i + t) / (n - 1); w = wid(k); x, y = lerp(x0, x1, t), lerp(y0, y1, t); s += l / max(1, math.ceil(l * 1.5))
            if w <= 0: continue
            e0, e1 = w * (1 - torn * soft(int(s), 3, seed)), w * (1 - torn * soft(int(s) + 50, 9, seed))
            for j in range(-round(e0 * 2), round(e1 * 2) + 1):
                v = j / 2; c = v / max(.7, w); hair = noise2(round(v * 1.2) + 40, 7, seed)
                if brush and w > 1.2 and hair < brush * (.35 + k * .9): continue
                if gone and soft(int(s), int(v * 2) + 30, seed + 5) < gone: continue
                a = round(x + nx * v), round(y + ny * v); tone = h if j <= -round(e0 * 2) + (1 if w < 2.4 else 2) and soft(int(s), 1, seed + 2) > .3 else m if c < .2 + .5 * (hair - .5) else d
                if out.get(a) in (None, d) or tone == h: out[a] = tone
    return out
def blister(c, x, y, L, r, wait=0, life=16):            # a bubble in the filth: swells, thins, bursts and leaves its rim
    t0 = c.t + wait; done = []; M = MAT[L]
    def d(sc, t):
        k = t - t0
        if k < 0 or k > life + 5: return
        px = {}
        if k <= life:
            q = r * (min(1, k / life * 1.25) ** .7 + (.12 if k > life - 3 else 0)); hi = q * 1.05
            for a in range(-math.ceil(q), math.ceil(q) + 1):
                for b in range(-math.ceil(hi), 2):
                    e = math.hypot(a / max(.1, q), (b if b < 0 else b * 2) / max(.1, hi))
                    if e <= 1: g = a * .5 + b * .8; px[a, b] = 'l' if e > .8 and g < -q * .5 else 'n' if e > .5 and g < -q * .3 else 'W' if L > 1 and q > 3 and -q * .6 < a < -q * .25 and -hi * .7 < b < -hi * .4 else M['m'] if g < q * .1 else M['d']
        else:
            if not done: done.append(1); fling(c, x, y, r, 2 + (r > 5), L, -90, 200, 1.1, 2.2, 1.5, 24)
            for i in range(5): a = (i - 2) * r * .5; h = (r * .7, r * .6, r * .45, r * .3, 1)[k - life - 1] * (1 - abs(i - 2) * .14); px.update({(round(a * (1 + (k - life) * .12)), -j): M['h'] if j > h - 2 else M['m'] for j in range(round(h))})
        lay(sc, ink({(a + round(x), b + round(y)): v for (a, b), v in px.items()}), y, .1)
    c.each.append(d)
class Knife:
    """dirt 0..1 how much filth is on the blade, shine frames left of a freshly wiped edge, sunk: in the foe to the grip, spool 0..1 strings wound on it,
    flat: its broad side is shown, drop: px of the one long drip that hangs from its point while he loads"""
    def __init__(s, l): s.l, s.reach, s.dirt, s.shine, s.sunk, s.spool, s.t, s.roll, s.flat, s.drop = l, (13, 16, 20)[l - 1], .5, 0, False, 0, 0, 0, False, 0
    def live(s, h):
        s.t += 1; s.shine -= 1
        if h.held and not s.sunk and not s.drop and s.dirt > .2 and s.t % (26, 17, 13)[s.l - 1] == 0: x, y, up = h.tip(s.reach - 3); Clot(h.c, x, y, max(1, up - 2), 0, 0, 0, (1.0, 1.2, 1.5)[s.l - 1], s.l, 34, .2)
    def blade(s, u, v):
        l, R_ = s.l, s.reach; k = u / R_; v = v * (1 if abs(math.cos(s.roll)) > .5 else 1.9) * (.66 if s.flat and u > 1 else 1)
        if s.sunk:                                      # the grip alone, long and bright, the ring at its end; turned it shows its edge
            w = 1.7 * max(.45, abs(math.cos(s.roll)))
            return None if not -2.5 <= u < 10 else ('n' if abs(v) < 1.6 + w else None) if u >= 8 else ('W' if abs(v) <= 1.7 else None) if u < -.5 else ('u', 'w', 'g')[l - 1] if int(u + 9) % 3 == 0 and abs(v) <= w else ('W', 's', 'W')[l - 1] if abs(v) <= w else None
        if -5 <= u < 0: return ('W' if l == 1 and u < -4 else 'w' if int(u - 9) % 2 else ('u', 'u', 'g')[l - 1]) if abs(v) <= 1.1 else None
        if 0 <= u < 1.5: return ('n', 'w', 'n')[l - 1] if abs(v) < (2, 2.6, 3)[l - 1] else None
        if u < 0 or u > R_: return None
        else: top, bot = -2.7 + (.7 if 5 < u < 7 else 0), 2.9 + (1.3 if int(u) % 4 in (1, 2) else -.5)
        if l == 3 and u > R_ - 5 and (v > 1.6 and u > R_ - 1.4 or -1.1 < v < .5 and u > R_ - 3.6 or v < -1.4 and u > R_ - 2.2): return None                        # snapped: three teeth
        if not top <= v <= bot: return None
        if l == 2 and abs(v + .2) < .7 and (3.4 < u < 5.4 or 6.6 < u < 7.7): return 'k'
        if s.shine > 0: return 'W' if v > bot - 1.5 or u % 9 < 2 else ('y', 's' if v > 0 else 'y', 'y')[l - 1]
        if s.spool and 2 < u < R_ - 1 and abs(v) < 5: return MAT[l]['h'] if int(u + v * .6 + s.t * .5) % 5 == 0 else MAT[l]['m'] if int(u + v * .6 + s.t * .5) % 5 < 3 else MAT[l]['p']
        if l == 2 and (v > bot - 1.1 and int(u) % 5 or v < top + 1): return 's' if v > 0 else 'y'
        if k > 1.02 - s.dirt * .8 + (soft(int(u), int(v * 2) + 9, 3) - .5) * .5 and s.dirt: return MAT[l]['h'] if v < top + .9 and soft(int(u), 4, 8) > .66 else (MAT[l]['m'] if l != 2 or soft(int(u), int(v), 6) > .5 else 'k') if v < bot - 1.4 else MAT[l]['p']
        return (('W' if v > bot - 1.1 else 'y' if v > -.3 else 'b'), ('s' if v > bot - 1 else 'u' if v > .2 else 'w'), ('l' if v > bot - 1 and soft(int(u), 2, 5) > .3 else 'y' if v > bot - 1.9 else 'n'))[l - 1]
    def draw(s, h, at, ang):
        w = 1 + s.spool * .9; q = shape(lambda u, v: s.blade(u, v / (w if u > 2 else 1)), ang, (s.reach + 1, 7), at); a = math.radians(ang); M = MAT[s.l]; S = set()
        if s.drop: drip(S, at[0] + math.cos(a) * (s.reach - 1), at[1] + math.sin(a) * (s.reach - 1), s.drop, (1.3, 1.7, 2.2)[s.l - 1], math.sin(s.t * .22) * 1.2)
        elif not s.sunk and s.dirt > .15 and h.held:    # it hangs off the edge
            for i, (u, n) in enumerate((((.7, 3),), ((.5, 3), (.85, 5)), ((.35, 4), (.62, 8), (.88, 5)))[s.l - 1]): drip(S, at[0] + math.cos(a) * s.reach * u, at[1] + math.sin(a) * s.reach * u + 1, n * min(1, s.dirt * 1.3) * (.7 + .3 * math.sin(s.t * .17 + i * 2)), (.8, 1, 1.4)[s.l - 1])
        if s.l == 3 and s.dirt and not s.sunk and not s.flat:                            # a blister on the blade that swells and goes flat
            r = (s.t % 34) / 34 * 2.7; x, y = at[0] + math.cos(a) * 9 + math.sin(a) * 2, at[1] + math.sin(a) * 9 - abs(math.cos(a)) * 2; q.update({(round(x) + i, round(y) + j): 'l' if i + j < -1 else 'k' for i in range(-3, 4) for j in range(-3, 4) if r > 1 and math.hypot(i, j) < r})
        q = ink(q); [q.setdefault(p, v) for p, v in wet(S, s.l, 3, False).items()]
        if (h.act in ('move', 'run', 'walk', 'idle') or s.sunk or s.drop) and h.dir in ('left', 'right'):      # a frame that shows no arm of its own: sleeve and fist
            for i in range(9): x, y = round(lerp(2 * h.f, at[0], i / 8)), round(lerp(-10, at[1], i / 8)); q[x, y] = 'u'; q.setdefault((x, y + 1), 'k'); q[x, y - 1] = 'k' if q.get((x, y - 1)) in (None, 'k') else q[x, y - 1]
        n = 2 if s.drop else 1; b = (-math.cos(a) * 3, -math.sin(a) * 3) if n > 1 else (0, 0)       # both fists on it
        for m in range(n): q.update({(round(at[0] + b[0] * m) + i, round(at[1] + b[1] * m) + j): 'o' if i + j < 1 else 'u' for i in (0, 1) for j in (0, 1)})
        return q
def flies(c, who, n=5, life=9999, up=14):               # level 3 brings its own: they circle the filth, scatter when he strikes and come back
    t0 = c.t; S = [(R.random() * 6, R.uniform(.09, .16), R.uniform(6, 12), R.randrange(9)) for _ in range(n)]; P = [[None, None] for _ in S]
    def d(sc, t):
        if t - t0 > life: return
        g = who(); 
        if not g: return
        for (a, v, r, q), p in zip(S, P):
            x, y = g[0] + math.cos(a + t * v) * r + math.sin(t * .37 + q) * 3, g[1] - g[2] - 3 + math.sin(a * 2 + t * v * 1.7) * r * .5; p[0] = x if p[0] is None else p[0] + max(-3.2, min(3.2, x - p[0])); p[1] = y if p[1] is None else p[1] + max(-3.2, min(3.2, y - p[1])); w = (t + q) % 2
            lay(sc, {(round(p[0]), round(p[1])): 'k', (round(p[0]) + 1, round(p[1])): 'k', (round(p[0]) - w, round(p[1]) - 1): 'W', (round(p[0]) + 1 + w, round(p[1]) - 1): 'y'}, g[1], 7)
    c.each.append(d)
class Him2(Hero):                                       # him with Dreck in hand: a stab that finds its foe, a step back that keeps the blade on him
    def __init__(s, c, x, y, l, dir='right'): super().__init__(c, x, y, l, dir); s.weapon = Knife(l); s.L = l; s.ang += BASE[dir]; l == 3 and flies(c, lambda: (*s.tip(10),) if s.held else None, 4)
    def along(s, q): dx, dy = DIRS[s.dir]; return dict(go=q * abs(dx), side=q * dy)       # px ahead, for a Beat
    def gap(s, foe, deep=0): return max(-5, min(17, abs(foe.x - s.x) - 7 - s.weapon.reach + deep)) if s.dir in ('left', 'right') else max(-5, min(10, abs(foe.y - s.y) - (20 if s.dir == 'up' else 15)))
    def near_(s, foe, far):                             # a few running steps if it is too far for one blow
        d = abs(foe.x - s.x) - far
        if d > 3: yield from s.step(d * s.f, max(2, round(d / 4.5)), 20, run=True)
    def stab(s, foe, clip, ang, wind=(4, None), out=2, hold=3, back=4, up=9, power=1.0, vx=.5, on=None, turn=0):
        b = BASE[s.dir]; ang += b; back0 = ang - 25 if wind[1] is None else wind[1] * (1 if not b else .6) + b; d = DIRS[s.dir]
        if foe and not b: yield from s.near_(foe, 7 + s.weapon.reach + 17)
        yield from s.play(Beat(clip, 0, wind[0], ang=back0, how='both', **s.along(-2))); go = s.gap(foe) + 2 if foe else 9
        yield from s.play(Beat(clip, 1, 1, ang=lerp(back0, ang, .8), **s.along(go * .5))); tongue(s)
        if foe:
            foe.hit(vx * d[0], vx * d[1], 0, 16, scrap=False); spurt(s.c, foe.x - foe.w * .35 * d[0], foe.y + d[1], up, s.L, -90 - (38 * s.f if not b else 30), .7 * power) if not (on and deep(foe)) else None; s.weapon.dirt = min(1, s.weapon.dirt + .34); s.c.jolt = max(s.c.jolt, 1); on and on(foe)
        yield from s.play(Beat(clip, 1, 1, ang=ang, **s.along(go * .5))); yield from s.play(Beat(clip, 1, hold, ang=ang + turn)); yield from s.play(Beat(clip, 3, back, ang=ang + 14, **s.along(-3)))
    def step(s, dx, n, ang=8, how='line', fn=None, run=False, at=(9, -9)):   # keeps the knife out and his face to the foe
        for k in range(n):
            s.act, s.held, s.own, s.shift = 'run' if run else 'move', True, at, (0, 0); m = EASE[how]((k + 1) / n) - EASE[how](k / n); s.x += dx * m; s.i = (k // 3 if dx * s.f > 0 else -k // 3) % 6; s.ang = lerp(s.ang, ang, .3); fn and fn(k); yield
        s.own = None
    def drag_(s, n, clip='swing', i=3, ang=8): yield from s.play(Beat(clip, i, n, ang=ang))
def comes(f, h, r=22, speed=.8): f.way = lambda: (h.x + (r if f.x > h.x else -r), h.y) if abs(f.x - h.x) > r + 1 or abs(f.y - h.y) > 3 else None; f.speed = speed
def gone(foe, power=1.4, way=0):                        # it breaks and is off the ground in a second
    if foe.hidden: return
    foe.stunned = 0; foe.way = None; shatter(foe.c, foe, 9, power, None, 1.9, 14, 3, way); foe.c.puff(foe.x, foe.y, foe.high, 7, 'yybn', 20)
# a: strings. every stab leaves one from the wound to the knife; the rip tears all at once
class Strand:
    def __init__(s, h, foe, up, wide=1.0, rest=24, dx=None): s.h, s.foe, s.up, s.wide, s.rest, s.dx, s.t, s.seed, s.also = h, foe, up, wide, rest, (-foe.w * .3 * (1 if foe.x > h.x else -1) if h.dir in ('left', 'right') else 0) if dx is None else dx, 0, R.randrange(99), None; s.side = (0, -1, 1)[len(h.strands) % 3] if h.dir in ('up', 'down') else 0; h.strands.append(s); s.slot = 2 - (up > 6) - (up > 9)
    def at(s): return s.foe.x + s.dx + s.side * 6, s.foe.y, s.up + s.foe.lift
    def path(s):
        a = s.at(); b = s.h.tip(s.h.weapon.reach * (.95 - .27 * s.slot)); A, B = (a[0], a[1] - a[2]), (b[0], b[1] - b[2]); d = math.hypot(B[0] - A[0], B[1] - A[1]); sag = min(max(0, s.rest - d) * .55 + 1.5, max(1, max(s.foe.y, s.h.y) + 1 - max(A[1], B[1]))); s.tight = d / s.rest; bow = s.side * min(9, 3 + max(0, s.rest - d) * .5)
        P = [(x + bow * 4 * i / 24 * (1 - i / 24), y) for i, (x, y) in enumerate(sagged(A, B, sag, 24))]
        if s.tight > .95: P = [(x, y + math.sin(i * 1.3 + s.t * 2.2) * .5) for i, (x, y) in enumerate(P)]
        return P
    def draw(s, sc):
        L = s.h.L; M = MAT[L]; s.t += 1; P = s.path(); w = s.wide; tight = s.tight > .82; S = set()
        if w > 1.5: cord(S, P, lambda k: w * (.8 + .22 * math.sin(k * 22 + s.t * .3)))
        else: cord(S, P, lambda k: .5 if .2 < k < .8 or L == 1 else 1.0)
        for i in range(3 if w < 1.5 else 4):                 # beads that slide to the lowest point and hang there
            k = (.12 + .38 * min(1, ((s.t + i * 9) % 30) / 22)) if i % 2 else 1 - (.1 + .4 * min(1, ((s.t + i * 11) % 34) / 24)); x, y = P[round(k * 24)]; r = (1.1, 1.3, 1.6)[L - 1] * (w ** .4); disc(S, x, y, r, 1.2); L > 1 and i == 1 and y < s.foe.y - 9 and drip(S, x, y, 3 + 3 * math.sin(s.t * .2), .9)
        px = wet(S, L, s.seed)
        if tight:
            for i in range(24):
                if abs((i / 8 - s.t * .11) % 1 - .5) < .09: px[round(P[i][0]), round(P[i][1])] = 'W'
        lay(sc, px, s.foe.y, .65 if s.h.dir != 'down' else 2)
        if L > 1 and s.t % 13 == 6: x, y = max(P, key=lambda p: p[1]); Clot(s.h.c, x, s.foe.y, max(1, s.foe.y - y), 0, 0, 0, 1.2, L, 40)
def strings(c, h):
    h.strands = []
    def d(sc, t): [s.draw(sc) for s in list(h.strands)]
    c.each.append(d)
def part(c, h, s):                                      # one string gives: both halves curl back into their ends
    P = s.path(); L = h.L; h.strands.remove(s); t0 = c.t; foe = s.foe
    def d(sc, t):
        k = t - t0
        if k > 6: return
        S = set()
        for Q in (P[:12], P[:11:-1]): n = max(2, round(12 * (1 - k / 7))); cord(S, [(x + math.sin(i * .9 + k) * i / 12 * k * .7, y + (i / 12) ** 2 * (k * 2.2 - 4)) for i, (x, y) in enumerate(Q[:n])], lambda u: .5 + u * u * 1.3)
        lay(sc, wet(S, L, 3), foe.y, .66)
    c.each.append(d); Clot(c, P[12][0], foe.y, foe.y - P[12][1], 0, 0, .8, 1.5, L, 34)
def web(c, h, foes, L, size=1.0):                       # the rip: what was in there hangs between the knife and the foe, ropes with a skin between them; its belly sags, it tears in the middle and falls
    t0 = c.t; n = (2, 3, 4)[L - 1]; hold = (6, 7, 9)[L - 1]; W = (1.1, 1.5, 1.9)[L - 1] * size ** .5; seed = R.randrange(99); m = (3, 5, 7)[L - 1]; T = [((i + .5) / m + R.uniform(-.04, .04), R.uniform(.55, 1.1)) for i in range(m)]; last = []; side = h.dir in ('left', 'right')
    def d(sc, t):
        k = t - t0
        if k > hold + 6: return
        if k <= hold: a = h.tip(h.weapon.reach * .8); last[:] = [((a[0], a[1] - a[2]), h.y, [((q := foes[i % len(foes)]).x + (0 if side else (i - 1.4) * 9), q.y - q.lift - q.high - 7 * size * EASE['out'](min(1, k / 2)) + i * 2.5) for i in range(n)], [foes[i % len(foes)].y for i in range(n)])]
        A, ya, B, yb = last[0]; S = set(); fall = max(0, k - hold); g = min(1, k / (hold - 1)) ** .8; lines = []
        for i in range(n):
            low = min((ya + yb[i]) / 2 - 1 - (A[1] + B[i][1]) / 2, (5 + 11 * i) * size ** .5 * (1.3 if L == 3 else 1)); P = sagged(A, B[i], (low if low > 0 else 2) * (.12 + .88 * g), 40)
            if not side: P = [(x + (-11, 2, 9, 0)[i] * (.3 + .7 * g) * 4 * u / 40 * (1 - u / 40), y + 3 * g * math.sin(u / 40 * math.pi)) for u, (x, y) in enumerate(P)]
            if fall: P = [(x + (A[0] - x if u < 20 else B[i][0] - x) * min(.8, fall * .1), y + (1 - abs(u - 20) / 20) ** .8 * fall * fall * 1.1) for u, (x, y) in enumerate(P)]; P = [(x, min(y, max(ya, yb[i]) + 1)) for x, y in P]
            lines.append(P); wd = lambda u, i=i: W * (1 if side else .8) * (.5 + 1.0 * abs(2 * u - 1) ** 3 + .75 * max(0, math.sin(u * 19 + seed + i * 2)) ** 3) * (.6 + .4 * g) * (1 if i in (0, n - 1) else .6) * (1 - fall * .12)
            if fall: cord(S, P[:max(2, 19 - fall * 2)], lambda u: wd(u / 2)); cord(S, P[21 + fall * 2:], lambda u: wd(.5 + u / 2)) if 21 + fall * 2 < 39 else None
            else: cord(S, P, wd)
        if L > 1 and side:                              # the skin: whole near the two ends, torn open in the middle, the hole grows
            for i in range(n - 1):
                hole = (.35 + .55 * g + .12 * fall + .3 * (L == 2)) * (1.05 - .1 * i)
                for u in range(41):
                    e = abs(u / 20 - 1); (xa, y0), (xb, y1) = lines[i][u], lines[i + 1][u]; q = max(0, (hole - e) / hole) if hole > 0 else 0; r = 1 - q ** .5
                    if e > hole or r > .05:
                        y0, y1 = min(y0, y1), max(y0, y1)
                        for y in range(round(y0), round(y1) + 1): z = (y - y0) / max(1, y1 - y0); (e > hole or z < r * .45 or z > 1 - r * .45) and S.update({(round(xa), y), (round(xa) + 1, y)})
        if L > 1:
            for i in range(n - 1):
                for u in ((.3, .52, .74) if i % 2 else (.4, .63))[:L] if fall < 2 else (): p, q = lines[i][round(u * 40)], lines[i + 1][round(u * 40) + 2]; cord(S, [p, ((p[0] + q[0]) / 2 + 1.5, (p[1] + q[1]) / 2), q], lambda v: .5 + 1.1 * abs(2 * v - 1) ** 3)
        if not fall:
            for u, l in T:
                x, y = lines[-1][round(u * 40)]; gy = lerp(ya, yb[-1], u); drip(S, x, y, min(gy + 1 - y, l * (9 + 4 * L) * min(1, max(0, k - 2) / 5)), W * 1.1 * l)
        lay(sc, wet(S, L, seed), h.y if side else max(h.y, *yb), .3 if side else .9)
        if k == hold and t == c.t and not getattr(d, 'done', 0):
            d.done = 1
            for u, l in T: x, y = lines[-1][round(u * 40)]; gy = lerp(ya, yb[-1], u); Clot(c, x, gy, max(1, gy - y), 0, 0, R.uniform(-.2, .5), W * R.uniform(.7, 1), L, 56)
    c.each.append(d)
def rip(c, h, size=1.0, clip='back', pull=1.5, up=1.8, stop=2):
    L = h.L; foes = list(dict.fromkeys([s.foe for s in h.strands] + [s.also for s in h.strands if s.also])); f = h.f; b = BASE[h.dir]; dx, dy = DIRS[h.dir]
    yield from h.play(Beat(clip, 0, 4, ang=16 + b, how='both', **h.along(1))); [setattr(s, 'rest', 1) for s in h.strands]; h.tremble = 1; yield from h.play(Beat(clip, 0, 2, ang=22 + b, **h.along(1))); h.tremble = 0
    if not foes: yield from h.play(Beat(clip, 1, 2, ang=-70 + b, how='snap', smear=True), Beat(clip, 2, 8, ang=-112 + b)); return
    h.strands.clear(); web(c, h, foes, L, size)
    for q in foes: q.hit(-pull * dx, -pull * dy, up, 26, scrap=False, cut=(-30, 24, -58)[L - 1], size=.7 + .2 * L); gush(c, q.x + 3 * f, q.y, q.high * .8, L, (-60 if f > 0 else -120) if not b else b, .8, z=4)
    c.jolt = max(c.jolt, L + 1); c.stop = max(c.stop, stop if L > 1 else 1); h.weapon.dirt = 1; h.weapon.spool = 0
    end = (-50, -78) if not b else (b - 60 * -dy, b - 80 * -dy) if dy > 0 else (-30, -14)
    yield from h.play(Beat(clip, 1, 2, ang=end[0], how='snap', **(h.along(-4) if not b else dict(go=9, side=-dy * 4))), Beat(clip, 2, 8, ang=end[1], how='out', **h.along(-2)), Beat('swing', 3, 6, ang=20 + b, how='both')); h.weapon.dirt = .55
def slick(c, foe, L, r=8): mark(c, foe.x, foe.y + 1, r, L, 0, 90)
def a_light(level):
    c = Field2(ground=('lawn', 'grass', 'wheat')[level - 1]); X = (92, 92, 66)[level - 1]; h = Him2(c, X, 60, level); strings(c, h); a = Mob(c, X + 44, 60, ('crab', 'imp', 'skeleton')[level - 1]); b = Mob(c, 158, 66, 'crab') if level == 3 else Mob(c, 2, 62, ('imp', 'crab')[level - 1], 'right'); away = (28, 34, 44)[level - 1]
    def put(up): return lambda foe: Strand(h, foe, up, 1.0, 22 + away * .8 + (12 - up) * 1.1)
    def go():
        keys.say('EVERY STAB LEAVES A STRING'); yield from h.stand(7); keys.tap('light'); h.ang = -10; yield from h.stab(a, 'shiv', 4, wind=(5, 24), up=8, on=put(8)); keys.tap('light')
        yield from h.stab(a, 'shiv_low', 20, wind=(5, 62), up=4, on=put(4), vx=.2); keys.tap('light'); yield from h.stab(a, 'shiv_rise', -26, wind=(6, 58), up=a.high + 3, on=put(a.high + 3), hold=4, vx=.2)
        level == 2 and slick(c, a, 2); keys.say(('HE STEPS OFF, THEY STRETCH', 'THEY DRIP, IT LIES SLICK UNDER THE FOE', 'WHO TOUCHES A STRING HANGS ON IT TOO')[level - 1]); keys.stick(-1)
        if level == 3: b.way = lambda: (a.x - 14, 64) if not h.strands or not h.strands[0].also else None; b.speed = 2.6
        def pull(k):
            a.lean = -.12 * h.f * min(1, k / 12)
            if level == 1 and k == 19: part(c, h, h.strands[0])
            if level == 3 and h.strands and not h.strands[0].also and b.x < a.x + 2: b.way = None; b.stunned = 80; b.shake = 1; [setattr(s, 'also', b) for s in h.strands]; Strand(h, b, 7, 1.3, 60); gush(c, b.x, b.y, 8, 3, 180, .7)
        yield from h.step(-away, (20, 23, 28)[level - 1], -48, 'both', pull); keys.stick(); yield from h.drag_(6, ang=-44); a.lean = 0; b.shake = 0; keys.tap('light'); keys.say('ONE RIP TAKES THEM ALL OUT'); yield from rip(c, h, 1.0 + .1 * level, pull=(1.0, 2.2, 1.6)[level - 1]); yield from h.away(1)
        t = b if level < 3 else a; t.shake = 0
        if level < 3: gone(a, 1.2, .8); b.speed = 1.9; b.way = lambda: (max(46, h.x - 26), h.y); yield from h.stand(2); yield from h.stand(7, 'left'); yield from until(lambda: abs(b.x - h.x) < 44 and b.x > 38, 30, h)
        else: yield from h.stand(6); comes(a, h, 28, 1.6); comes(b, h, 46, 1.4); yield from until(lambda: abs(a.x - h.x) < 42, 20, h)
        keys.press('light', 2); keys.say('HELD: MANY THIN ONES SPIN INTO ONE ROPE'); h.weapon.dirt = .5
        for i in range(5):
            yield from h.stab(t, ('shiv', 'shiv_low')[i % 2], (2, 16, -8)[i % 3], wind=(2, 26), out=1, hold=1, back=1, up=(8, 5, 10)[i % 3], power=.5, vx=.1, on=lambda foe, i=i: Strand(h, foe, (8, 5, 10)[i % 3], .8, 44)); i in (1, 4) and keys.stage((i + 2) // 3 + (i == 1) * 0)
        h.strands[:] = h.strands[:1]; s = h.strands[0]; s.wide = 1.4 + .3 * level; s.up = 8; s.rest = 40; yield from h.step(-18 * h.f, 9, 2, 'out', lambda k: setattr(t, 'lean', -.02 * k * h.f)); t.lean = 0; keys.let('light'); yield from rip(c, h, 1.05 + .12 * level, 'back', pull=-.6, up=2.6)
        t.way = None; b.way = a.way = None; yield from h.away(1); yield from h.stand(17)
    return c.film(go(), n=(208, 210, 210)[level - 1])
def until(fn, most, h):
    for _ in range(most):
        if fn(): return
        h.act = 'idle'; yield
def arms(level):                                        # carried: does he like it in the hand between blows
    c = Field2(ground=('lawn', 'heath', 'sand')[level - 1]); h = Him2(c, 34, 62, level); h.weapon.dirt = (.55, .8, 1)[level - 1]; at = (6, -8)
    def loose(k, v):
        if level == 1 and k % 9 == 0: x, y, up = h.tip(9); Clot(c, x, y, up, -.2 * v, 0, .3, 1.3, 1, 26)
        if level == 2 and k % 11 == 0: x, y, up = h.tip(12); Clot(c, x, y, up, -.3 * v, 0, .5, 1.5, 2, 26, leaf=k % 2 == 0)
        if level == 3 and k % 8 == 0: x, y, up = h.tip(14); Clot(c, x, y, up, -.2 * v, 0, .2, 1.8, 3, 34)
    def go():
        keys.say(('LEVEL 1: STEEL IN DRY MUD', 'LEVEL 2: RUST THAT NEVER DRIES', 'LEVEL 3: A ROTTEN STUB, AND ITS FLIES')[level - 1]); h.ang = 48
        def still(n, a):
            for k in range(n): h.act, h.held, h.own = 'idle', True, at; h.ang = lerp(h.ang, a + 3 * math.sin(h.t * .15), .25); yield
        yield from still(14, 48); keys.stick(1); yield from h.step(44, 26, 30, fn=lambda k: loose(k, 0), at=at); yield from h.step(56, 18, 14, run=True, fn=lambda k: loose(k, 1), at=at); keys.stick(); 
        level == 3 and blister(c, h.x + 14, h.y + 3, 3, 4, 8); yield from still(30, 52)
    return c.film(go(), n=90)
def screech(c, foe, L, up):                            # the blade down the plate: a chalkboard's scratch, jagged, white, gone in six frames
    t0 = c.t; f = 1 if foe.x > c.me.x else -1; foe.shake = 1
    def d(sc, t):
        k = t - t0
        if k > 9: foe.shake = 0; c.each.remove(d) if d in c.each else None; return
        if k > 6: return
        px = {}
        for j in range(L + 1):
            for i in range(round((foe.high * 1.5) * min(1, (k + 1) / 3))): px[round(foe.x - f * (foe.w * .5 - j * 4) + (i // 3 % 2) * 2 + i * .25 * f), round(foe.y - up - 4 + i + j)] = 'W' if k < 4 else 's'
        lay(sc, ink(px), foe.y, 4)
    c.each.append(d); c.burst('spark', foe.x - 4 * f, foe.y, up, 5 + 3 * L, 2.6, 180 if f > 0 else 0, 80, lift=1.6, life=12)
def load(h, say, foe=None, stages=3, per=8):            # the charge: the knife over his brow in both hands, point down and forward; the filth creeps along it to the point and hangs there as one long drip
    keys.press('heavy', stages); keys.say(say); w = h.weapon; w.dirt = .15; h.reel = True
    if foe: foe.speed = max(.8, (abs(foe.x - h.x) - 38) / (stages * per + 2)); foe.way = lambda: (h.x + 39 * h.f, h.y); foe.stunned = 0
    for i in range(stages):
        h.tremble = 0; at = (8 - i, -22 - i); d0 = w.drop
        for k in range(per):
            q = EASE['both']((k + 1) / per); w.drop = min(lerp(d0, (5, 9, 13)[i] + h.L, q), h.tip()[2] - 1); w.dirt = .2 + (.8, .55, .8)[h.L - 1] * (i + q) / stages; h.tremble = int(k > per - 4)
            if k == per - 3: keys.stage(i + 1)
            yield from h.play(Beat('swing', 0, 1, ang=lerp(h.ang if i or k else 20, (58, 50, 42)[i], .35), at=at))
    yield from h.play(Beat('swing', 0, 7, ang=40, at=(6, -24))); h.tremble = 0; keys.let('heavy')
def plunge(h, foe, power=1.0, ink_=False):              # both hands, off the ground and down into the shoulder
    c, L, w = h.c, h.L, h.weapon; g = max(4, min(26, abs(foe.x - h.x) - 9 - w.reach * .5)); x, y, up = h.tip(); Clot(c, x, y, max(2, up - w.drop), 0, 0, 0, 1.4 + .4 * L, L, 40); w.drop = 0
    yield from h.play(Beat('chop', 0, 3, ang=20, how='out', go=g * .5, lift=9, at=(7, -23)), Beat('plunge', 1, 1, ang=58, how='into', go=g * .3, lift=5, at=(11, -15))); h.reel = None; tongue(h); h.lift = 1
    foe.hit(.4 * h.f, 0, 0, 40, scrap=False); foe.sq = .82; screech(c, foe, L, foe.high + 4); gush(c, foe.x + foe.w * .2 * h.f, foe.y, foe.high + 2, L, -70 if h.f > 0 else -110, 1.35 * power, z=4); c.jolt = 3 + L; c.stop = max(c.stop, (2, 2, 3)[L - 1])
    if ink_: c.flash = 2
    mark(c, foe.x, foe.y + 2, 4 + 1.5 * L, L, 0, 50); yield from h.play(Beat('plunge', 1, 1, ang=46, go=g * .2, lift=0)); w.sunk = True
    yield from h.play(Beat('plunge', 2, 5, ang=42)); foe.sq = 1; yield from h.play(Beat('plunge', 2, 5, ang=40))
def curtain(c, x0, x1, y, L, high, stay, way=-1):      # the thick rope torn free: it stands as an arch over the ground, threads run down from it, then it lets go
    t0 = c.t; n = max(3, round((x1 - x0) / (9, 8, 8)[L - 1])); T = [(k + R.uniform(-.3, .3) / n, R.uniform(.45, 1.1), R.randrange(99)) for k in ((i + .5) / n for i in range(n))]; T = [q for q in T if abs(lerp(x0, x1, q[0]) - c.me.x) > 13]; fell = []
    top = lambda u, k: y - high * (1 - abs(2 * u - 1) ** 2.4) * (1 + .03 * math.sin(k * .7 + u * 9))
    def d(sc, t):
        k = t - t0
        if k > stay + 9: return
        g = min(1, (k + 1) / 5); down = max(0, k - stay); s = 1 - (down / 9) ** 2; S = set()
        P = [(lerp(x0, x1, u), y - (y - top(u, k)) * s) for u in (i / 60 for i in range(61)) if (u > 1 - g if way < 0 else u < g)]
        if len(P) < 3: return
        for u, l, sd in T:                              # threads, some down to the ground
            if (u < 1 - g) if way < 0 else (u > g): continue
            x, a = lerp(x0, x1, u), y - (y - top(u, k)) * s; drip(S, x, a, min(y + 1 - a, (y - a) * l * min(1, max(0, k - 2) / 7)), (1.0 + .4 * L) * min(1.15, .55 + l * .6) * (1 - down * .06), math.sin(k * .22 + sd))
        cord(S, P, lambda u: (1.2 + .75 * L) * (1 + .28 * math.sin(u * 30 + 2)) * (1 - .06 * down))
        for i in range(len(T) - 1):                     # a skin between near threads, open below
            (u, l, _), (v, m, _) = T[i], T[i + 1]
            if L > 1 and i % 2 == 0 and v - u < .14 and (u > 1 - g if way < 0 else v < g):
                for j in range(9): x = lerp(lerp(x0, x1, u), lerp(x0, x1, v), j / 8); a = y - (y - top(lerp(u, v, j / 8), k)) * s; [S.add((round(x), round(a) + b)) for b in range(round(min(1, max(0, k - 3) / 7) * (y - a) * min(l, m) * .7 * (abs(j / 4 - 1) ** 1.6 * .8 + .2)))]
        lay(sc, wet(S, L, 5), y, -.4)
        if k == 5: [mark(c, lerp(x0, x1, u), y, R.uniform(2.5, 3 + .7 * L), L, 0, stay + 34) for u, l, _ in T if l > .75]
        if k == stay + 4 and not fell: fell.append(1); [Clot(c, lerp(x0, x1, u), y + R.uniform(-1, 4), (y - top(u, k)) * s * .8 + 1, R.uniform(-.4, .4), 0, R.uniform(0, .6), (1.5, 1.9, 2.3)[L - 1] * R.uniform(.7, 1.1), L, 40) for u, *_ in T[::2]]
    c.each.append(d)
def hoist(h, foes, wide, high, stay):                   # the rip of the thick rope
    c, L, f = h.c, h.L, h.f; t = foes[0]; yield from h.play(Beat('back', 0, 5, ang=24, how='both', go=2)); h.tremble = 1; yield from h.play(Beat('back', 0, 3, ang=30)); h.tremble = 0
    x1 = max(12, min(166, t.x + 12 * f)); x0 = max(10, min(166, x1 - wide * f)); h.strands.clear(); curtain(c, min(x0, x1), max(x0, x1), h.y - 2, L, high, stay, -1 if f > 0 else 1); [q.hit((-.9 - .5 * i) * f, 0, 3.4 - .8 * i, 40, scrap=False, spin=14 * f) for i, q in enumerate(foes)]; gush(c, t.x, t.y, 8, L, -60, 1.0, z=4); c.stop = 1; c.jolt = 3 + L
    yield from h.play(Beat('back', 1, 2, ang=-50, how='snap', go=-6), Beat('back', 2, 12, ang=-78, go=-2), Beat('swing', 3, 8, ang=26, how='both')); h.weapon.dirt = .5
def a_heavy(level):
    c = Field2(ground=('grass', 'beach', 'lawn')[level - 1]); h = Him2(c, (48, 48, 60)[level - 1], 60, level); strings(c, h); a = Mob(c, h.x + 40, 60, ('crab', 'wolf', 'imp')[level - 1]); b = Mob(c, 176, 62, ('imp', 'crab', 'wolf')[level - 1]); e = Mob(c, 190, 56, 'collie') if level == 3 else None; off = (22, 34, 46)[level - 1]
    def go():
        keys.say('TWO STABS, TWO STRINGS'); yield from h.stand(8); keys.tap('light'); yield from h.stab(a, 'shiv', 4, up=9, on=lambda q: Strand(h, q, 9, 1, 34)); keys.tap('light'); yield from h.stab(a, 'shiv_low', 20, wind=(4, 60), up=4, on=lambda q: Strand(h, q, 4, 1, 30), vx=1.6); yield from h.step(-10, 5, -8)
        keys.tap('heavy'); keys.say('HEAVY: HE WINDS THEM UP, THE FOE COMES ALONG'); a.stunned = 60; x = a.x
        for k in range(18): h.act, h.i, h.held, h.own = 'twist', 1 if k < 9 else 2, True, None; h.weapon.roll += .8; h.weapon.spool = min(1, k / 13); h.ang = 4 + 8 * math.sin(k * .8); a.x = lerp(x, h.x + 25 + h.weapon.reach * .4, EASE['both']((k + 1) / 18)); a.lean = -.16; [setattr(s, 'rest', max(6, 34 - k * 2)) for s in h.strands]; k % 6 == 0 and Clot(c, *h.tip(9), .3, 0, .6, 1.2, level, 30); yield
        a.lean = 0; keys.tap('heavy'); keys.say('HEAVY AGAIN: RIPPED OUT'); h.weapon.roll = 0; yield from rip(c, h, 1.15 + .12 * level, pull=(-3, -3.8, -4.6)[level - 1], up=3); yield from h.away(1); gone(a, 1.2, .8); b.speed = 1.5; b.way = lambda: (h.x + 44, 61); e and (setattr(e, 'speed', 1.5), setattr(e, 'way', lambda: (h.x + 66, 55))); yield from h.stand(7)
        yield from load(h, 'HELD: THE FILTH CREEPS TO THE POINT', b); b.way = None; yield from plunge(h, b, ink_=level == 3); keys.say('NOW IT IS ONE THICK ROPE'); h.weapon.sunk = False; s = Strand(h, b, b.high, 1.3 + .4 * level, off + 18); b.stunned = 90; keys.stick(-1); yield from h.step(-off, 9 + 4 * level, -30, 'both', lambda k: setattr(b, 'lean', -.012 * k)); keys.stick(); b.lean = 0
        if e: e.way = None; e.x = b.x + 18
        keys.tap('heavy'); keys.say(('IT TEARS FREE', 'IT TEARS FREE AND STANDS', 'IT STANDS LIKE A CURTAIN, THEN LETS GO')[level - 1]); yield from hoist(h, [b] + ([e] if e else []), (46, 74, 116)[level - 1], (20, 30, 42)[level - 1], (10, 18, 28)[level - 1]); yield from h.away(1); yield from h.stand(18)
    return c.film(go(), n=(200, 206, 210)[level - 1])
def a_big(level):
    c = Field2(ground='sand'); h = Him2(c, 48, 66, level); strings(c, h); o = Mob(c, 108, 66, 'ogre'); L = level
    def go():
        keys.say('THE BIG ONE'); yield from h.stand(8); keys.stick(1); yield from h.go(20); keys.stick()
        for i, (k, an, w, up) in enumerate((('shiv', -6, 20, 14), ('shiv_low', 14, 60, 6), ('shiv_rise', -34, 50, 20))): keys.tap('light'); yield from h.stab(o, k, an, wind=(4, w), up=up, on=lambda q, up=up, i=i: Strand(h, q, up, 1.2, 52 - 5 * i), vx=0)
        keys.stick(-1); keys.say('IT LIFTS ITS ARM'); o.stunned = 0; o.show = 'wind'; yield from h.step(-40, 20, -46, 'both'); keys.stick(); yield from h.drag_(4, ang=-46)
        keys.say('THE STRINGS YANK ITS BLOW SHORT'); o.show = 'hit'; x = o.x
        for k in range(12): o.x = x - 9 * math.sin(min(1, k / 3) * 1.57) + (5 * min(1, max(0, k - 3) / 5)); o.lean = -.1 * min(1, k / 3) + (.2 * min(1, max(0, k - 3) / 4)); o.shake = 3 < k < 9; h.act, h.i, h.held = 'swing', 3, True; h.x += .5 if k in (3, 4, 5, 6) else 0; yield
        k = 0; c.thud(o.x - 26, 68, .5); o.show = None; o.shake = 0; o.stunned = 30; keys.tap('light'); yield from rip(c, h, 1.35, pull=3.4); o.lean = 0; o.way = None; yield from h.away(1); keys.say('AND THEN HE TAKES THEM BACK'); yield from h.stand(26)
    return c.film(go(), n=150)
def a_fight(level):
    c = Field2(ground='beach'); h = Him2(c, 26, 62, level); strings(c, h); a = Mob(c, 92, 62, 'crab'); b = Mob(c, 112, 70, 'imp'); o = Mob(c, 196, 58, 'banger'); L = level
    def S(up, r=54, w=1.0): return lambda q: Strand(h, q, up, w, r)
    def go():
        keys.say(''); yield from h.stand(4); keys.stick(1); yield from h.go(10); yield from h.go(28, run=True); keys.stick(); keys.tap('light'); yield from h.stab(a, 'shiv', 4, wind=(3, 24), up=8, on=S(8)); keys.tap('light'); yield from h.stab(a, 'shiv_low', 16, wind=(3, 60), up=4, on=S(4), vx=.2)
        keys.stick(-1); b.speed = 2.4; b.way = lambda: (a.x - 12, 64) if not h.strands[0].also else None
        def catch(k):
            if h.strands and not h.strands[0].also and b.x < a.x + 3: b.way = None; b.stunned = 60; b.shake = 1; [setattr(s, 'also', b) for s in h.strands]; Strand(h, b, 9, 1.3, 50); spurt(c, b.x, b.y, 8, 3, 180, .7)
        yield from h.step(-36, 19, -46, 'both', catch); b.shake = 0; keys.stick(); keys.tap('light'); yield from rip(c, h, 1.25, pull=2.2, up=2.6); gone(a, 1.3, .8); yield from h.away(1); o.speed = 1.1; o.way = lambda: (h.x + 46, h.y)
        gone(b, 1.3, .4); yield from h.stand(5); keys.stick(1); yield from h.roll(44, 13); keys.stick(); h.weapon.dirt = .5; keys.tap('light'); yield from h.stab(None, 'shiv', 0, wind=(3, 24)); yield from h.stand(2); h.flash = 2; h.act = 'hurt'; keys.say('HIT'); c.jolt = 3
        for k in range(8): h.act = 'hurt'; h.x -= 3.4 * (1 - k / 8); yield
        keys.say(''); o.way = lambda: (h.x + 40, h.y); yield from load(h, '', o, per=5); o.way = None; yield from plunge(h, o, 1.2); h.weapon.sunk = False; Strand(h, o, 14, 3.1, 62); keys.stick(-1); o.stunned = 80; yield from h.step(-40, 16, -30, 'both'); keys.stick(); keys.tap('heavy'); b.way = None; yield from hoist(h, [o], 120, 44, 24); yield from h.away(1); yield from h.stand(15)
    return c.film(go(), n=230)
# b: wiped on you. two stabs foul the knife, the third blow wipes it off across the foe; the streak stays on it and is the place to stab
def smeared(foe, L, side):                              # the streak on the body, cut to the body's own px in every frame; reveal 0..1 as the blade goes over it
    if hasattr(foe, 'streak'): foe.streak.update(t=0, reveal=0, side=side, life=150); return
    foe.streak = dict(t=0, reveal=0, side=side, life=150); was = foe.cell; M = MAT[L]
    def cell():
        q = was(); s = foe.streak; s['t'] += 1
        if s['life'] < s['t'] or not s['reveal']: return q
        ys = [y for _, y in q.px]; xs = [x for x, _ in q.px]; x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys); px = dict(q.px); bw = min(4.6, (y1 - y0) * (.1, .12, .14)[L - 1] + 1)
        for (x, y), v in q.px.items():
            u = (x - x0) / max(1, x1 - x0); u = 1 - u if s['side'] < 0 else u
            if u > s['reveal']: continue
            cy = lerp(y1 - 4, y0 + 4, u); e = y - cy; run = 0 if L < 2 else (.25 + noise2(x // 2, 1, 4) ** 2) * min(1, s['t'] / 26) * 9 * (x // 2 % 2)
            if -bw + soft(x, 5, 1) * 1.5 < e < bw + run - soft(x, 8, 2) * 1.5: px[x, y] = M['h'] if e < -bw + 1.8 and soft(x, 3, 3) > .5 else M['p'] if e < 0 and soft(x, y, 5) > .6 else M['d'] if e > bw - 1 and L < 3 else M['m']
        return Cell(px, q.glow)
    foe.cell = cell
def wipe(h, foe, size=1.0, tar=0, bub=(), vx=1.6, n=6):    # the flat of the blade lies on the body and is drawn over it, near foot to far shoulder: slow while it is on him, quick off his edge
    c, L, f, w = h.c, h.L, h.f, h.weapon; b = BASE[h.dir]; dx, dy = DIRS[h.dir]; up_ = h.dir in ('up', 'down'); H = foe.high * (1.7 if not foe.big else 1.35); W_ = foe.w * .85; smeared(foe, L, f); foe.stunned = 30; w.dirt = 1
    C = lambda u: (foe.x + f * lerp(-W_, W_ * (.1 if foe.big else 1), u), foe.y - (lerp(3, H, u) if not up_ else lerp(H * .4, H * .6, u))); A = lambda u: lerp(52, -34, u) if not up_ else dy * lerp(120, 60, u); r = w.reach * .55; x0 = h.x
    def pose(u):
        a = math.radians(A(u)); q = C(u); hx, hy = (q[0] - f * math.cos(a) * r, q[1] - math.sin(a) * r)
        if not up_: h.x = lerp(x0, hx - f * 11, min(1, u * 2 + .35)); h.y = foe.y + .8 * min(1, u * 4 + .2)
        h.ang = A(u); h.own = (round((hx - h.x) * f), round(hy - h.y)) if not up_ else (max(-13, min(13, round(hx - h.x))), max(-19, min(-2, round(hy - h.y))))
    if not up_: yield from h.near_(foe, 34)
    else: ya, yz = h.y, foe.y + (21 if dy < 0 else -17)
    x0 = h.x; h.act, h.held, h.i = 'drag', True, 0; p0 = h.hand(); a0 = h.ang; pose(0); o1, a1, xx, yy = h.own, h.ang, h.x, h.y
    for k in range(4): q = EASE['both']((k + 1) / 5); h.i = 0; h.x = lerp(x0, xx, q); h.own = (round(lerp(p0[0] * f, o1[0], q)), round(lerp(p0[1], o1[1], q))); h.ang = lerp(a0, a1, q); h.y = lerp(ya, yz, q) if up_ else h.y; yield
    w.flat = True; z0 = h.z; h.z = 1 if h.dir != 'up' else 0; reel = h.reel
    if h.dir == 'up': h.reel = False
    for k in range(n):
        u = (k / (n - 1)) ** 1.35; pose(u); h.act, h.i, h.held = 'drag', 1 if k < n - 2 else 2, True; foe.streak['reveal'] = max(.02, u * 1.02); foe.lean = .1 * f * math.sin(u * 3); w.dirt = 1 - .7 * u; h.tremble = int(0 < k < 3)
        if k in (1, 3): q = C(u); Clot(c, q[0], foe.y + 1, 5 + H * u * .6, .3 * f, .1, .2, (1, 1.3, 1.6)[L - 1], L, 30)
        yield
    h.tremble = 0; h.own = None; w.dirt = 0; w.shine = 60; foe.lean = 0; foe.streak['reveal'] = 1.1; x, y = foe.x, foe.y
    foe.hit(vx * f if not up_ else 0, vx * dy * .6, 1.4, 26, scrap=False); foe.dir = 'right' if f > 0 else 'left'; c.jolt = max(c.jolt, L); c.stop = 1; R_ = (16, 26, 40)[L - 1] * size
    tar = min(tar, 162 - x)
    if tar: band(c, x - f * 8, x - f * 8 + f * tar, y + 3, L, (4, 5.5, 7.5)[L - 1] * size ** .5, 66, 6, bub)
    elif up_: band(c, x - 5, x + 12, y + dy * 8, L, 5, 56, 5, (), y + dy * (8 + R_ * .6))
    else: band(c, x + f * 6, x + f * (8 + R_), y + 3, L, (2.6, 4, 6)[L - 1] * size ** .5, 56, 5)
    fling(c, x + 6 * f, y, H, 2 + L, L, 0 if f > 0 else 180, 60, R_ * .07, .9, (1.2, 1.6, 2)[L - 1], 36)
    yield from h.play(Beat('drag', 2, 2, ang=-58 if not up_ else dy * 40, how='snap', **h.along(2))); w.flat = False; h.z = z0; h.reel = reel; yield from h.play(Beat('drag', 2, 4, ang=-64 if not up_ else dy * 34), Beat('swing', 3, 5, ang=12 if not up_ else dy * 24, how='both'))
def deep(foe): return hasattr(foe, 'streak') and foe.streak['t'] < foe.streak['life'] and foe.streak['reveal'] > .9
def dig(h, foe):                                        # a stab: into clean plate a small splash, into the streak clots and a shudder
    L = h.L
    def on(q):
        if deep(q): gush(h.c, q.x, q.y, q.high, L, -62 if h.f > 0 else -118, 1.35, z=4); band(h.c, q.x, q.x + h.f * (12 + 9 * L), q.y + 3, L, 2.5 + L, 46, 5); q.stunned = 34; q.streak['life'] = q.streak['t'] + 5; h.c.stop = 2; h.c.jolt = L + 2
    return on
def two(h, foe, fast=False): w = 3 if fast else 5; yield from h.stab(foe, 'shiv_low', -2, wind=(w, 40), hold=2 if fast else 3, back=2 if fast else 3, up=5, on=dig(h, foe), vx=.3); yield from h.stab(foe, 'hook', 38, wind=(w + 1, -112), hold=2 if fast else 3, back=2 if fast else 3, up=foe.high + 2, on=dig(h, foe), vx=.2)
def b_light(level):
    c = Field2(ground=('grass', 'lawn', 'sand')[level - 1]); X = (74, 76, 40)[level - 1]; h = Him2(c, X, 60, level); h.weapon.dirt = 0; a = Mob(c, X + 38, 60, ('skeleton', 'crab', 'skeleton')[level - 1]); b = Mob(c, 172, 63, 'crab') if level == 3 else Mob(c, 0, 62, ('imp', 'skeleton')[level - 1], 'right')
    def go():
        keys.say('TWO STABS FOUL THE KNIFE'); yield from h.stand(9); keys.tap('light'); yield from h.stab(a, 'shiv_low', -2, wind=(5, 40), up=5, vx=.3); keys.tap('light'); yield from h.stab(a, 'hook', 38, wind=(6, -112), up=a.high + 2, vx=.2); keys.tap('light'); keys.say(('THE THIRD WIPES IT OFF ON HIM', 'THE THIRD WIPES IT OFF, IT RUNS DOWN HIM', 'THE THIRD WIPES IT OFF, HIM AND THE GROUND')[level - 1])
        if level == 3: b.speed = 1.6; b.way = lambda: (a.x + 40, 64)
        yield from wipe(h, a, tar=92 if level == 3 else 0, bub=(3, 5, 4, 6, 3) if level == 3 else (), vx=1.0 if level == 3 else 1.6); yield from h.away(1)
        if level == 3: b.way = lambda: (b.x - 9, 64); b.speed = .25; b.shake = 1
        yield from h.stand(12); b.shake = 0; b.way = None; keys.say('INTO THE DIRT HE STABS DEEP'); keys.tap('light'); a.vx = 0
        yield from h.stab(a, 'shiv', 0, wind=(5, 24), hold=5, up=a.high, on=dig(h, a), power=.9, vx=1.8); yield from h.away(1); t = b; gone(a, 1.3, .8)
        if level < 3: b.speed = 1.9; b.way = lambda: (max(46, h.x - 26), h.y); yield from h.stand(8, 'left'); yield from until(lambda: abs(b.x - h.x) < 46 and b.x > 38, 30, h)
        else: b.speed = 1.5; b.way = lambda: (h.x + 30, h.y); yield from h.stand(8); yield from until(lambda: abs(b.x - h.x) < 46, 30, h)
        h.weapon.dirt = .2; keys.press('light', 1); keys.say('HELD: STAB, STAB, WIPE, NO PAUSE'); yield from two(h, t, True); keys.stage(1); yield from wipe(h, t, 1.1, tar=58 if level == 3 else 0, bub=(4, 5, 3) if level == 3 else (), vx=1); keys.let('light'); t.way = None; yield from h.away(1); yield from h.stand(18)
    return c.film(go(), n=(188, 192, 200)[level - 1])
def b_heavy(level):
    c = Field2(ground=('heath', 'beach', 'grass')[level - 1]); h = Him2(c, 34, 62, level); h.weapon.dirt = 0; a = Mob(c, 70, 62, ('grazer', 'skeleton', 'collie')[level - 1]); b = Mob(c, 178, 62, ('wolf', 'crab', 'skeleton')[level - 1])
    def go():
        keys.say('FIRST THE DIRT ON HIM'); yield from h.stand(7); keys.tap('light'); yield from h.stab(a, 'hook', 38, wind=(4, -112), hold=2, up=a.high, vx=.2); keys.tap('light'); yield from wipe(h, a, .8, vx=.8); keys.tap('heavy'); keys.say('HEAVY: IN, A TWIST, OUT THROUGH THE STREAK'); a.stunned = 60
        yield from h.stab(a, 'stab', 6, wind=(7, 30), hold=2, back=1, up=a.high, vx=0); h.weapon.sunk = True; f = h.f; x = h.x
        for k in range(10): h.act, h.i, h.held, h.own = 'twist', 1 + k // 5, True, held_at(h, a); h.x = lerp(x, a.x - f * (a.w * .55 + 18), min(1, (k + 1) / 4)); h.weapon.roll += .7; h.ang = 6 + 30 * math.sin(k * 1.1); a.sq = 1 - .1 * (k % 4 < 2); a.lean = .12 * math.sin(k * 1.1); yield
        h.own = None; h.weapon.roll = 0; a.sq, a.lean = 1, 0; h.weapon.sunk = False; x = a.x; long = (30, 44, 62)[level - 1]
        gush(c, a.x + 4, a.y, a.high + 4, level, -48, 1.4, z=4); band(c, x - 4, x + long, a.y + 4, level, 3.4 + 1.3 * level, 60, 6); a.hit(2.6, 0, 3, 40, scrap=False, cut=-50, size=.8 + .3 * level); fling(c, x + 8, a.y, 14, 3 + level, level, 0, 50, 2.6, 1.5, 1.2 + .35 * level); a.streak['life'] = 0; c.stop = 2; c.jolt = 3 + level
        yield from h.play(Beat('back_cut', 1, 2, ang=-60, how='snap', go=-3), Beat('back_cut', 2, 7, ang=-84), Beat('swing', 3, 4, ang=10)); yield from h.away(1); b.speed = 1.7; b.way = lambda: (h.x + 46, 62); gone(a, 1.3, .8); keys.stick(-1); yield from h.step(-26, 9, 30); keys.stick(); yield from h.away(1)
        yield from load(h, 'HELD: DIRTY TO THE POINT', b, per=7); b.way = None; yield from plunge(h, b); h.weapon.sunk = False; h.weapon.dirt = 1; keys.say('AND WIPED ON THE WAY OUT'); b.vx = 0
        yield from wipe(h, b, 1.25, tar=(40, 66, 104)[level - 1], bub=(5, 8, 11, 9, 12, 8, 5) if level == 3 else (), vx=1.0, n=7); yield from h.away(1); yield from h.stand(26 + 8 * (level == 3))
    return c.film(go(), n=(192, 196, 208)[level - 1])
def b_big(level):
    c = Field2(ground='lawn'); h = Him2(c, 34, 66, level); h.weapon.dirt = 0; o = Mob(c, 104, 66, 'ogre')
    def go():
        keys.say('THE BIG ONE: THE LONGEST STREAK'); yield from h.stand(8); keys.stick(1); yield from h.go(24); keys.stick(); keys.tap('light'); yield from h.stab(o, 'shiv_low', -2, wind=(4, 40), up=7, vx=0); keys.tap('light'); yield from h.stab(o, 'hook', 30, wind=(5, -112), up=16, vx=0); keys.tap('light'); yield from wipe(h, o, 1.45, vx=.8, n=8); o.stunned = 0
        o.show = 'wind'; keys.say('IT WINDS UP'); yield from h.stand(9); keys.say('A STAB INTO THE DIRT AND IT BUCKLES'); keys.tap('light'); yield from h.stab(o, 'shiv', -6, wind=(4, 24), hold=5, up=14, on=dig(h, o), power=1.2, vx=0); o.show = None; o.sq = .86; o.shake = 1; o.stunned = 60; yield from h.drag_(6); o.shake = 0; o.sq = .94; keys.tap('light'); yield from h.stab(o, 'hook', 34, wind=(6, -112), hold=5, up=17, power=1.4, vx=2); o.sq = 1; yield from h.away(1); yield from h.stand(26)
    return c.film(go(), n=154)
def b_fight(level):
    c = Field2(ground='sand'); h = Him2(c, 24, 62, level); h.weapon.dirt = .2; a = Mob(c, 90, 62, 'crab'); b = Mob(c, 132, 66, 'skeleton'); o = Mob(c, 206, 58, 'banger')
    def go():
        keys.say(''); yield from h.stand(6); keys.stick(1); yield from h.go(16); yield from h.go(20, run=True); keys.stick(); keys.press('light', 1); yield from two(h, a, True); keys.stage(1); b.way = lambda: (a.x + 30, 64); b.speed = .7; yield from wipe(h, a, 1.1, tar=72, bub=(4, 6, 5), vx=.8); keys.let('light'); b.way = None; b.stunned = 40
        yield from h.away(1); gone(a, 1.3, -.4); keys.stick(1); yield from h.go(max(6, b.x - h.x - 34), run=True); keys.stick(); keys.tap('light'); yield from h.stab(b, 'shiv', 0, wind=(4, 24), up=12, vx=.6); keys.tap('light'); yield from h.stab(b, 'hook', 38, wind=(4, -112), up=14, vx=1.6); gone(b, 1.4, .8); o.speed = 1.2; o.way = lambda: (h.x + 44, 62)
        yield from h.away(1); yield from h.stand(3); keys.stick(-1); yield from h.roll(-46, 13); keys.stick(); h.dir = 'right'; keys.say('MISSED: HE WIPES IT ON HIS OWN SLEEVE'); keys.tap('light'); yield from h.stab(None, 'shiv_low', 0, wind=(3, 30))
        for k in range(11): h.act, h.i, h.held, h.own = 'swing', 3, True, (6, -9); h.ang = lerp(120, 60, k / 10); k == 6 and (setattr(h.weapon, 'dirt', 0), setattr(h.weapon, 'shine', 40), Clot(c, h.x + 4, h.y, 8, .6, 0, .8, 1.8, 3)); yield
        h.own = None; keys.say(''); yield from load(h, '', o, per=6); o.way = None; yield from plunge(h, o, 1.1); h.weapon.sunk = False; h.weapon.dirt = 1; yield from wipe(h, o, 1.3, tar=100, bub=(5, 9, 12, 8, 11, 6), vx=1.4, n=7); yield from h.away(1); yield from h.stand(24)
    return c.film(go(), n=230)
# c: hangs on. the first stab stays in, every press turns it, he goes where the foe goes; the way out tears it out, as long as he dared to stay
def hold_(h, foe, up=0):                                # he is on it, an arm's length off so the grip is seen between them
    dx, dy = DIRS[h.dir]
    if dy: h.x = foe.x - 7; h.y = foe.y + (15 if dy < 0 else -13); h.lift = max(0, foe.lift * .4 + up); return
    h.x = foe.x - h.f * (foe.w * .5 + 18); h.y = foe.y + .6; h.lift = max(0, foe.lift * .5 + up)
def held_at(h, foe):                                    # where his fists are while it is in
    a = math.radians(h.ang); px, py = (19 + foe.w * .12, -11) if h.dir in ('left', 'right') else (foe.x - h.x, foe.y - foe.high * .75 - foe.lift - h.y + h.lift); return round(px - math.cos(a) * 8), round(py - math.sin(a) * 8)
def latch(h, foe, clip='clinch', wind=6):
    c, L, f, w = h.c, h.L, h.f, h.weapon; b = BASE[h.dir]; dx, dy = DIRS[h.dir]; far = foe.w * .5 + 18
    if not dy: yield from h.near_(foe, far + 15)
    yield from h.play(Beat(clip, 0, wind, ang=-28 + b, how='both')); g = max(0, abs(foe.x - h.x) - far); yield from h.play(Beat(clip, 1, 1, ang=-6 + b, **({'go': g * .5} if not dy else {}))); tongue(h, 2); x = h.x, h.y
    foe.stunned = 99; foe.grip = True; foe.flash = 2; foe.lift = 0; gush(c, foe.x - foe.w * .3 * f * (not dy), foe.y + dy, 9, L, -90 - 40 * f, .7); c.jolt = 2; h.turns = 0; hold_(h, foe); x1 = h.x, h.y; h.x, h.y = lerp(x[0], x1[0], .6), lerp(x[1], x1[1], .6); yield
    w.sunk = True
    for k in range(3): hold_(h, foe); h.ang = lerp(h.ang, b, .5); h.own = held_at(h, foe); foe.lean = .1 * f * (1 - k / 3); yield
POSE_ = (('twist', 1, -18), ('shove_stab', 1, 62), ('plunge', 2, 14), ('clinch', 1, 78), ('twist', 2, -10))
def jets(c, foe, L, way, size=1.0):                     # level 2: out of the holes in the blade, one side a turn: a squirt that is a row of drops from the start
    s = 1 if c.me.turns % 2 else -1; p = 2.2 + .5 * size
    gush(c, foe.x + s * 5, foe.y + 1, 11, L, -34 if s > 0 else -146, .8 + .25 * size, z=4 if s * way > 0 else -1, rest=44)
def turn(h, foe, k, n=9, buck=5):                       # one press: the grip goes round in both fists, the body twists over it, its head goes up, and it drags him along
    c, L, f, w = h.c, h.L, h.f, h.weapon; clip, i, ang = POSE_[k % 5]; b = BASE[h.dir]; a0, r0 = h.ang, w.roll; x = foe.x; h.turns += 1; way = 1 if k % 2 else -.7
    for j in range(n):
        q = (j + 1) / n; e = EASE['both'](min(1, q * 1.6)); h.act, h.i, h.held = clip, i, True; h.ang = lerp(a0, ang + b, e); w.roll = r0 + math.pi * e; foe.lean = .24 * f * math.sin(q * math.pi) * (1 if k % 2 else -1); foe.sq = 1 + .16 * math.sin(min(1, q * 1.6) * math.pi) * (1 if k % 2 else -1); foe.x = x + buck * f * way * EASE['out'](q); foe.lift = (0 if foe.big else 5) * math.sin(q * math.pi); hold_(h, foe); h.own = held_at(h, foe)
        if j == n // 3: foe.flash = 2; (gush(c, foe.x - foe.w * .3 * f, foe.y, 9, L, -90 + (18 if L == 3 else 30 if k % 2 else -14) * f, (.6 + .1 * h.turns) * (.85 if L == 3 else 1), z=-1 if L == 3 else 3)) if L != 2 else jets(c, foe, L, f, h.turns / 3); c.stop = max(c.stop, 1); c.jolt = 1 + h.turns // 2
        yield
def matter(foe): return {'crab': 'cable', 'banger': 'cable', 'tripod': 'cable', 'skeleton': 'cloth', 'imp': 'cloth'}.get(foe.kind, 'root')
def haul(h, foe, long, wide=2.4, lag=0, rest=44):       # level 3: what the teeth bring out: drawn out of it, whipped over his head behind him, slapped down, left there
    c = h.c; f = h.f; kind = matter(foe); W = (foe.x, foe.y - foe.high * .8); y0 = foe.y; tones = dict(cable=('k', 'n', 'b'), cloth=('u', 's', 'W'), root=('w', 'w', 'u'))[kind]; t0 = c.t + lag; s = {}; seed = R.randrange(99)
    def d(sc, t):
        k = t - t0
        if k < 0 or k > rest + 32: return
        g = h.tip(h.weapon.reach * .85); T = (g[0], g[1] - g[2])
        if k <= 5: q = (k + 1) / 6; s['E'] = W; P = [(x, y + math.sin(u / 40 * 11 + k) * 2.2 * (1 - q * .6)) for u, (x, y) in enumerate(bez(T, ((T[0] + W[0]) / 2, min(T[1], W[1]) - 10 * q), W))]
        elif k <= 14:                                    # its loose end goes over in a wide bow, the middle ahead of it
            q = EASE['both']((k - 5) / 9); X = lerp(W[0], h.x - f * long * .62, q); E = (X, lerp(W[1], y0 + 2, q) - math.sin(q * math.pi) * long * .42); v = min(1, q * 1.35); C = (lerp(W[0], h.x - f * long * .5, v) * .8 + T[0] * .2, min(T[1], E[1]) - 12 * (1 - q) - 4); P = [(x, y + math.sin(u / 40 * 9 + k * .8) * 1.8 * u / 40) for u, (x, y) in enumerate(bez(T, C, E))]; s['P'] = P
        else:
            q = min(1, (k - 14) / 4) ** 2; A = s['P']; x0 = h_x = s.setdefault('hx', h.x) + f * 8; x1 = h_x - f * long; lie = [(lerp(x0, x1, u / 40) + 2 * math.sin(u * .5 + seed), y0 + 5 + 3.2 * math.sin(u / 40 * 8.5 + seed) - lag * 1.5) for u in range(41)]; P = [(lerp(m[0], n[0], q), lerp(m[1], n[1], q)) for m, n in zip(A, lie)]
            if k == 18: c.jolt = max(c.jolt, 4); [mark(c, lie[i][0], lie[i][1] + 1, 5, 3, 180 if f > 0 else 0, rest + 6) for i in (6, 20, 34)]; [Clot(c, lie[i][0], lie[i][1], 2, R.uniform(-.9, .9), 0, 1.9, 1.9, 3, 26) for i in range(2, 40, 6)]
        gone = max(0, (k - rest - 16) / 16); px = ribbon(P, lambda u: wide * (1 + .3 * (int(u * long / 4) % 2) if kind != 'cloth' else .75 + .5 * abs(math.sin(u * 9 + seed))) * (1 - gone * .4), 3, seed, .15 if kind == 'cable' else .55, .0, gone, tones)
        for (ax, ay), (bx, by) in ((P[0], P[2]), (P[-1], P[-3])):         # frayed ends
            w = math.atan2(ay - by, ax - bx); [px.update({(round(ax + math.cos(w + q) * r), round(ay + math.sin(w + q) * r)): 'o' if kind == 'cable' else tones[1]}) for q in (-.7, 0, .6) for r in (1, 2, 3, 4) if not gone]
        lay(sc, ink(px), y0, -.3 if k < 16 else -3)
    c.each.append(d)
def tear(h, foe, power=1.0, back=16, ropes=1, up=2.4):  # the way out: the backhand, and all he worked loose comes with it
    c, L, f = h.c, h.L, h.f; n = h.turns; b = BASE[h.dir]; dx, dy = DIRS[h.dir]; w = h.weapon; keys.stick(-dx, -dy) if dy else keys.stick(-f)
    yield from h.play(Beat('rip_back', 0, 5, ang=26 + b, how='both', at=held_at(h, foe))); h.tremble = 1; yield from h.play(Beat('rip_back', 0, 2, ang=30 + b, at=held_at(h, foe))); h.tremble = 0; w.roll = 0; w.sunk = False; w.dirt = 1; h.lift = 0; foe.grip = None; foe.lean = 0; foe.sq = 1; foe.lift = 0; x, y, H = foe.x, foe.y, foe.high
    foe.hit(1.5 * dx, 1.2 * dy, up, 40, scrap=False, cut=-40, size=.8 + .3 * L); far = (10 + (6, 8, 9)[L - 1] * n) * power; c.stop = 1; c.jolt = 2 + L
    drawn(h, foe, far, power) if L < 3 or dy else [haul(h, foe, min(86, (54 + 6 * n) * power) * (1 - .14 * i), 2.4 - .3 * i, i * 2) for i in range(ropes)]
    gush(c, x + 3 * dx, y, H, L, (-58 if f > 0 else -122) if not dy else b, .9 + .06 * n, z=4 if L < 3 else -1); L == 3 and band(c, x - f * 4, x - f * 4 + f * 26, y + 3, L, 5, 50, 4)
    e = (-40, -118 if L == 3 else -70) if not dy else (-90 + 40, -90 - 50) if dy < 0 else (-20, -80)
    yield from h.play(Beat('rip_back', 1, 3, ang=e[0], how='snap', **h.along(-back * .6)), Beat('rip_back', 2, 6, ang=e[1], how='out', **h.along(-back * .4)), Beat('rip_back', 2, 3, ang=e[1] - 2), Beat('swing', 3, 7, ang=24 + b, how='both')); keys.stick()
def drawn(h, foe, far, power):                          # levels 1 and 2: one long lumpy string is drawn out after the blade, breaks into its lumps, and they lie in a row as a stripe
    c, L = h.c, h.L; t0 = c.t; f = h.f; W = (1.2, 1.8, 2.2)[L - 1] * power ** .5; seed = R.randrange(99); x, y, H = foe.x, foe.y, foe.high; dx, dy = DIRS[h.dir]; m = max(4, round(far / 7)); last = []
    def d(sc, t):
        k = t - t0
        if k > 6: return
        a = h.tip(h.weapon.reach * .85); A = (a[0], a[1] - a[2]); B = (x + 2 * f, y - H * .8 - 2); S = set(); P = sagged(A, B, 3 + k * 2.2, 40) if not dy else [(q + 9 * math.sin(u / 40 * math.pi), v) for u, (q, v) in enumerate(sagged(A, B, 2 + k, 40))]; last[:] = P
        thin = max(0, 1 - k / 6); cord(S, P, lambda u: max(.5, W * (.35 + .5 * thin) + W * .8 * max(0, math.sin(u * m * 2 * math.pi + seed)) ** 2)); lay(sc, wet(S, L, seed), max(y, h.y), .8)
        if k == 6 and t == c.t:
            for i in range(m): p = P[round((i + .25) / m * 40)]; gy = lerp(h.y, y, (i + .25) / m) + 2; Clot(c, p[0], gy, max(1, gy - p[1]), -dx * .3, -dy * .3, 0, W * R.uniform(.9, 1.25), L, 56)
            band(c, x, lerp(x, h.x, .7) if not dy else x + 3, y + 3, L, W * 1.6, 56, 4, (), None if not dy else lerp(y, h.y, .8))
    c.each.append(d)
def shielded(h, foe, b):                                # the small one hangs on the knife: what comes for him hits it
    b.show = 'wind' if hasattr(b, 'show') else None; x = b.x
    for k in range(5): hold_(h, foe); yield
    b.show = 'hit' if hasattr(b, 'show') else None
    for k in range(6): b.x = x + (foe.x + (14 if x > foe.x else -14) - x) * EASE['out'](min(1, (k + 1) / 3)); foe.lean = .2 * (1 if x < foe.x else -1) * (k > 1); k == 2 and (setattr(foe, 'flash', 3), spurt(h.c, foe.x, foe.y, 9, h.L, -90, .8), setattr(h.c, 'jolt', 2)); hold_(h, foe); yield
    b.show = None; b.vx = 2.2 if x > foe.x else -2.2; b.stunned = 20; foe.lean = 0
def c_light(level):
    c = Field2(ground=('sand', 'grass', 'wheat')[level - 1]); X = (48, 48, 90)[level - 1]; h = Him2(c, X, 62, level); a = Mob(c, X + 44, 62, ('imp', 'crab', 'skeleton')[level - 1]); b = Mob(c, (178, 180, 0)[level - 1], 62, ('skeleton', 'wolf', 'crab')[level - 1], 'right' if level == 3 else 'left'); n = (3, 4, 4)[level - 1]
    def go():
        keys.say('ONE STAB, AND IT STAYS IN'); yield from h.stand(6); keys.tap('light'); yield from latch(h, a); keys.say(('EVERY PRESS TURNS IT, THE GRIP GOES ROUND', 'EVERY TURN SPITS FROM THE HOLES', 'THE TEETH CATCH ON SOMETHING')[level - 1])
        for k in range(n): keys.tap('light'); yield from turn(h, a, k, 11 - k)
        keys.say(('AWAY: THE RIP, THE LONGER THE MORE', 'AWAY: THE RIP, THE LONGER THE MORE', 'AWAY: AND OUT IT COMES')[level - 1]); yield from tear(h, a); yield from h.away(1); gone(a, 1.2, h.f * .7); d = 'left' if b.x < h.x else 'right'; b.speed = 2; b.way = lambda: (h.x + (34 if b.x > h.x else -34), 62); yield from h.stand(8, d); yield from until(lambda: abs(b.x - h.x) < 52, 24, h); b.way = None; keys.press('light', 2); keys.say('HELD: HE WORKS IT FAST'); h.weapon.dirt = .5; yield from latch(h, b, 'shiv_run', 4)
        for k in range(4 + (level == 2)): yield from turn(h, b, k, 5, 4); k in (1, 3) and keys.stage((k + 1) // 2)
        keys.let('light'); yield from tear(h, b, 1.1); b.way = None; yield from h.away(1); yield from h.stand(17 + 9 * (level == 3))
    return c.film(go(), n=(202, 210, 210)[level - 1])
def c_heavy(level):
    c = Field2(ground=('beach', 'wheat', 'grass')[level - 1]); X = (48, 48, 74)[level - 1]; h = Him2(c, X, 62, level); a = Mob(c, X + 42, 62, ('imp', 'collie', 'wolf')[level - 1]); b = Mob(c, 184, 62, ('crab', 'skeleton', 'banger')[level - 1])
    def go():
        keys.say('IN, AND A TURN'); yield from h.stand(8); keys.tap('light'); yield from latch(h, a); keys.tap('light'); yield from turn(h, a, 0); keys.tap('light'); yield from turn(h, a, 1); keys.tap('heavy'); keys.say('HEAVY: IN TO THE GRIP, WRENCHED UP'); x = a.x; a0 = h.ang
        for k in range(16):
            h.act, h.i, h.held = ('plunge', 0 if k < 6 else 2, True); h.ang = lerp(a0, 10, min(1, k / 6)) if k < 8 else lerp(10, -48, (k - 8) / 7); a.lift = 0 if k < 8 else 13 * EASE['out']((k - 7) / 8); a.lean = 0 if k < 8 else -.22 * (k - 7) / 8; a.x = x + (2.5 * h.f if k == 6 else 0); a.shake = k > 7; hold_(h, a); h.lift = 0; q = held_at(h, a); h.own = (q[0], q[1] - round(a.lift * .7)); k == 6 and (setattr(a, 'flash', 2), gush(c, a.x, a.y, 9, level, -70, .9), setattr(c, 'jolt', 3)); yield
        a.shake = 0; h.turns = 4; yield from tear(h, a, 1.15, 10, up=4.4); yield from h.away(1); gone(a, 1.4, .7); b.speed = 1.6; b.way = lambda: (h.x + 48, 62); yield from h.stand(5)
        yield from load(h, 'HELD: THE PLUNGE', b, per=6); b.way = None; yield from plunge(h, b); b.stunned = 60; keys.say('STUNNED: THE NEXT SECOND IS FREE'); b.grip = True; h.turns = 1; x = h.x
        for k in range(3): keys.tap('light'); yield from turn(h, b, k + 1, 6, 3)
        h.turns = 5; keys.say('OUT'); yield from tear(h, b, (1.2, 1.35, 1.6)[level - 1], 18, ropes=3, up=3); yield from h.away(1); yield from h.stand(18 + 4 * (level == 3))
    return c.film(go(), n=(200, 204, 210)[level - 1])
def c_big(level):
    c = Field2(ground='grass'); h = Him2(c, 34, 64, level); o = Mob(c, 88, 64, 'banger')
    def go():
        keys.say('THE BIG ONE DRAGS HIM ALONG'); yield from h.stand(8); keys.stick(1); yield from h.go(14); keys.stick(); keys.tap('light'); yield from latch(h, o)
        for j in range(2):
            keys.tap('light'); yield from turn(h, o, j, 9, 5); x = o.x
            for k in range(16): o.x = x + (30, -16)[j] * EASE['both']((k + 1) / 16); o.steps += 2; o.stunned = 0; o.way = (0, 0); o.held_ = False; o.lean = .08 * math.sin(k * .8); hold_(h, o, 2.5 * abs(math.sin(k * .5))); h.act, h.i, h.held = 'run', k // 2 % 6, True; h.own = (13, -9); k % 5 == 0 and mark(c, h.x + 6, h.y + 1, 4, level, 180, 50); yield
            h.own = None; o.way = None; o.stunned = 9
        keys.say('IT CROUCHES TO SHAKE HIM OFF'); x = o.x
        for k in range(16): o.sq = 1 - .2 * min(1, k / 8); o.shake = k > 6; hold_(h, o); h.act, h.i = 'clinch', 1; yield
        keys.say('OUT BEFORE IT DOES'); keys.tap('heavy'); o.shake = 0; h.turns = 4; yield from tear(h, o, 1.25, 22); o.sq = 1; o.stunned = 40; yield from h.away(1); yield from h.stand(26)
    return c.film(go(), n=156)
def c_fight(level):
    c = Field2(ground='lawn'); h = Him2(c, 24, 60, level); a = Mob(c, 84, 60, 'crab'); b = Mob(c, 172, 60, 'collie'); o = Mob(c, 214, 60, 'banger')
    def go():
        keys.say(''); yield from h.stand(6); keys.stick(1); yield from h.go(10); yield from h.go(18, run=True); keys.stick(); keys.tap('light'); yield from latch(h, a); b.speed = 2.6; b.way = lambda: (a.x + 32, 60); keys.tap('light'); yield from turn(h, a, 0, 8); keys.tap('light'); yield from turn(h, a, 1, 8); b.way = None; keys.say('IT IS HIS SHIELD WHILE IT HANGS'); yield from shielded(h, a, b); keys.say(''); h.turns = 4; yield from tear(h, a); gone(a, 1.3, .8)
        yield from h.away(1); b.stunned = 0; b.way = lambda: (h.x + 34, 60); yield from h.stand(3); keys.stick(-1); yield from h.roll(-12, 11); keys.stick(); h.dir = 'right'; keys.tap('light'); b.way = None; yield from h.play(Beat('shiv_run', 0, 3, ang=-20), Beat('shiv_run', 1, 3, ang=6, how='snap', go=12)); keys.say('MISSED: HE STUMBLES ON')
        for k in range(8): h.act, h.i, h.held, h.own = 'run', k // 2, True, (10, -6); h.ang = 40; h.x += 2.2 * (1 - k / 8) * h.f; yield
        h.own = None; h.dir = 'right'; keys.say(''); o.speed = 3.4; o.way = lambda: (h.x + 46, 60); yield from h.away(1); yield from load(h, '', o, per=5); o.way = None; yield from plunge(h, o, 1.2); o.grip = True; h.turns = 2
        for k in range(2): keys.tap('light'); yield from turn(h, o, k + 1, 6, 3)
        h.turns = 5; keys.stick(-1); yield from tear(h, o, 1.7, 22, ropes=3); b.way = None; yield from h.away(1); yield from h.stand(30)
    return c.film(go(), n=230)
def updown(s):                                          # the light chain on one foe above him, a step round it, the same below him
    def film(level):
        c = Field2(ground='grass'); h = Him2(c, 88, 66, level, 'up'); strings(c, h); m = Mob(c, 88, 42, 'crab')
        def chain(d):
            h.dir = d; b = BASE[d]; dy = DIRS[d][1]; h.ang = b; m.stunned = 90; keys.stick(0, dy); yield; keys.stick(); h.weapon.dirt = .5; keys.tap('light')
            if s == 'c':
                yield from latch(h, m)
                for k in range(3): keys.tap('light'); yield from turn(h, m, k, 6 - k, 3)
                h.turns = 4; yield from tear(h, m, 1.0, 12, up=2)
            else:
                P = (('shiv', 0, 8), ('shiv_low', 16, 4), ('shiv_rise', -18, 11)) if s == 'a' else (('shiv_low', 0, 5), ('hook', 14, 10))
                for k, a, up in P: keys.tap('light'); yield from h.stab(m, k, a, wind=(2, 30), hold=2, back=2, up=up, vx=0, on=(lambda q, up=up: Strand(h, q, up, 1.0, 44)) if s == 'a' else None)
                keys.tap('light')
                if s == 'a': yield from h.play(Beat('swing', 3, 11, ang=b, how='both', side=-dy * 18)); keys.tap('light'); yield from rip(c, h, 1.1, pull=1.2, up=2)
                else: yield from wipe(h, m)
            yield from h.away(1); yield from h.stand(1)
        def go():
            nonlocal m
            keys.say('LOOKING UP'); yield from h.stand(3); yield from chain('up'); gone(m, 1.2, .5); m = Mob(c, 100, 104, 'imp', 'left'); m.speed = 2; m.way = lambda: (88, 88); keys.say('AND DOWN'); yield from h.play(Beat('move', 0, 8, side=60 - h.y, show=False)); m.way = None; m.x, m.y = 88, 60 + 26; m.stunned = 90; yield from chain('down'); yield from h.stand(13)
        return c.film(go(), n=dict(a=150, b=122, c=150)[s])
    film.__name__ = f'{s}_updown'; return film
# the change (2026-12-25, mended 2026-12-26): b stays, its heavy rips out what is inside: guts from flesh, cables from a machine. three ways to get them out:
# d nailed: the end is pinned to the ground and the foe backs away from it; e shoulder: he hauls it like a boat; f boot: he kicks the foe off his knife
CUE = []                                                # (frame, word) of the clip being filmed, for cues2.py
def cue(c, w): CUE.append((len(c.sc.frames), w))
MACHINE = ('crab', 'banger', 'grazer', 'collie', 'kite', 'tripod', 'pigeonhole', 'mecha')
def inside(foe): return 'wire' if foe.kind in MACHINE else 'gut'
GUT = {1: ((-13, 4), (-9, 4), (-6, 1), (0, -1), (7, -4), (9, -2), (4, 1), (-2, 3), (-2, 6), (4, 5), (8, 4), (12, 5), (15, 3)),          # how one slack band lies: hairpin folds, uneven, never a ring
       2: ((-21, 1), (-17, 3), (-13, 1), (-6, -3), (1, -5), (2, -2), (-5, 0), (-12, 4), (-10, 6), (-3, 4), (4, 1), (6, -3), (9, -4), (10, 0), (5, 4), (6, 7), (12, 6), (15, 2), (18, 1), (22, 3)),
       3: ((-26, 6), (-22, 6), (-20, 2), (-14, 0), (-6, -3), (0, -6), (3, -4), (-3, 0), (-13, 3), (-17, 6), (-13, 8), (-5, 5), (2, 2), (6, -3), (9, -5), (11, -1), (7, 3), (0, 6), (1, 9), (8, 8), (13, 5), (15, 0), (19, -2), (20, 2), (17, 6), (21, 8), (25, 5), (28, 6))}
WIRES = {1: (('b', 'y'), ('o', 's')), 2: (('n', 'b'), ('b', 'y'), ('o', 's')), 3: (('n', 'b'), ('r', 'o'), ('b', 'y'), ('o', 's'))}
HALF = dict(gut=(15, 22, 28), wire=(18, 23, 25))        # px it takes on the ground to each side
def rest_paths(kind, L, x, y, f, seed=1):
    if kind == 'gut': return [[(x + f * a, y + b) for a, b in GUT[L]]]
    out = []; g = random.Random(seed + L); w = (17, 22, 24)[L - 1]; m = len(WIRES[L])
    for i in range(m): ph = .4 + i * 1.9; a = g.uniform(3.2, 4.4); d = g.uniform(-3, 3); out.append([(x + f * (lerp(-w, w, u) + d), y + 1 + (i - m / 2 + .5) * lerp(.8, 4.4, abs(u - .4) * 1.6) + a * math.sin(ph + u * (4.2 + .9 * i))) for u in (j / 13 for j in range(14))])
    return out
def smooth(P, n=3):                                     # through the points, round
    out = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
        for q in range(n): t = q / n; out.append(tuple(.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    return out + [tuple(P[-1][:2])]
def arc(P):                                             # x, y, px of rope up to here
    out = [(*P[0][:2], 0)]
    for a, b in zip(P, P[1:]): out.append((*b[:2], out[-1][2] + math.dist(a[:2], b[:2])))
    return out
def spread(P, m):                                       # m points at even steps along it
    X = arc(smooth(P, 6)); long = X[-1][2]; out = []; j = 0
    for i in range(m):
        s = long * i / (m - 1)
        while j < len(X) - 2 and X[j + 1][2] < s: j += 1
        a, b = X[j], X[j + 1]; t = min(1, (s - a[2]) / max(.01, b[2] - a[2])); out.append((lerp(a[0], b[0], t), lerp(a[1], b[1], t)))
    return out
def paint(out, own, X, kind, L, seed, st=None, sand=False, off=0, fate=lambda s: 0, wave=lambda s: 0):     # one band of gut or one strand of cable along X; fate(s) 0..1 dried or charred, wave(s) the last gulp that runs through it
    long = X[-1][2] or 1; W = (1.3, 1.4, 1.55)[L - 1] if kind == 'gut' else .8
    for (x0, y0, s0), (x1, y1, s1) in zip(X, X[1:]):
        m = max(1, math.ceil(math.hypot(x1 - x0, y1 - y0) * 1.7))
        for i in range(m):
            t = i / m; x, y, s = lerp(x0, x1, t), lerp(y0, y1, t), lerp(s0, s1, t); f = fate(s)
            if f >= 1: continue
            if kind == 'gut':
                c = s / 8.5 + .35 * math.sin(s * .21 + seed); g = c % 1; j = int(c); wet_ = .16 < g < .74 and f < .2; vein = noise2(j, 8, seed) > .62; r = W * (.72 + .46 * math.sin(g * math.pi) ** .7 + (noise2(j, 3, seed) - .5) * .3) * min(1, .35 + s / 5, .5 + (long - s) / 4) * (1 + .5 * wave(s)) * (1 - .6 * f)
                def tone(u, v):
                    li = -(u * .3 + v)
                    if f > .2: return 'k' if f > .55 else 'w'
                    if li > .3 and wet_: return ('W' if .26 < g < .56 else 'u') if sand else 'W' if L > 1 and .3 < g < .5 else 'e'
                    return 'w' if li < -.42 else ('w', 'r', 'p')[L - 1] if vein and li < .1 and g > .55 else 'u'
            else:
                r = W; bare = min(s, long - s) < 3.2
                def tone(u, v): return 'k' if f > 0 else 'W' if bare and min(s, long - s) < 1.2 else 'o' if bare else st[1] if v < .2 and int(s) % 9 < 6 else st[0]
            q = math.ceil(r + 1.3); XX, YY = round(x), round(y)
            for a in range(XX - q, XX + q + 1):
                for b in range(YY - q, YY + q + 1):
                    u, v = a - x, b - y; e = math.hypot(u, v); at = (a, b)
                    if e <= max(.75, r): out[at] = tone(u / max(.8, r), v / max(.8, r)); own[at] = s + off
                    elif e <= max(.75, r) + 1.02 and (at not in own or abs(own[at] - s - off) > 5 + 2 * r): out[at] = 'k'; own[at] = s + off
def zap(sc, x, y, k, size=1.0, z=0):                    # a spark at a bare end: a torn little star, white at its heart, two frames a shape
    px = {}; r = random.Random(k // 2 + int(x))
    for i in range(5):
        a = i * 1.257 + r.uniform(-.5, .5); l = r.choice((3, 4, 6)) * size
        for q in range(round(l)): b = a + (.5 if q > 2 else 0); px[round(x + math.cos(b) * q), round(y + math.sin(b) * q)] = 'W' if q < l * .5 else 's' if q < l * .8 else 'o'
    [px.update({(round(x) + i, round(y) + j): 'W'}) for i in (-1, 0, 1) for j in (-1, 0, 1) if abs(i) + abs(j) < 2]; lay(sc, px, z or y, 6, True)
WOUND = dict(wolf=(6, 8), imp=(4, 8), crab=(5, 6), collie=(6, 8), ogre=(9, 15))      # px from its middle towards him, px up: its chest or belly
class Innards:
    """what the hook pulls out: a band of gut or strands of cable, nodes (x, y, up) with weight, held at the hook and in the wound. out: px paid out;
    lead: fixed points from the knife on, over his shoulder; give() lets the wound go, drop(x, y) the hook: it lies round x, y; it gulps or sparks once,
    lies life frames, then END frames: guts dry from their ends and the ground drinks them, a spark runs down every cable and it crumbles"""
    END = 23
    def __init__(s, h, foe, size=1.0):
        L = s.L = h.L; s.h, s.foe, s.c, s.kind, s.size = h, foe, h.c, inside(foe), size; s.long = (40, 54, 78)[L - 1] * size; s.out, s.k, s.fall, s.loose, s.slapped, s.y, s.life, s.lead, s.whip, s.pool = 8, 0, None, False, False, foe.y, 22, None, None, None
        s.seed = 1 + (foe.kind == 'wolf') + 2 * L; s.sand = h.c.place in ('sand', 'beach'); s.ropes = [[st, None, None] for st in ((None,) if s.kind == 'gut' else WIRES[L])]; m = (26, 40, 56)[L - 1] if s.kind == 'gut' else 20; A, B = s.hook(), s.wound()
        for r in s.ropes: r[1] = [[lerp(A[q], B[q], j / (m - 1)) for q in range(3)] for j in range(m)]; r[2] = [list(p) for p in r[1]]
        s.T = None; s.c.each.append(s.draw)
    def hook(s):
        if s.lead: return list(s.lead()[-1])
        t = s.h.tip(s.h.weapon.reach * .82); return [t[0], s.h.y, max(0, t[2])]
    def wound(s):
        f = s.foe; a, b = WOUND.get(f.kind, (4, 8)); side = s.h.dir in ('up', 'down') and abs(f.y - s.h.y) > 8; return [f.x + (0 if side else (-1 if f.x > s.h.x else 1) * (a + 10 * abs(f.lean))), f.y + .5, b + f.lift]
    def far(s): return math.dist(s.hook(), s.wound())
    def give(s, kick=2.6):                              # it comes free: the torn end whips after him
        s.loose = True; cue(s.c, f'{s.kind}-gives'); A = s.hook()
        for _, P, Q in s.ropes:
            for j, (p, q) in enumerate(zip(P, Q)): u = (j / (len(P) - 1)) ** 1.3; d = math.hypot(A[0] - p[0], A[1] - p[1]) or 1; q[0] = p[0] - (A[0] - p[0]) / d * kick * u; q[1] = p[1] - (A[1] - p[1]) / d * kick * u; q[2] = p[2] - kick * .3 * u
    def drop(s, x, y, f=1):                             # where it is to lie; the torn end keeps its side
        s.loose = True; s.fall = 0; s.lead = None; s.whip = None; s.y = y; cue(s.c, f'{s.kind}-let-go'); P0 = s.ropes[0][1]; f = 1 if P0[-1][0] > P0[0][0] else -1; h = HALF[s.kind][s.L - 1] + 2; x = s.x = max(h + 2, min(174 - h, x)); s.T = [spread(p, len(r[1])) for p, r in zip(rest_paths(s.kind, s.L, x, y, f, s.seed), s.ropes)]
    def left(s): return 999 if s.fall is None else s.life + s.END - s.fall
    def step(s):
        A, B = None if s.fall is not None else s.hook(), None if s.loose else s.wound()
        for i, (_, P, Q) in enumerate(s.ropes):
            m = len(P); seg = max(.4, s.out / (m - 1)); C = B and [B[0], B[1], B[2] + (0, 2, -2, 1)[i]]
            if s.whip and A:                            # he throws it over his head: its end comes last
                for j, p in enumerate(P): p[:] = s.whip(j / (m - 1), i, A)
                Q[:] = [list(p) for p in P]; continue
            if A and B and math.dist(A, B) > s.out * .96:    # taut: a line, a little heavy in the middle
                for j, p in enumerate(P): u = j / (m - 1); low = (1.4 + 1.7 * i + max(0, math.dist(A, B) - 26) * .07) * 4 * u * (1 - u); p[:] = [lerp(p[a], lerp(A[a], C[a], u) - low * (a == 2), .7) for a in range(3)]
                Q[:] = [list(p) for p in P]; continue
            for _ in range(2):
                for j, (p, q) in enumerate(zip(P, Q)):
                    k = .35 if p[2] <= 0 else .95; v = [(p[a] - q[a]) * k for a in range(3)]; q[:] = p; p[0] += v[0]; p[1] += v[1]; p[2] = max(0, p[2] + v[2] - .14)
                    if s.fall is not None: w = min(.34, .05 + .02 * s.fall) if p[2] > 1 else .3; p[0] += (s.T[i][j][0] - p[0]) * w; p[1] += (s.T[i][j][1] - p[1]) * w
                if s.fall is None:
                    for _ in range(16):
                        if A: P[0][:] = A
                        if B: P[-1][:] = C
                        for p, q in zip(P, P[1:]):
                            d = math.dist(p, q)
                            if d > seg: e = (d - seg) / d * .5; [(p.__setitem__(a, p[a] + (q[a] - p[a]) * e), q.__setitem__(a, q[a] - (q[a] - p[a]) * e)) for a in range(3)]
                    if A: P[0][:] = A
                    if B: P[-1][:] = C
    def draw(s, sc, t):
        s.k += 1; F = s.fall = None if s.fall is None else s.fall + 1; F = F or 0
        if F > s.life + s.END: return
        if F < 26: s.step()
        P = s.ropes[0][1]
        if F and not s.slapped and sum(p[2] < 1 for p in P) > .6 * len(P): s.slap()
        q = max(0, F - s.life) / s.END; beat = F - 14; out, own = {}, {}; done = []; taut = s.fall is None and not s.loose and s.far() > s.out * .93; slack = 0 if taut or s.whip or F else max(0, min(2.6, (s.out / max(1, s.far()) - 1) * 9)) if not s.loose else 1.5; mid = sum(p[0] for p in P) / len(P)
        if F == s.life + 1: cue(s.c, 'guts-dry-up' if s.kind == 'gut' else 'spark-runs-along')
        for i, (st, P, _) in enumerate(s.ropes):
            X = [((lerp(p[0], mid, .16 * q) if s.kind == 'gut' else p[0]) + (.5 * math.sin(s.k * 2.3 + j) if taut and s.h.tremble else 0), p[1] - p[2] + slack * math.sin(j * .9 + i * 2 + s.seed) * min(1, j / 4, (len(P) - 1 - j) / 4)) for j, p in enumerate(P)]
            if s.lead and s.fall is None: X = [(a[0], a[1] - a[2] + i * .8 - .6) for a in s.lead()[:-1]] + X
            X = arc(smooth(X, 2)); long = X[-1][2]; half = long / 2; wave = (lambda e, b=beat / 9 * long: max(0, 1 - abs(e - b) / 6)) if s.kind == 'gut' and 0 <= beat <= 9 else lambda e: 0; go = q * 1.5 - i * .08
            fate = (lambda e, h=half: 0 if q <= 0 else max(0, min(1, q * 1.7 - (1 - abs(e - h) / h) * .75))) if s.kind == 'gut' else (lambda e, l=long, g=go: float(q > 0 and e < g * l) * .5)
            paint(out, own, X, s.kind, s.L, s.seed, st, s.sand, i * 1000, fate, wave); done.append((X, long, go))
        if s.kind == 'gut' and s.fall is None and s.L > 1 and not s.whip: hang(out, done[0][0][::2], s.L, s.k, s.seed, s.y)
        if s.fall is None and not s.loose: x, y, u = s.wound(); [out.__setitem__((round(x) + a, round(y - u) + b), v) for a, b, v in ((-1, -2, 'k'), (0, -2, 'k'), (-2, -1, 'k'), (1, -1, 'k'), (-2, 0, 'k'), (1, 0, 'k'), (-1, 1, 'k'), (0, 1, 'k'), (-1, -1, 'r'), (0, -1, 'e' if s.kind == 'gut' else 'W'))]
        if s.kind == 'wire' and q > 0:                   # behind the running spark it is char, and the char falls to crumbs
            for p in list(out): i, e = divmod(own[p] + 5, 1000); X, long, go = done[min(len(done) - 1, int(i))]; b = go - (e - 5) / max(1, long); 0 < b < .12 and noise2(*p, s.k // 2) > .5 and out.__setitem__(p, 'o'); b > .16 and soft(*p, 11) < (b - .1) * 2.4 and out.pop(p)
        if F > 5 and s.slapped: s.wetness(sc, out, q); sc.flat(Cell(out), 0, 0)
        else: lay(sc, out, max(s.h.y, s.foe.y if not s.loose else 0), .7 if s.h.dir != 'up' else -.5)
        if s.kind == 'gut' and F and 0 < q < .7 and s.k % 4 == 0: X = done[0][0]; p = X[R.randrange(len(X))]; s.c.puff(p[0], s.y, max(1, s.y - p[1] + 2), 1.6 + .3 * s.L, 'euw' if not s.sand else 'Wuw', 15, vu=.55, vx=.1, grow=1.5)
        if s.kind == 'wire':
            for i, (X, long, go) in enumerate(done):
                if s.loose and F < 8 and s.k % 3 == i % 3: zap(sc, X[-1][0], X[-1][1], s.k, .7, s.y + 4)
                if 14 <= F < 20 and i < 2: zap(sc, X[-1 if i else 0][0], X[-1 if i else 0][1], s.k, .8 + .1 * s.L, s.y + 4)
                if 0 < go < 1: x, y, _ = min(X, key=lambda p: abs(p[2] - go * long)); zap(sc, x, y, s.k + i, .75, s.y + 4); (s.k + i) % 3 == 0 and s.c.puff(x, s.y, max(1, s.y - y + 2), 2.6, 'nnk', 14, vu=.4)
        if F == 14: cue(s.c, 'one-gulp' if s.kind == 'gut' else 'sparks-at-the-ends')
    def wetness(s, sc, out, q):                         # the ground under it: a shade for cables, for guts a wet stain that is wider than they are and stays a moment longer
        if s.kind == 'wire': sc.flat(Cell(shade(out, s.c)), 0, 0) if q <= 0 else None; return
        if s.pool is None or q <= 0: s.pool = {(x + a, y + b) for x, y in out for a, b in ((0, 1), (0, 2), (2, 1), (-2, 1), (1, 2), (-1, 0), (1, 0)) if soft(x + a, y + b, 21) > (.42 if b < 2 else .55)}
        g = max(0, q - .55) * 2.2; dry = ('u', 'o') if s.sand else ('w', 'g'); sc.flat(Cell({p: dry[0] if soft(*p, 17) > g + .18 or g <= 0 else dry[1] for p in s.pool if soft(*p, 17) > g}), 0, 0)
    def slap(s):                                        # it hits the ground, heavy and wet, or rattling
        s.slapped = True; P = s.ropes[0][1]; m = len(P); s.c.jolt = max(s.c.jolt, s.L); cue(s.c, f'{s.kind}-slaps-down')
        if s.kind == 'gut': [Clot(s.c, P[j][0], P[j][1], 1, R.uniform(-1, 1), R.uniform(-.2, .2), R.uniform(1, 1.9), .8 + .2 * s.L, min(2, s.L), 20) for j in range(2, m, m // (1 + s.L))]
        else: [s.c.burst('steel', P[j][0], P[j][1], 1, 1, 1.2, lift=1.5, shape='shard', rest=16, streak=0, life=16) for j in range(2, m, m // (1 + s.L))]
def spray(c, x, y, up, L, way, n=0, power=1.0):          # what flies with it: a few drops, the big one first, back to where he pulls
    for i in range(n or 2 + L): a = math.radians(way + R.uniform(-24, 24)); p = power * R.uniform(1.1, 2.1); Clot(c, x, y + R.uniform(-1, 1), up, math.cos(a) * p, 0, -math.sin(a) * p, (.8 + .2 * L) * (1.3 if not i else .8), L, 26)
def shade(out, c): return {(x, y + 1): 'g' if c.place not in ('sand', 'beach') else 'u' for (x, y) in out if (x, y + 1) not in out}
def hang(out, X, L, t, seed, ground):                   # what clings to it while it is in the air: threads below it
    S = set(); n = len(X)
    for i in range(3, n - 2, 5):
        x, y, s = X[i]
        if noise2(i, 2, seed) > .6: drip(S, x, y + 1, min(ground + 2 - y, (3 + 2 * L) * noise2(i, 4, seed) * (.8 + .2 * math.sin(t * .3 + i))), .7 + .2 * L, 0)
    for p, v in wet(S, 1, seed, False).items(): out.setdefault(p, v)
class Reeler(Knife):                                    # nothing drips off it down his own back
    def live(s, h):
        if h.dir == 'up' or s.sunk: s.t += 1; s.shine -= 1
        else: super().live(h)
class Him3(Him2):                                       # he carries it always, lowered before him; tilt: px his head is ahead of his feet when he throws his weight into it
    def __init__(s, c, x, y, l, dir='right'): super().__init__(c, x, y, l, dir); s.weapon = Reeler(l); s.held = True; s.ang = s.rest(); s.tilt = 0
    def px(s): q = super().px(); return q if not s.tilt else {(x + round(s.f * s.tilt * max(0, -y) / 20), y + (1 if y < -12 and abs(s.tilt) > 3 else 0)): v for (x, y), v in q.items()}
    def rest(s): return dict(up=-60, down=62).get(s.dir, 46)
    def low(s): return (6, -8) if s.dir in ('left', 'right') else None
    def stand(s, n, dir=None):
        if dir and dir != s.dir: s.dir = dir; s.ang = s.rest()
        for k in range(n): s.act, s.held, s.own, s.shift = 'idle', True, s.low(), (0, 0); s.tilt *= .6; s.ang = lerp(s.ang, s.rest() + 2.5 * math.sin(s.t * .15), .35); yield
    def away(s, n=2): yield from s.stand(n)
    def go(s, dx=0, dy=0, run=False):
        s.toward(s.x + dx, s.y + dy); d = math.hypot(dx, dy); n = max(1, round(d / (3.5 if run else 2)))
        for k in range(n): s.act, s.held, s.own, s.shift = 'run' if run else 'move', True, s.low(), (0, 0); s.x += dx / n; s.y += dy / n; s.i = k * (5 if run else 4) // 12 % 6; s.ang = lerp(s.ang, s.rest() - 14 * run, .3); yield
        s.act = 'idle'
def pose(h, act, i, own=None, ang=None, k=.45): h.act, h.i, h.held, h.own, h.shift = act, i, True, own, (0, 0); h.ang = h.ang if ang is None else lerp(h.ang, ang, k)
def faces(foe, h): foe.dir = 'left' if foe.x > h.x else 'right'
def pain(foe, h, step=0):                               # the frame it has that shows its chest, its head to him; step: it walks, back or forth
    foe.grip = True; faces(foe, h); foe.steps += step; foe.stunned = 0 if step or foe.kind in ('imp', 'ogre') else 60; foe.show = 'wind' if foe.kind == 'imp' and not step else None; foe.way = foe.way or (lambda: None); foe.held_ = False
def hooked(h, foe, size=1.0, sunk=False):               # in to the grip, half a turn, the hook bites; then a first small loop comes out on its point
    c, L, f, w = h.c, h.L, h.f, h.weapon; faces(foe, h); far = foe.w * .5 + 19; foe.way = None
    if not sunk: cue(c, 'stab'); yield from h.stab(foe, 'stab', 4, wind=(5, 30), hold=1, back=1, up=foe.high, vx=0)
    w.sunk = True; x = h.x; pain(foe, h); cue(c, 'hook-bites')
    for k in range(3 if sunk else 5): h.x = lerp(x, foe.x - f * far, min(1, (k + 1) / 3)); h.ang = 4 + 26 * math.sin((k + 1) * 1.2); pose(h, 'twist', 1 + k // 3, (10, -10)); w.roll += .8; foe.sq = 1 - .08 * (k % 4 < 2); foe.lean = .12 * math.sin((k + 1) * 1.2); k == 1 and spray(c, foe.x - 6 * f, foe.y, foe.high, L, -90 - 50 * f, 2); yield
    w.sunk = False; w.roll = 0; foe.sq = 1; w.dirt = .3; I = Innards(h, foe, size); cue(c, f'first-{I.kind}'); foe.flash = 1
    for k in range(5): h.x -= f * (3.4, 3.2, 2.4, 1.6, 1)[k]; pose(h, 'back', 1, (8, -11), -4, .8); foe.lean = -.2 * f * math.sin((k + 1) / 5 * math.pi * .8); I.out = max(9, I.far() * 1.15); yield
    foe.lean = -.08 * f; return I
def over(foe, way=0, rest=14):                          # what is left of it breaks up and is off the ground in a second, no smoke of its own
    if foe.hidden: return
    wire = inside(foe) == 'wire'; cue(foe.c, 'foe-breaks'); foe.way = None; shatter(foe.c, foe, 7, 1.0, None, 1.5, rest, 3, way); foe.c.dust(foe.x - 4, foe.y, 3, -1); foe.c.dust(foe.x + 4, foe.y, 3, 1); wire and foe.c.burst('steel', foe.x, foe.y, 4, 3, 1.4, lift=1.6, shape='shard', rest=rest, streak=0, life=20)
def emptied(foe, how, way=1, lie=13):                   # what is left of a small one: 1 it sinks down, 2 it goes over, 3 it folds up, there is nothing in it any more
    foe.stunned = 0 if foe.kind == 'imp' else 200; foe.show = None; foe.grip = True; foe.shake = 0; foe.lean = 0; foe.sq = 1; c = foe.c; cue(c, 'foe-goes-down')
    if how < 3:
        for k in range(8): q = EASE['into']((k + 1) / 8); foe.turn = way * (20 if how == 1 else 84 if foe.kind == 'imp' else 26) * q; foe.sq = 1 - (.42 if how == 1 or foe.kind != 'imp' else 0) * q; foe.lift = (0, 7)[how - 1] * math.sin(q * math.pi); yield
        c.thud(foe.x, foe.y, .3 + .15 * how)
        for _ in range(lie): yield
        foe.turn = 0; over(foe, .4 * way, lie)
    else:
        was, low = foe.cell, .5 if foe.big else .4; foe.fold = 1; foe.cell = lambda: squash(was(), 1.2 - .2 * foe.fold, foe.fold)      # its own last frame sinks together, no wider than it was
        for k in range(11): q = EASE['both']((k + 1) / 11); foe.fold = 1 - (1 - low) * q; foe.lean = way * .3 * math.sin(q * math.pi) + .1 * math.sin(k * 1.4); yield
        foe.lean = 0
        for k in range(lie): foe.fold -= .008; yield
        over(foe, 0, lie)
def torn(h, foe, I, kick=2.6, power=1.0): I.out = max(I.out, I.far()); I.give(kick); h.c.jolt = h.L + 1; h.c.stop = 1; foe.flash = 2; a, b = WOUND.get(foe.kind, (4, 8)); s = -1 if foe.x > h.x else 1; spray(h.c, foe.x + s * a, foe.y, b + 2, h.L, -90 + 50 * s, 0, 1.2 * power)
def between(h, foe, I):                                 # it falls between the two and touches neither; how far he has to step off for that
    F = 1 if foe.x > h.x else -1; w = HALF[I.kind][h.L - 1]; x = foe.x - F * (w + 13); I.drop(x, h.y + 3); return max(0, w + 15 - abs(I.x - h.x))
def pay(I, slack=1.0): I.out = min(I.long, max(I.out, I.far() * slack)); return I.far() >= I.long * .97
# d: nailed down. the end goes into the ground with the knife, he kneels on it; the foe backs away from him and empties itself
def nailed(h, foe, I, held=False, trip=None):
    c, L, f, w = h.c, h.L, h.f, h.weapon; keys.stick()
    for k in range(3): pose(h, 'chop', 0, (6, -19), -40, .7); h.x -= f * 1.2; pay(I, 1.15); yield
    for k in range(2): pose(h, 'plunge', 1 + k, (9, -12 + 5 * k), 76, .85); h.tilt = 2 * (k + 1); pay(I, 1.2); yield
    if trip: c.go(trip())
    x, y, _ = h.tip(); mark(c, x, h.y + 1, 2.6, 1, 0, 60); c.thud(x, h.y, .4 + .15 * L); c.jolt = 1 + L; c.burst('stone', x, h.y, 1, 3 + L, 1.5, lift=1.8, shape='chip', rest=24, streak=0, life=22); cue(c, 'nailed-to-the-ground'); kneel = lambda: pose(h, 'plunge', 2, (9, -6), 74 + 3 * math.sin(h.t * .9), .9)
    for k in range(3): kneel(); foe.shake = 1; pain(foe, h); yield
    foe.shake = 0; keys.say(('IT BACKS AWAY AND EMPTIES ITSELF', 'IT BACKS AWAY AND EMPTIES ITSELF', 'IT BACKS AWAY, THE NEXT ONE TRIPS')[L - 1] if not held else 'HELD: IT RUNS FROM THE KNIFE'); cue(c, 'foe-backs-away'); k = 0; v = (2.2, 2.8, 3.7)[L - 1] * (1.5 if held else 1)
    while I.far() < I.long * .97 and 8 < foe.x < 168:
        kneel(); foe.x += f * v * min(1, .3 + k * .12) * (.55 + .45 * (k % 6 < 4)); pain(foe, h, -1 if k % 2 else -2); foe.lean = .1 * f; I.out = min(I.long, max(I.out, I.far() * 1.22)); k % 5 == 2 and Clot(c, foe.x - f * 6, foe.y, 6, -f * .4, 0, .6, .8 + .2 * L, L, 26); k += 1
        yield
    I.out = I.long; cue(c, 'rope-at-its-end')
    for k in range(7 if trip else 5): kneel(); h.tremble = 1; pain(foe, h, -1 if k % 2 else 1); foe.x += f * (.5 if k % 2 else -.5); foe.lean = .22 * f; h.tilt = 3; I.out = I.far() * .99; yield
    h.tremble = 0
    if L > 1 or held:                                   # level 2 on: he wrenches the knife round and it is jerked off its feet towards him
        for k in range(4): pose(h, 'plunge', 2, (6 - k, -7 - k), 74 + 14 * k, .9); h.tilt = -k; foe.x -= f * (1, 4, 5, 3)[k]; pain(foe, h); foe.lean = -.3 * f; I.out = I.far(); yield
    torn(h, foe, I); c.go(emptied(foe, min(3, L + held), -f if L > 1 or held else f))
    for k in range(3): kneel(); yield
    go = between(h, foe, I); x0 = h.x
    for k in range(8): pose(h, 'plunge' if k < 3 else 'swing', 3, (8, -8 - min(k, 3)), 40, .4); h.tilt *= .7; h.x = x0 - f * go * EASE['both']((k + 1) / 8); yield
# e: over the shoulder. he turns his back on it, the rope over his near shoulder, both fists before his chest, and leans into it like a man who hauls a boat
def strap(h):                                           # from his fists over the shoulder down his back: x, y, up
    t = lambda a, b: (h.x + h.f * (a + h.tilt * b / 20), h.y, b + h.lift); return [t(8, 8), t(5, 9), t(1, 10.5), t(-4, 10.5), t(-8, 9)]
def fists(h, i=1, act='drag'): pose(h, act, i, (8 + round(h.tilt * .45), -8), 62, .8)
def shoulder(h, foe, I, held=False, war=0, lash=None):
    c, L = h.c, h.L; f = h.f; g = 1.2 if held else 1; w = h.weapon; d = 'left' if f > 0 else 'right'; keys.stick(-f); cue(c, 'turns-his-back')
    for k in range(2): h.dir = 'down'; pose(h, 'twist', 1, (9 * f, -11), 0 if f > 0 else 180, 1); h.x -= f * 1.5; pay(I, 1.2); yield
    h.dir = d; h.ang = 40; I.lead = lambda: strap(h)
    def strain(n, to):
        cue(c, 'boots-dig-in')
        for k in range(n): h.tilt = lerp(h.tilt, to, .5); fists(h); h.tremble = int(k > 0); h.x -= f * .5; pain(foe, h); foe.lean = -.1 * f; foe.shake = int(k > 1); I.out = I.far(); k % 3 == 1 and c.dust(h.x + 4 * f, h.y, 2 + L, f); yield
        h.tremble = 0; foe.shake = 0
    def heave(n, go, drag, at=None, ease='out'):        # he goes go px, the foe comes drag px behind; at: the frame it tears
        x0, y0 = h.x, foe.x; cue(c, 'heave')
        for k in range(n):
            q = EASE[ease]((k + 1) / n); h.x = x0 - f * go * q; h.tilt = lerp(h.tilt, 5 if at is None or k < at else 1.5, .4); fists(h, (k // 2) % 6, 'run')
            if not I.loose: foe.x = y0 - f * drag * q; pain(foe, h, 1); foe.lean = -.24 * f * math.sin((k + 1) / n * math.pi); I.out = I.far() if not at else max(I.far(), I.out); drag and k % 3 == 0 and c.dust(foe.x, foe.y, 3, f)
            else: I.out = min(I.long, I.out + 4)
            if at is not None and k == at: torn(h, foe, I, 3.4); foe.big and not getattr(foe, 'empties', False) or c.go(emptied(foe, min(3, L + held), -f, 5 if foe.big else 13))
            yield
    if L == 1: yield from strain(5, 6); yield from heave(11, 46 * g, 3, 4)
    elif war:                                           # a big one is not dragged: it heaves back and he slides with his heels in, then he wins it again and a jerk more comes out
        yield from strain(4, 6); yield from heave(7, 16, 0)
        for r in range(war):
            for k in range(11): q = EASE['both']((k + 1) / 11) - EASE['both'](k / 11); h.tilt = lerp(h.tilt, 2, .3); fists(h, 0); h.tremble = 1; h.x += f * (15 + 3 * r) * q; foe.x += f * 5 * q; pain(foe, h, 1); foe.lean = .11 * f * math.sin((k + 1) / 11 * math.pi); I.out = I.far(); k == 0 and cue(c, 'it-pulls-back'); k % 3 == 1 and (c.dust(h.x - 5 * f, h.y, 3, -f), mark(c, h.x - 4 * f, h.y + 1, 2.2, 1, 0, 40)); yield
            yield from strain(4, 6); foe.flash = 1; c.jolt = 2; gush(c, foe.x - f * 9, foe.y, 16, L, -90 - 50 * f, .8); yield from heave(6, 21 + 3 * r, 0)
        yield from strain(4, 7); yield from heave(10, 30, 0, 3)
    elif L == 2: yield from strain(4, 6); yield from heave(12, 27 * g, 20 * g, None, 'both'); yield from strain(3, 7); yield from heave(8, 24 * g, 4, 2)      # it is dragged along behind him and goes down at his heels
    else:
        yield from strain(4, 6); yield from heave(6, 15 * g, 7); yield from strain(4, 7); yield from heave(5, 10, 3, 2)
        if lash:                                        # level 3: he does not let go, it goes on over his head and comes down on the next one
            w.dirt = 1; I.lead = None; cue(c, 'swung-over-his-head'); n = 7; F = -f; long = 60; T = [172]
            def whip(u, i, A): a = math.radians(T[0] + 62 * u * math.sin(min(1, (T[0] + 40) / 200) * math.pi) + 5 * i * u); r = long * u; return [A[0] + F * math.cos(a) * r, A[1], max(0, A[2] + math.sin(a) * r * .55)]
            I.whip = whip; I.out = I.long
            for k in range(n): T[0] = lerp(172, -14, EASE['into']((k + 1) / n)); pose(h, 'lift' if k < 5 else 'swing', 1 if k < 5 else 2, (lerp(2, 9, k / 6), -23 if k < 5 else -14), lerp(-140, 10, k / 6), .9); h.tilt = lerp(h.tilt, -2 if k < 4 else 5, .5); yield
            lash(); c.jolt = 5; c.stop = 2; keys.stick(); I.drop(h.x + F * 37, h.y + 4)
            for k in range(8): pose(h, 'swing', 3, (9, -9), 34, .4); h.tilt *= .75; h.x -= F * .3; yield
            return
    keys.stick(); x0 = h.x; go = between(h, foe, I); n = max(4, round(go / 3))
    for k in range(n): h.x = x0 - f * go * EASE['out']((k + 1) / n); h.tilt *= .75; pose(h, 'run' if k < n - 2 else 'idle', (k // 2) % 6 if k < n - 2 else 0, (7, -9), 46); yield
def shoulder_v(h, foe, I, dx=0):                        # the same with it above or below him: he turns away and walks, the rope over the shoulder on its side, never down his back
    c, L = h.c, h.L; dy = DIRS[h.dir][1]; d = 'down' if dy < 0 else 'up'; keys.stick(0, -dy); on = (-9, -11) if dy < 0 else (10, -13); back = -97 if dy < 0 else 60; cue(c, 'turns-his-back')
    h.dir = 'left' if dy < 0 else 'right'; pose(h, 'twist', 1, (6, -11), 200 if dy < 0 else 40, 1); yield; yield
    h.dir = d; h.ang = back
    for p in range(2):
        go = ((6, 14), (8, 27 if dy < 0 else 20), (10, 22))[L - 1][p]; n = (3, 5)[p]; cue(c, 'boots-dig-in')
        for k in range(n): pose(h, 'drag', 1, on, back); h.tremble = int(k > 0); I.out = I.far(); foe.shake = p; yield
        h.tremble = 0; foe.shake = 0; n = (5, 9)[p]; cue(c, 'heave')
        for k in range(n):
            q = EASE['out']((k + 1) / n) - EASE['out'](k / n); pose(h, 'run', (k // 2) % 6, on, back); h.y -= dy * go * q; h.x += dx * q; I.out = min(I.long, I.out + 4) if I.loose else I.far()
            if not I.loose: foe.steps += 1; foe.y -= dy * (2 if k == 1 else .8 if k == 2 else 0)
            if p and k == 3: torn(h, foe, I, 3); c.go(emptied(foe, 1, 0))
            yield
    keys.stick(); I.drop(h.x + (6 if dy < 0 else -8), foe.y + (15 if dy < 0 else -19))
    for k in range(6): pose(h, 'swing', 3, None, h.rest(), .5); yield
# f: the boot. his foot against it and it flies off the knife; what stays on the hook is drawn out between the two
def shoe(h, foe, reach):                                # his leg out against it: thigh up, knee, shin, the boot's sole flat on its body; reach() px from his middle
    def d(sc, t):
        r = reach()
        if r is None: return
        f = h.f; X, Y = round(h.x), round(h.y - h.lift); r = round(r); px = {}; K = (max(4, min(9, r * .45)), -12 if r > 12 else -10); S = set(); coat = ('r', 'u', 'r')[h.L - 1]
        cord(S, [(1, -6), K], lambda u: 2.7 - .9 * u); px.update({(X + f * x, Y + y): (coat if x < K[0] - 2 and y < -7 else 'u' if (x, y - 1) not in S else 'w') for x, y in S}); S.clear()      # the thigh, broad, the knee up
        cord(S, [(K[0], K[1] + 1), (r - 4, -7)], lambda u: 1.5 - .6 * u); px.update({(X + f * x, Y + y): 'n' if (x, y - 1) in S else 'b' for x, y in S})
        for i in range(-5, 0):                          # the boot: heel down, toe up, its sole flat on the foe
            for j in range(-12 if i > -4 else -8, -3): px[X + f * (r + i), Y + j] = 'k' if i == -1 else 's' if i == -3 and j < -8 else 'u' if i < -1 else 'w'
        lay(sc, ink(px), h.y, 1.6)
    h.c.each.append(d)
def boot(h, foe, I, held=False, bowl=None):
    c, L, f = h.c, h.L, h.f; hold = (7, -16); on = [None]; gap = lambda: abs(foe.x - h.x) - WOUND.get(foe.kind, (4, 8))[0] - 1; cue(c, 'leans-back')
    shoe(h, foe, lambda: on[0])
    for k in range(3): pose(h, 'back', 0, hold, -10); h.x += f * (0, 1, 2)[k]; h.tilt = -k; pain(foe, h); I.out = max(8, I.far() * 1.04); yield
    cue(c, 'boot-goes-up'); x = h.x; to = foe.x - f * 21
    for k in range(6): h.x = lerp(x, to, min(1, (k + 1) / 3)); on[0] = lerp(6, gap(), min(1, (k + 1) / 3)); pose(h, 'back', 2, hold, -12); h.tilt = lerp(h.tilt, -3.5, .4); foe.sq = 1 - .03 * k; foe.lean = -.03 * f * k; h.tremble = int(k > 2); I.out = max(8, I.far() * 1.03); yield
    h.tremble = 0; foe.sq, foe.lean = 1, 0; cue(c, 'kick'); foe.flash = 2; c.stop = 2; c.jolt = 2 + L; c.dust(foe.x - 6 * f, foe.y, 5, -f); spray(c, foe.x - f * 5, foe.y, foe.high, L, -90 - 30 * f, 0, 1.2); x0, y0 = h.x, foe.x; far = I.long - (abs(foe.x - h.x) - 12); n = (9, 11, 13)[L - 1]
    for k in range(n):
        q = EASE['out']((k + 1) / n); pain(foe, h); foe.x = y0 + f * far * q; foe.lift = (7, 10, 13)[L - 1] * math.sin(q * math.pi); foe.lean = .25 * f; on[0] = (gap() if k < 1 else (20, 19, 16, 11)[k - 1]) if k < 5 else None; pose(h, 'back', 2 if k < 5 else 0, hold, -14); h.tilt = lerp(h.tilt, 0, .2); h.x = x0 - f * 12 * q; I.out = min(I.long, max(I.out, I.far() * (1.02 + .012 * k)))
        if bowl and k == n - 5: bowl()
        yield
    foe.lift = 0; I.out = I.long; cue(c, 'rope-at-its-end')
    if L == 2:                                          # level 2: it hangs on its own rope like a dog on a chain and is snatched back
        for k in range(3): pose(h, 'back', 0, hold, -10); h.tremble = 1; h.tilt = -3; foe.lean = .3 * f; I.out = I.far() * .99; yield
        h.tremble = 0
        for k in range(4): pose(h, 'back', 2, (3, -17), -20); foe.x -= f * (5, 5, 3, 2)[k]; foe.lift = (3, 5, 3, 0)[k]; foe.lean = -.35 * f; h.x -= f; I.out = I.far(); yield
    else:
        for k in range(3): pose(h, 'back', 0, hold, -10); h.x -= f * .6; foe.lean = .15 * f; yield
    torn(h, foe, I, 1.6); c.go(emptied(foe, min(3, L + held), -f if L == 2 else f))
    for k in range(4): pose(h, 'back', 2, (6, -14), -30); I.out = I.long; yield
    go = between(h, foe, I); x0 = h.x
    for k in range(6): pose(h, 'swing', 2 if k < 2 else 3, (9, -9), 30, .4); h.x = x0 - f * go * EASE['both']((k + 1) / 6); h.tilt *= .6; yield
def torn_out(h, foe, size): foe.vx = 0; h.weapon.sunk = False; cue(h.c, 'wrenched'); I = yield from hooked(h, foe, size, True); return I
WAYS = dict(d=nailed, e=shoulder, f=boot)
def last(h, n):                                         # he stands until the clip ends
    while len(h.c.sc.frames) < n - 2: yield from h.stand(1)
def dirty(foe, L, f): smeared(foe, L, f); foe.streak.update(reveal=1.1, life=999)       # set b's streak, already wiped on it
def fresh(): CUE.clear(); R.seed(7); random.seed(7)      # the same film every time, so the cues stay true
def tripped(foe, f, n=30, dy=0):                              # it goes over what lies or hangs in its way, on its face, and gets up again
    c = foe.c; foe.way = None; foe.grip = True; foe.stunned = 0; cue(c, 'next-one-trips'); flat = 80 if foe.kind == 'imp' else 30
    for k in range(8): q = (k + 1) / 8; foe.x += f * 2.4 * (1 - q * .6); foe.y -= dy / 8; foe.turn = f * flat * EASE['into'](q); foe.lift = 6 * math.sin(q * math.pi); yield
    c.thud(foe.x, foe.y, .5)
    for k in range(n): foe.shake = int(k > n - 6); yield
    foe.shake = 0
    for k in range(5): foe.turn = f * flat * (1 - (k + 1) / 5); yield
    foe.turn = 0; foe.grip = None
CAST = {1: ('crab', 'wolf'), 2: ('imp', 'collie'), 3: ('crab', 'imp')}      # tapped, held: every pair of level and matter is seen once a set
TELL = dict(d='HEAVY: ITS END IS NAILED TO THE GROUND', e='HEAVY: HIS BACK TO IT, OVER THE SHOULDER', f='HEAVY: A BOOT, AND IT FLIES OFF THE KNIFE')
MORE = dict(d=('HELD: DEEPER, FASTER',) * 3, e=('HELD: A LONGER ONE',) * 3, f=('HELD: DEEPER, AND KICKED FARTHER',) * 3)
def heavy(s):                                           # tapped on one foe, held on the next
    def film(level):
        fresh(); L = level; c = Field2(ground=('lawn', 'beach', 'grass')[L - 1]); X = dict(d=(56, 48, 36), e=(122, 130, 128), f=(60, 50, 38))[s][L - 1]; h = Him3(c, X, 60, L); h.weapon.dirt = .6; way = WAYS[s]; k1, k2 = CAST[L]; f2 = -1 if s == 'e' else 1
        a = Mob(c, X + 34, 60, k1); b = Mob(c, 178 if f2 > 0 else -6, 60, k2, 'left' if f2 > 0 else 'right'); dirty(a, L, 1); dirty(b, L, f2); more = {}; out = lambda x: setattr(b, 'way', lambda: (x, 60))
        if L == 3 and s == 'e': b.x = 6; more['lash'] = lambda: (setattr(b, 'flash', 2), c.go(tripped(b, -1, 26)))
        if L == 3 and s == 'd':
            b.x, b.y = 100, 118; b.speed = 2.6
            def trip():                                 # it runs for him and does not see what is stretched there
                b.way = lambda: (h.x + 46, 52)
                while b.y > 65: yield
                yield from tripped(b, -1, 18, 22)
            more['trip'] = trip
        if L == 3 and s == 'f': b.x = 134; b.w = 9; more['bowl'] = lambda: (setattr(b, 'flash', 2), setattr(b, 'x', b.x + 4), c.go(tripped(b, 1, 26)))
        def go():
            keys.say(TELL[s]); yield from h.stand(4); keys.tap('heavy'); I = yield from hooked(h, a); 
            if L == 3 and s == 'e': b.speed = 1.6; out(37)
            yield from way(h, a, I, **more)
            keys.say('MACHINES HAVE CABLES' if I.kind == 'wire' else 'FLESH HAS GUTS'); faces_ = 'right' if f2 > 0 else 'left'; I.life = 12 if L == 3 and s == 'd' else 17
            while I.left() > (20 if s == 'd' else 16): yield from h.stand(1, faces_ if I.left() < 26 else 'right' if I.x > h.x else 'left')
            yield from load(h, MORE[s][L - 1], b, per=4); b.way = None; faces(b, h); cue(c, 'chalkboard'); yield from plunge(h, b); J = yield from torn_out(h, b, 1.3 if L < 3 else 1.12); J.life = 14 if s == 'd' and L > 1 else 20; yield from way(h, b, J, True); keys.say('IT LIES THERE UNTIL THE GROUND HAS IT' if J.kind == 'gut' else 'IT LIES THERE AND BURNS DOWN'); yield from last(h, 210)
        return c.film(go(), n=210)
    film.__name__ = f'{s}_heavy'; return film
def e_big(level):
    fresh(); c = Field2(ground='sand'); h = Him3(c, 66, 66, level); h.weapon.dirt = .6; o = Mob(c, 132, 66, 'ogre'); dirty(o, level, 1)
    def go():
        keys.say('THE BIG ONE IS NOT DRAGGED'); yield from h.stand(5); keys.stick(1); yield from h.go(18); keys.stick(); keys.tap('heavy'); I = yield from hooked(h, o, 1.35); keys.say('IT PULLS HIM BACK, HE PULLS IT OUT IN JERKS')
        yield from shoulder(h, o, I, war=2); o.lean = 0; o.x += 2; o.stunned = 40
        for k in range(10): o.sq = 1 - .12 * EASE['out']((k + 1) / 10); o.shake = k < 6; yield from h.stand(1)
        keys.say('IT LIES THERE UNTIL THE GROUND HAS IT'); yield from last(h, 168)
    return c.film(go(), n=168)
def e_fight(level):
    fresh(); c = Field2(ground='lawn'); h = Him3(c, 56, 62, level); h.weapon.dirt = .2; a = Mob(c, 132, 62, 'crab'); b = Mob(c, -10, 62, 'imp', 'right'); o = Mob(c, -24, 62, 'ogre', 'right')
    def go():
        keys.say('TWO STABS, WIPED OFF ON IT'); yield from h.stand(2); keys.stick(1); yield from h.go(34, run=True); keys.stick(); keys.press('light', 1); yield from two(h, a, True); keys.stage(1); yield from wipe(h, a, .9, vx=.4); keys.let('light')
        a.vx = 0; keys.tap('heavy'); keys.say('HEAVY, IN THROUGH THE DIRT: ALL ITS CABLES'); I = yield from hooked(h, a); I.life = 8; b.speed = 2.4; b.way = lambda: (h.x - 62, 62)
        def struck(): b.flash = 2; yield from tripped(b, -1, 6); b.turn = 0; over(b, -.8)
        yield from shoulder(h, a, I, lash=lambda: c.go(struck())); keys.say('AND THEY LASH ON INTO THE NEXT')
        dirty(o, level, -1); o.empties = True; yield from load(h, 'HELD: THE PLUNGE', o, per=5); o.way = None; faces(o, h); cue(c, 'chalkboard'); yield from plunge(h, o, 1.1); J = yield from torn_out(h, o, 1.12); J.life = 17; keys.say('AND HAULED OUT OVER HIS SHOULDER'); yield from shoulder(h, o, J, True); yield from last(h, 230)
    return c.film(go(), n=230)
def e_updown(level):
    fresh(); c = Field2(ground='grass'); h = Him3(c, 88, 52, level, 'up'); h.weapon.dirt = .6; a = Mob(c, 88, 29, 'crab'); b = Mob(c, 178, 94, 'wolf'); dirty(a, level, 1); dirty(b, level, 1)
    def bite(foe):
        L, f, w = h.L, h.f, h.weapon; dy = DIRS[h.dir][1]; foe.stunned = 90; foe.way = None; cue(c, 'stab'); yield from h.stab(foe, 'stab', 0 if dy < 0 else -22, wind=(5, 30), hold=1, back=1, up=foe.high, vx=0); w.sunk = dy < 0; foe.grip = True; x, y = h.x, h.y; cue(c, 'hook-bites')
        for k in range(4): h.x, h.y = lerp(x, foe.x - (9 if dy < 0 else 15), (k + 1) / 4), lerp(y, foe.y + (17 if dy < 0 else -17), (k + 1) / 4); pose(h, 'twist', 1 + k // 3, (4, -14) if dy < 0 else (7, -9)); h.ang = BASE[h.dir] - 26 * (dy > 0) + 16 * math.sin((k + 1) * 1.2); w.roll += .8; foe.sq = 1 - .1 * (k % 4 < 2); yield
        w.sunk = False; w.roll = 0; foe.sq = 1; w.dirt = .3; I = Innards(h, foe); cue(c, f'first-{I.kind}'); foe.flash = 1
        for k in range(3): h.y -= dy * 2; I.out = max(6, I.far() * (1.25 if dy < 0 else 1.02)); yield
        return I
    def go():
        keys.say('IT STANDS ABOVE HIM: HE HAULS IT DOWN'); yield from h.stand(3); keys.tap('heavy'); I = yield from bite(a); I.life = 20; b.speed = 1.8; b.way = lambda: (106, 95); yield from shoulder_v(h, a, I)
        keys.say('BELOW HIM: HE HAULS IT UP'); yield from h.stand(3, 'down')
        yield from until(lambda: abs(b.x - 106) < 5, 20, h); b.way = None; keys.stick(0, 1); yield from h.go(b.x - 13 - h.x, 0); keys.stick(); h.dir = 'down'; keys.tap('heavy'); J = yield from bite(b); J.life = 12; yield from shoulder_v(h, b, J, -8); yield from h.stand(5); yield from h.stand(1, 'down'); yield from last(h, 150)
    return c.film(go(), n=150)
NEW = [heavy(s) for s in 'def'] + [e_big, e_fight, e_updown]
SCENES = {f.__name__: f for f in (arms, a_light, a_heavy, a_big, a_fight, updown('a'), b_light, b_heavy, b_big, b_fight, updown('b'), c_light, c_heavy, c_big, c_fight, updown('c'))}; LEVELS = {f'{s}_{k}': v for s in 'abc' for k, v in (('big', (2,)), ('fight', (3,)), ('updown', (2,)))}; SCENES.update({f.__name__: f for f in NEW}); LEVELS.update({f'{s}_{k}': v for s in 'def' for k, v in (('big', (2,)), ('fight', (3,)), ('updown', (2,)))})
