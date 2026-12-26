# runner_moves.py: who comes out of the old screen when he lets go (tellymix.py Runner, man, beast), for game.py: a sheet by who it is, not by a level: 1 the pale one, 2 her with the hair, 3 the black one on all
# fours. by the set's level: 1: 1; 2: 2, who turns and comes back; 3: 3, then 1 (12 frames later, 16 px to one side) and 2 (23 frames, 12 px to the other). round its feet on the ground, plain px: every picture
# goes through the pen's rule game/noise.py before it is seen (lines, tear, trail, homeward). the side is the picked px, front and back are drawn new (Body)
#   out: head first out of the glass, 7 frames; its px behind the glass are left out. num air <share>: lift it by (low - 12.2 k) * share, k 1.1 and 1.28, low of tube's num mid; from the side then nothing under y 1
#   run: by the way it went, so that a foot on the ground stands: 16 places of 2.5 and 3 px, 3: 22 of 3 px; out leads into place 14; picked speed 5, 5.8, 5.8 px a frame, .9 to 1.1 of it by the step
#   fall1 fall2: its legs go, from place 0 and 8, num tear <share> for noise.py; 3 has none: its run stands still, slides and tears. then homeward
#   turn (2): 5 frames from place 0, from the third on she looks back; in (2): 6 frames from place 3, begun 24 px before the glass, looking the way she goes, into it
#   grab, hang (1, 2): both hands on who is too big to throw, 4 frames, then a round of 8; beats on frames 6, 11, 16; then through him: run with tear .62 sin, 6 frames. 3: run at 1.6 px a frame
from game import *
import tellymix as TM
from tellyout import SCREEN
D = .6; PLACES = {1: 16, 2: 16, 3: 22}; NAMES = ('out', 'run', 'fall1', 'fall2', 'turn', 'in', 'grab', 'hang'); FAST = TM.FAST
HEADS = {(1, 1): '''
..kkkkk..
.kWWWWWk.
kWWWWWWgk
kWkkWkkgk
kWkkWkkgk
kgWWkWggk
.kWWWWgk.
.kgkkkgk.
.kgkkkgk.
..kgkgk..
...kkk...''', (1, -1): '''
..kkkkk..
.kWWWWgk.
kWWWWWggk
kWWgWWWgk
kWWWWgWgk
kgWkWWggk
.kWWWggk.
.kgWkggk.
..kgggk..
..kWggk..
...kkk...''', (2, 1): '''
...kkkkk...
.kkkgkkkkk.
.kgkkkkgkk.
kkkkWWgkkkk
kgkWWWWgkgk
kkkkkWkkkkk
kgkkkWkkkgk
kkkWWWWgkkk
kgkgkkkgkgk
kkkgkkkgkkk
kgkkgkgkkkk
.kkkkkkkgk.
..k.kkk.k..''', (2, -1): '''
...kkkkk...
.kkkkgkkkk.
.kgkkgkkgk.
kkgkkkgkkkk
kkkgkkgkkgk
kgkgkkkgkgk
kgkkgkkgkkk
kkgkgkkkgkk
kkgkkgkkgkk
.kkgkgkkkk.
.kgkkkgkgk.
..kk.kk.k..'''}
HEADS = {q: {(x, y): v for y, r in enumerate(p.strip('\n').split('\n')) for x, v in enumerate(r) if v != '.'} for q, p in HEADS.items()}
class Body:
    """bones in the upright plane it runs in, (ahead, down) as man() has them, and aside: seen from the front (d 1) or behind (-1). behind: keep(ahead) says which px are out of the glass"""
    def __init__(s, d, keep=None): s.d, s.keep, s.parts = d, keep, []
    def see(s, p, l): return l, s.d * D * p[0] + p[1]
    def lay(s, px, a0, a1=None, p=None, q=None, over=0):
        if s.keep:
            n = (q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2 if p else 0; at = lambda x, y: a0 if not n else lerp(a0, a1, max(0, min(1, ((x - p[0]) * (q[0] - p[0]) + (y - p[1]) * (q[1] - p[1])) / n))); px = {k: v for k, v in px.items() if s.keep(at(*k))}
        s.parts.append((s.d * (a0 if a1 is None else (a0 + a1) / 2) + over, len(s.parts), px))
    def bone(s, p, l, q, m, w0, w1, tones, over=0, inked=True): a, b = s.see(p, l), s.see(q, m); h = {}; TM.limb(h, a, b, w0, w1, tones); s.lay(ink(h) if inked else h, p[0], q[0], a, b, over)
    def px(s): out = {}; [out.update(p) for _, _, p in sorted(s.parts, key=lambda e: e[:2])]; return out
def clipped(t, l, w): d = math.dist(t, l); return tuple(lerp(i, j, 2 * w / d) for i, j in zip(t, l)) if d > 2 * w else l
def man_(L, s_, d, lean=.55, air=0.0, fall=0.0, grip=0.0, keep=None):      # tellymix.py man, its bones the same, seen from the front or behind
    M = TM.MAN[L]; k = M['k']; S = M['S']; u = (s_ / S) % 1; a = S * .19; hip = (0, -12.2 * k + 1.1 * k * math.cos(math.tau * 2 * (u - .2)) * (1 - air) + 6 * k * fall); ln = lerp(lean, 1.5, air); sh = (hip[0] + 9.6 * k * math.sin(ln), hip[1] - 9.6 * k * math.cos(ln)); B = Body(d, keep); sway = .9 * math.cos(u * math.tau)
    def foot(p):
        p %= 1
        if p < .4: x, y, toe = lerp(a, -a, p / .4), 0, lerp(-.35, .5, max(0, p / .4 * 2 - 1)) if p > .2 else -.1
        else: r = (p - .4) / .6; x = lerp(-a, a, r ** 1.2) - 2 * k * math.sin(r * math.pi) * (r < .5); y = -8.5 * k * math.sin(math.pi * r ** .8); toe = lerp(1.2, -.4, r)
        return (lerp(hip[0] + x, hip[0] - 11 * k, max(air, fall * .8)), lerp(-1 + y, hip[1] + 2.5 * math.sin(p * math.tau), air)), lerp(toe, 1.4, air)
    def leg(p, e):
        ft, toe = foot(p); w = 6.7 * k; kn = max(joint(hip, ft, w, w, 1), joint(hip, ft, w, w, -1), key=lambda q: q[0]); ft = clipped(hip, ft, w); far = (ft[0] - hip[0]) * d < -a * .25; T = 'ggk' if far else 'Wgg'; l0, l1, l2 = e * 2.2 * k, e * (3.3 + .8 * fall) * k, e * 2.8 * k
        B.bone(hip, l0, kn, l1, 3 * k, 2.3 * k, T); B.bone(kn, l1, ft, l2, 2.2 * k, 1.6 * k, T); B.bone(ft, l2, (ft[0] + 3 * k * math.cos(toe), min(0, ft[1] + 3 * k * math.sin(toe))), l2 + e * .6, 1.9, 1.4, T)
    def arm(p, e):
        w = M['arm']; c, z = math.cos(p * math.tau), math.sin(p * math.tau); at = (sh[0], sh[1] + 1.3); h = ((at[0] - 11 - 1.5 * c, at[1] + 3.5 + 3 * z) if d < 0 else (at[0] - 4 - 2 * c, at[1] + 9.5 + 2.5 * z)) if L == 1 else (at[0] + 4 + 13 * c, at[1] + 8 - 4 * z)
        out = (at[0] + 1.75 * w, at[1] + 3 + 2 * (e > 0)); h = tuple(lerp(i, j, max(air, fall, grip)) for i, j in zip(h, out)); el = max(joint(at, h, w, w, 1), joint(at, h, w, w, -1), key=lambda q: q[1]); h = clipped(at, h, w); far = (h[0] - at[0]) * d < -5; T = 'ggk' if far else 'Wgg'
        l0, l1, l2 = e * 4.2 * k + sway, e * (6.6 - 1.4 * air) * k + sway, e * (5.6 - 2 * max(air, grip) + (1.6 if L == 1 else 0) * (1 - air)) * k + sway + (0 if L > 1 else 1.5 * z); B.bone(at, l0, el, l1, 2.4 * k, 2 * k, T); B.bone(el, l1, h, l2, 2 * k, 1.5 * k, T)
        p0, p1 = B.see(el, l1), B.see(h, l2); v = math.atan2(p1[1] - p0[1], p1[0] - p0[0]); q = {}
        for f in (-.7, 0, .6): [q.__setitem__((round(p1[0] + math.cos(v + f * .8) * r), round(p1[1] + math.sin(v + f * .8) * r)), 'g' if far else 'W') for r in range(1, 4 + (L > 1))]
        B.lay(ink(q), h[0], over=.2)
    [leg(u + (.5 if e < 0 else 0), e) for e in (-1, 1)]; [arm(u + (.5 if e > 0 else 0), e) for e in (-1, 1)]; h = {}; W = curve([B.see(hip, 0), B.see((lerp(hip[0], sh[0], .5) - 1.5 * k, lerp(hip[1], sh[1], .5) - .5), sway * .4), B.see(sh, sway)]); n = len(W)
    for i, (x, y) in enumerate(W):                    # the trunk: thin at the hip, wide at the shoulders. from the front its ribs, dark on both sides of the bone; from behind the spine and two blades
        r = i / n; w = lerp(4.2, 9.4 if d > 0 else 8.4, r ** .8) * k; e = -w / 2
        while e <= w / 2:
            rib = r > .35 and round(y) % 2 == 0 and .8 < abs(e) < w * .36 if d > 0 else abs(e) < .6 and round(y) % 2 == 0 or .3 < r < .86 and (round(y) + (e > 0)) % 3 == 0 and 1.2 < abs(e) < w * .4
            h[round(x + e), round(y)] = 'k' if rib else 'W' if e < w * (-.1 if d < 0 else .06) else 'g'; e += .5
    B.lay(ink(h), hip[0], sh[0], B.see(hip, 0), B.see(sh, 0)); hd = (sh[0] + M['neck'][0] * k * lerp(.7, 1.2, ln / 1.5), sh[1] - M['neck'][1] * k * lerp(1.1, -.1, ln / 1.5) + .8 * math.sin(u * 2 * math.tau)); X, Y = B.see(hd, sway); F = HEADS[L, d]; w, b = max(x for x, _ in F) // 2, max(y for _, y in F) // 2 + 1
    B.lay({(round(X) + x - w, round(Y) + y - b): v for (x, y), v in F.items()}, hd[0], over=9 if d > 0 else -.5)
    if L == 2:                                        # her hair stands behind her in the wind: over her head from the front, toward us down her back from behind
        q = {}
        for j in range(9):
            l = (8, 11, 14, 12, 15, 13, 14, 10, 8)[j]
            for r in range(l):
                x = X + (j - 4) * (1.15 + r * .05) + (.3 + r * .11) * math.sin(r * .45 - s_ * .16 + j * .9); y = Y - 4 - r * D + .5 * abs(j - 4) if d > 0 else Y + 2 + r * .85 - .3 * abs(j - 4); q[round(x), round(y)] = 'g' if (r + j * 3) % 6 < 2 and r > 1 else 'k'
        B.lay(q, hd[0] - 4, over=-6 if d > 0 else 14)
    return B.px()
def beast_(s_, d, keep=None):                         # tellymix.py beast: broad, low, its elbows over its back on both sides
    S = 66; u = (s_ / S) % 1; c = math.cos(math.tau * (u - .1)); hip = (-17 + 3 * c, -17 - 2 * c); sh = (9 - 2 * c, -21 + 2.5 * math.sin(math.tau * u)); a = S * .15; B = Body(d, keep)
    def limb4(p, at, lead, front, e):
        p %= 1
        if p < .3: x, y = lerp(a, -a, p / .3), 0
        else: r = (p - .3) / .7; x = lerp(-a, a, r ** 1.1); y = -11 * math.sin(math.pi * r ** .85)
        # drawn in under it, else they stand out over it like horns
        x += 6 if not front and d > 0 else -5 if front and d < 0 else 0; ft = (at[0] + lead + x, -1 + y); U, F = (15, 16) if front else (13, 14); el = min(joint(at, ft, U, F, 1), joint(at, ft, U, F, -1), key=lambda q: q[1]); l0, l1, l2 = (e * 6, e * 13, e * 10) if front else (e * 3, e * 10, e * 8); T = 'gkk'
        B.bone(at, l0, el, l1, 4.8, 3.8, T, inked=False); B.bone(el, l1, ft, l2, 3.8, 2.4, T, inked=False); X, Y = B.see(ft, l2); h = {}
        for f in (-.7, -.1, .5): [h.__setitem__((round(X + math.sin(f) * r), round(Y + d * D * math.cos(f) * r)), 'W' if r == 5 and d > 0 else 'k') for r in range(1, 6)]
        B.lay(h, ft[0], over=1)
    for e in (-1, 1): limb4(u + .12 + (.0 if e < 0 else -.12), hip, 1, False, e); limb4(u + .5 + (.12 if e < 0 else 0), sh, 7, True, e)
    P = [B.see(hip, 0), B.see((-5, -26 - 2.5 * c), 0), B.see(sh, 0), B.see((sh[0] + 6, sh[1] + 1), 0)]; W = curve(P); n = len(W); h = {}
    for i, (x, y) in enumerate(W):                    # a back of bones: a spine, short ribs that hang off it, broken; only its left edge has light
        r = i / n; w = lerp(8, 17, EASE['both'](min(1, r * 1.3))) * (1 if r < .88 else 1 - (r - .88) * 4) if d > 0 else lerp(11, 16, EASE['both'](r)); e = -w / 2
        while e <= w / 2:
            Y = round(y); b = (Y - d * round(abs(e) * .5)) % 5; h[round(x + e), Y] = 'g' if e < -w * .5 + 1 or abs(e) < .5 and Y % 3 < 2 or b == 0 and 1.5 < abs(e) < w * (.18 if e > 0 else .3) and noise2(Y // 5, e > 0, 4) > .25 else 'k'; e += .5
    B.lay(h, hip[0], sh[0] + 6, P[0], P[-1], over=4); X, Y = B.see((sh[0] + 13, sh[1] + 3 + math.sin(math.tau * u)), 0); h = {}
    for x in range(-7, 8):
        for y in range(-7, 11):
            q = math.hypot(x / (5.9 - .32 * max(0, y)), y / (6.4 if y < 0 else 9.4))
            if q <= 1: h[round(X + x), round(Y + y)] = 'W' if d > 0 and .9 < abs(x) < 3.2 and round(-1.5 + abs(x) * -.5) <= y <= round(.4 - abs(x) * .4) else 'g' if q > .72 and x + y < -3 or d > 0 and y == 5 and abs(x) < 2 else 'k'
    B.lay(h, sh[0] + 13, over=6 if d > 0 else 0); return B.px()
def drawn(kind, f, s_, keep=None, **how):
    if f == 'right':
        g = TM.beast(s_, 0) if kind == 3 else TM.man(kind, s_, 0, **{'lean': .55, **how}); return {q: v for q, v in g.items() if not keep or keep(q[0])}
    d = 1 if f == 'down' else -1; return beast_(s_, d, keep) if kind == 3 else man_(kind, s_, d, keep=keep, **how)
BACK = dict(right='left', down='up', up='down')
def back(kind, f, s_, **how):                         # the same, looking back the way it came
    return {(-x, y): v for (x, y), v in drawn(kind, 'right', s_, **how).items()} if f == 'right' else drawn(kind, BACK[f], s_, **how)
class Way:                                            # whole px a frame, the rest kept for the next: v is px of ground, up and down the view shows .6 of them
    def __init__(s, f, x=0.0): s.k = 1 if f == 'right' else D; s.x = x * s.k
    def go(s, v): o = round(s.x); s.x += v * s.k; return round(s.x) - o
def moves(name, f, level):
    K = level; v = FAST[K]; n = PLACES[K]; S = 66 if K == 3 else TM.MAN[K]['S']; low = lambda px: {q: c for q, c in px.items() if q[1] <= 1 or f != 'right'}
    if K == 3 and name not in ('out', 'run') or K == 1 and name in ('turn', 'in'): return []
    if name == 'run': w = Way(f); return [Frame({'': low(drawn(K, f, i * S / n))}, 2, go=w.go(S / n)) for i in range(n)]
    out = []; s_ = 0.0
    if name == 'out':
        x = 12.0 if K == 3 else -10.0; w = Way(f, x)
        for i in range(7):
            q = (i + 1) / 7; air = 0 if K == 3 else 1 - EASE['into'](min(1, q * 1.05)); d = v * (1.15 - .2 * q); x += d; s_ += d; X = round(x); keep = lambda a: X + a > -SCREEN[K]; how = {} if K == 3 else dict(air=air); px = drawn(K, f, s_, keep, **how); out.append(Frame({'': px} if px else {}, 2, go=w.go(d), num=(f'air {air:.2f}',)))
        out[-1].hit = 'lands'
    if name[:4] == 'fall':
        s_ = 0.0 if name == 'fall1' else S / 2; w = Way(f)
        for i in range(9): q = (i + 1) / 9; d = v * (1 - .75 * q); s_ += d; out.append(Frame({'': low(drawn(K, f, s_, fall=EASE['both'](min(1, q * 1.4)), lean=lerp(.55, 1.5, q)))}, 2, go=w.go(d), num=(f'tear {max(0, q - .35) * 1.25:.2f}',)))
        out[4].hit = 'lands'
    if name == 'turn':
        w = Way(f); x = 0
        for i in range(5): d = (3.4, 2, .8, .5, 1)[i]; s_ += d; x = w.go(d if i < 2 else -d); out.append(Frame({'': low((drawn if i < 2 else back)(K, f, s_, lean=(.3, 0, -.2, 0, .3)[i]))}, 2, go=x, num=(f'tear {(.15, .3, .45, .4, .2)[i]}',)))
    if name == 'in':
        s_ = 3 * S / n; x = 24.0; w = Way(f)
        for i in range(6): air = EASE['both']((i + 1) / 6); d = v * 1.1; s_ += d; x -= d; X = round(x); px = drawn(K, f, s_, lambda a: X - a > -SCREEN[K], air=air); out.append(Frame({'': px} if px else {}, 2, go=w.go(d), num=(f'air {air:.2f}',)))
    if name == 'grab': out = [Frame({'': low(drawn(K, f, (i + 1) * 1.6, grip=(i + 1) / 4))}) for i in range(4)]
    if name == 'hang': out = [Frame({'': low(drawn(K, f, 6.4 + i * S / 8, grip=1))}, 6) for i in range(8)]
    return out
