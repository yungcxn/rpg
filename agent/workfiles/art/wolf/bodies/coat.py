# coat.py: colours by height and level (brown above, dusk rises from the haunches), the drawn head laid on
import numpy as np
import face
RAMP = dict(brown='kwu', dusk='npb', dark='kww', navy='knb', ink='knn', plum='kwp', violet='knp', ash='nby')
DUSK = dict(a='navy', b='plum', c='violet', d='ink', e='dusk')
LINE = {1: 13.0, 2: 15.3, 3: 21.0}
HI = dict(ash=.82, navy=.64, dusk=.8, violet=.5, dark=.4, brown=.42, ink=.5, plum=.5)
def fur(x, y): return .10 if (x + 2 * y) % 5 < 2 else -.07
def tone(r, v, lo=.08): return RAMP[r][0 if v < dict(ink=.22, dusk=.3, ash=.36).get(r, lo) else 1 if v < HI.get(r, .5) else 2]
def colour(s, l, i, f, h):
    dk = DUSK[s] if l > 1 else 'dark'
    def c(m, v, p, x, y):
        side, fwd, z = p
        if m == 'claw': return 'W'
        if m == 'nose': return 'k'
        if m == 'paw': return 'n' if v > .15 else 'k'
        if m in ('head', 'ear', 'muzzle', 'jaw', 'brow', 'cheek'): return tone('brown', v)
        u = side if f == 'down' else fwd; zig = abs((u * .5) % 2 - 1) * (1.0 if m in ('arm', 'fore') else 3.4)
        z -= (.5 - .5 * np.cos(i / 4 * np.pi)) * .9 * min(1, z / 18); z = z + zig - (.5 if m in ('arm', 'fore') else 1.5) + (2 if m == 'fore' else 0) + fwd * .45
        if m in ('tail', 'tailtip'): z -= 6
        if s == 'e' and l == 3 and m in ('arm', 'fore') and side > 3: z -= 6
        if s == 'a' and f == 'down' and m in ('mane', 'body') and z > 20.5: return 'w' if v > .3 else 'k'   # the hump lies in the dark behind his ears
        if m == 'mane' and l == 1: return tone('dark', v)
        return tone(dk if z < LINE[l] + (1.6 if s == 'b' and l > 1 else 0) else 'brown', v + fur(x, y))
    return c
def finish(g, s, l, i, f, h):
    rows, ax, ay = face.grid(s, f, i); r = RAMP[DUSK[s]]; D = {1: 'uwuw' if s == 'a' else 'wwuw', 2: r[1] * 2 + 'uw', 3: r[2] + r[1] + r[2] + r[1]}[l]
    a, b, z = h.c; x0 = int(round(32 + (a if f == 'down' else b))) - ax; y0 = int(round(46 - z + (b * .25 if f == 'down' else -a * .25))) - ay
    g = [list(q) for q in g]
    if f == 'down' and s != 'a' or s == 'e' and f == 'right':   # bits of back that peek between the ears
        for y in range(0, y0 + 5):
            for x in range(x0 + 1, x0 + 14):
                if y >= 0: g[y][x] = '.'
    put = set()
    for y, q in enumerate(rows):
        for x, c in enumerate(q):
            if c != '.' and 0 <= y0 + y < 48 and 0 <= x0 + x < 64: put.add((y0 + y, x0 + x)); g[y0 + y][x0 + x] = dict(zip('EDPQK', D + 'k')).get(c, c)
    return [''.join(q) for q in ink(lone(ink(ink(g)), put))]
def ink(g):   # one ink line round the outside, no hole of one px
    o = [q[:] for q in g]
    for y in range(47):
        for x in range(1, 63):
            nb = [g[y + e][x + d] if y + e >= 0 else '.' for d, e in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if g[y][x] == '.' and (any(q not in '.k' for q in nb) or '.' not in nb): o[y][x] = 'k'
    return o
def lone(g, put):   # px the drawn head left alone take the colour round them
    o = [q[:] for q in g]
    for y in range(1, 46):
        for x in range(1, 63):
            if (y, x) in put or g[y][x] in '.kW': continue
            nb = [g[y + e][x + d] for d in (-1, 0, 1) for e in (-1, 0, 1) if d or e]
            if nb.count(g[y][x]) < 1: q = [v for v in nb if v not in '.W']; o[y][x] = max(set(q), key=q.count)
    return o
def claws(g, B, yaw, dep, l, f, s_=''):
    g = [list(q) for q in g]; c, s = np.cos(np.radians(yaw)), np.sin(np.radians(yaw))
    for (a, b, z), kind, side in B.stamps:
        if s_ == 'e' and f == 'right' and side > 0: continue   # his far hand is under the jaw
        vx, vy = a * c + b * s, b * c - a * s; t = face.CLAW[kind, f][l - 1]; w = len(t[0])
        x = int(np.floor(32 + vx)) - (w // 2 if f == 'down' else 1 if kind == 'hang' else 0); y = min(int(np.floor(46 - z + vy * .25)), 46 - len(t))
        for j, q in enumerate(t):
            q = q[::-1] if f == 'down' and side > 0 else q
            for k, v in enumerate(q):
                if v != '.' and dep[y + j, x + k] < vy + 2.5: g[y + j][x + k] = v
    return [''.join(q) for q in g]
