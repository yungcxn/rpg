import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 4)
c = Clip(176, 96); c.prop('bush', 164, 90)
me = c.hero(36, 62, 'right'); foe = c.mob(F, 134, 56); foe.lift = 5; foe.high = 24; foe.per = 7
def thing(name, x, y): a = c.mob({'walk1': prop(name)}, x, y, 'right'); a.high = 8; a.w = 8; return a
pot, rock = thing('pot', 92, 88), thing('rock', 86, 40)
def hover():
    while not foe.dead: foe.lift = 5 + round(1.5 * math.sin(c.t * .2)); yield
def lifts(a, up, hang):
    foe.pose = 'hit'; a.tint = {'k': 'p'}
    for i in range(12): a.lift = up * out((i + 1) / 12); a.shake = i < 5; yield
    for i in range(hang):
        if foe.dead: return
        a.lift = up + math.sin(i * .6); yield
def fall(a):
    a.tint = None; v = 0
    while a.lift > 0: v += 1.1; a.lift = max(0, a.lift - v); yield
    c.dust(a.x, a.y, 9)
def throw(a, x, y):
    x0, y0, up = a.x, a.y, a.lift; n = 11; a.tint = None
    for i in range(n): t = ((i + 1) / n) ** 1.4; a.x, a.y, a.lift = x0 + (x - x0) * t, y0 + (y - y0) * t, up * (1 - t * t); yield
    a.hidden = True; c.dust(x, y, 11); c.floor(F['fx_shards'], x, y)
def mind():
    for i in range(16): foe.pose = 'walk1' if i < 8 else 'walk2'; yield
    yield from lifts(pot, 24, 8); yield from throw(pot, 38, 63)
    for i in range(24): foe.pose = foe.feet[i // 8 % 2]; yield
    yield from lifts(rock, 20, 60); yield from fall(rock)
def hero():
    yield from until(lambda: pot.lift > 23); yield from me.stand(9); yield from me.roll('down', 26); me.dir = 'right'
    yield from until(lambda: rock.lift > 8); yield from me.run(110, 62, 2.6); yield from me.swing(foe, last=True); yield from me.stand(34)
c.run(hover(), mind(), hero(), n=130); c.save(__file__); sheet(__file__, F)
