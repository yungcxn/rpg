"""shroud_l6: One Shoulder. the cloak lies over his left side only; plates of the other colour grew on the bare right arm: the black one has a bone white arm, the white one a black arm; between the plates and at the elbow his own hide is seen, no cast. from the side we see the bare one, the light comes from there. he lowers himself: the cloak swings; the plates lift one after another, blue light stands in the gaps, and the thorns of the shoulder burn; open, one wing is the red lining, the other night skin on the bones of the bare arm"""
from night import *
import shroud, arms
from arms import sol
from kit import candle
COATS = ('black', 'white', 'violet')
PLATE = dict(black=('WWyb', -.7, -.1, .5), white=('bnkk', -.35, .5, 2), violet=('Weip', -.35, .1, .7))          # four letters down a plate, and where they change
PIECES = {(False, True): {1: ((0, .46),), 2: ((0, .4), (.47, .84)), 3: ((0, .24), (.33, .52), (.68, .96))},          # q.w, q.side: where each plate begins and ends on the way down the arm
          (False, False): {1: ((0, .46),), 2: ((0, .42), (.5, .86)), 3: ((0, .36), (.5, .68), (.8, .98))},
          (True, True): {1: ((0, .42),), 2: ((.08, .28), (.5, .82)), 3: ((.1, .27), (.45, .68), (.74, .95))},
          (True, False): {1: ((0, .46),), 2: ((0, .4), (.5, .86)), 3: ((0, .3), (.46, .64), (.77, .95))}}
GLINT = dict(black='WWWy', white='Wybn', violet='WWei')
SEEN = {}
def laid(s, q): q.now = s; return s == 1
def hide(x, y, c, part, q):
    SEEN.setdefault(part, {})[x, y] = c
    return PLATE[q.coat][0]['ABCD'.index(c) - (part == 'finger' and c in 'BC')] if part == 'finger' and q.lv > 1 and getattr(q, 'now', 1) < 0 else c
def swing(u, v, q, far):
    """the cloth hangs from one shoulder like one weight; the thrown back wing keeps close behind his arm"""
    k = 1 - ease(q.open, 0, .3)
    if q.side: return (pendulum(q) * v * v * (1. if far else .3), 0) if k else (0, 0)
    return (2.5 * k, 0) if getattr(q, 'now', 1) < 0 else (pendulum(q) * v * v, 0)
def pendulum(q): t = q.t; return (.9 * wave(t, 2) + {1: 2, 2: 3, 3: 4}[q.lv] * (bump(t, 24, 30, 31, 37) - 1.2 * bump(t, 78, 84, 85, 91)) + 1.2 * bump(t, 84, 90, 91, 96)) * (1 - ease(q.open, .1, .4))
AROUND = ((1, 0), (-1, 0), (0, 1), (0, -1))
def head_px():
    H = SEEN.get('head', {}); rows = {}; [rows.setdefault(y, []).append(x) for x, y in H]; top = {(x, y) for y, r in rows.items() for x in range(min(r), max(r) + 1)} | set(SEEN.get('ear', {}))
    return top | {(x + a, y + b) for x, y in top for a, b in AROUND}
def under_head(px, o, top, ink=True):
    if ink:
        for k in {(x + a, y + b) for x, y in o for a, b in AROUND} - set(o) - top: px[k] = 'k'
    px.update({k: c for k, c in o.items() if k not in top})
def rise(q): lv = q.lv; return q.b - {1: 1, 2: 2, 3: 2}[lv] * bump(q.t, 24, 33, 34, 40) + {1: 1, 2: 2, 3: 3}[lv] * q.open
def bones(q):
    """rows x y radius down the bare arm, shoulder first, and the way its thorns point"""
    lv = q.lv; up = rise(q); w = {1: .4, 2: .7, 3: 1}[lv]
    if not q.w:
        F = (shroud.FOUR if q.side else shroud.FOURF)[lv]['fore']; a, b, c = F if len(F) > 2 else (F[0], mix(*F, .5), F[1])
        if q.side: return [(a[0] - 5 * w, a[1] - 4.2 * w - up, a[2] * .85), (a[0], a[1] - up, a[2] + .6), (*b[:2], b[2] + .7), (c[0] - .3, c[1] - .5, c[2] + .5)], 163
        m = lambda p: (-p[0] - 1, p[1]); return [(m(a)[0] - 1.5 * w, a[1] - 6 * w - up, a[2] * .9), (m(a)[0] - 1.6 * w, a[1] - up, a[2] + .5), (*m(b), b[2] + .8), (*m(c), c[2] + .5)], 122
    r = shroud.rig(q); a = r.near; W = shroud.ARMF[lv]; sh, el, kn = a.sh, a.el, a.kn; z = 1 - q.open
    if not q.side: s = a.s; d = shroud.APART[lv] * z; kn = (kn[0] + s * d, kn[1]); el = (el[0] + s * d * .2, el[1] + (0, 3, 5)[lv - 1] * z)
    return [(*mix(sh, el, .6), W * 1.15), (*el, W * 1.25), (*mix(el, kn, .4), W * 1.25), (*mix(el, kn, .84), W)], 150 if q.side else 125
def plate(seg, tone, cut, wide=1., sun=(.6, .8)):
    """one plate over a stretch of the arm: rounded and lit above, wider below and drawn out to a point that lies over the next; its outer corner stands off as a hook"""
    (x0, y0, r0), (x1, y1, r1) = seg[0], seg[-1]; l = math.hypot(x1 - x0, y1 - y0) or 1; ux, uy = (x1 - x0) / l, (y1 - y0) / l; nx, ny = -uy, ux; f = 1 if nx * sun[0] + ny * sun[1] > 0 else -1; o = {}; R = math.ceil(l + r0 + r1) + 2
    for x in range(round(x0) - R, round(x0) + R + 1):
        for y in range(round(y0) - R, round(y0) + R + 1):
            dx, dy = x - x0, y - y0; v = (dx * ux + dy * uy) / l; c = clamp(v); h = mix(r0 * .95, r1 * 1.12, c) * wide; s = (dx * nx + dy * ny) / h * f; s /= 1 + (.34 * c ** 2 if s < 0 else 0)
            if abs(s) > 1 or v > 1 + (.1 + .42 * (1 - abs(s + .15) / 1.15) - .1 * (s > .5)) * min(1, 5 / l) or v < 0 and (v * l) ** 2 > (h * .55) ** 2 * (1 - s * s): continue
            k = .75 * s + 1.1 * (v - .45); o[x, y] = tone[0] if k < cut[0] else tone[1] if k < cut[1] else tone[2] if k < cut[2] else tone[3]
    return o, (ux, uy), (-nx * f, -ny * f)
def thorn(x, y, deg, ln, w, tone):
    """a sharp hooked thorn: its upper edge lit"""
    c, n = math.cos(math.radians(deg)), -math.sin(math.radians(deg)); up = (n, -c) if -c < 0 else (-n, c); at = lambda u, v: (x + c * u + up[0] * v, y + n * u + up[1] * v); o = {}
    for a, b in poly([at(-1, w / 2), at(ln * .5, w * .42), at(ln, w * .55), at(ln * .55, -w * .22), at(-1, -w / 2)]): v = (a - x) * up[0] + (b - y) * up[1]; o[a, b] = tone[0] if v > .2 else tone[2] if v < -.9 else tone[1]
    return o
def plates(px, q, top):
    lv = q.lv; T, *cut = PLATE[q.coat]; L = GLINT[q.coat]; R, deg = bones(q); C = crv(R, 12); ends = PIECES[q.w, q.side][lv]; n = len(ends); m = len(C) - 1; t = q.t; fires = {}; sun = (-.2, 1) if q.w and q.side else (.6, .8) if q.w else (.9, .3)
    way = [0]; [way.append(way[-1] + math.dist(a[:2], b[:2])) for a, b in zip(C, C[1:])]; at = lambda u: min(range(m + 1), key=lambda i: abs(way[i] - u * way[-1]))
    for k in range(n - 1, -1, -1):
        a, b = C[at(ends[k][0])], C[at(ends[k][1])]; e = bump(t, 38 + 3 * k, 43 + 3 * k, 62 + k, 73 + k) if lv > 1 else 0; lit = 2 < t - 5 * k < 7; tone = L if lit else T; wide = 1.12 if k == 0 else 1
        g = 1.3 * e; o, (ux, uy), (nx, ny) = plate([a, (b[0] - ux_(a, b)[0] * g, b[1] - ux_(a, b)[1] * g, b[2])], tone, cut, wide, sun)
        if e > .12:
            low, *_ = plate([a, (b[0] + ux * .9, b[1] + uy * .9, b[2])], ('H' if e < .5 or k % 2 and q.coat != 'white' else 'G') * 4, cut, wide, sun); under_head(px, low, top)
        if k == 0:
            x, y = a[0] + nx * a[2] * .5, a[1] + ny * a[2] * .5; hang = -1 if q.side else 1
            for z in range({1: 1, 2: 2, 3: 3}[lv])[::-1]:
                d = deg + z * 25 * (1 if not q.side else .9) + 14 * e * hang; ln = {1: 4.5, 2: 7, 3: 9.5}[lv] * (1, .72, .5)[z] + a[2] * .4; u = z * 2.6; under_head(px, thorn(x + ux * u, y + uy * u, d, ln, {1: 3, 2: 3.6, 3: 4.6}[lv] * (1, .85, .75)[z], tone), top); fires[z] = (x + ux * u + math.cos(math.radians(d)) * ln, y + uy * u - math.sin(math.radians(d)) * ln, {1: 4, 2: 7, 3: 10}[lv] * (1, .8, .65)[z] * bump(t, 41 + 3 * z, 48 + 3 * z, 63 + 2 * z, 74 + 2 * z))
        under_head(px, o, top)
    [candle(px, x, y, h, t, z) for z, (x, y, h) in fires.items()]
def ux_(a, b): l = math.dist(a[:2], b[:2]) or 1; return (b[0] - a[0]) / l, (b[1] - a[1]) / l
def drape(px, q, top):
    """from the front: the cloak drawn over his breast, from the covered shoulder to under the bare arm"""
    lv = q.lv; k = ease(q.open, .02, .3)
    if k >= 1: return
    V = shroud.FOURF[lv]; up = rise(q); ox, oy = {1: (8, -11), 2: (11, -19), 3: (14, -20)}[lv] if not q.w else {1: (9, -11), 2: (11, -18), 3: (14, -19)}[lv]; oy -= up * .8; p = pendulum(q)
    A = {1: (-4, -5), 2: (-5, -11), 3: (-7, -10)}[lv]; M = {1: (3, -2), 2: (3, -6), 3: (3, -4)}[lv]; Z = {1: (10, -1), 2: (11, -7), 3: (14, -2)}[lv]; A, M = (mix((x + p, y - up * .4), Z, k) for x, y in (A, M)); o = {}; N = 40; red = {1: 1.8, 2: 2.4, 3: 3}[lv]
    for i in range(N + 1):
        u = i / N; e = tuple((1 - u) ** 2 * a + 2 * u * (1 - u) * (2 * m - (a + z) / 2) + u * u * z for a, m, z in zip(A, M, Z)); ln = math.dist(e, (ox, oy))
        for j in range(60):
            v = j / 59; sag = 2.2 * math.sin(math.pi * v) * (1 - u); x, y = mix(ox - 3 * (1 - u) * (lv > 1), e[0], v), mix(oy, e[1], v) + sag; off = u * ln * v; t = (u * 3.2 + .25) % 1; d = (1 - v) * ln
            o[round(x), round(y)] = ('w' if off < .8 else 'r' if off < red else 'k') if off < red + .8 and v > .1 else 'r' if d < 1.6 and t < .6 else 'w' if d < 1.6 else 'A' if t < .16 and v > .3 else 'B' if t < .55 or v < .15 else 'C' if t < .8 else 'D'
    under_head(px, o, top)
def fore(px, q):
    """from the side: the cloak hangs before the far shoulder, its red edge ahead of him"""
    lv = q.lv; k = ease(q.open, .02, .3)
    if k >= 1 or lv == 1: return
    x, y = {2: (11, -16), 3: (14, -16)}[lv] if not q.w else {2: (7, -16), 3: (10, -14)}[lv]; y -= rise(q) * .6; p = pendulum(q); ln = {2: 9, 3: 12}[lv] * (1 - k); o = {}
    for i in range(round(ln)):
        v = i / max(1, ln - 1); a = x + 2 + 3 * v + p * v; w = 2 + 4 * v
        for j in range(round(w) + 1): o[round(a) - j, round(y + i)] = 'r' if j < 2 and v < .97 else 'w' if j == 2 or i > ln - 2 else 'D' if j == 3 else 'C'
    for e in {(a + c, b + d) for a, b in o for c, d in AROUND} - set(o): px.setdefault(e, 'k')
    [px.setdefault(e, c) for e, c in o.items()]
SKIN = dict(black='nk', white='nk', violet='pw')                                  # his bare wing has no lining: night skin on the bones of the bare arm
def cloth(p, q):
    if q.now > 0: return 'r' if p.far and p.open > .3 and p.d < {1: 2, 2: 3, 3: 4.5}[q.lv] + math.sin(p.u * 40) else p.c
    if (p.open >= .3 or p.v > 1.05 - 6 * q.open) and p.c in 'rw': return SKIN[q.coat][p.light > .62 or p.v < .16]
    return 'D' if p.open < .3 and p.c in 'rw' and not q.side else p.c
def after(px, q, P):
    true = q.open; q.open = arms.pose(q)['late'] if q.w else true
    top = set() if q.w and q.side and q.open > .3 else head_px()
    if q.side: fore(px, q)
    else:
        if not q.w and q.open < .3:                         # the thumb of the thrown back wing lies under the plate
            x, y = P.wrist; [px.pop((a, b), None) for a in range(round(x) - 4, round(x) + 4) for b in range(round(y) - 4, round(y) + 1) if (a, b) not in top]
        drape(px, q, top)
    if q.w:                                                 # the thorn at his elbow is of the same bone
        T = PLATE[q.coat][0]; x, y = P.elbow; [px.update({e: T[0] if px[e] == 's' else T[2]}) for e in list(px) if px[e] in 'so' and math.dist(e, (x, y)) < 9 and e not in top]
    if not q.w or q.side or q.open < .25: plates(px, q, top)          # the wyvern's arm thrown open is foreshortened: plates on it are a blue clump beside the ear
    SEEN.clear(); q.open = true
def over(put, q):
    """at rest: the glint begins with a star on the longest thorn"""
    lv = q.lv; up = shroud.lift(q)
    if lv > 1 and 0 <= q.t - 4 < 7:
        R, deg = bones(q); a = q.t - 4; x, y, r = R[0]; z = {2: 7, 3: 10}[lv]; g = (0, 1, 2, 2, 2, 1, 0)[a] - (lv < 3); c = {(0, 0): 'W'}; [c.update({(d * u, d * v): 'W' if d < 2 else 'y'}) for d in range(1, max(0, g) + 1) for u, v in AROUND]
        put(c, x + math.cos(math.radians(deg)) * z * .8, 3, -y + 3 + math.sin(math.radians(deg)) * z * .8 + up)
