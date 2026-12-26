# post_moves.py: the gallows without rope and dead, by their own level, for game.py: one stiff thing by two angles, its foot at (0, 0): p<yaw>: where the arm points, 36 ways of 10 degrees (0 right, 9 toward us), a
# picture for each step of 4 degrees it stands upright; the steps count from its rest (gallows.py LV ang), so that standing it is the pick. only what gallows_moves.py needs; num: from <step> on the first picture of
# a way: the step it is of. where it stands and what is cut off by the turf: hanged.py. its own ropes, the stumps on beam 3 too, are the pen's
from game import *
import gallows as G, pickle, functools
NAMES = tuple(f'p{i}' for i in range(36)); ONLY = {n: ('right',) for n in NAMES}; STEP = 10, 4
def steps(L, yaw, ang): return round(yaw / STEP[0]) % 36, round((ang - G.LV[L]['ang']) / STEP[1])
class _Still:                                        # what Gallows.draw asks for
    n = 0; N = {'r0': (0, 0, 0)}
@functools.lru_cache(maxsize=None)
def picture(L, i, k):
    g = G.Gallows.__new__(G.Gallows); me = type('M', (), dict(x=0, y=0, f=1, side_='right', lift=0))(); got = []
    g.me, g.L, g.yaw, g.ang, g.stood, g.shows, g.z, g.flat, g.who = me, L, i * STEP[0], G.LV[L]['ang'] + k * STEP[1], [0, 0, 0], True, 0, 999, _Still(); g.tick = g.hang = lambda *a: None
    sc = type('S', (), dict(put=lambda s, c, *a, **q: got.append(c.px), flat=lambda s, *a: None))(); keep = G.cord; G.cord = lambda *a, **q: None
    try: g.draw(sc, 0)
    finally: G.cord = keep
    return got[0]
@functools.lru_cache(maxsize=None)
def used(L):                                         # from the exported numbers of his moves: gallows first, then this
    out = {}
    for n, f, fr in pickle.load(open(f'{GAME}/gallows_1.pkl', 'rb')):
        for *_, num in fr:
            for l in num[1:]:
                q = l.split()
                if int(q[1]) == L:
                    i, k = steps(L, float(q[3]), float(q[2])); out.setdefault(i, set()).update((k, k - 1) if float(q[9]) else (k,))
    return {i: (min(k), max(k)) for i, k in out.items()}
def moves(name, f, level):
    u = used(level).get(int(name[1:]))
    if not u: return []
    fr = [Frame({'': picture(level, int(name[1:]), k)}) for k in range(u[0], u[1] + 1)]; fr[0].num = (f'from {u[0]}',); return fr
