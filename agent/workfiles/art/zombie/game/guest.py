# guest.py: the rule for who hangs out of the old screen's glass while he holds (tellyout.py Guest, tellymix.py Held, outs): the pen's, so that a hand reaches the foe that is there. numbers in, px out,
# round the middle of the glass (tube's num mid <x> <y> <low>, low: how far under it the ground is), y down. a place is (ahead, down, aside) of that middle, px of ground ahead and aside; way: where ahead is
# on the ground, degrees, 0 right, 90 toward us: 0 when he faces right (the side as picked), else the way the glass looks (tube's num looks)
#   look = outs(level, stage, k, low): how it claws, k goes up 1 in 21 frames. a new stage: mix() from the look before, 9 frames; the first from HIDDEN
#   look = hold(look, 0 or 1, place, q): that hand shuts on a foe there, q 0 to 1 in 3 frames
#   guest(level, look, way, low, t) -> px, over the set (way -20 and less: under it); ground(look, way, low) -> flat px. t in frames of 2 ticks
# python3 guest.py: scratch/zombie/tight/guests.txt, cases to port against
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from tellyout import SIZES, TONE, SCREEN, Look, limb, fingers, joint, ink, curve, lerp, EASE
from tellymix import lines
D = .6; OUTWARD = math.radians(62); HIDDEN = lambda: Look(0, a=(2, 1), oa=.1)
def outs(L, n, k, low):
    go = lambda k: (EASE['both'](k / .3), 1) if k < .3 else (1, 1 - (k - .3) / .1) if k < .4 else (1 - EASE['both']((k - .4) / .6), 0); r = ((7,), (4, 21), (11, 27, 38))[L - 1][n - 1]; a, up = go(k % 1); b, vp = go((k + .5) % 1); far = (6 + 2 * L) * (.45 if n == 1 and L > 1 else 1)
    if n == 1: return Look(0, a=(r + far * a, min(low - 2, (6, 6, 9)[L - 1] + 1.5) - 4 * up * a), oa=.3 + .7 * up * a)
    if n == 2: return Look((0, 4, 4)[L - 1], 10, a=(r + far * a, low - 2 - 13 * up * math.sin(a * math.pi * .5)), b=((9, 6), (12, 9))[L - 2], oa=.4 + .6 * up, ob=.35)
    return Look(21 + 3 * math.sin(k * math.tau), 4, a=(r + far * a, low - 2 - 13 * up * a), b=(r - 13 + far * b, low - 4 - 11 * vp * b), oa=.4 + .6 * up, ob=.4 + .6 * vp, head=1.5 * math.sin(k * math.tau), jaw=.7)
def mix(a, b, q): return a.mix(b, q)
def hold(look, hand, place, q):
    n = 'ab'[hand]; at = (*(getattr(look, n) or (2, 1)), 0)[:3]; setattr(look, n, tuple(lerp(u, v, q) for u, v in zip(at, place))); setattr(look, 'o' + n, .25); return look
def guest(L, q, way, low, t):
    C, S = math.cos(math.radians(way)), math.sin(math.radians(way)); turn = abs(S); Q = SIZES[L]; U, F, w = Q['U'], Q['F'], Q['w']; T = TONE[L]; g = {}
    if abs(S) < 1e-9: C, S, turn = 1.0, 0.0, 0.0
    P = lambda a, y, l=0: (a * C - l * S, (a * S + l * C) * D + y); lean = math.radians(q.way); sx, sy = math.cos(lean) * q.out, math.sin(lean) * q.out + math.sin(t * .11) * .6 * (.4 + .1 * L); wide = (2, 3, 6)[L - 1] * turn * min(1, q.out / 9)
    def arm(at, hand, o, side):                      # in the upright plane through shoulder and hand: the elbow stands up over them
        a, y, l = at; b, z, m = (*hand, 0)[:3]; m += side * wide * .8; far = math.hypot(b - a, m - l) if m != l else abs(b - a); e = (1 if b >= a else -1, 0) if m == l else ((b - a) / far, (m - l) / far); d = math.hypot(far, z - y); sg = -1 if m == l and b < a else 1
        if d > U + F - .5: k = (U + F - .5) / d; far *= k; z = y + (z - y) * k; d = U + F - .5
        def elbow(k):                                # swung out to its own side as it is seen from the front or behind: straight up it stands there like a horn
            u, v = sg * far / (d or 1), (z - y) / (d or 1); m_ = k[0] * u + (k[1] - y) * v; px, py = k[0] - m_ * u, k[1] - y - m_ * v; h_ = math.hypot(px, py); b_ = OUTWARD * turn; along = m_ * u + px * math.cos(b_); out_ = h_ * math.sin(b_) * side
            return P(a + e[0] * sg * along - e[1] * out_, y + m_ * v + py * math.cos(b_), l + e[1] * sg * along + e[0] * out_)
        up = max(1.5, min(U, d * 1.15 + 1 - F)) if q.out < 5 else U; hnd = P(a + e[0] * far, z, l + e[1] * far); s0 = P(a, y, l); h = {}; el = None
        if not (q.out < 5 and d <= F + 1): p, r = joint((0, y), (sg * far, z), up, F, 1), joint((0, y), (sg * far, z), up, F, -1); k = min(p, r, key=lambda e: e[1]); el = elbow(k)
        if el: limb(h, s0, el, w * 1.1, w * .85, T)
        o_ = el or s0; limb(h, o_, hnd, w * .9, w * .6, T)
        if el: h.update({(round(el[0]) + x, round(el[1]) + y_): T[0] for x in (-1, 0, 1) for y_ in (-1, 0, 1) if abs(x) + abs(y_) < 2})
        fingers(h, hnd, math.atan2(hnd[1] - o_[1], hnd[0] - o_[0]), L, o); return ink(h)
    def trunk():                                     # narrow in the glass, wide at the shoulders, its ribs across it
        h = {}; w0, w1 = Q['body']; W = curve([P(0, 0), P(sx * .5, sy * .5 - q.out * .1), P(sx, sy)]); n = len(W); wide_ = 1 + .3 * turn
        for i, (x, y) in enumerate(W):
            k = i / n; v = lerp(w0, w1, k) * wide_ * (1 if k < .85 else 1 - (k - .85) * 1.6); a, z = W[max(0, i - 2)], W[min(n - 1, i + 2)]; d = math.dist(a, z) or 1; nx, ny = -(z[1] - a[1]) / d, (z[0] - a[0]) / d
            if nx + ny * .2 > 0 and turn: nx, ny = -nx, -ny
            if turn: nx, ny = -nx, -ny
            e = -v / 2
            while e <= v / 2:
                c = T[0] if e < -v * (.1 if L < 3 else .36) else T[1] if e < v * .28 else T[2]
                if L < 3 and i // 2 % 3 == 0 and -v * .2 < e < v * .4 and i > 5: c = 'k' if e > 0 else 'g'
                if L == 3 and i // 2 % 5 == 0 and -v * .35 < e < v * (.1 + .25 * turn): c = 'g'
                h[round(x + nx * e), round(y + ny * e)] = c; e += .5
        return ink(h)
    def head():                                      # no face, only what looks; from behind not even that
        e = Q['head'][1]; rx, ry = Q['head']; x0, y0 = P(sx + e * 1.15, sy - e * .8 + q.head); h = {}; jaw = q.jaw + .15 * math.sin(t * .17)
        for x in range(-9, 10):
            for y in range(-10, 11):
                k = math.hypot(x / (rx + .2 * max(0, y / ry)), y / (ry + (jaw * 1.6 if y > 0 else 0)))
                if k <= 1: h[round(x0 + x), round(y0 + y)] = 'Z' if S > -.3 and abs(abs(x - C - .5 * (C > .9)) - 2.8) < 1.1 and -1.9 < y < (.6 if jaw < .7 else 1.9) and t % 70 > 3 else 'g' if k > .74 and x + y < -2 else 'Q'
        return ink(h)
    parts = [('b', lambda: arm((sx + 1.5 * (1 - turn), sy - (1 - turn), wide), q.b, q.ob, 1), q.b), ('trunk', trunk, q.out > 2), ('a', lambda: arm((sx - .5 * (1 - turn), sy + 1.5 * (1 - turn), -wide), q.a, q.oa, -1), q.a), ('head', head, q.out > 5)]
    for i in ((0, 1, 2, 3) if turn < .3 else (1, 0, 2, 3) if S > 0 else (0, 2, 3, 1)):
        if parts[i][2]: g.update(parts[i][1]())
    deep = low + 1 + max(0, S) * D * 60; return {(x, y): v for (x, y), v in lines(g, t).items() if x * C >= -SCREEN[L] - 60 * turn and y <= deep}
def ground(q, way, low):                             # the grass goes dark under it
    r = max(q.out, *(h[0] for h in (q.a, q.b) if h)); C, S = math.cos(math.radians(way)), math.sin(math.radians(way)); out = {}
    if not (q.out > 8 or q.a and q.a[1] > low - 6): return out
    for x in range(-round(r) - 6, round(r) + 7):
        for y in range(-round(r) - 6, round(r) + 7):
            u, v = x * C + y / D * S, y / D * C - x * S
            if u >= 2 and ((u - r * .5) / (r * .5 + 4)) ** 2 + (v / 4) ** 2 <= 1: out[x, round(y + low)] = 'g'
    return out
if __name__ == '__main__':
    import random; r = random.Random(3); O = []; most = 0; LOW = (5.05, 15.62, 14.77)
    for L in (1, 2, 3):
        for n in range(1, L + 1):
            for i in range(40):
                k = round(r.uniform(0, 3), 2); way = 0 if i % 4 == 0 else r.randrange(-90, 91, 10); t = r.randrange(400); low = LOW[L - 1]; q = outs(L, n, k, low); grab = ''
                if i % 3 == 0: at = (r.randrange(12, 18 + 12 * L), r.randrange(-4, round(low)), r.randrange(-9, 10)); m = r.choice((.34, .67, 1)); q = hold(q, 0, at, m); grab = f"{at[0]},{at[1]},{at[2]},{m}"
                px = guest(L, q, way, low, t); most = max(most, len(px)); O.append(f"guest {L} {n} {k} {way} {low} {t} {grab or '-'} : " + ' '.join(f'{x},{y},{c}' for (x, y), c in sorted(px.items())))
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'scratch/zombie/tight/guests.txt'), 'w').write('\n'.join(O) + '\n'); print(len(O), 'cases, most px', most)
