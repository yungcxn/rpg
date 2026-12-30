# parts3_h3.py: ice for the winter king: drawn planes that grow, crack along a jagged line and come apart, frost that creeps up cloth, a pool
from parts_g import *
def art(x0, y0, text):                                # a drawing, a line a row; says when a row is not as long as the first
    r = text.split(); assert len({len(q) for q in r}) == 1, [(i, len(q)) for i, q in enumerate(r)]; return rows(x0, y0, text)
def ease(k): k = max(0., min(1., k)); return k * k * (3 - 2 * k)
def ramp(t, a, b): return ease((t - a) / (b - a))
def shorter(px, l, r, cut, n):                        # the point between the columns l..r is n px lower: rows over cut sink behind what is under it
    if n <= 0: return px
    o = {p: c for p, c in px.items() if not (l <= p[0] <= r and p[1] < cut)}
    for (x, y), c in px.items():
        if l <= x <= r and y < cut and y + n < cut: o[x, y + n] = c
    return o
def jag(y, x, seed=0): return x + (0, 0, 0, 1, 1, 1, 0, 0, 0, 0, -1, -1)[(y + seed) % 12]     # where a crack runs in row y
def split(px, x, y0, y1, wide, seed=0, side=-1, dark='k'):    # a crack from row y0 to y1; wide 0: a dark line, more: what is on its side has moved off by so much
    o = {}
    for (a, y), c in px.items():
        j = jag(y, x, seed)
        if y0 <= y and (a < j if side < 0 else a > j): o[a + side * wide, y] = c
        else: o.setdefault((a, y), c)
    for y in range(y0, y1 + 1):
        j = jag(y, x, seed)
        if (j, y) not in px or px[j, y] == 'k': continue
        for v in range(wide + 1): o[j + side * v, y] = dark
        q = (j + side * (wide + 1), y)
        if o.get(q, 'k') != 'k': o[q] = 'W'
    return o
UP = {'b': 'y', 'y': 'W', 'n': 'b', 'p': 'i'}
def sheen(px, X, slope=.6, wide=1.3, up=UP): return {(x, y): up.get(c, c) if abs(x + y * slope - X) < wide else c for (x, y), c in px.items()}   # light through the ice at the slant X
def creep(px, high, foot, prof=(0, 2, 1, 3, 1, 0, 2, 3, 1, 2)):  # frost grows up the cloth from its hem: the cloth under it is pale, its upper edge feathered and bright
    o = dict(px)
    for (x, y), c in px.items():
        v = foot - y; top = high - prof[x % len(prof)] * .7
        if c in 'nb' and v < top: o[x, y] = 'W' if v > top - 1.1 else 'y' if x < 2 or c == 'b' else 'b'
    return o
def snap(px, side, yc, off, dark='n'):                 # a column broken across on one side (-1 left, 1 right): the jagged line, light over it; off: what is under it has slipped outwards
    o = {}; line = lambda x: yc + (0, 1, 0, -1, -1)[x % 5]
    for (x, y), c in px.items():
        if (x + .5) * side > 0 and y >= line(x) and off: o[x + side * off, y] = c
        else: o.setdefault((x, y), c)
    for x in range(-14, 14):
        if (x + .5) * side <= 0: continue
        y = line(x)
        if o.get((x, y), 'k') != 'k': o[x, y] = dark
        if o.get((x, y - 1), 'k') != 'k': o[x, y - 1] = 'W'
    return o
def q_(x, y): return (x // 5 + y) % 3 != 0
def pool(cx, cy, rx, ry, seed=0, streak=0):           # ice on the grass: a blue depth, a light lip above, ink below; its shore has bays
    px = {}
    for x in range(-33, 33):
        for y in range(-12, 19):
            a = math.atan2((y - cy) / ry, (x - cx) / rx); R = 1 + .09 * math.sin(3 * a + seed) + .08 * math.sin(7 * a + seed * 2.1); q = math.hypot((x - cx) / rx, (y - cy) / ry) / R
            if q < 1: px[x, y] = 'n' if q < .5 else 'b' if q < .84 else 'y'
    for _ in (0, 1): px = {q: c for q, c in px.items() if sum(r in px for r in n4(q)) > 1}
    for (x, y), c in list(px.items()):
        if (x, y - 1) not in px: px[x, y] = 'W'
        elif c in 'bn' and (x + 2 * y + streak) % 11 in (0, 1) and q_(x, y): px[x, y] = 'y'
    return rim(px)
def splitl(px, x, y0, lean, wide, side=-1, seed=0, dark='k'):  # split along a line that leans by lean px a row, for the cape seen from the side
    a = {(X - round(lean * (y - y0)), y): c for (X, y), c in px.items()}; ys = [y for _, y in px]
    return {(X + round(lean * (y - y0)), y): c for (X, y), c in split(a, x, y0, max(ys), wide, seed, side, dark).items()}
def turnpx(px, quarter):                              # a loose piece turned by quarters round its middle
    if not px: return px
    cx = (min(x for x, _ in px) + max(x for x, _ in px)) // 2; cy = (min(y for _, y in px) + max(y for _, y in px)) // 2; o = {}
    for (x, y), c in px.items():
        a, b = x - cx, y - cy
        for _ in range(quarter % 4): a, b = -b, a
        o[a, b] = c
    return o
BURST = ('.W...W ..yWy. .WybWy', 'W....y ..W... y..yWb .b....', 'y.....b ....... W..y..y', 'y......y')    # a piece of ice on the ground: whole hit, chips, crumbs
PLATE = ('..yWWWy.. .yWyyyyb. ..bbbbb..', '..yWWWyyy. yWyyyWyyyb bbyyWyybbn ..nnnnnn..', '..yWWkyyy. yWyyknyyyb bbyynkybbn ..nnn.nn..', '..yW..yyy. yWyy..nyyb .bnn..bbn. .......n..', '.yW....yy. .bb....bn. ....y.....', '.y......b. ....b.....')
def plates(t, d, left):                               # the grass freezes under each step, breaks behind him: one step in 3 t
    out = {}; vx, vy = SPEED[d]
    for n in range(8, -2, -1):                         # oldest first
        born = (t // 3 - n) * 3; age = t - born; side = (t // 3 - n) % 2
        if not 0 <= age < 9: continue
        x = (-8 if side else 0) if d in ('down', 'up') else -4 + side; y = 0 if d in ('down', 'up') else (0 if side else 1)
        out.update(rows(round(x - vx * age), round(y - vy * age), PLATE[min(5, (age + 1) // 2 + (age > 0))]))
    return {p: c for p, c in out.items() if -33 <= p[0] <= 32 and -20 < p[1] < 20}
