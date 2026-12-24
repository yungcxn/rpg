# fog.py: Half in the Fog. level 2 frays into fog at rump, shoulders and hind paws; level 3 is fog from the ribs back, long lying banks that stand up behind him and come after him
from scene import *
from beast import Form, V, N4, N8
import coat
FORM = {2: Form(1, m=-.2, coat=1, claw=2), 3: Form(1, m=.5, coat=1, claw=3)}
REST, SOLID, FRONT, EMPTY = range(4)                 # st: how his back half is; where its slow roll stands (0 to 11; SOLID: how far the fog has crept back into him, 0 to 2); how many px it is late; how far the tongues are out (0 to 3)
FOG = {'1': 'b', '2': 'y', '3': 'W', '4': 'n'}; STILL = (REST, 0, 0, 3)
def sw(ph, k, n=12): return math.sin((ph / n + k) * math.tau)
def mass(B, F, lv, i, P):
    mode, ph, late, out = P.st or STILL
    if lv == 3 and mode in (SOLID, EMPTY):
        for z, n in ((2.2, 6.6), (-1.2, 8.0), (-4.4, 5.6)) if mode == SOLID else (): B.tuft(F.hip + V(0, -3.0, z), (0, -1, -.45), n, 1.9, 'haunch')     # the rump ends in torn fur, not in a wall
        return
    B.p = [p for p in B.p if not p[5].startswith('tail')]
    if mode == FRONT: gone = {B.g[g] for g in ('leg-1', 'leg1')}; B.p = [p for p in B.p if p[6] not in gone]; return
    if lv == 2: B.cap(F.hip + V(0, -1.6, 1.6), F.hip + V(.8 * sw(ph, 0), -5.4, -2.6 + .4 * sw(ph, .2)), 2.4, 1.6, 'fog', 'tail', 1.6)
    if lv == 3: B.cap(F.hip + V(0, -.6, 2.2), F.hip + V(0, -2.6, 1.8), 4.1, 3.4, 'fog', 'body', 2)
def isfog(lv, st, name, p):
    mode, ph, late, _ = st or STILL; f, z = p[1], p[2]; zig = 2.2 * abs((z * .42) % 2 - 1)
    if name == 'fog' or mode == EMPTY: return True
    hind = f < 2.6 and name in ('paw', 'claw')
    if lv == 2: return hind or name == 'leg' and z < 5 + 1.6 * (int(f * .9 + 9) % 2)
    if mode == SOLID: return ph > 0 and name not in ('arm', 'fore', 'claw') and (f < (-10.5, -7.0)[ph - 1] + zig if late else f < -6.5 + zig and (z + f * .3 + 1) % 6.4 < (1.7, 3.7)[ph - 1])     # it leaves him in lying strips, and comes back so; in a fight (late 1) from the rump on
    if mode == FRONT: return name in ('haunch', 'body', 'mane') and f < -7.6 + zig * 1.4
    return hind or name in ('leg', 'haunch') or name in ('body', 'mane') and f < -2.4 + zig
SEEN = (0, 0, 1, 2, 3, 3, 3, 3, 3, 2, 1, 0)          # how far down the dark hind leg shows through the fog, by the slow roll
def colour(lv, st, i, facing, own, name, v, p, x, y):
    if isfog(lv, st, name, p):
        mode, ph, *_ = st or STILL
        if mode == EMPTY: return '1' if v < (.2 if name == 'leg' else .02) else '2' if v < .74 else '3'
        if lv == 3 and mode == REST and name in ('leg', 'paw', 'claw') and p[2] > 12 - 4.4 * SEEN[ph]: return '4' if v < .5 else '1'
        if name in ('leg', 'paw') and lv == 3 and v < .4 or name == 'fog' and lv == 2 and facing == 'down': return '1'
        fold = (p[2] + p[1] * .3 + ph * .5) % 6 < 1.2 and name != 'leg'   # lying folds that sink slowly through him
        return '1' if v < .1 or fold else '3' if v > .62 and p[2] > 11 else '2'
    c = own()
    if name in ('claw', 'nose', 'head', 'ear', 'muzzle', 'jaw', 'brow', 'cheek'): return c
    t = v + coat.fur(x, y)
    if lv == 2: return 'k' if t < .16 else 'n' if name in ('haunch', 'leg') or name == 'body' and p[1] < -2.5 else c
    return 'k' if t < .2 else 'w' if t < .62 or p[2] < 19 else 'u'
def head(px, view, jaw, lv, st):
    if lv == 3 and st and st[0] == EMPTY: return {q: '4' if c in 'so' or c == 'k' and q[1] > 1 and q[0] > 1 else '1' if c in 'krDQn' else '3' if c in 'WE' else '2' for q, c in px.items()}
    return {q: {'E': 'w', 'P': 'w', 'D': 'k', 'Q': 'k'}.get(c, c) for q, c in px.items()} if lv == 3 else px
def wisp(x, y, d, n, thick, ph, k, sink=0):          # a tongue of fog n px long from x, y toward d: thick at him, blunt and turned up at its end; a slow wave runs out through it
    out = {}
    for i in range(n + 1):
        q = i / n; mid = y + sink * q - 3.2 * max(0, q - .55) ** 1.2 * (1 + .5 * sw(ph, k)) + 1.3 * q * sw(ph, k - q * .7); h = thick * (1 - q) ** .5 + 1.4; lo, hi = round(mid - h / 2), round(mid + h / 2)
        for v in range(lo, hi + 1): out[x + d * i, v] = '3' if v == lo or v - lo < (hi - lo) * .34 else '1' if v == hi and hi - lo > 1 else '2'
    return out
RAG = (0, 6, 3, 8, 4, 7, 1, 5); LENS = (0, .55, 1, .7, .15)
def late_(fog, d, ph, late):                         # the rows of his back half drawn out behind him, layer by layer, each later than he is by its own px; late: torn between the layers
    out = {}; rows = {}
    for (x, y), c in fog.items(): rows.setdefault(y, {})[x] = c
    for y, part in rows.items():
        b, e = divmod(y + 41, 5); low = 1 if y < -9 else .5 if y < -4 or late > 2 else 0; m = max(0, round((late * (.55 + .45 * (b * 7 % 3) / 2) + 2.6 + 1.3 * sw(ph, b * .37)) * (LENS[e] + late * .06) * low))
        j, r = (min(part, key=lambda x: x * d), max(part, key=lambda x: x * d)); L = abs(r - j) + 1; f = max(1, L // 2 if late < 4 else L * 3 // 4)
        for i in range(L + m):
            c = part.get(j + d * (i if i < L - f else L - f + (i - L + f) * f // (f + m)))
            if c and not (late > 3 and e == 4 and i > L * .5 and y < -2): out[j + d * i, y] = c
    return out
def band(out, a, b, y, th, lean=0, top='2', low='2', k=0):   # one lying strip of fog, th rows, round at both ends; it steps down lean px on its way from a to b
    n = abs(b - a); d = 1 if b > a else -1
    for i in range(n + 1):
        e = min(i, n - i); s = round(lean * (i / n - .5) + .7 * math.sin(i * .2 + k)); rows = range(-(th // 2), th - th // 2)
        for v in rows:
            far = abs(v if th % 2 else v + .5); ins = round(far * far * (1.6 if th < 4 else 1.1)) + (v < 0 and th > 2)
            if e >= ins: out[a + d * i, y + s + v] = top if v == rows[0] and .2 < i / n < .75 else low if v == rows[-1] else '2'
# from, to, height, rows, lean, letter of the lit row, of the lowest, its time. BESIDE: seen from before or behind, a bank that stands behind him; BEHIND: from the side, + is behind
BESIDE = {2: ((-7, 15, -2, 2, 1, '2', '1', 0), (-15, 8, -9, 2, 1, '2', '2', .6), (-8, 21, -5, 3, 0, '2', '1', .3), (-2, 25, -10, 4, -3, '3', '1', .1), (6, 19, -15, 2, -2, '2', '2', .5)),
          3: ((-9, 12, -3, 2, 0, '2', '2', 0), (-17, 17, -6, 3, 1, '2', '1', .2), (-23, 14, -10, 4, -2, '2', '1', .5), (-14, 24, -11, 2, 2, '2', '2', .1), (-12, 25, -15, 4, 2, '3', '1', .75), (-19, 9, -15, 2, -1, '2', '2', .35), (-15, 17, -20, 3, -1, '2', '1', .6), (4, 21, -21, 2, 1, '2', '2', .9), (-7, 12, -24, 3, 1, '2', '2', .15))}
CORE = {2: (-9, 11, 3, 13), 3: (-13, 14, 4, 22)}
BEHIND = {2: ((0, 16, -4, 3, 1, '2', '1', 0), (3, 21, -7, 3, 3, '3', '1', .3), (0, 12, -12, 3, 3, '2', '1', .6)), 3: ((-4, 18, -3, 3, 0, '2', '1', 0), (0, 15, -8, 2, 1, '2', '2', .4), (2, 13, -13, 3, 1, '2', '1', .7))}
SHORT = .82
LOOSE = {2: ((21, -12, 7, .1),), 3: ((24, -17, 8, .1), (-19, -14, 7, .55))}     # strips that let go: they slide off, grow short and are gone
def bands(lv, side, ph, out, late, x, y, back=False):            # side: +1 -1 his back is that way on the screen, 0 he faces us or away
    o = {}; g = (.4, .6, .8, 1)[out]; pull = late * (0 if side else .9)
    if not side and out > 1 and not (back and lv == 2):
        a, b, lo, hi = CORE[lv]
        for v in range(lo, round(hi * g)): w = round(9 * (v / hi - .5) ** 2 + .8 * math.sin(v * 1.3)); o.update({(x + u, y - v): '2' for u in range(a + w, b + 1 - w)})
    for a, b, h, th, lean, top, low, k in (BEHIND if side else BESIDE)[lv]:
        if back and lv == 2 and h > -8: continue             # or he wades in it
        s = 1.6 * sw(ph, k); a, b = a * g + s * (not side), b * g + s + 1.1 * sw(ph, k + .2) + late * (1 if side else 0); a, b = (a + pull * (a < 0), b - pull * (b > 0)); d = side or 1
        m = (a + b) / 2; a, b = (m + (a - m) * SHORT, m + (b - m) * SHORT) if not side else (a, a + (b - a) * SHORT); band(o, x + d * round(a), x + d * round(b), y + round(h * (.55 + .45 * g)), th + 2, lean, top, low, h) if b - a > 5 else None
    for a, h, n, k in LOOSE[lv] if out == 3 and late < 3 else ():
        q = (ph / 12 + k) % 1; m = round(n * (1 - q) + 1); d = side or (1 if a > 0 else -1); u = abs(a) - 4 + 8 * q - (4 if side else 0)
        if m > 2 and (not side or a > 0): band(o, x + d * round(u), x + d * round(u + m), y + h, 1 if q > .4 else 2)
    return o
def paint(px, F, S, dep, lv, i, P, view):
    mode, ph, late, out = P.st or STILL; fog = {q: c for q, c in px.items() if c in FOG}
    if not fog: return
    if mode == EMPTY: px.update({q: '4' for q, c in px.items() if c == 'k'}); fog = {q: c for q, c in px.items() if c in FOG}; ring = [q for q, c in px.items() if c == '4' and any((q[0] + a, q[1] + b) not in px for a, b in N4)]; [px.pop(q) for q in ring if q[1] < -9 or px[q] == '4']; fog = {q: c for q, c in fog.items() if q in px}
    if view == 'back':                               # the claws of the lifted hand, all that shows of it past his hip: they would swim in the fog
        for q in [q for q, c in px.items() if c == 'W' and not any(px.get((q[0] + a, q[1] + b), '.') in 'wun' for a in range(-2, 3) for b in range(-2, 3))]: fog[q] = px[q] = '2'
    solid = {q for q, c in px.items() if c not in FOG and c != 'k'}
    for (x, y) in [q for q, c in px.items() if c == 'k']:
        if any((x + a, y + b) in solid for a, b in N8) or not any((x + a, y + b) in fog for a, b in N8): continue
        n = [fog[x + a, y + b] for a, b in N8 if (x + a, y + b) in fog]; fog[x, y] = '1' if mode == EMPTY and all((x + a, y + b) in px for a, b in N4) else max(sorted(set(n)), key=n.count)
    for q in fog: px.pop(q, None)
    b = math.sin(math.radians(math.degrees(math.atan2(S((0, 1, 0))[0], S((1, 0, 0))[0])))); d = -1 if b > .3 else 1 if b < -.3 else 0; hx, hy, _ = S(F.hip); hx, dy = round(hx), round(hy + 11); wisps = {}
    if mode == FRONT and d: fog = late_(fog, d, ph, 6)
    if mode == REST:
        if d: fog = late_(fog, d, ph, late)
        wisps = {q: c for q, c in bands(lv, d, ph, out, late, hx, dy, view == 'back').items() if q not in px}
    fog = {**wisps, **fog}
    px.update(tint(fog, px, old=mode == EMPTY))
def v_(x, y, fog): return (x, y - 4) in fog and (x, y - 5) in fog
def tint(fog, px=(), low='b', old=False):         # blue under the lower edge; white only where a strip says so. old: the empty wolf, pale on every upper edge
    o = {}
    for (x, y), c in fog.items():
        up, dn = (x, y - 1) in fog or (x, y - 1) in px, (x, y + 1) in fog or (x, y + 1) in px
        o[x, y] = FOG[c] if c == '4' else ('W' if c != '1' else 'y') if not up else low if not dn and c != '3' else 'W' if c == '2' and not old and not ((x, y - 2) in fog and (x, y - 3) in fog) and (x, y - 2) not in px else 'y' if c == '3' and v_(x, y, fog) else FOG[c]
    for q, c in list(o.items()):                      # no px alone in its tone
        n = [v for a, b in N8 if (v := o.get((q[0] + a, q[1] + b)))]
        if n and c not in n and (c != 'n' or not old): o[q] = max(sorted(set(n)), key=n.count)
    return o
def bank(c, x, y, n, thick, life, way=0, seed=0):    # what he leaves on the grass: two flat layers that slide apart, thin to strips and are gone
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        g = min(1, .5 + k * 5); px = {}
        for j, (o, w) in enumerate(((-4, .75), (3, 1))):
            q = max(0, k - (.35 if j else .5)) / (.65 if j else .5); m = n * w * g * (1 - .6 * q) / 2; h = min(m * .5, max(2 if q < .8 else 1, (thick - (1 - j)) * (1 - k * .8))); m = 0 if m < 2.5 else m; cx = round(way * (6 * k + 2 * j) + o * (1 + 1.6 * k)); y0 = 1 if j else -round(thick * .6)
            if m: band(px, cx - round(m), cx + round(m), y0 - round(h / 2), max(1, round(h)), 1 - 2 * j, '3' if j and k < .5 else '2', '2', seed)
        sc.flat(Cell(tint(px, low='y' if k > .15 else 'b'), True), x, y)
    c.each.append(d)
def sheet(c, foe, way, lv, size):                    # a landed blow: his fog goes on through the foe, torn by the claws, and lets go of him
    t0 = c.t; x, y, up = foe.x, foe.y, foe.lift; rows = ((-3, 14, 4), (-9, 20, 5), (-15, 15, 4)) if lv == 3 else ((-4, 10, 3), (-9, 13, 4)); life = 15 if lv == 3 else 11
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        px = {}; g = 1 - (1 - min(1, k * 2.4)) ** 3; gone = max(0, k - .3) / .7
        for j, (h, n, th) in enumerate(rows): m = round(n * g * size ** .5) + 5; px.update({q: v for q, v in wisp(0, h, way, m, th * (1 - .6 * gone), 0, j * .3).items() if q[0] * way >= (m + 1) * gone ** 1.6 + RAG[(q[1] // 2 + j) % 8]})
        sc.put(Cell(tint(px), True), x + way * round(8 * gone), y - 2, lift=up, shadow=False, z=-1)
    c.each.append(d)
class Empty:                                         # what stays where he leapt: a wolf of fog with nothing in it. hold frames it stands, then it is torn after him, front first, and strikes into him
    def __init__(s, me, poses, hold, pull=6):
        s.me, s.x, s.y, s.f, s.hold, s.pull, s.t = me, me.x, me.y, me.f, hold, pull, 0; s.cells = [(at, beast.cell(me.dir, 3, Pose(p, st=(EMPTY, 0, 0, 0)), 0)[0]) for at, p in poses]
    def step(s): s.t += 1; return s.t >= s.hold + s.pull
    def draw(s, sc):
        me = s.me; px = [p for at, p in s.cells if s.t >= at][-1]
        if not px: return
        if s.t < s.hold:
            k = max(0, s.t - s.hold + 4); px = late_(px, s.f, 0, k) if k else px
            sc.put(Cell(px, True), s.x, s.y, shadow=False, z=-.4); return
        q = (s.t - s.hold + 1) / s.pull; xs = [x * s.f for x, _ in px]; lo, hi = min(xs), max(xs); tx, ty = me.x - s.x - me.f * 5, me.y - s.y - me.lift - 12; o = {}
        def go(x, y): u = (x * s.f - lo) / max(1, hi - lo); k = min(1, max(0, (q * 1.5 - .5 * (1 - u)))) ** 1.8; return x + (tx - x) * k, y + (ty + (y + 14) * .5 - y) * k
        for (x, y), c in px.items():
            a, b = go(x, y); e, g = go(x + s.f, y) if (x + s.f, y) in px else (a, b); n = max(1, math.ceil(abs(e - a)) + 1)
            if n > 3 and y % 6 == 0: continue
            for i in range(n): o[round(a + (e - a) * i / max(1, n - 1)), round(b + (g - b) * i / max(1, n - 1))] = c
        end = {}; [end.__setitem__(y, min(end.get(y, 999), x * s.f)) for x, y in o]
        sc.put(Cell({(x, y): c for (x, y), c in o.items() if x * s.f - end[y] >= RAG[y // 2 % 8] * min(1, q * 4)}, True), s.x, s.y, shadow=False, z=-.4)
def arrive(me, hard=1):                              # his back half is there: for a moment he is whole, the fog it came in rolls on past his feet
    m = me.mind; m['solid'] = me.c.t; m['late'] = 0; c = me.c; dx, dy = {'left': (-1, 0), 'right': (1, 0), 'up': (0, -1), 'down': (0, 1)}[me.dir]; c.jolt = max(c.jolt, 2)
    for j in range(2 + (hard > 1)): bank(c, me.x + dx * (10 + 8 * j), me.y + dy * 8 + (3, -4, 1)[j], 16 - 3 * j, 4 - j, m.get('life', 26) - 4 * j, dx * (1.4 + .5 * j), j)
def live(me):
    c, m = me.c, me.mind; x, y = m.get('at', (me.x, me.y)); v = math.hypot(me.x - x, me.y - y); m['at'] = me.x, me.y; late = m.get('late', 0); ph = (c.t // 6) % 12
    if me.level == 2:
        m['late'] = late + (min(5, v * 1.5) - late) * .25; me.st = (REST, ph, round(m['late']), 3); return
    e = m.get('empty')
    if not me.solid and me.lift > 0 and not e and not m.get('left'): e = m['empty'] = Empty(me, m.get('poses', [(0, Pose(tilt=2))]), m.get('hold', 7), m.get('pull', 5)); m['left'] = True
    if me.solid: m['left'] = False
    if e:
        if e.step(): m['empty'] = None; arrive(me, 2)
        else: me.st = (FRONT, 0, 0, 0); return
    n = c.t - m.get('solid', -99)
    b = int(not me.calm)
    if n < 13: k = n - (4 if m.get('brief') else 6); me.st = (SOLID, max(0, min(2, (k + 1) // 2)), b, 0) if k < 4 else (REST, ph, 0, min(3, (k - 2) // 2)); return
    m['brief'] = False
    w = m.get('wait', 0); turned = m.get('dir', me.dir) != me.dir; m['dir'] = me.dir
    if turned: late = m['late'] = min(late, 2)
    if w or late > 4.5 and v < 1.6:                  # he has stopped, his back half has not: it hangs, then comes in all at once
        m['wait'] = w + 1; q = 0 if turned else (late, late, late * .8, late * .4, 0)[min(4, w)]; me.st = (REST, ph, round(q), 1)
        if not q: m['wait'] = 0; arrive(me); me.st = (SOLID, 0, 0, 0)
        return
    idle = c.t % 144 if me.calm else 0; slack = 3.4 * math.sin((idle - 20) / 60 * math.pi) if 20 < idle < 80 else 0; m['late'] = late + (max(slack, min(8, v * 2.5)) - late) * .28; me.st = (REST, ph, round(m['late']), 3)
    if 90 <= idle < 124:                             # once a while standing it all draws in, and he is whole for half a second
        k = idle - 90; me.st = (REST, ph, 0, 2 - k // 2) if k < 6 else (SOLID, (9 - k) // 2 + 1, 0, 0) if k < 10 else (SOLID, 0, 0, 0) if k < 24 else (SOLID, 1 + (k - 24) // 2, 0, 0) if k < 28 else (REST, ph, 0, (k - 28) // 2)
def step(me, i, run):
    if i: return
    m = me.mind; m['n'] = m.get('n', 0) + 1; bx, by = {'left': (13, 0), 'right': (-13, 0), 'up': (0, 5), 'down': (0, -1)}[me.dir]; three = me.level == 3
    bank(me.c, me.x + bx, me.y + by + m['n'] % 2 * 3 - 1, (20 if run else 16) if three else 13, 6 if three else 4, m.get('life', 46) if three else 28, 0, m['n'])
def blow(me, foe, way, size):
    sheet(me.c, foe, way, me.level, size); m = me.mind
    if me.level == 3 and not m.get('empty') and me.c.t - m.get('solid', -99) > 9: m['solid'] = me.c.t; m['brief'] = True
def smear(me, h, sw):                                # three claws with fog behind them, laid by over() without a line round it: 2 their old ends, 3 one torn sheet that fills the gaps between them
    young = {q: c for q, c in sw.items() if c == 'W'}; three = me.level == 3; o = {(x + a, y + b) for x, y in sw if (x, y) not in young for a, b in (((0, 0), *N4) if three else ((0, 0), (1, 0)))}
    for n in range(2, 6 if three else 2): o |= {(x + a * j, y + b * j) for x, y in sw for a, b in ((0, 1), (1, 0), (1, 1), (1, -1)) if (x + a * n, y + b * n) in sw for j in range(1, n)}
    if young and o:                                  # the farther from the claws, the more it lies down in strips that lag behind, each its own way
        cx, cy = (sum(q[k] for q in young) / len(young) for k in (0, 1)); far = max(math.dist(q, (cx, cy)) for q in o); out = set()
        for x, y in o: t = math.dist((x, y), (cx, cy)) / far; r = RAG[y // 3 % 8]; out |= {(x - me.f * round((r - 1) * t * t * (1.6 if three else .8)) + a, y) for a in range(-1, 2)} if t < .9 or r > 3 else set()
        o = {q for q in out if not (q[1] % 3 == 0 and math.dist(q, (cx, cy)) > far * (.45 + .06 * RAG[q[1] // 3 % 8]))}
    me.mind.setdefault('sheet', []).append({(x, y): '2' for x, y in o if y <= 4})
    return young or sw
def over(me, sc):
    for px in me.mind.pop('sheet', ()): sc.put(Cell(tint(px), True), me.x, me.y, shadow=False, z=.75)
    if me.mind.get('empty'): me.mind['empty'].draw(sc)
REAR = P(tilt=-46, rh=(8, 6, 32), lh=(8, 8, 33), chest=(0, -2, 1), head=(0, 1, 0), pitch=-10, jaw=1, mane=1.6, rf=(5, -6, 0), lf=(5, -3, 0))
FALL = P(tilt=20, squat=3, rh=(5, 15, 1.8), lh=(5, 17, 1.8), chest=(0, 3, -5), rf=(5, -7, 0), lf=(5, -4, 0), jaw=1, mane=1.4)
ROAR = P(tilt=-8, squat=2, rh=(8, 9, 1.8), lh=(8, 12, 1.8), chest=(0, 1, -1), pitch=-14, jaw=1, mane=1.5, rf=(6, -7, 0), lf=(6, -4, 0))
RAKE_W = P(tilt=-14, twist=-28, rh=(9, -3, 20), lh=(7, 9, 3), chest=(0, -2, 0), jaw=.3)
RAKE = P(tilt=6, twist=30, rh=(1, 17, 8), lh=(8, 4, 3), chest=(0, 3, -1), jaw=1)
def broken(c, f, way):                               # a foe that is done for, its pieces soon gone, no smoke of its own before him
    shatter(c, f, 14, 2.4, None, 2.0, 20, 3, way); c.burst('spark', f.x, f.y, f.high, 10, 3, 0 if way > 0 else 180, 120, lift=1.6, life=14)
def PEAK(level):                                     # he leaps over the crab, and it goes for what stayed: a wolf with nothing in it. he fights on as half a wolf till that half comes
    c = Stage(176, 100); me = Wolf(c, 36, 64, level); a = Foe(c, 84, 65); g = Foe(c, 134, 63, big=True); a.way = lambda: (50, 65); m = me.mind
    m.update(life=20, hold=31, pull=11, poses=[(0, P(tilt=2)), (15, P(tilt=-10, jaw=.3, chest=(0, -1, 0))), (18, P(tilt=8, jaw=1, chest=(0, 3, -2), head=(0, 2, 0), rh=(2, 16, 9), lh=(7, 9, 1.8)))])
    def s():
        yield from me.stand(9); yield from me.play(Key(COIL, 5, -2, 'both'), Key(P(COIL, squat=6), 2)); me.solid = False
        yield from me.play(Key(PUSH, 2, 12, 'line', lift=9), Key(BOUND, 6, 34, 'line', lift=22), Key(REACH, 4, 20, 'line', lift=7), Key(LANDED, 2, 5, lift=0)); me.solid = True; c.thud(me.x + 8, me.y, .5)
        yield from me.play(Key(RAKE_W, 5, -1)); yield from me.play(Key(RAKE, 2, 6, 'line', 'r')); g.hit(1.6, 0, 0, cut=-30); yield from me.play(Key(RAKE, 4, 1)); yield from me.play(Key(REAR, 8, -2, 'both'))
        while m.get('empty') and m['empty'].t < m['empty'].hold + 2: yield
        a.way = None; a.hit(5.6, 0, 2.6, stun=30, spin=24, scrap=False)
        while m.get('empty') and m['empty'].t < m['empty'].hold + 9: yield
        yield from me.play(Key(FALL, 2, 12, 'into', 'rl')); c.thud(me.x + 14, me.y + 2, 1.7); c.stop = 3; m['solid'] = c.t + 14; broken(c, g, 1); broken(c, a, 1)
        for w in (-1, 1): bank(c, me.x + 14 + w * 6, me.y + 5, 26, 5, 34, w * 2.2, 1); bank(c, me.x + 10 + w * 10, me.y - 5, 20, 4, 30, w * 2.6, 2)
        yield from me.play(Key(FALL, 5)); yield from me.play(Key(ROAR, 5, how='both')); yield from me.play(Key(ROAR, 11)); yield from me.settle(6); yield from me.stand(3)
        me.dir = 'left'; yield from me.play(Key(COIL, 3, -1, 'both')); yield from me.go(43 - me.x, run=True); yield from me.play(Key(P(tilt=-8, squat=3, chest=(0, -4, -3), rh=(6, 9, 1.8), lh=(7, 12, 1.8)), 3, 5), Key(P(squat=3), 3, 2)); me.x = 36; yield from me.settle(4); yield from me.stand(6); me.dir = 'right'; yield from me.stand(12)
    return c.film(s(), n=144)
