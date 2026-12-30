# parts2_q.py: what DK_q, DK_r, DK_t share: the player's own body in other tones, a cape hung over it that is late on the step, prints, ink
from parts_a import *
import kingkit
TAU = 2 * math.pi
def tones(px, m): return {p: m.get(c, c) for p, c in px.items()}
def him_in(fr, maps):                                # the player's px, each part (hair, face, cape, tunic, legs) through its own map of letters
    return {p: maps.get(fr.part[p], {}).get(c, c) for p, c in fr.px.items()}
def split(px, fr): return {p: c for p, c in px.items() if p[1] > fr.head[3] or p not in fr.px}, {p: c for p, c in px.items() if p[1] <= fr.head[3]}
def cape(fr, t, L, R, pat, y1, amp, turns, lag=.5, top=-10, from_=-7, lean=0.):      # curves of (y, x); amp px at the hem, turns a loop of 24; the hem comes last
    px = drape(top + fr.bob, y1, L, R, pat); n = max(1, y1 - from_)
    return rowshift(px, lambda y: max(0, (y - from_) / n) ** 1.2 * (amp * math.sin(TAU * turns * t / N - (y - from_) * lag * .4) + lean))
def hemcut(px, at_):                                 # the cloth ends at at_(x): a hem that is not a ruler
    return {(x, y): c for (x, y), c in px.items() if y <= at_(x)}
def step(fr): return 0 if fr.act == 'idle' else 1
def trail(fr, t, shape, every=3, life=12, side=3, y0=1):   # prints(age, foot) that stay on the ground while he goes on
    if fr.act != 'walk': return {}
    vx, vy = SPEED[fr.dir]; o = {}
    for n in range(0, N, every):
        a = (t - n) % N
        if a >= life: continue
        foot = 1 if (n // every) % 2 else -1; x, y = (foot * side - (foot > 0), y0) if vy else (0, y0 + (foot > 0))
        for (p, q), c in shape(a, foot).items(): o[p + x - round(vx * a), q + y - round(vy * a)] = c
    return clip(o)
def flipped(q): return Look(mirror(q.body), mirror(q.behind), mirror(q.front), mirror(q.glow), mirror(q.ground))
def crowned(g, fr, y=-17): return move(rows(-7, y + 1 - len(g.split()), g), -1 if fr.dir == 'right' else 0, fr.bob)
def topof(px):                                       # the highest px of him in every column
    o = {}
    for x, y in px: o[x] = min(y, o.get(x, 99))
    return o
def gleam(px, t, start, speed, wide, up):            # a light that runs over the crown once in 24; up: every letter one tone lighter
    x0 = min(x for x, _ in px); y0 = min(y for _, y in px); at_ = (t - start) % N * speed - 2
    return {(x, y): up.get(c, c) if 0 <= x - x0 + (y - y0) * .5 - at_ < wide else c for (x, y), c in px.items()}
