# sample.py: how a set is written, not a set to pick: a scarf end that hangs in the wind and grows by level
from him import *
def dress(h, fr, level):
    n = 3 + level; C = h.mem.setdefault('tail', Chain(n, 2.0, .22, (-.1, 0))); nx, ny = fr.neck; b = fr.back or -1
    C.tick(h.x + nx + b * 4, h.y + ny + 1 - h.lift, h.t, (-h.vx * .12, -h.vy * .1), h.y - 1)
    tail = C.px(h.x, h.y - h.lift, lambda k: 3 - 1.5 * k, lambda k, a: 'w' if a > .5 else 'r')
    return Look(dict(fr.px), ink(tail)) if fr.dir != 'up' else Look(dict(fr.px), front=ink(tail))
def live(c, h, level): pass
def step(c, h, level, run): pass
def rolled(c, h, level): pass
def struck(c, h, level, move): pass
def landed(c, h, level, move, foe): pass
def rise(c, h, level):
    c.burst('ember', h.x, h.y, 10, 12, 2); h.set_level(level); yield from h.stand(6)
PASSIVES = {}
