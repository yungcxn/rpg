# parts3_L1.py: what the sets L1, L2, L3 share: the man under the cape (front and side), brush strokes in lanes, drawn clusters that fall and lie, cloth between curves
from parts_e import *
def ease(x): x = min(1, max(0, x)); return x * x * (3 - 2 * x)
def quick(x): return 1 - (1 - min(1, max(0, x))) ** 3
def pulse(t, a, b, c, d, n=N):                         # 0 until a, up to 1 at b, held to c, down at d, once in n steps
    t = t % n; return ease((t - a) / max(1, b - a)) if t < b else 1 if t <= c else 1 - ease((t - c) / max(1, d - c)) if t < d else 0
def boots(fr, d, light='u', dark='w', top='n'):
    q = steps(fr)
    if d in ('down', 'up'):
        leg = lambda x, dy: rows(x, -3, f'{top}{top}k {light}{light}{dark} {light}{light}{dark} {light}{dark}{dark}' + (f' {light}{dark}{dark}' if dy > 0 else ''))
        return stack(leg(-4, q['l']), leg(1, q['r']))
    def leg(p, near):
        dx, dy = p; o = {}
        for y in range(-3, 1): x = round(-1.5 + dx * (y + 3) / 3); o |= {(x + j, y + dy): (top + light * 3)[y + 3] if j < 2 else dark for j in range(3 + (y == 0))}
        return o if near else {p: {light: dark, top: 'k', dark: 'k'}.get(c, c) for p, c in o.items()}
    return stack(leg(q['far'], 0), leg(q['near'], 1))
def front(fr, trunk, arm, arm2, y0=-10, ax=(-7, 4)):   # trunk and the two arms as grids of letters, the arms swing by a px
    i = fr.i if fr.act == 'walk' else 0; l = (0, 0, 0, -1, -1, 0)[i]; r = (-1, -1, 0, 0, 0, 0)[i]; l, r = (fr.i, fr.i) if fr.act == 'idle' else (l, r); w = len(trunk.split()[0])
    return stack(rows(ax[0], -9 + l, arm), rows(ax[1], -9 + r, arm2), rows(-(w // 2) - w % 2, y0, trunk))
def side(fr, trunk, sleeve='Wy', hand='o', cuff='', w=1.8, x0=-3):   # trunk seen from the right, the near arm swings over its middle
    x = -{0: 2, 1: 1, 2: -1, 3: -3, 4: -2, 5: 1}[fr.i] if fr.act == 'walk' else 0; p = curve((-1, -9), (-1.4 + x * .3, -7), (-1 + x * .8, -4))
    return stack(rows(x0, -10, trunk), ribbon(p, lambda s: w - .3 * s, lambda s, v: hand if s > .84 else cuff if cuff and s > .7 else sleeve[0] if v > .5 else sleeve[1], 30))
def brush(p, w, lanes, ends, s0=0., s1=1., n=220, dry=()):   # one stroke of paint: lanes across it (letters), each lane stops at its own ends[i]; dry: lanes that break off and on near the end
    o = {}; k = len(lanes)
    for i in range(n + 1):
        s = i / n; x, y = p(s); x1, y1 = p(min(1, s + .02)); x0, y0 = p(max(0, s - .02)); dx, dy = x1 - x0, y1 - y0; h = math.hypot(dx, dy) or 1; q = w(s); m = max(2, int(q * 3))
        for j in range(m + 1):
            v = j / m; a, b = x - dy / h * q * (v - .5), y + dx / h * q * (v - .5); c = (round(a), round(b)); e = (a - c[0]) ** 2 + (b - c[1]) ** 2
            if c not in o or s - o[c][1] > .12 or e < o[c][0]: o[c] = (e, s, v)
    r = {}
    for c, (_, s, v) in o.items():
        i = min(k - 1, int(v * k)); z = s1 * ends[i % len(ends)]
        if s0 <= s <= z and not (i in dry and z - .3 < s < z - .12): r[c] = lanes[i] if isinstance(lanes[i], str) else lanes[i](s)
    return r
def spanned(A, B, tone, n=120, m=60):                  # cloth between its two long edges A(s) and B(s), s 0..1 along, v 0..1 across; tone(s, v) its letter, '.' none; a px takes the sample nearest to it
    o = {}
    for i in range(n + 1):
        s = i / n; ax, ay = A(s); bx, by = B(s)
        for j in range(m + 1):
            v = j / m; x, y = ax + (bx - ax) * v, ay + (by - ay) * v; c = (round(x), round(y)); e = (x - c[0]) ** 2 + (y - c[1]) ** 2
            if c not in o or e < o[c][0]: o[c] = (e, s, v)
    r = {c: tone(s, v) for c, (_, s, v) in o.items()}; return {c: l for c, l in r.items() if l != '.'}
def whole(px, least=4):                                # crumbs fall away
    todo = set(px); o = {}
    while todo:
        st = [todo.pop()]; g = list(st)
        while st:
            x, y = st.pop()
            for q in ((x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
                if q in todo: todo.remove(q); st.append(q); g.append(q)
        if len(g) >= least: o |= {q: px[q] for q in g}
    return o
def keep(px): return {(x, y): c for (x, y), c in px.items() if -33 < x < 32 and -45 < y < 20}
def crown(fr, g, x0, low=-17, dip=1, wide=4):          # a crown grid, its lowest row at low, bent round the brow
    return bend(rows(x0, low - len(g.split()) + 1, g), 0, dip, wide)
def lag(fr, t): return at('walk', fr.dir, t - 1).bob if fr.act == 'walk' else 0
def turned(ls): return [mirror(q) for q in ls]
def measure(s):                                        # share of outline between levels with what floats in glow, and lit px: python3 parts3_L1.py <set>
    m = load(s)
    for act in ('idle', 'walk'):
        for d in ('down', 'right', 'up'):
            P = [{**flat(q), **q.glow} for q in (look(m, act, d, l, 3) for l in (1, 2, 3))]; o = lambda a, b: len(set(a) & set(b)) / len(set(a) | set(b))
            step = [max(len(set(flat(look(m, act, d, l, t))) ^ set(flat(look(m, act, d, l, t + 1)))) for t in range(23)) for l in (1, 2, 3)]
            print(s, act, d, 'outline %.2f %.2f' % (o(P[0], P[1]), o(P[1], P[2])), 'lit', ['%.0f' % (100 * sum(c in 'Wse' for c in p.values()) / len(p)) for p in P], 'black', ['%.0f' % (100 * sum(c == 'k' for c in p.values()) / len(p)) for p in P], 'most outline a step', step)
if __name__ == '__main__': measure(sys.argv[1])
