# parts3_L11.py: what L11, L12, L15 share: the player's man in other clothes on every side, crowns round the head, leaves of cloth that roll up, eased events
from parts_e import *
def ease(a): a = max(0., min(1., a)); return a * a * (3 - 2 * a)
def event(t, a, top, end, b):                         # 0 before a, 1 from top to end, 0 again at b: a thing that begins, is there, and ends
    t %= N; return ease((t - a) / max(.01, top - a)) if t < top else 1. if t <= end else ease((b - t) / max(.01, b - end)) if t < b else 0.
def snap(t, a, b, n=.35):                             # 1 at a, falls to 0 at b with one small swing past it
    t = (t - a) % N; q = t / (b - a); return (1 - ease(q)) - n * math.sin(pi * q) * (q > .5) if 0 <= q < 1 else 0.
def boots(fr, leg, top, a, b, y0=-3):                 # two legs that step, leg: letters of three px, top: the cuff, a b: the boot; to the right in profile
    q = steps(fr)
    if fr.dir in ('down', 'up'):
        def one(x, dy, m): c = [leg, top, a, b]; g = [c[0], c[1], c[2], c[2], c[3]] if dy > 0 else [c[0], c[1], c[2], c[3]] if dy == 0 else [c[1], c[2], c[3]]; return rows(x, y0, ' '.join(g))
        return stack(one(-4, q['l'], 0), one(1, q['r'], 1))
    def one(p, near):
        dx, dy = p; o = {}; g = [leg, leg, top, a, a, a]
        for y in range(-5, 1):
            x = round(-1 + dx * (y + 5) / 5); o |= {(x + j, y + dy): g[y + 5][j] for j in range(3)}
            if y == 0: o[x + 3, y + dy] = b[1]
        return o if near else {p: {'W': 'y', 's': 'u', 'o': 'u', 'u': 'w', 'b': 'n', 'y': 'b', 'r': 'w', 'n': 'k', 'w': 'w'}.get(c, c) for p, c in o.items()}
    return stack(one(q['far'], 0), one(q['near'], 1))
def sleeve(fr, a='b', b='n', cuff='s', w=2.8):       # the near arm in profile, to the right, over the middle of the trunk; the hand goes against the near foot
    x = {0: -2, 1: -1, 2: 1, 3: 3, 4: 2, 5: -1}[fr.i] if fr.act == 'walk' else 0
    return ribbon(curve((-.5, -9), (-1 + x * .3, -7), (-.5 + x * .9, -4)), lambda s: w - .7 * s, lambda s, v: 'ou'[v < .4] if s > .85 else cuff if s > .7 else a if v > .35 else b, 30)
def crown(fr, g, side=None, tilt=.12, dy=0, y=-16, lag=1, t=0, dip=1, wide=4):   # a crown by its lowest row; side: another drawing for the profile (to the right)
    d = fr.dir; pr = d in ('left', 'right'); g = (side or g) if pr else g; r = g.split(); px = rows(-(len(r[0]) + 1) // 2, y + 1 - len(r) - 1, g)
    px = bend(px, -tilt if pr else 0, dip, wide)
    if d == 'left': px = mirror(px)
    b = at('walk', d, t - lag).bob if fr.act == 'walk' else 0; return move(px, 0, b + dy)
def path(x0, y0, a0, long, bend_, turn, s0, n=60, wob=lambda s: 0.):   # a line from a root: its way a0 (degrees, 0 right, 90 up), bent by bend_, from s0 on rolled up by turn more
    x, y, o = x0, y0, []
    for i in range(n + 1):
        s = i / n; o.append((x, y)); q = max(0., (s - s0) / (1 - s0)); a = math.radians(a0 + bend_ * s + turn * q ** 1.3 + wob(s)); x += cos(a) * long / n; y -= sin(a) * long / n
    def f(s): i = max(0, min(n, s * n)); j = min(n - 1, int(i)); return o[j][0] + (o[j + 1][0] - o[j][0]) * (i - j), o[j][1] + (o[j + 1][1] - o[j][1]) * (i - j)
    return f
def spanned(A, B, tone, n=120, m=60):                  # cloth between its two long edges A(s) and B(s), s 0..1 along, v 0..1 across; tone(s, v) its letter, '.' none; a px takes the sample nearest to it
    o = {}
    for i in range(n + 1):
        s = i / n; ax, ay = A(s); bx, by = B(s)
        for j in range(m + 1):
            v = j / m; x, y = ax + (bx - ax) * v, ay + (by - ay) * v; c = (round(x), round(y)); e = (x - c[0]) ** 2 + (y - c[1]) ** 2
            if c not in o or e < o[c][0]: o[c] = (e, s, v)
    r = {c: tone(s, v) for c, (_, s, v) in o.items()}; return {c: l for c, l in r.items() if l != '.'}
