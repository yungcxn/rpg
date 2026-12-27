"""shroud_l5: The Long Rags. a short torn mantle is all that is left on his shoulders; from it hang a few broad rags, longer than he is. each is a chain with weight: its root sits on the mantle, the rest comes later, the end last. they stream behind him
and over the grass, a gust or a knuckle set down lifts them, a fold runs down them in which the red side shows; thrown open the skin is slit up to the wrist, light falls through, every bone carries a rag. 1 a tear, one rag too long that he drags
2 three rags and a far one, a scrap tears off, sails and lies down  3 five and a far one, slits between the long bones, his shadow on the grass in strips
RAGS: R below; chains(q) runs two loops of the show once for each view and keeps the last, so the loop closes (about 2 s a view the first time); rag() paints one; TAPE is filled while the roots are measured"""
from night import *
import shroud
COATS = ('black', 'white', 'violet', 'red')
def R(u, v, u2, long, wide, turn, a, b, low=0): return types.SimpleNamespace(u=u, v=v, u2=u2, long=long, wide=wide, turn=turn, a=a, b=b, low=low)
# a rag: where it hangs (across, how far down the mantle; across the open wing), long, wide, turn of its cloth, and the way it wants to go: degrees at the root, at the end (0 straight behind him, from the front out to his side; -90 down), its line on the grass
RAGS = {True: {1: [R(.4, 1, .25, 7, 4, .1, -85, -70), R(1, .9, .93, 18, 4.8, .3, -50, 8)],
               2: [R(.3, 1, .25, 9, 4.6, .2, -88, -70), R(1, .95, .75, 14, 5, .6, -62, 0), R(1, .45, .93, 18, 5, .4, -12, 6)],
               3: [R(.2, 1, .06, 9, 5, .1, -88, -75), R(.6, 1, .25, 12, 5.6, .5, -84, -40), R(1, 1, .5, 20, 5.4, .85, -72, 0), R(1, .62, .75, 18, 5.2, .25, -26, -4), R(1, .12, .93, 19, 5.4, .6, 16, 16)]},
        False: {1: [R(.35, 1, .33, 7, 4, .2, -88, -80), R(1, .8, .92, 10, 4.6, .6, -55, 0)], 2: [R(.3, 1, .67, 11, 4.6, .1, -88, -75), R(1, .6, .92, 13, 5, .8, -52, 5)],
                3: [R(.62, 1, .33, 12, 5.4, .1, -88, -60), R(1, .95, .67, 14, 5.4, .55, -75, -8), R(1, .4, .92, 14, 5, .3, -40, 4)]}}
FAR = {1: [], 2: [R(1, .8, .93, 14, 4.6, .5, -30, -10, 1)], 3: [R(1, .4, .93, 17, 4.6, .7, -4, -14, 2)]}
def rags(q, far): return FAR[q.lv] if far and q.side else RAGS[q.side][q.lv]
JAG = ((.0, .1), (.14, -.06), (.3, .14), (.46, .0), (.5, .1), (.74, .16), (.86, -.05), (1.01, .06))
def edge(u, q):
    """how far down the mantle still holds: points and tears"""
    j = next(b[1] + (a[1] - b[1]) * (b[0] - u) / (b[0] - a[0]) for a, b in zip(JAG, JAG[1:]) if u <= b[0])
    return mix({1: .62, 2: .5, 3: .5}[q.lv], {1: .84, 2: .8, 3: .7}[q.lv], q.open) + j * 1.1
SLITS = {True: {1: (.86,), 2: (.88, .62), 3: (.86, .62, .37)}, False: {1: (.83,), 2: (.84, .5), 3: (.84, .5)}}
def gap(u, v, q, far):
    """the light: under the edge there is nothing, and thrown open the skin is slit between the bones, up to the wrist"""
    if v > edge(clamp(u), q): return True
    return q.open > .3 and any(v > .2 + .06 * (i % 2) and abs(u - c - .02 * math.sin(v * 9 + i)) < ease(q.open, .3, .8) * (.075 if q.side else .1) * (v - .1) ** .7 for i, c in enumerate(SLITS[q.side][q.lv]))
TAPE = []; CHAINS = {}
def cloth(p, q):
    """shut, the mantle has one red hem and no other red: bits of red on a light hide are blood"""
    if p.d < 9 or p.v > .02:
        if TAPE: TAPE[-1].append((p.far, p.s, p.u, p.v, p.x, p.y))
    (q.skin if hasattr(q, 'skin') else q.__dict__.setdefault('skin', set())).add((p.x, p.y))
    if not (p.far and q.side): q.__dict__.setdefault('mantle', set()).add((p.x, p.y))
    if p.open >= .3 or isinstance(p.wide, int): return p.c if not p.inside or p.c in 'rw' else 'r'          # an int is the lapel, the sheet at the arm, the lining behind the legs
    k = (edge(clamp(p.u), q) - p.v) * 24
    if p.far: return 'w' if p.inside or k < 1.2 else p.c
    return 'r' if k < 1.3 else 'k' if k < 2.2 else p.c if p.c in 'AB' else 'B' if p.light < .55 else 'C'
def hide(x, y, c, part, q): q.__dict__.setdefault('parts', {})[x, y] = part; return c
def bare(px, q, rags_):
    """no finger bone sticks out past the cloth"""
    skin = getattr(q, 'skin', set()) | rags_; parts = getattr(q, 'parts', {}); out = {p for p, k in parts.items() if k == 'finger' and not any((p[0] + a, p[1] + b) in skin for a in (-1, 0, 1) for b in (-1, 0, 1))}
    for x, y in out:
        for a in (-2, -1, 0, 1, 2):
            for b in (-2, -1, 0, 1, 2):
                p = x + a, y + b
                if p in out or p not in skin and p not in parts and px.get(p) in ('k', 'B'): px.pop(p, None)
def chains(q):
    key = (q.lv, q.side, q.w)
    if key in CHAINS: return CHAINS[key]
    fr = []
    for t in range(LOOP):
        n = look_at(q.lv, q.side, t); n.v, n.w, n.coat = q.v, q.w, q.coat; TAPE.append([]); shroud.body({}, n); fr.append((TAPE.pop(), shroud.lift(n), n))
    out = []; sides = ((True, 1), (False, 1)) if q.side else ((False, 1), (False, -1))
    for far, s in sides:
        for j, g_ in enumerate(rags(q, far)):
            root = []; way = []; long, low = g_.long, g_.low
            for tape, up, n in fr:
                op = ease(n.open, 0, .5); u0 = mix(g_.u, g_.u2, op)
                e = edge(clamp(u0), n) * mix(g_.v, 1, op); L = [r for r in tape if r[0] == far and r[1] == s]
                spot = lambda v: (lambda N: (sum(r[4] for r in N) / len(N), sum(r[5] for r in N) / len(N) - up))(sorted(L, key=lambda r: abs(r[2] - u0) * 2 + abs(r[3] - v))[:7])
                spot2 = lambda e: (lambda p: (p[0] + (1 if q.side else -s) * 8, p[1] - 3))(spot(e - .1))
                a, b = spot(e - .1), spot(max(0, e - .34)) if g_.v > .9 or op > .5 else spot2(e); root.append(a); d = math.dist(a, b) or 1; way.append(((a[0] - b[0]) / d, (a[1] - b[1]) / d))
            calm = lambda R: [tuple(sum(R[(t + i) % LOOP][c] * w for i, w in zip(range(-2, 3), (.1, .22, .36, .22, .1))) for c in (0, 1)) for t in range(LOOP)]
            root, way = calm(root), calm(way); n = 9; m = -1 if q.side else s; keep = []; P = O = None
            for step in range(LOOP * 2):
                t = step % LOOP; k_ = ease(fr[t][2].open, 0, .7); long_ = long * (1 - (.4 if far else .08 if q.side else .02) * k_); seg = long_ / (n - 1); w = way[t]; out_ = math.degrees(math.atan2(-w[1], w[0] * m)); T = [root[t]]
                gust = sum(max(0, 1 - abs((t - g - j * 2 + LOOP / 2) % LOOP - LOOP / 2) / 12) for g in ((22, 35, 86) if q.w else (10, 58)))
                for i in range(1, n):
                    f = i / (n - 1); a = mix(g_.a, g_.b, min(1, f * 1.4)); a = a if q.side or s > 0 else mix(-90, a, .55) - 26 * f; o_ = mix(out_, out_ * .55 - 4 if q.side else out_ - 12, f ** .8); a = mix(a, o_, k_)
                    a += (15 - 9 * k_ + 8 * gust * (1 - k_)) * f ** .5 * (1 - .25 * f) * math.sin(2 * math.pi * (t / 48 - f * .85 + j * .1 + far * .25)) + 22 * gust * f * (1 - k_) * (g_.a > -80)
                    T.append((T[-1][0] + m * math.cos(math.radians(a)) * seg, T[-1][1] - math.sin(math.radians(a)) * seg))
                T = [(x, min(y, -1.4 - low)) for x, y in T]
                if P is None: P = O = T
                N = [T[0]]; drag = .84 - .08 * k_
                for i in range(1, n):
                    f = i / (n - 1); k = mix(.34, .055, f ** .6); (x, y), (a, b) = P[i], O[i]; N.append((x + (x - a) * drag + (T[i][0] - x) * k, y + (y - b) * drag + (T[i][1] - y) * k))
                O = P; P = N
                for i in range(2, n): (a, b), (c, d) = P[i - 2], P[i - 1]; P[i] = mix(P[i], (2 * c - a, 2 * d - b), .3 + .5 * k_)
                for _ in range(4):
                    for i in range(1, n):
                        (x0, y0), (x1, y1) = P[i - 1], P[i]; d = math.hypot(x1 - x0, y1 - y0) or .01; g = (d - seg) / d; h = g if i == 1 else g / 2
                        if i > 1: P[i - 1] = (x0 + (x1 - x0) * h, y0 + (y1 - y0) * h)
                        P[i] = (x1 - (x1 - x0) * h, y1 - (y1 - y0) * h)
                P = [(x, min(y, -1.4 - low)) for x, y in P]
                if step >= LOOP:                                    # cloth does not stretch, however hard it is thrown
                    S = [P[0]]
                    for (x0, y0), (x1, y1) in zip(P, P[1:]): d = math.hypot(x1 - x0, y1 - y0) or .01; k = min(1, seg / d); S.append((S[-1][0] + (x1 - x0) * k, S[-1][1] + (y1 - y0) * k))
                    keep.append(S)
            out.append((far, s, j, g_, keep))
    CHAINS[key] = out; return out
TORN = (((-.4, .6, 1.), (.55, .45, .7)), ((-.62, .38, .66), (.15, .5, 1.), (.8, .24, .5)), ((-.68, .32, .54), (.0, .42, .8), (.64, .36, 1.)))
def rag(q, C, g, j, far, s, up):
    """one rag along its chain: {px: letter}. straight cloth, torn lengthwise into two or three strips (TORN: middle, half width, how long), each drawn out to a point. its lower edge is turned over all along, the red side seen; a fold running down it turns more over, thrown open all of it"""
    C = [(x, y + up) for x, y in C]; u = q.open; k = mix(.35, .75, ease(u, .1, .6)); L = len(C) - 1; C = [mix(p, mix(C[0], C[-1], i / L), k) for i, p in enumerate(C)]; D = crv(C, 6); n = len(D) - 1; o = {}; way = [0.]
    for a, b in zip(D, D[1:]): way.append(way[-1] + math.dist(a, b))
    long = way[-1]; go = (q.t / 96 + g.turn) % 1; face = ease(u, .06, .4); wide = g.wide * (1 + (.6 if far else 1. if q.lv > 1 else .6) * u); start = mix(.56, .3, ease(u, .1, .6)); rows = TORN[(j + far) % 3]
    for i, (x, y) in enumerate(D):
        f = way[i] / long; a, b = D[max(0, i - 3)], D[min(n, i + 3)]; d = math.dist(a, b) or 1; tx, ty = (b[0] - a[0]) / d, (b[1] - a[1]) / d; nx, ny = ty, -tx
        if ny > .15 or abs(ny) <= .15 and nx > 0: nx, ny = -nx, -ny                      # v -1 is the upper, left edge
        h = wide / 2 * (1.05 - .12 * f); m = math.ceil(h * 2) + 1; turn = max(0, 1 - abs(f - go * 1.3 + .15) / .3) * (1 - face); red = mix(.42 - .5 * turn, -1.2, face); slope = ty if abs(tx) > .5 else -tx * (1 if q.side else -s) * .6 - .1
        for e in range(-m, m + 1):
            v = e / m; w = v
            if f > start:
                hit = [(v - c) / z for c, r, l in rows if f < l for z in (max(r * (1 - ((f - start) / (l - start)) ** 1.15), .45 / h),) if abs(v - c) <= z]
                if not hit: continue
                w = hit[0]
            if far and q.side: c = 'w' if v > .75 and face < .5 else 'B' if w < .1 else 'C'
            elif w < red: c = 'A' if slope < .3 and v < -.5 else 'B' if slope < .75 and v < .15 else 'C'
            elif face < .5: c = 'w' if v > .8 and h > 2.6 and s < 0 else 'r'
            else: c = 'w' if w > (.38 if f > start else .55 - .2 * f) or f < start and abs(v + .2) < .95 / h and f > .1 else 'r'
            o[round(x - nx * v * h), round(y - ny * v * h)] = c
    for x, y in list(o):
        for p in ((x + 1, y), (x, y + 1)):
            if p not in o and sum(e in o for e in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1))) > 2: o[p] = o[x, y]
    for p, c in list(o.items()):
        near = [o[e] for e in ((p[0] + a, p[1] + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b) if e in o]
        if near and c not in near: o[p] = max(sorted(set(near)), key=near.count)
    return o
def after(px, q, P):
    if TAPE: return
    up = shroud.lift(q); q.rags = []; mantle = getattr(q, 'mantle', set())
    drawn_ = [(far, rag(q, keep[q.t % LOOP], g, j, far, s, up)) for far, s, j, g, keep in chains(q)[::-1]]; bare(px, q, {p for _, o in drawn_ for p in o})
    for far, o in drawn_:
        q.rags.append((far, o)); new = {e: 'k' for x, y in o for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if e not in o}; new.update(o)
        for k, c in new.items():
            if k not in px or not (q.side and far or k in mantle): px[k] = c
SCRAP = ({(0, 0): 'B', (1, 0): 'A', (2, 0): 'B', (1, 1): 'C', (2, 1): 'C', (3, 1): 'C'}, {(0, 0): 'B', (1, 0): 'C', (1, 1): 'C', (2, 1): 'r'}, {(0, 1): 'r', (1, 1): 'r', (1, 0): 'r', (2, 0): 'r', (3, 0): 'w'}, {(0, 1): 'w', (1, 1): 'r', (1, 0): 'C', (2, 0): 'B'})
def over(put, q):
    """what the show tears off him: it sails back, turning over, and lies down"""
    if q.lv < 2: return
    def scrap(age, seed):
        s = -1 if q.side or seed % 2 else 1; high = {2: 44, 3: 54}[q.lv] - 9 * noise(seed, 2); fall = max(0, high - age * .5 - age * age * .011); lies = fall <= 0; x = s * ((26 if q.side else 30) + 5 * noise(seed, 3) + 9 * (1 - .95 ** age) + 3 * math.sin(age * .16 + seed) * (not lies))
        o = SCRAP[0 if lies else int(age / 5 + seed) % 4]; o = dict(list(o.items())[:max(0, 6 - max(0, int(age) - 62) // 3)])
        if o: g = {e: 'k' for a, b in o for e in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)) if e not in o}; put({**(g if age < 62 else {}), **o}, x, 1, fall)
    bits(q, [(47, 1), (53, 4)][:q.lv - 1], 78, scrap)
def flat(put, q):
    """light falls through him: his shadow on the grass is in strips, each under its rag"""
    k = ease(q.open, .25, .9)
    if q.lv < 3 or k <= 0: return
    for far, o in getattr(q, 'rags', []):
        if q.side and far or not o: continue
        xs = [x for x, y in o]; a, b = min(xs), max(xs); ys = sum(y for x, y in o) / len(o); y = 5 - round(-ys / 9); w = (b - a) / 2 * k; m = (a + b) / 2
        put({(round(x), round(y + z)): 'g' for x in range(round(m - w), round(m + w) + 1) for z in (-1, 0, 1)[(abs(x - m) > w * .6):(2 if abs(x - m) > w * .6 else 3)]}, 0, 0)
