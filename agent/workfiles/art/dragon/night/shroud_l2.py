"""shroud_l2: The Man's Cloak. he is put together as the man is, and all of it is grown: brown hair, brown wrists, a red cloak with wine folds whose own collar lies turned down on his shoulders (throat and breast stay bare), open a wine lining whose folds catch a red light, and the road in its hem; thrown open the cloak lets go of the dry leaves that hung in it"""
from night import *
import shroud, arms
COATS = ('black', 'white', 'violet')
SEEN = {}                                       # px of his parts this frame: what lies over the collar, what turns brown
def dusty(q): return 1 - ease(q.open, .1, .4)
def hands(q):
    if 'hands' not in SEEN: r = shroud.rig(q); SEEN['hands'] = [r.near.kn, r.far.kn]
    return SEEN['hands']
def hide(x, y, c, part, q):
    SEEN.setdefault(part, {})[x, y] = c; lv = q.lv; fur = {'A': 'u', 'B': 'u', 'C': 'w', 'D': 'w'}
    if lv < 2: return c
    if part == 'leg' and not q.w and (-1 < x < 9 if q.side else abs(x + .5) < 11) and {2: -8, 3: -9}[lv] + (x % 3 == 0) <= y <= -4: return fur[c]
    if part == 'arm' and q.w:
        d = min(math.dist((x, y), k) for k in hands(q))
        if d < {2: 6, 3: 7.5}[lv]: return fur[c]
    return c
LIGHT = ((.3, .17, .16), (.72, .11, .42))        # the folds of the open lining that catch the light: where across a panel, half their width at the hem, how far up they reach
def cloth(p, q):
    if not p.inside:
        c = 'r' if p.light < .74 or p.v < .12 else 'w'
        if p.open > .3: return 'w' if p.c == 'w' else c if p.c != 'D' else 'w'
        deep = {1: 3, 2: 1.9, 3: 4.4}[q.lv] * dusty(q)
        return c if p.d > deep * (.75 + .45 * math.sin(p.u * 26 + 1)) else 'u' if c == 'r' and p.d >= 1 else 'w'
    if p.open < .3: return 'r' if q.open > .03 and not p.far and p.d < 3 else 'w'
    if p.d < 1.2: return 'r'
    a = p.light
    for at, w, up in LIGHT if q.lv > 1 else ((.45, .24, .2),):
        k = (p.v - up) / (1 - up)
        if k > 0 and p.wide > 4:
            z = (a - at) * p.wide; h = max(.5, w * p.wide * k ** .8)
            if abs(z) <= h: return 'r'
            if q.lv > 1 and at < .5 and 0 < z - h < 1 + .1 * p.wide * k: return 'k'
    return 'k' if p.v < .16 or a * p.wide < .8 else 'w'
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
    """the cloak's own collar, turned down: it lies on the shoulders and stands up behind the neck; throat and breast stay bare"""
    lv = q.lv; k = {2: .8, 3: 1}[lv]; g = q.open; z = ease(g, .04, .5); top = head_px()          # as the wings leave him it slides back under them: no red slab stays on the bare breast
    if z > .9: return
    if q.side:
        (nx, ny), (sx, sy) = P.nape, P.shoulder; n = lambda a, b: (nx + a * k, ny + b * k); h = lambda a, b: (sx + a * k, sy + b * k)
        C = [mix(a, b, z) for a, b in ((n(-1, 3), n(-6, 7)), (n(-6, 1), n(-7, 5)), (n(-10, 2), n(-9, 5)), (h(-8, 1), h(-1, -2)), (h(-4, 5), h(-1, 0)), (h(3, 7), h(0, 1)), (h(6, 3), h(2, 0)))]
        o = poly(C, 'r'); fold = [n(-3, 2), n(-7, 6), h(-1, 3)] if g < .3 else []
        for (x, y) in list(o):
            if (x, y + 1) not in o or (x + 1, y) not in o: o[x, y] = 'w'
        o.update({(round(x), round(y)): 'w' for x, y, _ in (crv([(*p, 1) for p in fold], 8) if fold else ()) if (round(x), round(y)) in o})
    else:
        o = {}
        for s in (1, -1):
            x, y = (abs(P.shoulder[0]) + .5) * s - .5, P.shoulder[1]; h = poly([(x + s * mix(a, 1, z) * k, y + mix(b, -1, z) * k) for a, b in ((-5, 0), (-1, -4), (4, -4), (6.5, -1), (5, 4), (1, 7), (-3, 11), (-4, 6))], 'r')
            o.update({(a, b): 'w' if (a - s, b) not in h or (a, b + 1) not in h or s > 0 and (a + 1, b) not in h else c for (a, b), c in h.items()})
    under_head(px, o, top)
def after(px, q, P):
    true = q.open; q.open = arms.pose(q)['late'] if q.w else true
    if q.lv > 1: collar(px, q, P)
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
