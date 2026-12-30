# set_DK_g3.py: set_DK_g2 with the player's own eyes in their own places at every level (the user 2026-12-30: "the eyes are weird and offset")
from parts_g import *
from eyes3 import eyes
import set_DK_g2 as old
NAME = 'the eclipse'; LINE, LEVELS, FLOATS = old.LINE, old.LEVELS, True
def dress(fr, lv, t):
    q = old.dress(fr, lv, t); x0, x1, top, chin = fr.head; dy = breath(fr, t) if lv > 1 else 0
    if fr.dir == 'up': return q
    face = {(x, y) for x in range(x0, x1 + 1) for y in range(chin - 3 + dy, chin + dy + 1)}
    for px in (q.body, q.front, q.glow):              # the old eyes out: bright px inside the face; the lit edge of the head stays
        for p in face & set(px):
            front = (p[0] > 1 if fr.dir == 'right' else p[0] < -2) and fr.dir != 'down'   # the side he looks to has no lit edge
            if px[p] in 'WsoyrwbS' and (px is q.glow or front or not edge(q, p)):
                if px is q.glow: del px[p]
                else: px[p] = 'k'
    if lv == 1 or t not in (16, 17): q.glow.update(eyes(fr, 'W', 'o' if lv > 1 else 'r', None, dy))
    else: q.glow.update(eyes(fr, 'w', 'k', None, dy))
    return q
def edge(q, p):                                       # within a px of the grass: that is the rim
    f = {**q.behind, **q.body, **q.front}; return any((p[0] + a, p[1]) not in f for a in (-1, 1, -2, 2))
