# kitdemo.py: The Mane's moves on the stage, no element: gait, stop, chains, kicks, leap, roll, slip, a gust, his hair on end; the ball's hands
from blaze import *
def moves(level):
    c = Air(seed=3); me = Lad(c, 40, GY, level)
    def go():
        yield from me.stand(12); yield from me.go(30); yield from me.stand(6); yield from me.go(34, 2.2, run=True); yield from me.settle(5); yield from me.stand(12)
        for a, b, t in (('wind', 'jab', 'f'), ('wind', 'cross', 'n'), ('low', 'elbow', 'n'), ('crouch', 'upper', 'n')): yield from me.play(Key(P[a], 4), Key(P[b], 2, 4, 'snap', smear=t), Key(P[b], 5))
        yield from me.settle(8); yield from me.stand(10)
        for a, b, t in (('low', 'front', 'N'), ('knee', 'high', 'N'), ('wind', 'back', 'F'), ('stamp', 'axe', 'N')): yield from me.play(Key(P[a], 4), Key(P[b], 2, 3, 'snap', smear=t), Key(P[b], 6))
        yield from me.play(Key(P['stamp'], 3)); yield from me.settle(6); yield from me.stand(8); yield from me.play(Key(P['crouch'], 5), Key(P['leap'], 7, 10, lift=26), Key(P['ball'].but(roll=180), 4, 6, 'line', lift=30), Key(P['ball'].but(roll=360), 4, 6, 'line', lift=22), Key(P['fly'].but(roll=360), 6, 10, 'into', smear='N', lift=0))
        yield from me.play(Key(P['crouch'], 5)); yield from me.settle(6); yield from me.stand(8); yield from me.slip(-60); yield from me.settle(5); yield from me.stand(8); me.gust = (-1.6, .5); yield from me.stand(22)
        for i in range(24): me.flare = min(1, i / 12); yield from me.stand(1)
        me.flare = 0; yield from me.stand(8); yield from me.play(Key(P['hip'], 6)); yield from me.keep(16); yield from me.play(Key(P['palms'], 2, 5, 'snap')); yield from me.keep(14); yield from me.settle(8); yield from me.stand(16)
    return c.film(go(), n=460)
SCENES = {f'moves_{l}': functools.partial(moves, l) for l in (1, 2, 3)}
SHAPES = dict(look_1=(functools.partial(moves, 1), 10), look_3=(functools.partial(moves, 3), 10), cross=(functools.partial(moves, 3), 113), push=(functools.partial(moves, 3), 366))
