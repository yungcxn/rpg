# gallows.py: the Gallows (the user 2026-12-25: longer, rotten, a better sling, a dead man, a dead woman, a dead child on it, all zombies), new at three levels. The sets: gallowsround.py,
# gallowsroom.py, gallowshungry.py. Rope and body are one verlet in space: x, y on the ground (y toward us, seen at D), z height; the hook leads, the rest follows by itself. Sad, never a joke
from scene import *
from rot import fx
import show
D = .6; G = .2; AIR = .988                            # a px of depth is D px of the view; px a tick a tick, two ticks a frame
# post: its length, the arm's, how far out the rope hangs, rope, where he holds it, how thick
LV = {1: dict(post=48, arm=18, at=16, rope=13, hold=13, w=4.6, ang=66), 2: dict(post=56, arm=22, at=19, rope=17, hold=14, w=5.4, ang=68), 3: dict(post=62, arm=32, at=19, rope=23, hold=15, w=6.8, ang=70)}
def grain(u, v, seed, lit=0): return soft(u * .45, v * 1.3, seed) * .7 + noise2(int(u), int(v * 2), seed) * .3 + lit
def plank(g, a, b, w, tex, real=None):
    """a beam from a to b (view px, y down), w wide; tex(u px along it, v -1..1 across, + to its shaded side, l) -> letter. real: its true length when it is seen shortened"""
    d = math.dist(a, b)
    if d < .8: return
    ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; vx, vy = -uy, ux
    if vx * .55 + vy < 0 or abs(vx * .55 + vy) < 1e-6 and vx < 0: vx, vy = -vx, -vy
    R = math.ceil(w / 2) + 1; k = (real or d) / d
    for x in range(math.floor(min(a[0], b[0])) - R, math.ceil(max(a[0], b[0])) + R + 1):
        for y in range(math.floor(min(a[1], b[1])) - R, math.ceil(max(a[1], b[1])) + R + 1):
            u, v = (x - a[0]) * ux + (y - a[1]) * uy, (x - a[0]) * vx + (y - a[1]) * vy
            if -.4 <= u <= d + .4 and abs(v) <= w / 2:
                c = tex(u * k, v / (w / 2), real or d)
                if c: g[x, y] = c
def wood(L, seed=0, dark=0):
    def one(u, v, l):                                 # split and wet: cracks run along it, its end is eaten
        if l - u < 1.6 * noise2(int(v * 3), seed) + .2: return
        if abs(v - .25 - .3 * math.sin(u * .13 + seed)) < .2 and noise2(int(u / 5), seed + 2) > .4: return 'k'
        n = grain(u, v * 2, seed, -.3 * v - dark); return 'e' if n > .78 else 'u' if n > .42 else 'w' if n > .16 else 'n'
    def two(u, v, l):
        if l - u < 2.4 * noise2(int(v * 3 + 5), seed) + .2: return
        n = grain(u, v * 2, seed + 5, -.34 * v - .06 - dark); return 'u' if n > .7 else 'w' if n > .3 else 'n' if n > .12 else 'k'
    def three(u, v, l):                               # black: the old blood ran down it and stayed
        if l - u < 3.4 * noise2(int(v * 3 + 9), seed) + .2: return
        if v < -.72 and noise2(int(u / 3), seed) > .3: return 'u'
        n = grain(u, v * 2.4, seed + 9, -.34 * v - .08 - dark); return 'u' if n > .92 else 'w' if n > .5 else 'n' if n > .36 else 'k'
    return (one, two, three)[L - 1]
def wound(g, a, b, u0, n, w, tones='su'):             # rope wound round a beam: slanting turns
    d = math.dist(a, b);
    if d < 1: return
    ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d
    for i in range(n * 2):
        u = u0 + i; q = -w / 2 - .8
        while q <= w / 2 + .8: g[round(a[0] + ux * u - uy * q), round(a[1] + uy * u + ux * q)] = tones[i % 2] if q < w * .2 else 'w'; q += .5
def cord(g, pts, tones='sou', seed=0):                # a twisted rope: two tones in turn, a hair of it stands off
    way = curve(pts); last = None; n = 0
    for x, y in way:
        q = round(x), round(y)
        if q == last: continue
        last = q; n += 1; g[q] = tones[0] if n % 3 else tones[-1]
class Hung:
    """who hangs there. N: name -> [x, y, z]; the rope is r0 (the hook) .. rn, the neck; every frame two ticks. grab: a place in space both hands go for; wild 0..1 how it thrashes; hands: a place for each hand,
    {'l': .., 'r': ..}; pin: where its neck is taken, the rest follows; lead 0..1: the head goes ahead of the trunk, not up its rope (it crawls)"""
    BODY = {1: dict(hip=6.5, arm=(4.6, 4.8), leg=(4.4, 4.6)), 2: dict(hip=6, arm=(4.4, 4.8), leg=(4.4, 5)), 3: dict(hip=4, arm=(3, 3.2), leg=(3, 3.6))}
    def __init__(s, c, L, hook, rope, end=None):
        s.c, s.L = c, L; s.n = max(3, round(rope / 2.6)); s.seg = rope / s.n; s.N, s.O, s.S = {}, {}, []; s.t = 0; s.wild = 0; s.grab = None; s.head = 0.0; s.look = 1; s.awake = 0; s.free = False; s.reel = 1.0; s.lit = 0; s.hands = None; s.pin = None; s.lead = 0; B = s.BODY[L]; x, y, z = hook
        for i in range(s.n + 1): s._p(f'r{i}', x, y, z - i * s.seg)
        for i in range(s.n): s._s(f'r{i}', f'r{i + 1}', s.seg)
        s.neck = f'r{s.n}'; z -= rope; s._p('hip', x, y, z - B['hip']); s._s(s.neck, 'hip', B['hip'])
        for q, w in (('l', -1), ('r', 1)):
            a, b = B['arm']; s._p('e' + q, x + w, y + w, z - a); s._p('h' + q, x + w, y + w, z - a - b); s._s(s.neck, 'e' + q, a); s._s('e' + q, 'h' + q, b); a, b = B['leg']; s._p('k' + q, x, y + w, z - B['hip'] - a); s._p('f' + q, x, y + w, z - B['hip'] - a - b); s._s('hip', 'k' + q, a); s._s('k' + q, 'f' + q, b)
        if L == 2:
            for i, w in enumerate((-1, 0, 1)): s._p(f'd{i}', x + w * 4, y, z - 13); s._p(f't{i}', x + w * 6, y, z - 18); s._s('hip', f'd{i}', 7.2); s._s(f'd{i}', f't{i}', 5.4)
            for i in range(3): s._p(f'q{i}', x + i - 1, y, z - 3); s._p(f'z{i}', x + i - 1, y, z - 8); s._s(s.neck, f'q{i}', 4); s._s(f'q{i}', f'z{i}', 5.5)
        if L == 3:
            for i in range(1, 6): s._p(f'c{i}', x, y, z - 4 - 3 * i); s._s('hip' if i == 1 else f'c{i - 1}', f'c{i}', 3)
        s.mass = {'r0': 0.0, 'hip': .35, s.neck: .5}; [s.mass.setdefault(q, 1.6 if q[0] in 'tzcfq' else 1.0) for q in s.N]
        for i in range(1, s.n): s.mass[f'r{i}'] = 1.4
    def _p(s, k, x, y, z): s.N[k] = [x, y, z]; s.O[k] = [x, y, z]
    def _s(s, a, b, l): s.S.append((a, b, l))
    def shift(s, dx, dy, dz):
        for q in (s.N, s.O):
            for p in q.values(): p[0] += dx; p[1] += dy; p[2] += dz
    def push(s, vx=0, vy=0, vz=0, who=None):
        for k in (who or s.N):
            if s.mass[k]: o = s.O[k]; f = 1 if k[0] != 'r' else int(k[1:]) / s.n; o[0] -= vx * f; o[1] -= vy * f; o[2] -= vz * f
    def tick(s, hook):
        """two of the game's ticks; hook: where r0 goes in this frame, None when the rope has let go"""
        h0 = s.N['r0'][:]; n0 = s.N[s.neck][:]; t = s.c.t
        for sub in (.5, 1):
            for k, p in s.N.items():
                o = s.O[k]; v = [(p[i] - o[i]) * AIR for i in range(3)]; s.O[k] = p[:]
                if p[2] <= .4: v[0] *= .6; v[1] *= .6
                p[0] += v[0]; p[1] += v[1]; p[2] = max(.3, p[2] + v[2] - G)
            if s.L == 2: w = (s.N[s.neck][0] - s.N['hip'][0]) * .02; s.N['d0'][0] -= .22; s.N['d2'][0] += .22; s.N['t0'][0] -= .2; s.N['t2'][0] += .2
            for q in 'lr':                            # what still moves in it: the hands
                p = s.N['h' + q]
                goal = (s.hands or {}).get(q) or s.grab
                if goal:
                    d = [goal[i] - p[i] for i in range(3)]; m = math.sqrt(sum(a * a for a in d)) or 1; f = min(1.5, m * .3); [p.__setitem__(i, p[i] + d[i] / m * f) for i in range(3)]
                elif s.wild: a = t * .55 + (0 if q == 'l' else 2.6); p[0] += math.cos(a) * .9 * s.wild; p[2] += (.35 + math.sin(a * 1.3) * .9) * s.wild; f = s.N['f' + q]; f[0] += math.sin(a * .9) * .7 * s.wild
            for _ in range(14):
                if hook: s.N['r0'][:] = [lerp(h0[i], hook[i], sub) for i in range(3)]
                for a, b, l in s.S:
                    p, q = s.N[a], s.N[b]; d = [q[i] - p[i] for i in range(3)]; m = math.sqrt(sum(e * e for e in d)) or 1e-6; rope_ = a[0] == 'r' and b[0] == 'r'; l = l * s.reel if rope_ else l; soft_ = rope_ and m < l
                    if soft_: continue
                    wa, wb = (s.mass[a] if a != 'r0' or hook else 1), s.mass[b]; e = (m - l) / m / (wa + wb)
                    for i in range(3): p[i] += d[i] * e * wa; q[i] -= d[i] * e * wb
                if s.pin: s.N[s.neck][:] = [lerp(n0[i], s.pin[i], sub) for i in range(3)]
            for i in range(1, s.n + 1):               # from the hook outward: no rope ever stretches; what hangs on it is taken along, it gives no speed
                p, q = s.N[f'r{i - 1}'], s.N[f'r{i}']; m = math.dist(p, q); l = s.seg * s.reel
                if m > l * 1.02:
                    d = [(p[e] - q[e]) * (1 - l / m) for e in range(3)]
                    for k in ([f'r{i}'] if i < s.n else [s.neck, *[k for k in s.N if k[0] != 'r']]): [s.N[k].__setitem__(e, s.N[k][e] + d[e]) or s.O[k].__setitem__(e, s.O[k][e] + d[e] * .7) for e in range(3)]
        s.t += 1; vx = s.N['hip'][0] - s.O['hip'][0]
        if abs(vx) > .5: s.look = 1 if vx > 0 else -1
        s.awake += (max(min(1, s.wild + (s.grab is not None or s.hands is not None)), 0) - s.awake) * .2
    def at(s, k): p = s.N[k]; return p[0], p[1] * D - p[2]
    def mid(s): a, b = s.N[s.neck], s.N['hip']; return [(a[i] + b[i]) / 2 for i in range(3)]
    def speed(s): return 2 * math.dist(s.N['hip'], s.O['hip'])
    def low(s): return min(p[2] for k, p in s.N.items() if k[0] != 'r')
    # drawing: all px round X0, Y0; far limbs, trunk, near limbs, head, rope before it
    def px(s, X0, Y0, rope=True):
        A = {k: (p[0] - X0, p[1] * D - p[2] - Y0) for k, p in s.N.items()}; L = s.L; g = {}; neck, hip = A[s.neck], A['hip']; f = s.look; up = A[f'r{s.n - 1}']
        d = math.dist(neck, hip) or 1; ux, uy = (hip[0] - neck[0]) / d, (hip[1] - neck[1]) / d; vx, vy = -uy, ux        # the trunk's own way, and across it
        if vx < 0: vx, vy = -vx, -vy
        near_, far_ = ('r', 'l') if f > 0 else ('l', 'r')
        def limb(names, w, tones, o=0): px = {}; pts = [(A[n][0] + vx * o, A[n][1] + vy * o) for n in names]; [line(px, a, b, w, tones) for a, b in zip(pts, pts[1:])]; return px
        def hand(q, tones): x, y = A['h' + q]; return {(round(x), round(y)): tones[0], (round(x) + 1, round(y)): tones[1], (round(x), round(y) + 1): tones[1]} if L < 3 else {(round(x), round(y)): tones[0]}
        def lay(px): ringed_(g, px)
        if rope: r = {}; cord(r, [A[f'r{i}'] for i in range(s.n + 1)], ('sou', 'sou', 'uuw')[L - 1]); ringed_(g, r)
        S = ('Wyb', 'Wyb', 'Wyb')[L - 1]
        if L == 1:                                    # a shirt torn open below, trousers, bare feet that point down
            for q in (far_, near_):
                o = 1.7 * f * (1 if q == far_ else -1); l = limb(('hip', 'k' + q, 'f' + q), 2.8, 'nn' if q == far_ else 'wn', o); x, y = A['f' + q][0] + vx * o, A['f' + q][1] + vy * o; a, b = A['k' + q][0] + vx * o, A['k' + q][1] + vy * o; m = math.dist((x, y), (a, b)) or 1; e = (x - a) / m, (y - b) / m; l.update({(round(x + e[0] * i), round(y + e[1] * i)): 'Wy'[i > 1] for i in range(3)}); lay(l)
            l = limb((s.neck, 'e' + far_, 'h' + far_), 2.4, 'wn', 2.2 * f); l.update(hand(far_, 'yy')); lay(l); tr = {}
            for i in range(-1, round(d) * 2 + 7):
                u = i / 2; w = 2.7 + 1 * min(1, u / 3) - .5 * (u > d)
                for j in range(-7, 8):
                    v = j / 2
                    if abs(v) > w or u > d + 1 + 2 * noise2(j // 2, 4): continue
                    n = soft(u * 1.2 + 9, v * 1.5, 3); tr[round(neck[0] + ux * u + vx * v), round(neck[1] + uy * u + vy * v)] = 'y' if abs(v - f * .8) < .6 and u < d * .5 else 'w' if v * f < -1.3 or n < .25 else 'o' if v * f > 1.2 and u < 3 else 'u'
            lay(tr); l = limb((s.neck, 'e' + near_, 'h' + near_), 2.6, 'uw', -1.8 * f); l.update(hand(near_, 'Wy')); lay(l)
        if L == 2:                                    # a long dress, once white, gone yellow and brown from below; nothing under it but the feet
            for q in 'lr': l = limb(('k' + q, 'f' + q), 1.8, 'eu'); lay(l)
            l = limb((s.neck, 'e' + far_, 'h' + far_), 1.9, 'uw'); l.update(hand(far_, 'eu')); lay(l); tr = {}; rows = [(neck, 2.2), ((neck[0] + ux * 3, neck[1] + uy * 3), 2.7), (hip, 2.4)]
            for i in range(9):
                k = i / 8; x, y = lerp(neck[0], hip[0], k), lerp(neck[1], hip[1], k); w = 3 + .4 * math.sin(k * 3) - .8 * (k > .75)
                for j in range(-6, 7):
                    v = j / 2
                    if abs(v) <= w: tr[round(x + vx * v), round(y + vy * v)] = 'u' if v * f < -1.6 else 'W' if v * f > -.2 else 's'
            T = [[A['hip']] * 3, [A[f'd{i}'] for i in range(3)], [A[f't{i}'] for i in range(3)]]; H = 26
            for i in range(H + 1):                    # the skirt: a sheet between three threads
                k = i / H * 2; a = int(min(1, k)); b = k - a; row = [tuple(lerp(T[a][m][z], T[a + 1][m][z], b) for z in (0, 1)) for m in range(3)]
                if a == 0: row = [(p[0] + vx * w_ * (1 - b * .4), p[1] + vy * w_ * (1 - b * .4)) for p, w_ in zip(row, (-2.6, 0, 2.6))]
                for m in range(2):
                    n = max(2, round(math.dist(row[m], row[m + 1]) * 2))
                    for j in range(n + 1):
                        q = m + j / n; x, y = (lerp(row[m][z], row[m + 1][z], j / n) for z in (0, 1)); tear = noise2(int(q * 4.5), 7) * .55
                        if k > 2 - tear or k > 1.35 and noise2(int(q * 5), 12) > .84: continue
                        fold = math.sin(q * 7 + s.t * .05 + k); e = q / 2 if f > 0 else 1 - q / 2; dirt = k * .55 + soft(q * 6, k * 7, 5) * .5
                        tr[round(x), round(y)] = 'n' if dirt > 1.36 else 'w' if dirt > 1.2 else 'u' if dirt > 1.04 or fold < -.8 or e < .12 else 's' if fold < .1 or e < .3 or dirt > .86 else 'W'
            dress = {**tr}; lay(tr); l = limb((s.neck, 'e' + near_, 'h' + near_), 2.2, 'su', -1.6 * f); l.update(hand(near_, 'We')); lay(l)
        if L == 3:                                    # wound in its cloth, the end of it trails; the feet look out, a hand holds a doll of rags
            tail = {}; way = curve([A['hip'], *[A[f'c{i}'] for i in range(1, 6)]]); N = len(way)
            for i, (x, y) in enumerate(way):
                k = i / N; w = 2.2 * (1 - k * .75)
                for j in range(-5, 6):
                    v = j / 2
                    if abs(v) <= w and (k < .7 or noise2(j, int(k * 14), 6) > .35): tail[round(x + v - f), round(y)] = 'w' if k > .8 or v * f < -1 and k > .3 else 'u' if soft(x + v, k * 9, 4) + k > 1.05 else 'e'
            lay(tail)
            l = limb((s.neck, 'e' + far_, 'h' + far_), 1.3, 'b'); lay(l); tr = {}
            for i in range(-1, round(d) * 2 + 3):
                u = i / 2; w = 2.6 + .5 * min(1, u / 2)
                for j in range(-6, 7):
                    v = j / 2
                    if abs(v) <= w: tr[round(neck[0] + ux * u + vx * v), round(neck[1] + uy * u + vy * v)] = 'u' if v * f < -1.2 else 'u' if int(u + v * f * .8 + 9) % 3 == 0 else 'W' if v * f > .8 else 'e'
            for q, o in ((far_, 1.3 * f), (near_, -1.3 * f)): l = limb(('hip', 'k' + q, 'f' + q), 1.6, 'W' if q == near_ else 'y', o); lay(l)
            lay(tr); l = limb((s.neck, 'e' + near_, 'h' + near_), 1.5, 'W', -1.4 * f); lay(l)
            if not s.grab and not s.hands: x, y = A['h' + near_]; doll = {(0, 1): 'o', (0, 2): 'u', (-1, 3): 'u', (0, 3): 'o', (1, 3): 'u', (0, 4): 'u', (-1, 5): 'w', (1, 5): 'w'}; lay({(round(x) + a, round(y) + b): v for (a, b), v in doll.items()})
        # the head hangs to one side of the rope, the noose behind its ear
        rx, ry = up[0] - neck[0], up[1] - neck[1]; m = math.hypot(rx, ry) or 1; rx, ry = lerp(rx / m, -ux, s.lead), lerp(ry / m, -uy, s.lead); lean = f * (24 - 18 * s.awake); a = math.atan2(rx, -ry) + math.radians(lean); r_ = (4.8, 4.8, 4)[L - 1]; hx, hy = neck[0] + math.sin(a) * r_ + f * .6, neck[1] - math.cos(a) * r_
        H = HEAD[L][1 if s.awake > .45 else 0]; H = {((x if f > 0 else -x), y): v for (x, y), v in H.items()}; deg = math.degrees(a) * (1 - .7 * s.lead); H = turned(H, (0, 0), round(deg / 15) * 15);
        if L == 2:
            back = {}; [line(back, (hx - f * 2, hy - 1), A[f'q{i}'], 1.6, 'nk') or line(back, A[f'q{i}'], A[f'z{i}'], 1.3, 'nk') for i in (0, 2)]; back = {q: v for q, v in back.items() if q not in dress or noise2(*q, 4) > .8}; ringed_(g, back)
        ringed_(g, {(round(hx) + x, round(hy) + y): v for (x, y), v in H.items()})
        if L == 2: fr = {}; line(fr, (hx + f * 1.5, hy - 2), (hx + f * 2.4 * (1 - s.awake) + f * 3 * s.awake, hy + 3), 1.4, 'nk'); line(fr, (hx + f * 2.4 * (1 - s.awake) + f * 3 * s.awake, hy + 3), A['q1'], 1.2, 'nn'); g.update(fr)
        nx, ny = round(neck[0]), round(neck[1]); K = ('so', 'so', 'uw')[L - 1]; g.update({(nx - 1, ny): K[0], (nx, ny): K[1], (nx + 1, ny): K[0], (nx - f * 2, ny - 1): K[0], (nx - f * 2, ny - 2): K[1], (nx - f * 2, ny): K[1]})
        return g
def ringed_(g, own):
    for x, y in own:
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            if (x + dx, y + dy) not in own: g[x + dx, y + dy] = 'k'
    g.update(own)
def grid(rows, cx, cy): return {(x - cx, y - cy): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
HEAD = {1: (grid(('..wwwww..', '.wwuwwww.', 'wwuwwwWW.', 'wwwwWWWWW', 'wwwWkkWkk', 'wwyWWWWWy', '.wwwyWyw.', '.wwwwkkw.', '..wwwww..', '...www...'), 4, 4), grid(('..wwwww..', '.wwuwwww.', 'wwuwwWWW.', 'wwwWWWWWW', 'wwwkkWkkW', 'wwyWWWWWy', '.wwwkkkw.', '.wwwkkkw.', '..wwkkw..', '...www...'), 4, 4)),
        2: (grid(('..nnnnn..', '.nnbnnnn.', 'nnbnnnnnn', 'nnnnnnnWn', 'nnnnnnWWn', 'nnnnnnkWk', 'nnnnnnWWy', '.nnnnnWy.', '..nnnn...'), 4, 4), grid(('..nnnnn..', '.nnbnnnn.', 'nnbnnnWWn', 'nnnnWWWWn', 'nnnnWkkWk', 'nnnnWWWWy', 'nnnnykkWy', '.nnnykky.', '..nnnky..'), 4, 4)),
        3: (grid(('...uee..', '..ueeWe.', '.ueeeeWe', 'ueeennee', 'ueenWWWn', 'ueenkWkW', '.ueyWWy.', '..uuye..'), 4, 4), grid(('...uee..', '..ueeWe.', '.ueeeeWe', 'ueennnne', 'ueenWWWW', 'ueenkkWk', '.ueyWWWy', '..uuky..'), 4, 4))}
class Gallows:
    """the post in his hands (or stood). yaw: where its arm points on the ground, degrees, 0 right, 90 toward us; ang: how upright, degrees; the hook and all that hangs there follow by themselves. out: rope paid out"""
    def __init__(s, me):
        s.me, s.c, s.L = me, me.c, me.level; q = LV[s.L]; s.yaw = 0.0 if me.f > 0 else 180.0; s.ang = q['ang']; s.hold = q['hold']; s.stood = None; s.shows = True; s.z = -.4; s.flat = None; s.guests = []; me.ga = s; s.idle = 0; s.lastyaw = s.yaw; s.old = None
        s.who = Hung(s.c, s.L, s.hook(), q['rope']); me.c.each.append(s.draw); [s.tick() for _ in range(50)]
    def base(s):                                      # the foot of the post, in space
        if s.stood: return s.stood
        m = s.me; h = m.hand(0) if m.side_ == 'right' else (5.5, -10); a = math.radians(s.ang); y = math.radians(s.yaw); q = h[0] - math.cos(a) * s.hold; return [m.x + math.cos(y) * q, m.y / D + .5 + math.sin(y) * q, -h[1] + m.lift - math.sin(a) * s.hold]
    def at(s, u, v=0): x, y, z = s.base(); a, b = math.radians(s.ang), math.radians(s.yaw); r = u * math.cos(a) + v * math.sin(a); return [x + math.cos(b) * r, y + math.sin(b) * r, z + u * math.sin(a) - v * math.cos(a)]
    def hook(s, v=None): q = LV[s.L]; return s.at(q['post'] - 3, q['at'] if v is None else v)
    def tick(s): s.who.tick(s.hook()); [g.tick(s.hook(g.v)) for g in s.guests]
    def draw(s, sc, t):
        s.tick(); m, L, W = s.me, s.L, s.who
        if not s.shows: return
        X0, Y0 = round(m.x), round(m.y); q = LV[L]; P_, A, w = q['post'], q['arm'], q['w']; g = {}; see = lambda p: (p[0] - X0, p[1] * D - p[2] - Y0); at = lambda u, v=0: see(s.at(u, v))
        back = [((at(P_ - 3, A), at(P_ - 16, A + 1.5)), w * .8, 13, 7)] if L == 3 else []
        strut = ((at(P_ - (11, 13, 17)[L - 1], 0), at(P_ - 4, (8, 10, 14)[L - 1])), (2.2, 2.6, 3)[L - 1])
        for (a, b), w_, l, sd in back: ringed_(g, _beam(a, b, w_, wood(L, sd, .05), l))
        if L == 3: ringed_(g, _beam(at(P_ - 4, A - 1), at(P_ - 14, 12), 2.4, wood(L, 13, .1)))
        ringed_(g, _beam(*strut[0], strut[1], wood(L, 3, .08)))
        if L == 2: ringed_(g, _beam(at(0), at(P_ * .6), w, wood(2, 4), P_ * .6)); ringed_(g, _beam(at(P_ * .42, -1.8), at(P_, -.6), w * .9, wood(1, 6, .12), P_ * .58)); r = {}; wound(r, at(P_ * .42, -1), at(P_ * .6, -1), 0, 2, w + 2, 'su'); wound(r, at(P_ * .55, -1), at(P_ * .7, -1), 1, 2, w + 1.4, 'su'); g.update(r)
        else: ringed_(g, _beam(at(0), at(P_), w, wood(L, 1), P_))
        a, b = at(P_ - 3, -3), at(P_ - (3, 4.5, 3)[L - 1], A + 2); ringed_(g, _beam(a, b, w * (.86, .84, .92)[L - 1], wood(L, 8), A + 5))
        r = {}; a = at(P_ - 3, q['at'] - 2.2); wound(r, a, at(P_ - 3, A), 0, (2, 2, 2)[L - 1], w * .86, 'su' if L < 3 else 'uw'); g.update(r)
        if L == 1: x, y = at(P_ - 6, -2.4); g.update({(round(x), round(y)): 'o', (round(x) - m.f, round(y)): 'o'}); x, y = at(5, -1.6); g.update({(round(x), round(y) - i): 'g' for i in range(4)})
        if L == 2:                                    # nails, bent, all the way up; what ran down from them
            for i, u in enumerate((13, 21, P_ * .78, P_ * .9)): x, y = at(u, 3 * (-1) ** i); x1, y1 = at(u + 1, 5.4 * (-1) ** i); n = {}; line(n, (x, y), (x1, y1), 1, 'o' if i % 2 else 'y'); ringed_(g, n)
        if L == 3:                                    # the ropes of those before, cut off; a plank of the trap still nailed on
            for i, (v, l) in enumerate(((7, 8), (A - 4, 11))):
                x, y = at(P_ - 5, v); sw = (W.N[f'r{W.n}'][0] - W.N['r0'][0]) * .1; n = {}; cord(n, [(x, y), (x + sw * .4 + math.sin(t * .05 + i) * .5, y + l * .5), (x + sw + math.sin(t * .05 + i) * 1.2, y + l)], 'uuw'); ringed_(g, n)
            n = _beam(at(9, -7), at(12, 8), 3.4, wood(3, 21, .1)); ringed_(g, n)
        fl = m.y + 3 - Y0 if s.flat is None else s.flat; g = {k: v for k, v in g.items() if k[1] <= fl}
        foot, top = s.at(2), s.at(P_ - 3, A); sh = {}; line(sh, (foot[0] - X0, foot[1] * D - Y0 + 1), (top[0] - X0, top[1] * D - Y0 + 1), 2.2, 'gg'); sc.flat(Cell({k: v for k, v in sh.items() if noise2(*k, 3) > .15}), X0, Y0)
        lay = (s.at(P_ * .6)[1] * D - m.y) * .9; sc.put(Cell(g, True), X0, Y0, lift=0, shadow=False, z=(s.z if abs(lay) < 2 else lay))
        s.hang(sc, W)
        if m.side_ == 'right' and s.stood is None:    # his fists before it
            for i in (0, 1):
                if (m.p.far if i else m.p.near) is None: continue
                h = m.hand(i); sc.put(Cell(ink({(round(h[0]) * m.f + a, round(h[1]) + b): 'ep'[(a + b) > 0] for a in (0, 1) for b in (0, 1)}), True), X0, Y0, lift=m.lift, shadow=False, z=.6 if s.z < 0 else s.z + .2)
    def hang(s, sc, W):                               # who hangs there, by its own depth, and its shadow under it
        x, y, z = W.mid(); r = (6, 7.5, 5)[W.L - 1] * (1 - min(.45, z / 130)); sc.flat(Cell({(a, b): 'g' for a in range(-12, 13) for b in range(-4, 5) if (a / r) ** 2 + (b / 2.4) ** 2 <= 1}), x, y * D + 1)
        X, Y = round(x), round(y * D); g = W.px(X, Y); g = {k: v for k, v in g.items() if k[1] <= 3}
        if W.lit > 0: W.lit -= 1
        sc.put(Cell(g, True), X, Y, shadow=False, z=max(.8, s.me.y - Y + .8) if y * D > s.me.y - 3 else 0)
def _beam(a, b, w, tex, real=None): px = {}; plank(px, a, b, w, tex, real); return px
CARRY = {1: P(near=(6, -11), far=(3, -7), lean=.06, sink=.5), 2: P(near=(6, -11), far=(3, -7), lean=.1, sink=1), 3: P(near=(6, -11), far=(3, -7), lean=.16, sink=1.4, head=(1, 1))}
def life(me):                                         # what never stops: drips, flakes, flies; the hanged one stirs
    c, ga, L = me.c, me.ga, me.level
    def d(sc, t):
        W = ga.who; x, y, z = W.mid()
        if t % (31, 17, 9)[L - 1] == 5: u = ga.at(LV[L]['post'] * (.45 + .5 * noise2(t, 1))); c.bit(u[0], u[1] * D, u[2], 0, 0, 0, .16, 40, ('uwn', 'wwk', 'wkk')[L - 1], shape='dot' if L > 1 else 'flake', rest=20, glow=False)
        for i in range((2, 3, 5)[L - 1]):             # flies: short crooked ways round the head, never a ring
            a = t * (.13 + .03 * i) + i * 2.1; q = W.N[W.neck]; fx_, fz = math.sin(a) * (6 + i) + math.sin(a * 2.7) * 2, math.cos(a * 1.3 + i) * 5 + 5
            if noise2(t // 9 + i * 7, 2) > .3: sc.put(Cell({(0, 0): 'k'} if t % 2 else {(0, 0): 'k', (1, 0): 'n'}, True), q[0] + fx_, q[1] * D, lift=q[2] + fz, shadow=False, z=2)
        if ga.idle and W.grab is None: k = t % 84; W.wild = (.55 if 40 < k < 54 else 0) if L < 3 else (.3 if 40 < k < 58 else 0)
    c.each.append(d)
def begin(L, x=60, y=62, dir='right'): c = Stage(); c.rows = []; me = Zombie(c, x, y, L, dir, rest=CARRY[L]); Gallows(me); life(me); return c, me, me.ga
def carry(me, dx, dy=0, speed=1.0, run=False): p = CARRY[me.level]; yield from me.go(dx, dy, speed=speed, run=run, hold=dict(near=p.near, far=p.far)); me.p = me.rest; me.calm = True
def about(me, dir, n=9):                              # he turns, the arm goes round before him, and what hangs there comes after
    ga = me.ga; y0 = ga.yaw; y1 = 0 if dir == 'right' else 180
    if me.dir == dir: return
    me.calm = False
    for i in range(n): q = EASE['both']((i + 1) / n); ga.yaw = lerp(y0, y1, q); me.dir = dir if q > .5 else me.dir; ga.z = .9 if .1 < q < .9 else -.4; yield
    ga.yaw = y1; ga.z = -.4; me.p = me.rest; me.calm = True
def arms(L):
    c, me, ga = begin(L, 62, 78); ga.idle = 1
    def go(): yield from me.stand(8); yield from carry(me, 34, speed=1.2); yield from me.stand(20); yield from about(me, 'left', 12); yield from me.stand(8); yield from carry(me, -34, speed=1.4); yield from me.stand(6); yield from about(me, 'right', 12); yield from me.stand(16)
    return c.film(go(), n=128)
SCENES = dict(arms=arms); LEVELS = {}
