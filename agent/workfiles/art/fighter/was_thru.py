# was_thru.py: set b's shared pieces beside was_foe.py. sent() struck, two frames of give, off it goes | Cut what stays torn open in the big one |
# lying() his outline laid on the grass
from was_foe import *
def sent(c, f, way, kind, n=2, down=False, stop=2, **k): yield from give(c, f, way, down, n=n, stop=stop); yield from free(c, f, way, kind=kind, **k)
class Cut:                                           # what he answered stays torn open in the big one: a dark slit in its shell; wider, longer the second time; lit from within the last time
    def __init__(s, c, b, slant=.25): s.c, s.b, s.k, s.t, s.want, s.a, s.lit = c, b, 0, 0, 0, slant, 0; b.over.append(s.px)
    def open(s, k): s.want = k; s.t = s.c.t
    def px(s, g):
        s.k += (s.want - s.k) * .45; k = s.k
        if k < .05: return {}
        L = 5.5 + 1.2 * k; out = {}; q = K_(s.b); hot = s.c.t - s.t < 3
        for i in range(-round(L), round(L) + 1):
            e = i / L; m = -12 + i * .8; mx = i * s.a * s.b.f + 1.6 * soft(i * .8 + 20, 5, 3); W = 1.25 * k * max(0, 1 - e * e) ** .5 + .5 * soft(i * 1.7, 9, 6)
            for j in range(-6, 7):
                if abs(j) <= W: out[round(mx + j), round(m)] = 'w' if abs(j) < W - 1.4 and k > 1.5 and (i + j) % 3 == 0 else 'k'
            out[round(mx - s.b.f * (W + 1)), round(m)] = 'W' if hot or i % 4 else 's'      # the lip that was bent up
        return {p: v for p, v in out.items() if p in q}
def K_(b):
    o, b.over = b.over, []
    try: return b.cell().px
    finally: b.over = o
def lying(level, pose, ink_='k'):                    # his outline, laid down on the grass: cap, arms, both legs
    m = Quick(level, S[pose], Bare(level)); return {(round(x * 1.02), round(-y * .62)): ink_ for x, y in m.px if y < 2}
