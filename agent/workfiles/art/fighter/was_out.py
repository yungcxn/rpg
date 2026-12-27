# was_out.py: what bursts out of the far side of a foe, in the matter of the level: 1 dust and turf | 2 torn rags | 3 ink. out(c, f, way, blow, level)
# a blow is its own drawing: strands (how high on its shell 0..1, angle, length, width, curl), each out of its own hole, never from one point
from was_air import *
OUT = dict(
    tap=((.55, -16, 15, 5, .5), (.2, 6, 9, 4, -.3)),
    heel=((.35, 2, 31, 7, -.35), (.7, -30, 20, 5, .9), (.1, 6, 15, 4, -.2)),
    up=((1.1, -96, 27, 6, .9), (1, -66, 18, 5, -.8), (.6, -8, 11, 4, -.7)),
    fly=((.75, -38, 28, 6, 1.2), (.4, 12, 17, 5, -.8)),
    down=((.05, -5, 25, 5, -.5), (.05, 187, 21, 5, .5), (.2, -32, 12, 4, .8)),
    bowl=((.5, -8, 20, 6, .7), (.8, -70, 15, 5, .9), (.15, 8, 21, 4, -.3)),
    cross=((.7, -24, 24, 6, .9), (.45, 196, 24, 6, -.9), (1.1, -92, 16, 5, .5)),
    knee=((.5, -4, 38, 8, -.3), (.85, -40, 24, 6, 1.0), (.15, 8, 22, 5, -.25), (1, -78, 14, 4, .8)),
    last=((.55, -10, 40, 8, -.4), (.95, -52, 28, 6, 1.0), (.1, 6, 30, 6, -.2), (.7, 200, 18, 5, -.7), (1.1, -100, 18, 5, -.8)))
HEAD = (.45, .82, 1, 1.07, 1.11, 1.14, 1.16, 1.18); TAIL = (0, 0, .1, .26, .43, .6, .78, .94)
def strand(ang, L, curl, k, drop):                   # its middle line from tail to head, frame k
    a = math.radians(ang); x = y = 0; P = []; n = round(L * 2 * HEAD[k]); t0 = TAIL[k] * L * 2
    for i in range(n + 1):
        q = i / (L * 2); x += math.cos(a + curl * q) * .5; y += math.sin(a + curl * q) * .5
        if i >= t0: P.append((x, y + drop * (k / 7) ** 2 * (.3 + q), q))
    return P
def quad(px, x, y, a, l, w, tones):                  # a scrap of cloth: slanted, notched at one end, lit on one half of its fold
    u, v = math.cos(a), math.sin(a)
    for i in range(-round(l), round(l) + 1):
        for j in range(-round(l), round(l) + 1):
            p, q = i * u + j * v, -i * v + j * u
            if abs(p + q * .7) <= l / 2 and abs(q) <= w / 2 and not (p > l * .5 - 2.6 and abs(q) < .8): px[round(x + i), round(y + j)] = tones[0] if q + p * .35 < 0 else tones[-1]
def outpx(level, blow, k, size=1.0, seed=0, high=16):
    """1 torn dust that opens on its way, two sods thrown ahead of it | 2 loose scraps of cloth, each turning over | 3 thrown ink: thin runs and drops"""
    px = {}; R = lambda i, n: N_(i, n, seed + 11)
    for n, (up, ang, L, w, curl) in enumerate(OUT[blow]):
        P = strand(ang, L * size, curl, k, 7); N = len(P); y0 = -up * high; one = {}
        if N < 4: continue
        if level < 2:                                # 0: the same out of him that stood there at 1: dark turf, no pale dust
            for i, (x, y, q) in enumerate(P[::2]):
                j = 2 * i / N; r = w * size * (.5 + .8 * j) * (1.15 - .5 * max(0, j - .7) / .3)
                for a in range(-9, 10):
                    for b in range(-9, 10):
                        d = (a * a + b * b * 1.5) / (r * r)
                        X, Y = round(x + a), round(y + y0 + b)
                        if d > 1 or soft(X * .55 + 9 + n * 5, Y * 1.25 - k, seed) < .2 + .5 * d + k * .055: continue
                        c = 'gn'[(b > 0) ^ (X % 5 == 0)] if not level else 'W' if b < 0 and d < .55 and k < 4 else 's'; one[X, Y] = c if one.get((X, Y)) != 'W' else 'W'
            one.update({(x, y + 1): 'g' for x, y in list(one) if (x, y + 1) not in one}); px.update(one)
            if n < 2 and k < 7: x, y, _ = P[-1]; z = {}; stamp(('.g.l.\nlgggl\n.nnn.', 'l.g..\n.gggg\n..nn.')[(n + seed) % 2], (x + 3 + k, y + y0 + k * k * .12), (k // 2 % 4) * 90, z); px.update(ink(z))
        elif level == 2:
            for i in range(4 if n == 0 else 3):
                m = min(N - 1, round(N * (.98 - i * .27 - .1 * R(i, n)))); x, y, _ = P[m]; f = abs(math.cos(i * 1.3 + n + k * .75)); one = {}
                quad(one, x + (R(i, n + 5) - .5) * 5, y + y0 + (R(n, i + 5) - .5) * 9, math.radians(ang) + curl * m / N + (R(i, n + 9) - .5) * 1.6 + k * .3 * (-1) ** i, (9.5 - i * 1.6) * size ** .5 * (1 if k < 5 else .7), 1.6 + 3.4 * f, (RAG[2][0], RAG[2][1])[(i + n) % 2]); px.update(ink(one))
        else:
            for z in range(3 if n == 0 else 2):      # thin runs that fall apart into drops
                g = 1 - .24 * z; wob = (R(z, n) - .5) * 9; M = round(N * g); r0 = (3.6, 2.8, 2.2)[z]
                for i, (x, y, q) in enumerate(P[:M]):
                    j = i / M; r = r0 * (1 - j) ** .8 * (1 if k < 3 else .7)
                    if j > .45 and R(i // 4, z + 3 * n) < (j - .4) * 1.1 + k * .05: continue
                    for a in range(-2, 3):
                        for b in range(-2, 3):
                            if a * a + b * b <= r * r * .4 + .3: one[round(x + a), round(y + y0 + b + wob * j)] = 'k'
                x, y, _ = P[min(N - 1, M - 1)]; e = (round(x + 3 + k * (1.4 - z * .3)), round(y + y0 + wob + k * k * .2)); s_ = 2 if z else 3; [one.__setitem__((e[0] + a, e[1] + b), 'k') for a in range(s_) for b in range(2)]
            if n == 0: one.update({(round(x), round(y + y0) + 1): 'r' if i % 11 < 3 else 'w' for i, (x, y, q) in enumerate(P[N // 8:N // 2]) if i % 11 < 7})
            px.update(one)
    return px
@functools.lru_cache(maxsize=3000)
def spill_(*a): return outpx(*a)
def spill(c, f, way, blow='tap', level=None, size=1.0, z=5, x=None):      # now: it stays where it broke out while the foe goes on
    l = c.me.level if level is None else level; t0 = c.t; h = round((22 if f.big else 16) * getattr(f, 'sq', 1)); X = f.x + way * (f.w - 4) if x is None else x; Y, U = f.y, f.lift; sd = round(f.x) % 7
    def d(sc, t):
        k = t - t0
        if 0 <= k < 8: sc.put(Cell({(a * way, b): v for (a, b), v in spill_(l, blow, k, round(size, 2), sd, h).items()}, True), X, Y + 2, lift=U + 2, shadow=False, z=z)
    c.each.append(d); c.burst({0: 'turf', 1: 'turf', 2: 'ash', 3: 'feather'}[l], X, Y, U + h * .5, 5 + 2 * l, 1.9 * size, 0 if way > 0 else 180, 80, lift=1.5, shape={0: 'leaf', 1: 'leaf', 2: 'shard', 3: 'shard'}[l], rest=16, streak=0, life=22)
