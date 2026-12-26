# element_thunder.py: c1, thunder: torn shelves of storm cloud, each at its own height, width and speed; thin bolts jump from shelf to shelf, into the ground and into who is between. used by element.py
from element_kit import *
class Thunder(Kit):
    SAYS = {'his breast: the third, and they burn': 'his breast: the third, and they strike', 'his breast on the third: now they burn': 'his breast on the third: now they strike', 'three blows gave him three, they burn': 'three blows gave him three, they strike'}
    def __init__(s, L): super().__init__(L); s.B = []; s.last = 0
    def shelf(s, w, F, B, Q, tall, seed, lit, tear=0.):      # one bank of cloud along Q (x, up, z), its front end first: long, low, soft heads on it, rags below, both ends drawn out; it bends as the turn does
        n = len(Q); at = Q[int(n * (.2 + .5 * noise2(s.last, seed)))][0] if lit and n else 0
        for j, (x, y, z) in enumerate(Q):
            u = j / max(1, n - 1); v = j * .8 - s.n * .25; ends = min(1, u * 4.5, (1 - u) * 1.9) ** .8; side = .62 + .38 * abs(z); hi = tall * ends * side * (.5 + .9 * soft(v * .3, seed * 9, 2) + .3 * soft(v * .9, seed, 6)); lo = tall * ends * .75 * soft(v * .3, seed * 5, 7)
            if ends < .9 and soft(v * .6, seed * 9, 4) < .45 * (1 - ends) + tear or tear and soft(v * .5, seed, 9) < tear: continue
            if hi < 1.7: continue
            near = 1 - abs(x - at) / 8 if lit else -9
            for e in range(-fl(lo), fl(hi) + 1):
                if e < 0 and soft(v * .55 + e * 1.2, e * 2.2, seed) < .25 - .3 * e / max(1, lo): continue
                c = 'k' if e < hi * .25 else 'n' if e < hi - .8 - 2.6 * max(0, soft(v * .45, seed * 3, 8) - .3) or z < -.3 else 'b'; w.put(F, B, x, y + e, z, 'p' if near > soft(v, e * 2, 5) * .8 and c != 'b' and e > 0 else 'y' if near > .2 and c == 'b' else 'k' if c == 'n' and soft(v * .4 + e, e * 1.6, seed + 2) > .68 else c)
    def arc(s, p, q, life=3, fork=1): s.B.append([p, q, life, s.r.randrange(9999), fork])
    def whirl(s, w, sc, t):
        if w.size < .12 and not w.goal or w.thin > .93: return
        F, B = {}, {}; eye = w.eye; n = (3, 4, 5)[s.L - 1] + 2 * eye; R0 = w.r * w.size ** .7; H = w.h * w.size; E = []; lit = s.last > s.n - 3
        for i in range(3 - s.L): thread(w, F, B, t, i + 1, lambda k: w.gain(k) if eye else .4 + .4 * k, .8, .22, 'Wyb', .5)
        for i in range(n):
            k = (.1 + .86 * i / (n - 1) + .05 * math.sin(i * 5 + t * .04)); v = (.21, .13, .26, .16, .23, .11, .19)[i]; r = R0 * ((w.gain(min(1, k)) * (.92, 1.06, .97)[i % 3]) if eye else (.75, 1.2, .62, 1.3, .95)[i % 5] * (.7 + .45 * k)); long = ((3.9, 4.8, 3.4, 4.4, 5.2)[i % 5] + (0 if eye else .7)); a0 = i * 2.3 - t * v; tall = (5.4 + 1.1 * s.L) * (1.1, .75, 1.25, .8, 1.)[i % 5] * min(1, w.size * 1.2) * min(1, .3 + r / 34); m = int(long * r * 1.4); Q = []
            x0, u = w.axis(min(1, k)); x0 += w.thin * (14 if i % 2 else -14)
            for j in range(m): a = a0 + long * j / m; Q.append((x0 + math.cos(a) * r, u - math.sin(a) * r * (.24 if eye else .32) + (.12 if i % 2 else -.1) * math.cos(a) * r, math.sin(a)))
            s.shelf(w, F, B, Q, tall, i + 3, lit and i % 2 == s.last % 2, w.thin * .8); E.append((x0, u, r))
        put2(sc, w, F, B)
        if w.goal and w.size > .5 and s.n % (6, 3, 2)[s.L - 1] == 0:
            i = s.r.randrange(n - 1); sd = s.r.choice((-1, 1)); (xa, ua, ra), (xb, ub, rb) = E[i + 1], E[i]; s.last = s.n; s.arc((w.x + xa + sd * ra * s.rnd(.5, .95), w.y - ua), (w.x + xb + sd * rb * s.rnd(.5, .95) * (1 if eye else s.r.choice((-1, 1))), w.y - ub))
            if i == 0 or s.L == 3 and s.n % 12 == 0: x = w.x + sd * R0 * s.rnd(.3, .9); s.arc((w.x + E[0][0] + sd * E[0][2] * .7, w.y - E[0][1]), (x, w.y + 2)); s.mark(s.c, x, w.y + 2, 5)
        if w.goal == 0 and w.thin and not getattr(w, 'spent', 0): w.spent = 1; s.arc((w.x + E[-1][0], w.y - E[-1][1]), (w.x + s.rnd(-6, 6), w.y + 1), 5, 1); s.mark(s.c, w.x, w.y + 1, 9)      # its end: all it still has goes into the ground
        s.shoot(sc)
    storm = whirl
    def shoot(s, sc):
        for b in s.B[:]:
            if b[2] <= 0: s.B.remove(b); continue
            y = max(b[0][1], b[1][1]); D = {}; bolt(D, (b[0][0], b[0][1] - y), (b[1][0], b[1][1] - y), random.Random(b[3] + (b[2] < 2)), .34, b[4], 'W' if b[2] > 1 else 's', None); D = D if b[2] > 1 else {q: c for q, c in D.items() if noise2(*q, b[3]) > .45}; sc.put(Cell(D, True), 0, y, shadow=False, z=8); b[2] -= 1
    def ring(s, w, sc, t):                      # round him: each blow a shelf of cloud; from the second on they strike each other, and who comes between
        F, B = {}, {}; E = []; lit = s.last > s.n - 3
        for i in range(3):
            g = w.on[i]
            if g <= 0: continue
            up, rr, v, tilt, a0 = w.WAYS[i]; up = (12, 26, 3)[i]; sg = 1 if v > 0 else -1; R = w.r * rr * 1.04; m = int(4.4 * g * R * 1.4); Q = []
            for j in range(m): a = a0 + v * .8 * t - sg * 4.4 * g * j / m; z = math.sin(a); Q.append((math.cos(a) * R, up - z * R * .34 + tilt * math.cos(a) * R + 1.5 * math.sin(a * 2), z))
            f = {}; s.shelf(w, f, B, Q, 5. + 1. * s.L, i + 3, lit and i == s.last % 3); F.update({q: c for q, c in f.items() if abs(q[0]) > R * .62 or (soft(q[0] * .4 + t * .4, q[1], i) > .45 and i != 1)}); g > .8 and E.append(Q)
        for D, dy in ((B, -3), (F, 4)): D and sc.put(Cell(D, True), w.x, w.y + dy, lift=dy, shadow=False, z=dy * 1.5)
        if E and s.n % (7, 4, 3)[len(E) - 1] == 0:
            s.last = s.n; P = [s.r.choice([q for q in e if abs(q[0]) > w.r * .55] or e) for e in s.r.sample(E, min(2, len(E)))]
            if len(P) < 2 or s.r.random() < .3: x, y, _ = P[0]; P = [P[0], (x * 1.12, 0, 1)]; s.mark(s.c, w.x + x * 1.12, w.y + 2, 4)
            s.arc(*[(w.x + x, w.y - max(0, y)) for x, y, _ in P])
            for f in s.c.foes: not f.hidden and abs(f.x - w.x) < w.r * 1.6 and abs(f.y - w.y) < 14 and s.arc((w.x + P[0][0], w.y - P[0][1]), (f.x, f.y - f.lift - 5)) if len(E) > 1 else None
        s.shoot(sc)
    def takes(s, foe, w): super().takes(foe, w); s.arc((w.x + s.rnd(-8, 8), w.y - w.h * .7), (foe.x, foe.y - foe.lift - 6), 4)
    def mark(s, c, x, y, rx, ry=None, life=40):   # where it struck: a small forked scorch, a hot heart that dies
        px = {}
        for i in range(4): a = i * 1.7 + s.rnd(0, 1); bolt(px, (0, 0), (math.cos(a) * rx, math.sin(a) * rx * .4), s.r, .4, 0, 'k' if i % 2 else 'n', None)
        s.print_(x, y, px, 30); s.print_(x, y, {(0, 0): 'W', (1, 0): 's', (-1, 0): 's', (0, 1): 'o'}, 7, 4)
    def spray(s, kind, x, y, up, n, power, way):
        for i in range(n if kind == 'ember' else 0): v = s.rnd(-1, 1) * power * .6; s.add(x, y, max(1, up), v, 0, s.rnd(.4, 1.6), .22, 12, lambda p: {(0, 0): 'W', (-fl(p.vx * 1.5), fl(p.vu)): 's'})
    def sign(s, f, n):                          # stack, charge: sparks crawl over him, more with each, his edge lit
        D = {}; r = random.Random(n // 2 * 7 + 1)
        for i in range(s.L): a = r.uniform(0, 6); p = (math.cos(a) * 8, -f.high * .5 + math.sin(a) * 6); bolt(D, p, (p[0] + r.uniform(-7, 7), p[1] + r.uniform(-6, 5)), r, .5, 0, 'W', 's')
        return D if n % 5 < 3 else {}
