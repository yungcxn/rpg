# parts3_DK_1b.py: more helpers for DK_1, DK_2, DK_26, DK_9: a smaller man out of a bigger one, a second cloth over the first
from parts3_DK_1 import *
def less(px, cols=(), lines=()):                      # whole columns and rows taken out and the rest pushed together: the same drawing, a little smaller
    return {(x - sum(c < x for c in cols), y - sum(r < y for r in lines)): c for (x, y), c in px.items() if x not in cols and y not in lines}
def footed(px, x, y):                                 # set so that its middle stands at x and its lowest row at y
    a, b = min(p[0] for p in px), max(p[0] for p in px); return move(px, x - (a + b + 1) // 2, y - max(p[1] for p in px))
def shade(px, m, keep=lambda x, y: True): return {p: m.get(c, c) if keep(*p) else c for p, c in px.items()}
