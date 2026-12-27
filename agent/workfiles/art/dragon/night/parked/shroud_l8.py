"""shroud_l8: Stars in the Red. l1's cloak, black outside and red inside, with the stars of the Night Lining (l3) in its cloth: they stand still on the screen while the cloak moves over them, and every one blinks in a time of its own; one crosses the lining, leaves it over the hem and falls into the grass
1 a few small ones, 2 more and the first that flare, 3 the whole field and the shooting star"""
from night import *
import shroud_l3 as l3
COATS = ('black', 'violet', 'white', 'pink', 'red')
def field(side):
    """x, y on the screen from his feet, big or small: one star a cell of 8 px, never two close to each other nor in rows"""
    if side in FIELD: return FIELD[side]
    o = []; x0, x1 = (-52, 10) if side else (-50, 50)
    for j, y in enumerate(range(-68, -2, 8)):
        for i, x in enumerate(range(x0, x1, 8)):
            a, b, c = (noise(i * 7 + j * 31 + n * 101, 40 + j + 9 * side) for n in (1, 2, 3))
            p = round(x + 1 + a * 6), round(y + 1 + b * 6)
            if c < .86 and all(abs(p[0] - u) + abs(p[1] - v) > 6 for u, v, _ in o): o.append((*p, int(c < .4)))
    FIELD[side] = o; return o
FIELD = {}
def blink(q, i, big):
    """-1 out, 0 a point, 1 a cross, 2 a flare: a time of its own that goes into the loop"""
    long = (32, 48, 24, 48, 32)[i % 5]; a = (q.t + i * 19) % long
    if a < 2 or 7 <= a < 10: return 1
    if a < 7: return 2 if big and q.lv > 1 else 1
    return (1 if big and q.lv > 2 else 0) if a < long * .7 else -1
def stars(q):
    """the px of the field on this frame, the shooting star too"""
    key = q.side, q.lv, q.t, q.w
    if key in SKY: return SKY[key]
    o = {}
    for i, (x, y, big) in enumerate(field(q.side)):
        if q.lv < 3 and i % (2, 3)[q.lv - 1] == 1: continue
        if y < -21: x, y = round(x * l3.SCALE[q.lv]), round(y * l3.SCALE[q.lv])
        n = blink(q, i, big)
        if n >= 0: o.update(l3.dot(x, y, n))
    if q.lv > 2 and 48 <= q.t < l3.LEAVES + 6:
        for i in range(18):
            x, y = l3.shot(q, q.t - i * .3); c = 'WWWWyyyyyybbbbbbbb'[i]; o[round(x), round(y)] = c
            if i < 8: o[round(x), round(y) + 1] = c
    SKY.clear(); SKY[key] = o; return o
SKY = {}
def sewn(p, q, c):
    """c, or the star that stands there; none on the hem, and on pale cloth they are navy"""
    s = stars(q).get((p.sx, p.sy)) if p.d >= 1 else None
    if s is None or c == 'k': return c
    if q.coat in l3.PALE and c in 'ABCD': return 'n' if s == 'W' else 'b'
    return s
def cloth(p, q): return sewn(p, q, p.c)
def after(px, q, P): q.mass = set(px)
def over(put, q): l3.over(put, q)
