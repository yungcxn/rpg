# ember.py: set e, Ember: the cape has caught fire once and never quite goes out. The cape is his own red cloth laid anew as one
# sheet in cloth coordinates (u across, v down), so its burnt edge, seam, coal and cracks stick to it however it swings.
from him import *

# a level: wide px of his right half of the hem, short of his left half, back px of the hem seen from the side, full how soon it is wide below the shoulders, coal share of the cloth from the hem, seam how lit, live how far
# the edge burns off and grows back, heavy its weight, float how the heat lifts it, lamp radius of his light, hair how many of its tips are lit, chest rows of his tunic that are left, tilt how unequal
KEYS = ('wide', 'short', 'back', 'full', 'coal', 'seam', 'live', 'heavy', 'float', 'lamp', 'hair', 'chest', 'tilt')
P = {1: (6.0, 6.0, 5.0, 1.2, 0, 0, 0, .34, 0, 0, 0, 9, 0), 2: (7.6, 7.4, 6.8, 1.3, 0, .10, .03, .34, 0, 0, 0, 6.6, .25), 3: (9.2, 8.0, 8.8, 1.7, .10, 1, .06, .32, 0, 15, 0, 4.7, .40),
     4: (10.9, 9.0, 11.0, 2.3, .58, .8, .08, .36, .1, 22, 0, 2.6, .50), 5: (12.6, 10.0, 13.2, 3.2, .80, 1, .10, .24, .7, 31, 1, 0, 0)}
# how long the cloth is, 17 places from side to side: from his right to his left, where it burns away first; then as seen from the side, from his front to the free edge
HEM = {1: ('99999999999999999',) * 2, 2: ('99987689999998766', '99999999987678999'), 3: ('99998769999987655', '99999999876578999'), 4: ('99999988998765544', '88887657999867999'), 5: ('99999988999876443', '66675689998769999')}
HEM = {l: [[(int(q) + 1) / 10 for q in v] for v in two] for l, two in HEM.items()}

def par(h, level):
    k = h.mem.get('k', 1); a, b = P[level - 1], P[level]; q = {n: lerp(x, y, k) for n, x, y in zip(KEYS, a, b)}; q['k'] = k; q['hem'], q['tail'] = ([lerp(x, y, k) for x, y in zip(*two)] for two in zip(HEM[level - 1], HEM[level]))
    for n in KEYS: q[n] = h.mem.get(n, q[n])
    return q

# the cracks in the coal: a long one slants down across his back, a short one stands on the other side. Each has its own place on the cloth and its own breath; from the side one
CRACKS = (((-.74, .26), (-.40, .46), (-.46, .60), (.02, .84)), ((.34, .22), (.50, .44), (.36, .66)))
SPLITS = (((.66, .92), (.44, .70), (.62, .46), (.46, .26)),)
def crack(a, b, W, H, lines):                        # px from the next crack, which one, how far along it
    best = (9, 0, 0)
    for n, l in enumerate(lines):
        for i, ((x0, y0), (x1, y1)) in enumerate(zip(l, l[1:])):
            x0, x1, y0, y1 = x0 * W, x1 * W, y0 * H, y1 * H; dx, dy = x1 - x0, y1 - y0; k = max(0, min(1, ((a - x0) * dx + (b - y0) * dy) / (dx * dx + dy * dy))); best = min(best, (math.hypot(a - x0 - dx * k, b - y0 - dy * k), n, (i + k) / (len(l) - 1)))
    return best
def tooth(i, t):                                     # one rag's life, 0 whole .. 1 burnt short: it is eaten slowly, breaks, grows back out of the char
    T = 96; k = (t + i * 37) % T / T; return EASE['both'](k / .62) if k < .62 else 1 if k < .70 else 1 - EASE['both']((k - .70) / .30)
def length(q, u, t, hem='hem'):
    x = (u + 1) * 8; i = min(15, max(0, int(x))); L = lerp(q[hem][i], q[hem][i + 1], x - i); j = int((u + 1) * 2.49); return L * (1 - q['live'] * tooth(j, t) * (.6 if hem == 'tail' else 1))

def tone(q, u, v, L, W, H, t, heat, side=False, rim=False):      # a px of the cloth: letter, glows by itself. rim: it lies at the torn edge
    a, b = u * W, v * H; d = (L - v) * H; line = 1 - q['coal'] + (soft(round(a) + 20, 3, 6) - .5) * .30 * min(1, q['coal'] * 4)
    if side and u < -.35: rim = False
    if rim and q['seam'] > .05:                      # the hem: charred at 2, from 3 on a light lies on it, brightest where it walks
        if q['seam'] < .5 or (u + 1) / 2 > (q['seam'] - .5) * 2 + .02: return 'k', False
        g = math.sin(a * .42 - t * .08) * .5 + .5 + heat * .3; return ('s' if g > .62 else 'o' if g > .22 else 'r'), True
    if q['coal'] > .3 and v > line:
        far, n, k = crack(a, b, W, H, SPLITS if side else CRACKS)
        if d > 2.3 and far < .80 - .25 * k: g = .5 + .5 * math.sin(t * .05 + n * 2.1) + heat * .5; g = g * .6 + math.sin(k * 3.1) * .3; return ('s' if g > 1.0 else 'o' if g > .52 else 'r'), True
        return ('w' if math.sin(u * 6.5 + 2.4) > .35 and d > 1.6 else 'k'), False
    if q['coal'] > .3 and v > line - .09: return ('o' if math.sin(a * .5 + t * .04) + heat > .75 else 'w'), math.sin(a * .5 + t * .04) + heat > .75
    if d < 2.6 + soft(round(a), 3, 8) * 1.4 and q['seam'] > .05: return ('w' if d > 1.9 or q['seam'] > .5 else 'k'), False
    fold = math.sin(u * 7.2 + 1.1) - v * .35
    return ('w' if fold < -1.02 or (u > .55 and v > .55 and fold < .2) else 'r'), False

def tidy(out, glow):                                 # no lone px, no thread one px wide, no pin holes: the cloth is made of clusters
    for p in [p for p in out if sum((p[0] + a, p[1] + b) in out for a, b in N4) < 2]: out.pop(p); glow.pop(p, None)
    near_ = {(x + a, y + b) for x, y in out for a, b in N4} - set(out)
    for p in near_:
        n = [(p[0] + a, p[1] + b) for a, b in N4 if (p[0] + a, p[1] + b) in out]
        if len(n) > 2: out[p] = out[n[0]]; n[0] in glow and glow.__setitem__(p, out[p])
    old = dict(out)
    for p, c in old.items():
        n = [old[q] for q in ((p[0] + a, p[1] + b) for a, b in N4) if q in old]
        if n and c not in n:
            m = max(n, key=lambda z: (n.count(z), z)); out[p] = m
            if m in 'rosy' and any((p[0] + a, p[1] + b) in glow and old.get((p[0] + a, p[1] + b)) == m for a, b in N4): glow[p] = m
            else: glow.pop(p, None)
    return out, glow

def sheet_(h, fr, q):                                # the cape as px round his feet, facing right when seen from the side; second the px that glow
    m = h.mem; t = h.t; side = fr.dir in ('right', 'left'); f = -1 if fr.dir == 'left' else 1; nx, ny = fr.neck; nx = -1 - nx if f < 0 else nx; ay = ny + side; up = fr.dir == 'up'
    H = max(6, -1 - ay - max(0, -4 - fr.hem if up else 0)); n = 7
    if 'c' not in m: m['c'] = Chain(n, 1, .3, (0, 0), .84); m['fly'] = 0; m['kick'] = [0, 0]; m['seen'] = fr.dir
    C = m['c']; C.seg = 10.5 / (n - 1); C.weight = q['heavy']; heat = m.get('heat', 0)
    if m['seen'] != fr.dir and C.p:                  # he turns: the cloth is carried round with him, it does not stand off to where he came from
        for p in C.p[1:]: p[0] = C.p[0][0] + (p[0] - C.p[0][0]) * .15; p[2] *= .1
        m['fly'] *= .5
    m['seen'] = fr.dir
    if m.get('at') != t:
        m['at'] = t; sp = min(3.5, math.hypot(h.vx, h.vy)); m['fly'] += (sp / 3.5 - m['fly']) * .16; kx, ky = m['kick']; m['kick'] = [kx * .7, ky * .7]; m['heat'] = heat * .94
        gust = math.sin(t * .11) * .02 * (1 + q['float'] * .3); C.tick(0, ay, t, (-max(-4, min(4, h.vx)) * .078 * (1 if side else .45) + gust + kx, -abs(h.vx) * .012 + ky - max(-3, min(3, h.vy)) * (.05 if h.vy > 0 else .01) - q['float'] * .02), 40)
    fly = m['fly']; pts = [(p[0] * (f if side else 1), p[1] - ay) for p in C.p]; k = H / 10.5
    if fr.dir == 'down': k *= 1 - .12 * fly * (h.vy > .5)
    best = {}; flut = .5 + fly * 2.0; U, V = (52, 34); hem = 'tail' if side else 'hem'
    for i in range(U + 1):
        u = i / U * 2 - 1; L = length(q, u, t, hem); far = q['back'] if side else q['wide'] - fly * 1.2 * (not up) if u < 0 else q['short'] * (1 - .22 * fly * (not up)); lift = q['float'] * (1 - .8 * fly * (not up and not side)) * max(0, -u if not side else (u + 1) / 2) ** 1.5; mir = -1 if up else 1
        for j in range(V + 1):
            v = j / V
            if v > L: break
            z = v * (n - 1); g = min(n - 2, int(z)); a, b = pts[g], pts[g + 1]; sx, sy = lerp(a[0], b[0], z - g), lerp(a[1], b[1], z - g) * k
            wv = math.sin(v * 4.6 - t * (.10 + .32 * fly) + u * 2.1) * v * flut
            if side:
                w = lerp(4.4, far, 1 - (1 - min(1, v * q['full'] * .8)) ** 1.7); s = (u + 1) / 2; dx, dy = b[0] - a[0], b[1] - a[1]; lean = min(1, abs(pts[-1][0]) / 8)
                e = min(1.25, math.atan2(max(0, -dx), max(.01, dy + .2)) * (.35 + .65 * v)); w *= 1 - .22 * lean; o = s - .42 * lean
                x = nx + 1.8 * (1 - lean) + sx - o * w * math.cos(e) + wv * .3 * s * (1 - lean); y = ay + sy - o * w * math.sin(e) * .8 + wv * lean * .55 - lift * v * v * (3.0 + 1.0 * math.sin(t * .06 + 1)) * (1 - lean)
            else:
                w = lerp(3.6 if up else 5.2, (far + fly * .4) * (.80 + .20 * v), 1 - (1 - min(1, v * q['full'])) ** 1.9); x = nx * .5 + mir * u * w + sx + wv * .35 - .5 * (1 - mir) / 2
                y = ay + sy - lift * v * v * (3.0 + 1.0 * math.sin(t * .06 + u * 1.7)) + wv * .14 * abs(u) - fly * abs(u) * v * (.5 if up else -.6)
            p = (round(x), min(-1, round(y))); e = math.hypot(p[0] - x, p[1] - y)
            if p not in best or e < best[p][0]: best[p] = (e, u, v, L, far)
    out, glow = {}, {}
    for p, (_, u, v, L, far) in best.items():
        rim = L - v < .24 and ((p[0], p[1] + 1) not in best or (L - v < .09 and ((p[0] - 1, p[1]) not in best or (p[0] + 1, p[1]) not in best))); c, l = tone(q, u, v, L, far * .6 if side else far, 10, t, heat, side, rim); out[p] = c
        if l: glow[p] = c
    out, glow = tidy(out, glow)
    if side and f < 0: out, glow = ({(-1 - x, y): c for (x, y), c in d.items()} for d in (out, glow))
    return out, glow

def tips(h, fr, q, px):                              # the ends of his hair, lit one after the other
    out = {}
    if q['hair'] <= 0: return out
    H = [p for p, a in fr.part.items() if a == 'hair']; top = fr.head[2]
    for x, y in H:
        if y > top + 9: continue
        if fr.px.get((x, y - 1)) == 'k' or (fr.px.get((x - 1, y)) == 'k' and y < top + 7) or (fr.px.get((x + 1, y)) == 'k' and y < top + 7):
            if soft(x * 2 + 9, y + 40, 3) > 1.02 - q['hair'] * .52: g = .5 + .5 * math.sin(x * .8 + y * .5 - h.t * .06) + h.mem.get('heat', 0) * .4; out[x, y] = 's' if g > .82 else 'o' if g > .4 else 'r'
    return out

def bare(fr):                                        # him without his cape: scarf, trunk, legs; what the cape hid is dark cloth
    px, fill, side = {}, set(), fr.dir in ('right', 'left'); nx, ny = fr.neck; mx = nx
    for (x, y), c in fr.px.items():
        a = fr.part[x, y]
        if a == 'ink': continue
        if fr.dir == 'up' and y >= ny and a != 'hand' and y <= max(fr.hem, ny + 7):
            if abs(x + .5) <= 4 and y > ny + 3: px[x, y] = 'w'
            continue
        if a == 'cloth' and y > ny + 1:
            if fr.dir == 'down':
                if abs(x + .5) > 5: continue
                px[x, y] = 'w' if y > ny + 3 else c; continue
            if (x - nx) * (1 if fr.dir == 'right' else -1) < -1: continue
            px[x, y] = 'w'; fill.add((x, y)); continue
        px[x, y] = c
    for (x, y), c in fr.px.items():
        if c == 'k' and any((x + a, y + b) in px for a, b in N4): px[x, y] = 'k'
    return px, fill

def burnt(h, fr, q, body):                           # his tunic burns away from below, on his left side first: charred at 2, lit from 3 on, at 5 only the red at his neck is left, torn to a point. Under it a dark shirt
    nx, ny = fr.neck; t = h.t; heat = h.mem.get('heat', 0); glow = {}; front = fr.dir == 'down'; f = -1 if fr.dir == 'left' else 1; last = max(0, min(1, (2.6 - q['chest']) / 2.6))
    if q['chest'] > 8.5 or fr.dir == 'up': return glow
    for (x, y), a in fr.part.items():
        c = body.get((x, y)); r = y - ny; u = x - nx if front else (x - nx) * f
        if a not in ('tunic', 'leg', 'cloth') or c is None or c == 'k' or r < 1: continue
        if a == 'cloth' and not front: continue
        left = q['chest'] - (u - .5) * q['tilt'] * front + (soft(x * 2 + 30, 2, 9) - .5) * 2.4 * min(1, q['chest'] / 2)
        if front and last > 0: left = max(left, last * (4.6 - 1.25 * abs(u + 1)))
        bib = front and last > .5
        if r < left - 1: body[x, y] = 'r' if bib else c; continue
        if a == 'leg' and q['chest'] > 5: continue
        if r < left:
            if q['seam'] < .5: body[x, y] = 'k'; continue
            g = .5 + .5 * math.sin(x * .7 - t * .07) + heat * .4; body[x, y] = glow[x, y] = 's' if g > .8 else 'o'; continue
        body[x, y] = 'w' if c != 'w' or a == 'leg' else 'k' if soft(x, y, 5) < .55 else 'w'
    return glow

def tumble(h, fr, q):                                # in the roll the sheet wraps the ball and its free end whips after it
    t = h.t; xs = [x for x, _ in fr.px]; ys = [y for _, y in fr.px]; cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2; R = (max(xs) - min(xs)) / 2; f = -1 if fr.dir == 'left' else 1; out, glow = {}, {}
    cl = [p for p, a in fr.part.items() if a == 'cloth']; body = dict(fr.px); heat = .1
    for p in cl:
        c, l = tone(q, max(-1, min(1, (p[0] - cx) / 7)), .35 + .6 * (p[1] - min(ys)) / 16, 1.3, 9, 10, t, -.35); body[p] = c
        if l: glow[p] = c
    if fr.dir in ('right', 'left'):
        mx, my = (sum(x for x, _ in cl) / len(cl), sum(y for _, y in cl) / len(cl)) if cl else (cx, cy); a0 = math.atan2(my - cy, (mx - cx) * f); span = .7 + q['back'] * .07
        for i in range(61):
            u = i / 60; L = length(q, u * 2 - 1, t); a = a0 + .1 + u * span; thick = (3.2 + q['back'] * .22) * (1 - u * .55) * L
            for j in range(13):
                r = R - 1.5 + j / 12 * thick + u * u * (1.2 + q['back'] * .16); p = (round(cx + math.cos(a) * r * f), min(-1, round(cy + math.sin(a) * r * .95))); c, l = tone(q, u * 2 - 1, j / 12 * L, L, 9, 10, t, heat); out[p] = c
                if l: glow[p] = c
                else: glow.pop(p, None)
    else:
        ph = fr.i / 8 * math.tau; way = -math.cos(ph) * (1 if fr.dir == 'down' else -1); mid = math.pi / 2 if way > 0 else -math.pi / 2; big = abs(way) ** .6; R = min(R, 6.5); Q = (max(ys) - min(ys)) / 2 - 1
        for i in range(71):                          # seen from the front the cloth comes over him as a torn rim, above, then below
            u = i / 70 * 2 - 1; L = length(q, u, t); a = mid + u * 1.25; thick = (2.2 + (q['wide'] - 6) * .6) * big * L * (1 - .35 * abs(u))
            for j in range(11):
                k = j / 10 * thick; p = (round(cx + math.cos(a) * (R + k * 1.1)), min(-1, round(cy + math.sin(a) * (Q + k)))); c, l = tone(q, u, j / 10 * L, L, 9, 10, t, heat); out[p] = c
                if l: glow[p] = c
                else: glow.pop(p, None)
    return out, glow, body

def seen_from(fr):                                   # which side of him a frame shows: in the spin and some casts it is not the way he faces
    if fr.act == 'roll': return fr
    e = [x for (x, y), c in fr.px.items() if c == 'W' and fr.part[x, y] == 'face']; n = sum(a == 'face' for a in fr.part.values()); mid = (fr.head[0] + fr.head[1]) / 2
    d = ('up' if n < 4 else fr.dir) if not e else 'down' if max(e) - min(e) > 3 else 'right' if e[0] > mid else 'left'
    if d != fr.dir: fr = copy.copy(fr); fr.dir = d
    return fr
def dress(h, fr, level):
    q = par(h, level); fr = seen_from(fr)
    if fr.roll or (fr.act == 'roll' and fr.dir in ('right', 'left')):
        h.mem.pop('c', None); cape, glow, body = tumble(h, fr, q); beh = ink(cape); glow = {p: c for p, c in glow.items() if p not in body or body[p] == c}
        if q['hair']: tp = tips(h, fr, q, body); body.update(tp); glow.update(tp)
        return Look(body, beh, None, glow)
    cape, glow = sheet_(h, fr, q); body, fill = bare(fr); [body.pop(p) for p in fill if p in cape]; tp = burnt(h, fr, q, body); tp.update(tips(h, fr, q, body)); body.update(tp); up = fr.dir == 'up'
    if up:
        hold = {p for p, a in fr.part.items() if a in ('hair', 'face', 'hand')}; hold |= {p for p, c in fr.px.items() if c == 'k' and any((p[0] + a, p[1] + b) in hold for a, b in N4) and p[1] <= fr.neck[1]}
        cape = {p: c for p, c in cape.items() if p not in hold}; front = {p: c for p, c in ink(cape).items() if p not in hold}; look = Look(body, None, front, {p: c for p, c in glow.items() if p in cape})
    else: look = Look(body, ink(cape), None, {p: c for p, c in glow.items() if p not in body})
    seen = {**look.behind, **look.body, **look.front}; look.behind.update({(x + a, y + b): 'k' for (x, y), c in seen.items() if c != 'k' for a, b in N4 if (x + a, y + b) not in seen})
    look.glow.update(tp); lit = q['lamp'] / 31                                                            # by night his own light falls on him, from the hem up
    if lit > .3:
        y0 = -24 * (lit - .25) / .75
        for p, c in {**look.body, **look.front}.items():
            if p not in look.glow and c not in 'k' and p[1] > y0 + (p[0] % 2) * 1.5: look.glow[p] = c
    return look
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))

# what he sheds, each a small drawn cluster with a dark side. a: the side in the light, b: the side away from it
def stamp(rows, a, b): return {(x, y): a if q == 'a' else b for y, r in enumerate(rows) for x, q in enumerate(r) if q != '.'}
FLAKE = ((('aa.', '.bb'), ('.a', 'ab', 'b.'), ('.aa', 'bb.'), ('a.', 'bb', '.b')), (('aab.', '.bbb'), ('.a.', 'aab', '.bb'), ('.aa', 'abb', 'b..'), ('a..', 'abb', '.b.')))
class Flake:                                         # a scrap of his cloth: torn off red hot, black with a lit side, sways down as ash, lies and is gone
    def __init__(s, c, x, y, up, vx=0, vy=0, vu=.5, big=True, lie=15, seed=None): s.c, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.big, s.lie, s.t, s.down = c, x, y, max(1, up), vx, vy, vu, big, lie, 0, 0; s.seed = random.randrange(60) if seed is None else seed; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.down > s.lie: return
        s.t += 1
        if s.up > 0: s.x += s.vx + math.sin(s.t * .17 + s.seed) * .42; s.y += s.vy; s.up += s.vu; s.vu = max(-.75, s.vu - .06); s.vx *= .94; s.vy *= .92
        else: s.up = 0; s.down += 1
        k = s.t; a, b = ('s', 'o') if k < 4 else ('o', 'r') if k < 10 else ('r', 'k') if k < 22 else ('u', 'k') if s.down < 7 else ('w', 'k'); i = (s.t // 7 + s.seed) % 4 if not s.down else s.seed % 2 * 2
        cell = Cell(stamp(FLAKE[s.big and s.down < 9][i], a, b), k < 22)
        if s.down: sc.flat(cell, s.x, s.y)
        else: sc.put(cell, s.x, s.y, lift=s.up, shadow=False, z=3)
SPARK = (('.a', 'ab', 'b.'), ('aa.', '.bb'), ('a.', 'ab', '.b'))
def spark(c, x, y, up, n=1, vx=0):                   # a live ember that the heat carries up: a bent sliver, bright in front, dark behind, smaller before it goes out
    for _ in range(max(1, (n + 1) // 2)):
        q = [x + random.uniform(-1, 1), up, vx + random.uniform(-.3, .3), random.uniform(.6, 1.0)]; t0, life, seed = c.t, random.randint(15, 21), random.randrange(9)
        def d(sc, t, q=q, t0=t0, life=life, seed=seed):
            k = t - t0
            if k >= life: return
            q[0] += q[2] + math.sin(k * .4 + seed) * .3; q[1] += q[3]; q[2] *= .93; q[3] *= .97; a, b = ('s', 'r') if k < 6 else ('o', 'w') if k < 13 else ('r', 'k'); px = stamp(SPARK[(k // 5 + seed) % 3], a, b)
            sc.put(Cell(px if k < life - 3 else dict(list(px.items())[:2]), True), q[0], y, lift=q[1], shadow=False, z=3)
        c.each.append(d)
# burnt grass: tufts, each drawn, that lie apart at the outside and grow together at the root; they take fire one after the other and close again from the outside
TUFT = (('..kk.', 'kkkkw', '.wkk.', '..w..'), ('.kk..', 'kkkk.', '.wkkw'), ('kk...', '.kkw.', '..kkw'), ('..kk', 'wkk.', '.w..'), ('.kkw', 'kk..'), ('k..', 'kkw', '.k.'))
def char(c, x, y, spots, life=34, seed=0, hot=9):    # spots: (a, b, tuft, how late it takes fire); the last ones are the edge and carry the light
    t0 = c.t; far = max(1, max(w for *_, w in spots))
    def d(sc, t):
        k = t - t0
        if k > life + 6: return
        px, lit = {}, {}
        for i, (a, b, n, w) in enumerate(spots):
            z = k - w; end = life - w * .8 - (i * 5 + seed) % 5
            if z < 0 or z > end: continue
            T = TUFT[n % 6]; R = len(T); edge = w >= far * .6
            for v, row in enumerate(T):
                for u, q in enumerate(row if (n + seed) % 2 else row[::-1]):
                    if q == '.' or (z > end - 8 and soft(u * 3 + i, v * 3, seed) < (z - end + 9) / 9): continue
                    p = (round(a) + u - 2, round(b) + v - R // 2); px[p] = ('w' if v < R - 1 or q == 'w' else 'k') if edge or z > end * .6 else q
                    if z < 2 or (edge and z < hot and (v == 0 or q == 'w')): lit[p] = 's' if z < 3 else 'o' if z < hot * .6 else 'r'
        px = {p: q for p, q in px.items() if sum((p[0] + a, p[1] + b) in px for a in (-1, 0, 1) for b in (-1, 0, 1)) > 3}
        sc.flat(Cell({p: q for p, q in px.items() if p not in lit}), x, y); sc.flat(Cell({p: q for p, q in lit.items() if p in px}, True), x, y)
    c.each.append(d)
def print_(c, x, y, dx, dy, big, seed):              # one step: a tuft or two behind each other the way he goes
    char(c, x, y, [(0, 0, seed % 3 + 1, 0)] + [(-dx * 3 + dy, -dy * 2 + (seed % 2) * abs(dx), seed % 2 + 3, 2)] * big, 20 + 8 * big, seed, 7)
def wedge(c, x, y, f, r, life=36, seed=0):           # a heavy blow burns forward: from one root three torn arms open away from him, unlike in length
    S = [(0, 0, 0, 0), (f * r * .35, -1, 1, 1), (f * r * .40, 1.6, 2, 1)]
    for i, (ang, l) in enumerate(((-27, 1.0), (4, 1.3), (30, .8))): S += [(f * r * l * m * math.cos(math.radians(ang)), r * l * m * math.sin(math.radians(ang)) * .8, i * 2 + j + seed, 2 + j * 2) for j, m in enumerate((.72, 1.12)) if (i, j) != (2, 1)]
    char(c, x, y, S, life, seed, 12)
def ring(c, x, y, r, life=36, seed=0):               # it breaks out all round him: tufts in a broken ring, two gaps
    char(c, x, y, [(r * (.75 + .3 * noise2(i, seed)) * math.cos(a), r * .5 * (.8 + .3 * noise2(i, seed + 3)) * math.sin(a), i + seed, 1 + i % 3) for i in range(11) if i % 5 != 3 for a in [i / 11 * math.tau]], life, seed, 11)
def trail(c, x, y, r, life=60, seed=0, far=1.0):     # the way of his roll: a bed of heat that cools
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        R = r * min(1, .35 + k * 4); px = {}; hot = {}
        for a in range(-round(r * far * 1.4) - 1, round(r * far * 1.4) + 2):
            for b in range(-round(r * .85) - 1, round(r * .85) + 2):
                q = math.hypot(a / far, b * 1.7) / R + (soft(a + seed, b + seed * 3, seed) - .5) * .7
                if q > 1 or (k > .6 and soft(a + 7, b + seed, 5) < (k - .6) * 2.5): continue
                if q > .72 and k < .42: hot[a, b] = 's' if k < .12 or (k < .3 and (a * 2 + b * 3 + int(k * 40)) % 7 == 0) else 'o' if k < .3 else 'u'
                elif q > .45 or soft(a, b, seed + 2) < .85 - k * .5: px[a, b] = 'k' if q < .62 and k < .7 and soft(b + 5, a, seed) < .6 else 'w'
        sc.flat(Cell(px), x, y); sc.flat(Cell(hot, True), x, y)
    c.each.append(d)
# he rolls out of his cloth: the burnt skin of it keeps his shoulders for a breath, then the air goes out of it and it breaks into flakes. Drawn as he rolls to the right
SHED = (('......kkkk......', '....kkrrrkkk....', '...kwkkrkkkkk...', '..kwwkkrrkwkkk..', '..kwkkkkrkkwkko.', '.kwkkokkkrkkwkos', '.okkkssokkkokso.', '..os....sso.....'),
        ('.....kkkkk......', '...kkwkrrkkkk...', '.kkwwkkkrrkwkkk.', 'kwwkkkokkkrkwkko', 'okkkosskkokkkos.', '.oos...oso..o...'),
        ('....kkkk..kkk...', '.kkwwkkrkkwwkkk.', 'okwkkkkkrrkkkkoo', '.orkkoo.okkkro..'), ('..kk....kkk.....', 'kwwkkr.kwkkk.kk.', '.rkkkk..rkkrkwkr', '....r.....r..k..'))
def shed(c, h):
    x, y, f, t0 = h.x, h.y, h.f, c.t
    def d(sc, t):
        k = t - t0
        if k >= 15: return
        i = 0 if k < 7 else 1 if k < 9 else 2 if k < 12 else 3; rows = SHED[i]; px = {}; hot = {}
        for v, row in enumerate(rows):
            for u, q in enumerate(row):
                if q == '.': continue
                (hot if q in 'ros' else px)[(u - 8) if f > 0 else 7 - u, v - len(rows) + 1] = {'s': 'o', 'o': 'r'}.get(q, q) if i > 1 else q
        o = round(max(0, k - 5) * .5 - 3) * f; sc.put(Cell(px), x + o, y, shadow=False, z=-1); sc.put(Cell(hot, True), x + o, y, shadow=False, z=-.95)
        if k == 14: [Flake(c, x + o + a, y + b, 1 + abs(a) % 3, a * .05, 0, .25, n % 2 == 0, 9 + n * 2, n) for n, (a, b) in enumerate(((-7, -1), (-3, 1), (0, -2), (3, 1), (7, -1), (9, 1)))]
    c.each.append(d)
def edge_(h, level):                                 # a place on his torn hem, in the world
    s = random.choice((-1, 1)) if h.dir in ('up', 'down') else -h.f; return h.x + s * random.uniform(5, P[level][0]), h.y + (.6 if h.dir == 'down' else 1), random.uniform(2, 6)
def warm(h, k): h.mem['heat'] = min(1.2, max(h.mem.get('heat', 0), k))
def spark(c, x, y, up, n=1, vx=0): [c.bit(x, y, up, vx + random.uniform(-.35, .35), 0, random.uniform(.5, 1.0), .035, random.randint(14, 22), 'sssoor', sway=.25, shape='dot') for _ in range(n)]
def live(c, h, level):
    q = par(h, level); r = q['lamp']; m = h.mem; t = h.t + h.phase0 * 5; quick = abs(h.vx) + abs(h.vy) > .8 and h.act != 'idle'
    if r > 4 and not h.hidden: c.light(h.x, h.y - 2, r * (1 + .04 * math.sin(h.t * .13) + .14 * m.get('heat', 0)))
    if m.get('still') or h.hidden: return
    every = {2: 70, 3: 48, 4: 38, 5: 26}[level] // (2 if quick else 1)
    if t % every == every - 1:
        x, y, up = edge_(h, level)
        if level == 2: spark(c, x, y, up)
        elif level == 3: spark(c, x, y, up, 2)
        else: Flake(c, x, y, up, -h.vx * .25, 0, .55 + .12 * (level == 5), level == 5 or t % 2 == 0)
    if level == 5 and t % 60 == 5: spark(c, *edge_(h, level), 1)
def step(c, h, level, run):
    way = {'right': (1, 0), 'left': (-1, 0), 'down': (0, 1), 'up': (0, -1)}[h.dir]
    n = h.mem['foot'] = h.mem.get('foot', 0) + 1; side = 2 if n % 2 else -2; x, y = (h.x - 2 * h.f, h.y + side * .7) if h.dir in ('left', 'right') else (h.x + side * 1.4, h.y)
    if level == 2 and run and n % 2: spark(c, *edge_(h, 2))
    elif level == 3: spark(c, *edge_(h, 3), 2 if run else 1); warm(h, .35)
    elif level == 4: print_(c, x, y, *way, False, n); warm(h, .3)
    elif level == 5: print_(c, x, y, *way, True, n); warm(h, .4)
def rolled(c, h, level):
    x, y, f = h.x, h.y, h.f
    if level == 5: shed(c, h)
    def way():
        for k in range(14):
            if level == 2 and k in (3, 8): spark(c, h.x - 4 * f, h.y + 1, 5, 1, -.5 * f)
            if level == 3 and k % 2: spark(c, h.x - 5 * f, h.y + 1, 4 + k % 5, 1, -.7 * f)
            if level == 4 and k % 3 == 1: k % 2 and Flake(c, h.x - 5 * f, h.y + 1, 7, -.9 * f, random.uniform(-.3, .3), .7); trail(c, h.x, h.y, 3.2, 34, k, 1.3)
            if level == 5 and k % 2 == 0: trail(c, h.x, h.y + (k % 4 - 1), 5, 56, k, 1.5); k % 6 or Flake(c, h.x - 6 * f, h.y + 1, 9, -1.1 * f, random.uniform(-.3, .3), .8)
            yield
    c.go(way())
BIG = ('l3', 'heavy', 'heavy2')
def struck(c, h, level, move):
    big = move in BIG; warm(h, 1.1 if big else .7); k = h.mem.get('kick', [0, 0]); h.mem['kick'] = [-h.f * (.55 if big else .3), -.35 if big else -.15]
    def swing():                                     # the cloth swings a moment after the blade and throws what is loose
        for _ in range(9 if big else 4): yield
        if 'kick' in h.mem: h.mem['kick'] = [h.f * (.75 if big else .45), -.5 if big else -.2]
        n = {2: 1, 3: 2, 4: 1, 5: 1}[level] + (big and level > 2)
        for i in range(n):
            a = math.radians(-60 + 110 * i / max(1, n - 1)); x, y, up = h.x + h.f * (4 + 7 * math.cos(a)), h.y + 1, 9 - 7 * math.sin(a)
            if level < 4: spark(c, x, y, up, 1, h.f * .8)
            else: Flake(c, x, y, up, h.f * (1.5 + .5 * math.cos(a)), 0, .5 - .5 * math.sin(a), level == 5 or i % 2 == 0)
            yield
    c.go(swing())
def brand(c, foe, n, big):                           # the blow leaves a glowing seam on the foe: it creeps, cools to red, goes out
    t0 = c.t; pts = [(-5, -3), (-4, -4), (-3, -4), (-2, -5), (-1, -5), (0, -6), (1, -6), (2, -7), (3, -7), (4, -8), (5, -8)]; pts = pts if big else pts[3:9]; seed = random.randrange(5)
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1 or foe.hidden: return
        live_ = [p for i, p in enumerate(pts) if i / len(pts) > (k - .5) * 2]; sc.put(Cell({p: 's' if k < .2 or (i + t // 5) % 6 == 0 else 'o' if k < .45 and i % 2 else 'r' for i, p in enumerate(live_)}, True), foe.x, foe.y, lift=foe.lift - seed + 2, shadow=False, z=2)
        if (t - t0) % 11 == 10: spark(c, foe.x, foe.y + 2, 8 + foe.lift)
    c.each.append(d)
def landed(c, h, level, move, foe):
    big = move in BIG; x, y, up = foe.x - 3 * h.f, foe.y + 2, foe.high + foe.lift
    c.burst('ember', x, y, up, {2: 2, 3: 4, 4: 4, 5: 5}[level] + 2 * big, 1.6 + .3 * level, 0 if h.f > 0 else 180, 90, lift=1.5, life=12 + 3 * level)
    if level >= 4:
        if level == 5: brand(c, foe, 16, big)
        for i in range(1): Flake(c, x, y, up, h.f * random.uniform(.3, 1.5), random.uniform(-.3, .3), random.uniform(.5, 1.0), i % 2 == 0)
    if level == 5 and big: wedge(c, foe.x - 5 * h.f, foe.y + 1, h.f, 10, 38, c.t % 4)

# the change into each level
def wisp(c, x, y, up, way, wait=0):                  # smoke off the hem: one thin bent thread that climbs away from him and tears in the middle
    t0 = c.t + wait; seed = random.randrange(9)
    def d(sc, t):
        k = t - t0
        if not 0 <= k < 18: return
        px = {}
        for i in range(min(9, 2 + k)):
            if k > 9 and (i in (3, 4) or i < k - 12 or i > 20 - k): continue
            a = round(math.sin(i * .75 - k * .28 + seed) * 1.3 + way * (i * .35 + k * .3)); px[a + 1, -i] = 'w'; px[a, -i] = 'u'
            if 1 < i < 5 and k < 9: px[a + 2, -i] = 'w'
        sc.put(Cell(px), x, y, lift=up + k * .7, shadow=False, z=-1)
    c.each.append(d)
def tongue(c, h, n, at, size=5, wait=0):             # one small flame that sits on the hem, leans off his way and is torn upward as it goes out
    t0 = c.t + wait
    def d(sc, t):
        k = t - t0
        if not 0 <= k < n: return
        x, up = at(k / n); s = size * min(1, (k + 1) / 3) * (1 if k < n - 5 else (n - k) / 5); px = {}
        for b in range(0, max(1, round(s * 1.7))):
            w = s * .5 * (1 - b / (s * 1.7)) ** .8 * (1.1 if b else .7); o = math.sin(t * .8 + b * .7) * b * .16
            for a in range(-math.ceil(w), math.ceil(w) + 1):
                if abs(a) <= w: px[round(a + o), -b] = 's' if abs(a) < w * .5 and b < s * .8 else 'o' if b < s * 1.1 else 'r'
        sc.put(Cell(ink(px), True), x, h.y + 1, lift=up, shadow=False, z=2)
    c.each.append(d)
def turn_in(h, level, n, how='both', hold=None):     # the cloth of the old level becomes that of the new one, px by px
    for i in range(n): h.mem['k'] = EASE[how]((i + 1) / n); yield
def rise(c, h, level):
    h.set_level(level); m = h.mem; m['k'] = 0
    if level == 2:                                   # a spark out of the dark catches the hem, runs along it; he sees it, spins, it is out: two bites are left
        c.bit(h.x + 34, h.y, 34, -1.9, 0, -.6, .11, 15, 'sssso', shape='dot'); m['still'] = True
        yield from h.stand(12, 'down'); h.dir = 'up'; tongue(c, h, 12, lambda k: (h.x + 6 - 13 * k, 2), 4.5)
        for i in range(12): m['k'] = i / 14; yield
        h.dir = 'left'; m['kick'] = [.9, -.5]; [wisp(c, h.x + 7 + 3 * j, h.y + 1, 2, 1, 5 * j) for j in (0, 1)]; spark(c, h.x + 5, h.y + 1, 4, 3); m['k'] = 1; yield; yield
    elif level == 3:                                 # nobody lit it: the char wakes by itself, the glow walks once round the hem and stays
        h.dir = 'up'; m['seam'] = .1
        for i in range(18):
            m['k'] = EASE['both'](i / 17); m['seam'] = .1 if i < 6 else .5 + .5 * (i - 5) / 12; m['heat'] = 1.1 if i > 5 else 0
            if i > 5 and i % 3 == 0: spark(c, h.x - 9 + (i - 6) * 1.6, h.y + 1, 3)
            yield
        m.pop('seam'); yield from h.stand(6, 'right')
    elif level == 4:                                 # it eats its way up: the cloth turns to coal, he goes down on it, the first crust breaks off
        h.act, h.i = 'boulderhead_slam', 3; h.dir = 'right'
        for i in range(17):
            m['k'] = EASE['into'](min(1, (i + 3) / 17)) ** .5; m['heat'] = .9
            if i % 5 == 0: wisp(c, h.x - 9 - i % 2 * 3, h.y - 1, 3 + i % 3, -1)
            yield
        h.act = 'idle'; m['kick'] = [-1.1, -.9]; ring(c, h.x, h.y, 9, 34, 2); c.thud(h.x, h.y, .5, turf=False)
        for i in (0, 1, 3, 5, 6): Flake(c, h.x + (i - 3) * 3, h.y + 1, 3 + i % 3 * 3, (i - 3) * .42, random.uniform(-.2, .3), .8 + .1 * (i % 3), i % 2 == 0)
        yield from h.stand(7, 'up')
    else:                                            # all of it goes dark; a breath; then it burns from the neck to the hem, throws the dead crust off and lifts
        h.dir = 'down'; m['k'] = 0; m['still'] = True
        for i in range(9): m['heat'] = -.9; m['seam'] = 0; m['lamp'] = 22 * (1 - (i + 1) / 9); m['heavy'] = .5; yield
        m.pop('seam'); m.pop('heavy'); m['heat'] = 1.2; m['kick'] = [0, -1.6]; c.jolt = 3; ring(c, h.x, h.y, 16, 38, 5)
        for i in range(7): a = i / 7 * math.tau + .3; Flake(c, h.x + math.cos(a) * 9, h.y + math.sin(a) * 4, 7, math.cos(a) * 1.9, math.sin(a) * 1.0, .9 + .3 * (i % 2), i % 3 < 2)
        for i in range(16): u = EASE['out']((i + 1) / 16); m['k'] = u; m['lamp'] = 38 * u; m['hair'] = max(0, (i - 5) / 10); m['heat'] = 1.2 - i * .05; i % 4 or spark(c, h.x + (i % 8 - 4) * 2, h.y + 1, 14); yield
        [m.pop(n) for n in ('lamp', 'hair', 'still')]

# the passives in play
def ablaze(c, foe, n, every=14):                     # a foe that burns: flames sit on its back, each tick of it flashes, coal falls off
    for i, dx in enumerate((-4, 1, 5)): [tongue(c, foe, 18, (lambda k, dx=dx: (foe.x + dx, foe.high + foe.lift - 3 - abs(dx) * .4)), (4, 6, 4.5)[i], j * 15 + i * 4) for j in range(-(-n // 15)) if j * 15 + i * 4 + 12 < n]
    for k in range(n):
        if k % every == every - 1: foe.flash = 2; foe.shake = 1; Flake(c, foe.x + (k % 3 - 1) * 4, foe.y + 1, foe.high, 0, 0, .5, True); spark(c, foe.x, foe.y + 1, foe.high, 2)
        elif k % every == 4: foe.shake = 0
        yield
    foe.shake = 0
def hearts(c, has):
    c.each.append(lambda sc, t: [sc.over(heart('full' if i < has[0] else 'cracked' if t - has[1] < 10 and i == has[0] else 'empty'), 12 + 15 * i, 18) for i in range(3)])
def firebreak(c, x0, x1, y):                         # grass that burns: low flames of three sizes, each with its own life, on black ground
    r = random.Random(4); spot = [(x, y + r.uniform(-7, 8), r.randrange(24), r.choice((3.4, 4.6, 6))) for x in range(x0, x1, 5)] * 1; seed = 11
    rim = {}; [rim.update({(round(math.cos(g) * (x1 - x0) * .44) + u - 2, round(math.sin(g) * 7.6) + v - 1): z for (u, v), z in ((p, z) for v, w in enumerate(TUFT[i % 6]) for u, z in enumerate(w) for p in [(u, v)] if z != '.')}) for i in range(19) for g in [i / 19 * math.tau + noise2(i, 3) * .2]]; c.floor(Cell(rim), (x0 + x1) / 2, y)
    c.floor(Cell({(a, b): 'k' if q < .7 else 'w' for a in range(x0 - x1, x1 - x0) for b in range(-14, 15) for q in [math.hypot(a / ((x1 - x0) * .56), b / 10) + (soft(a, b, seed) - .5) * .9] if q < .9}), (x0 + x1) / 2, y)
    def d(sc, t):
        for x, yy, p, s in spot:
            k = (t + p) % 24; z = s * min(1, (k + 2) / 6) * (1 if k < 17 else (25 - k) / 8); px = {}
            for b in range(round(z * 1.8) + 1):
                w = z * .52 * max(0, 1 - b / (z * 1.8 + .5)) ** .8; o = math.sin(t * .5 + b * .6 + p) * b * .14
                for a in range(-math.ceil(w), math.ceil(w) + 1):
                    if abs(a) <= w: px[round(a + o), -b] = 's' if abs(a) < w * .5 and b < z else 'o' if b < z * 1.2 else 'r'
            sc.put(Cell(ink(px), True), x, yy, shadow=False)
        c.light((x0 + x1) / 2, y, 38 + math.sin(t * .4))
    c.each.insert(0, d)
def unburnt():
    import ember as S
    c = Field(night=True); has = [3, -99]; m = Man(c, S, 3, 46, 64, 'right'); f = Foe(c, 12, 64, dir='right'); f.speed = 1.05; f.way = lambda: (m.x - 17, m.y); firebreak(c, 78, 108, 62); hearts(c, has)
    fire = lambda x: 72 < x < 112
    def go():
        keys.say('level 3: burning grass, a crab at his back'); yield from m.stand(10, 'right'); keys.stick(1, 0)
        w = m.go(96, 0)
        for _ in w:
            if fire(m.x):
                warm(m, 1.2); keys.LOG and m.x < 76 and keys.say('the fire does not hurt him')
                if c.t % 3 == 0: c.bit(m.x + random.uniform(-9, 9), m.y + 2, 1, 0, 0, .5, 0, 12, 'ssoor', shape='dot', at=lambda: (m.x - 5, m.y + 2), drag=.9)
            yield
        m.act = 'idle'; keys.stick(); m.dir = 'left'
        while not fire(f.x): yield
        keys.say('the crab in the same fire burns'); f.speed = .55; yield from ablaze(c, f, 40, 13); f.wreck(1.4, 9); yield from m.stand(17)
        c.pieces.clear(); c.bits.clear(); c.puffs.clear()
        m.x, m.last, m.dir = 46, (46, 64), 'right'; m.set_level(2); keys.say('level 2, the same way:'); yield from m.stand(5); keys.stick(1, 0); yield from m.go(38, 0); keys.stick(); keys.say('level 2, the same way: the fire takes a heart')
        has[:] = [2, c.t]; m.flash = 3; m.act = 'hurt'; c.jolt = 3; spark(c, m.x, m.y + 1, 8, 5); tongue(c, m, 22, lambda k: (m.x - 5, 2), 5); tongue(c, m, 18, lambda k: (m.x + 3, 7), 4, 3)
        for i in range(9): m.x -= 2.6 * (1 - i / 9); yield
        yield from m.stand(12)
    return c.film(go(), n=170)
def kindled():
    import ember as S
    c = Field(night=True); m = Man(c, S, 5, 46, 64, 'right'); hot = [0]
    def lit_blade(sc, h):                            # the glow runs up the steel from the grip to the point, and stays on the smear till it has hit
        B = blade(h.arc, h.dir, h.ph) if h.arc and hot[0] > 0 else {}
        if not B: return
        far = lambda p: math.hypot(p[0] - 1, p[1] + 9); R = max(map(far, B)); px = {p: 's' if v == 'W' else 'o' if v in 'ys' else 'r' for p, v in B.items() if v != 'k' and far(p) <= R * hot[0]}
        sc.put(Cell(px, True), h.x, h.y, shadow=False, z=.6)
    m.over.append(lit_blade); a, b = Foe(c, 78, 64), Foe(c, 96, 64); b.hidden = True
    def burns(foe, n):               # it takes fire the moment it is hit
        while not foe.hits: yield
        yield; c.lit(foe.x, foe.y, 16, 3); yield from ablaze(c, foe, n, 12); foe.wreck(1.3, 9)
    def charge(n):
        m.act, m.arc, m.ph, m.i = 'chop', 'chop', 0, 0
        for i in range(n):
            if m.level == 5: warm(m, .3 + .9 * i / n)
            if m.level == 5 and i % 2 == 0: c.bit(m.x - 6 + i % 5, m.y + 1, 3, -.3, 0, .9, 0, 13, 'rosss', shape='dot', at=lambda: (m.x - 3, m.y + 1), drag=.95)
            hot[0] = min(1, (i + 1) / (n - 9)) if m.level == 5 else 0
            if i == n - 9: keys.stage(1); c.burst('ember', m.x - 4, m.y + 1, 24, 7 if m.level == 5 else 3, 1.4, life=12)
            yield
    def go():
        yield from m.stand(8, 'right'); keys.press('heavy', 1); keys.say('level 5, held: his glow climbs into the blade'); yield from charge(26); keys.let('heavy'); keys.say('full: what it hits catches fire')
        c.go(burns(a, 44)); yield from m.strike('heavy', [a], last=True, vx=1.2, stun=30); hot[0] = 0; keys.stage(0); keys.say('it burns on, tick after tick')
        while not a.hidden: yield from m.stand(1)
        yield from m.stand(7)
        c.pieces.clear(); c.bits.clear(); c.puffs.clear()
        m.x, m.last = 46, (46, 64); m.set_level(4); b.x, b.hidden = 78, False; keys.say('level 4, just as full:'); yield from m.stand(4, 'right'); keys.press('heavy', 1); yield from charge(26); keys.let('heavy')
        yield from m.strike('heavy', [b], last=True, vx=1.2, stun=14); keys.stage(0); keys.say('level 4, just as full: hurt, no fire'); yield from m.stand(12)
    return c.film(go(), n=170)
PASSIVES = {3: unburnt, 5: kindled}
