import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 4); SEED = [F[f'fx_seed{i}'] for i in (1, 2, 3, 4)]
c = Clip(208, 112)
me = c.hero(34, 56, 'right'); foe = c.mob(F, 122, 58); foe.pose = 'shut'; foe.feet = ('shut',); foe.w = 0; foe.tick = lambda: setattr(foe, 'flash', foe.flash - 1)     # rooted: no blow moves it
V, GAPS = 1.35, (180, 138, 96)
at = lambda r, a: (foe.x + math.cos(math.radians(a)) * r, foe.y + math.sin(math.radians(a)) * r)
born = []
def bloom():
    yield from foe.stand(12)
    for a in GAPS:
        yield from foe.pose_for('wind', 14, shake=6); foe.pose = 'hit'; born.append(c.t)
        for k in range(16):
            b = a + 180 + (k - 7.5) * 18.6; q = math.radians(b)
            c.shot(SEED[k % 4:] + SEED[:k % 4], foe.x + math.cos(q) * 7, foe.y + 2 + math.sin(q) * 5, math.cos(q) * V, math.sin(q) * V, hit=[me], lift=8, n=90)
        for _ in range(14): yield
        yield from foe.stand(14)
def hero():
    yield from me.stand(30); yield from me.walk(*at(70, 180), 1.3)
    for i, r in ((0, 70), (1, 48), (2, 26)):
        yield from me.walk(*at(r, GAPS[i]), (1.3, 2, 1.6)[i]); me.face(foe); me.act = 'idle'
        yield from until(lambda: len(born) > i and (c.t - born[i]) * V > r + 5)
    me.dir = 'up'; yield from me.swing(foe); yield from me.stand(3); yield from me.swing(foe, last=True); yield from me.stand(10)
c.run(hero(), bloom(), n=172); c.save(__file__); sheet(__file__, F)
