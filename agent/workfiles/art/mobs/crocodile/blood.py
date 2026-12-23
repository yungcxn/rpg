# blood.py: one blood for both clips: streaks 2 px thick that taper, torn flecks on the ground, a pool that grows
from stage import *
def art(rows, ax=None, ay=None, raw=False):
    rows = rows.split('/'); ax = len(rows[0]) // 2 if ax is None else ax; ay = len(rows) - 1 if ay is None else ay
    px = {(x - ax, y - ay): c for y, r in enumerate(rows) for x, c in enumerate(r) if c not in '. '}
    return Cell(px if raw else ink(px))
FLECK = [art('..rrr..r/rrrrrrr./.wwrrr..', 4, 1, True), art('.rrrr/rrrw./.ww..', 2, 1, True), art('rrr..rr/.wrrrr./...ww..', 3, 1, True), art('.rrr/rrw.', 2, 1, True)]
def streak(vx, vy, long):       # flies along vx, vy (vy down the picture): thick head, thin end behind it
    a = round(math.atan2(vy, vx) / math.pi * 12) / 12 * math.pi; ca, sa = math.cos(a), math.sin(a); px = {}
    for i in range(long, -1, -1):
        x, y = round(-ca * i), round(-sa * i)
        if i > long * .6: px[x, y] = 'r'; continue
        flat = abs(ca) > .5; px[(x, y + 1) if flat else (x + 1, y)] = 'r'; px[x, y] = 'r'
        if long > 3 and 0 < i <= long * .4: px.setdefault((x, y + 2) if flat else (x + 2, y), 'w')
    return Cell(px)
def spray(ev, f, x, y, z, vs):
    for n, v in enumerate(vs): ev.append(('drop', f + n % 2, x + v[0], y + v[1], z + n % 3 * 2, *v, n))
def draw_drop(S, e, t, stay=999):
    _, _, x, y, z, vx, vy, vz, n = e; g = .42; land = int((vz + math.sqrt(vz * vz + 2 * g * z)) / g); size = (6, 4, 7, 5, 3)[n % 5]
    if t < land:
        w = vz - g * t; sp = math.hypot(vx, vy - w); S.put(streak(vx, vy - w, max(2, min(size, round(1 + sp * 1.7)))), x + vx * t, y + vy * t, lift=z + vz * t - g * t * t / 2, shadow=False, z=6)
    elif t < land + stay: c = FLECK[n % 4 if t > land else 3]; S.flat(c.flip() if vx < 0 else c, x + vx * land, y + vy * land)
def pool(t, size=15, seed=1):   # t frames old: a flat ragged lake, dark along its lower rim
    u = 1 - (1 - min(1, max(0, t) / 34)) ** 2; R = 3 + (size - 3) * round(u * 12) / 12; px = {}
    def rim(a): return R * (.94 + .1 * math.sin(2 * a + seed) + .13 * math.sin(7 * a + 2 * seed) + .12 * math.sin(11 * a + seed * 3) + .06 * math.sin(17 * a))
    for y in range(-14, 15):
        for x in range(-34, 35):
            Y = y / .4
            if math.hypot(x, Y) <= rim(math.atan2(Y, x)): px[x, y] = 'r'
    for x, y in list(px):
        if y > 0 and abs(x) < R * .8 and not any((x, q) in px for q in range(y + 1, 15)): px[x, y] = 'w'
    return Cell(px)
