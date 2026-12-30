# eyes3.py: the player's own eyes in other colours, always in his places (round 3: "the eyes are weird and offset"): white at x -3 and 2, the pupil inside at -2 and 1, row -12
from kingkit import *
@functools.lru_cache(maxsize=None)
def spots(d, act, i):                                 # [(white, pupil, below)] of this frame, out of the player's px; none from behind
    fr = _frame_(act, d, i); o = []
    for (x, y), c in fr.px.items():
        if c == 'W' and y <= fr.head[3] and fr.part[x, y] in ('hair', 'face', 'ink'):
            o.append(((x, y), next((x + a, y) for a in (1, -1) if fr.px.get((x + a, y)) == 'k'), (x, y + 1)))
    return tuple(o)
def _frame_(act, d, i):
    import kingkit; return kingkit._frame(act, d, i)
def eyes(fr, white='W', pupil='k', below=None, dy=0):   # px to lay over the head last; below: a softer letter under the white, as light on the cheek
    o = {}
    for w, p, b in spots(fr.dir, fr.act, fr.i):
        o[w[0], w[1] + dy] = white; o[p[0], p[1] + dy] = pupil
        if below: o[b[0], b[1] + dy] = below
    return o
if __name__ == '__main__':
    for d in DIRS: print(d, [spots(d, a, i) for a, i in (('idle', 0), ('walk', 0), ('walk', 2))])
