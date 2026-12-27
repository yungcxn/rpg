"""shroud_l2: The Man's Cloak. he is put together as the man is, and all of it is grown: a mop of brown hair, a red collar the jaw sinks into, a brown breast under it, brown wrists, a red cloak with wine folds, and the road in its hem; thrown open the cloak lets go of the dry leaves that hung in it"""
from night import *
import shroud, arms
from kit import blade
COATS = ('black', 'white', 'violet')
SEEN = {}                                       # px of his parts this frame: what lies over the collar, what turns brown
def dusty(q): return 1 - ease(q.open, .1, .4)
def hands(q):
    if 'hands' not in SEEN: r = shroud.rig(q); SEEN['hands'] = [r.near.kn, r.far.kn]
    return SEEN['hands']
def hide(x, y, c, part, q):
    SEEN.setdefault(part, {})[x, y] = c; lv = q.lv; fur = {'A': 'u', 'B': 'u', 'C': 'w', 'D': 'w'}
    if part == 'trunk' and not q.side and lv > 1: return {'B': 'u', 'C': 'u' if lv > 2 else 'w', 'D': 'w'}.get(c, c)
    if lv < 2: return c
    if part == 'leg' and not q.w and (-1 < x < 9 if q.side else abs(x + .5) < 11) and {2: -8, 3: -9}[lv] + (x % 3 == 0) <= y <= -4: return fur[c]
    if part == 'arm' and q.w:
        d = min(math.dist((x, y), k) for k in hands(q))
        if d < {2: 6, 3: 7.5}[lv]: return fur[c]
    return c
def cloth(p, q):
    if not p.inside:
        c = 'r' if p.light < .74 or p.v < .12 else 'w'
        if p.open > .3: return 'w' if p.c == 'w' else c if p.c != 'D' else 'w'
        deep = {1: 3.4, 2: 3, 3: 4.4}[q.lv] * dusty(q)
        return c if p.d > deep * (.75 + .45 * math.sin(p.u * 26 + 1)) else 'u' if c == 'r' and p.d >= 1 else 'w'
    if p.open < .3: return 'r' if q.open > .03 and not p.far and p.d < 3 else 'w'
    if p.d < {1: 1.6, 2: 2, 3: 2.4}[q.lv] + 1.3 * math.sin(p.u * 40): return 'r'
    return 'w' if p.light < .8 else 'k'
AROUND = ((1, 0), (-1, 0), (0, 1), (0, -1))
def head_px():
    H = SEEN.get('head', {}); rows = {}; [rows.setdefault(y, []).append(x) for x, y in H]; top = {(x, y) for y, r in rows.items() for x in range(min(r), max(r) + 1)} | set(SEEN.get('ear', {}))
    return top | {(x + a, y + b) for x, y in top for a, b in AROUND}
def under_head(px, o, top):
    """lays o over all but head and ears; 2 px of it lie in their shade"""
    for k in {(x + a, y + b) for x, y in o for a, b in AROUND} - set(o) - top: px[k] = 'k'
    for (x, y), c in o.items():
        if (x, y) not in top: px[x, y] = 'w' if c == 'r' and ((x, y - 1) in top or (x, y - 2) in top) else c
def collar(px, q, P):
    k = {2: .8, 3: 1}[q.lv]; g = q.open; top = head_px(); sway = wave(q.t, 2, -.15) * .5
    if q.side:
        x, y = P.nape[0] - 1, P.nape[1] - 6 * k; at = lambda a, b: (x + a * k, y + b * k); o = poly([at(-8, 7), at(-3, 5), at(4, 9), at(15 - 4 * g, 11), at(15 - 4 * g, 14), at(11 - 4 * g, 20 + sway), at(5, 18.5), at(-1, 14)], 'r', True)
        for u, v, r in ((at(-4, 8.5), at(12 - 4 * g, 16.5 + sway), 5),):          # the fold round his neck
            for i in range(24): f = i / 23; X, Y = mix(u, v, f); K = round(X), round(Y + r * k * .5 * math.sin(math.pi * f) ** 1); o.update({K: 'w'} if K in o else {})
    else:
        x, y = P.mouth[0], P.mouth[1] + 3; o = {}
        for s in (1, -1):
            h = poly([(x + s * a * k - (s < 0), y + b * k) for a, b in ((0, 0), (5, -3), (9, -12), (12.5, -11), (12, -4), (7, 3), (0, 8 + sway))], 'r'); o.update(h)
        o.update({(a, b): 'w' for a, b in o if a > x and (a + 1, b) not in o or (a, b + 1) not in o and a > x - 3})
        for s in (1, -1):
            for i in range(20): f = i / 19; K = round(x + s * mix(10.5, 0, f) * k - (s < 0)), round(y + mix(-7, 4.5 + sway, f ** 1.3) * k); o.update({K: 'w'} if K in o and i % 20 > 3 else {})
    if q.lv > 2 and not q.side: o.update({(round(x) + a, round(y + 5 + sway) + b): c for a, b, c in ((-2, 1, 'o'), (-1, 0, 's'), (0, 0, 's'), (1, -1, 's'), (-1, 1, 'o'), (0, 1, 'o'))})          # his gold: one claw holds it
    under_head(px, o, top)
MANE = {1: [], 2: [(-5, 10, 194, 4)], 3: [(-10, 13, 188, 5), (-6, 11.5, 192, 6)]}
MOP = {2: [(-6, 3, 200, 4), (-4, 1, 150, 4), (-1, 0, 110, 4), (2, 0, 60, 4), (4, 2, 20, 4)], 3: [(-7, 4, 205, 5), (-5, 2, 165, 5), (4, 2, 10, 5), (-3, 1, 138, 4.5), (2, 1, 38, 5), (0, 1, 115, 4), (6, 4, -25, 5)]}
def after(px, q, P):
    lv = q.lv; true = q.open; q.open = arms.pose(q)['late'] if q.w else true
    if lv > 1:
        if not q.side:
            o = {}; x, y = P.skull; w = 5 * wave(q.t, 1, .1); [o.update(blade((x + a, y + b), d + w * math.sin(n * 1.7), l + q.open, 3.4, .5, 'uuw', blunt=.25)) for n, (a, b, d, l) in enumerate(MOP[lv])]; under_head(px, o, head_px())
        collar(px, q, P)
        if q.side: shroud.hair(px, q, [(P.nape[0] - 1 + a, P.nape[1] - 6 + b, d, l) for a, b, d, l in MANE[lv] if q.open < .25])
    SEEN.clear(); q.open = true
LEAF = ("""
.ooo
oooou
uuu""", """
...oo
.oou
ouu""", """
ooo
..uuu""", """
oo
.ooo
..uuo""")
DRY = ({}, {'o': 'u', 'u': 'w'}, {'o': 'o', 'u': 'w'}, {'o': 's', 'u': 'o'}, {'o': 'u', 'u': 'w'})
def leaf(put, q, at, x, vx, up, seed, y=2, small=False):
    """a dry leaf out of the folds: thrown, swings down, turns over, lies, curls up and is gone"""
    age = (q.t - at) % LOOP; g = .62 + .2 * noise(seed, 1); rise = 3.2 * (1 - .8 ** age) if vx else 0; air = (up + 3.2 * (vx != 0)) / g; a = min(age, air); h = max(0, up + rise - g * a); lies = age - air
    if lies > 16: return
    z = x + vx * (1 - .93 ** a) / .07 + 2.6 * math.sin(a * .21 + seed * 2.4) * min(1, a / 6); o = {}
    f = 0 if 0 < lies < 9 else 2 if lies >= 9 else int(a / 5 + seed) % 4; grid(o, LEAF[f if not small else 1 + f % 2], -2, -1)
    if lies > 12: o = {(0, 0): 'o', (1, 0): 'u'}
    put({k: DRY[seed % 5].get(c, c) for k, c in o.items()}, z, y, round(h))
def leaves(put, q, near):
    """the road is in his cloak: thrown open it lets go of dry leaves, and at rest one now and then comes loose"""
    lv = q.lv; n = {1: 2, 2: 6, 3: 11}[lv]; w = {1: 14, 2: 24, 3: 32}[lv]; high = {1: 12, 2: 32, 3: 42}[lv]
    for i in range(n):
        s = 1 if i % 2 else -1; u = (i + .5) / n
        if (i % 3 > 0) == near: leaf(put, q, 37 + i % 5, s * w * (.25 + .6 * noise(i, 4)) - (w * .3 if q.side else 0), s * (.5 + .9 * noise(i, 7)), high * (.3 + .7 * ((i * 5) % n) / n), i, 3 if near else 0, lv == 1)
    if near:
        for i, (at, x) in enumerate(((93, -.75), (12, .55 if not q.side else -.45))[:lv - 1]): leaf(put, q, at, x * w * .8, 0, {2: 9, 3: 9}[lv], i, 3)
def under(put, q): leaves(put, q, False)
def over(put, q): leaves(put, q, True)
