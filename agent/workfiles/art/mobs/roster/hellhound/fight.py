import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(208, 112); c.prop('bush', 190, 30); X, Y, A, B = 70, 66, 54, 32
me = c.hero(X, Y + 2, 'right'); foe = c.mob(F, X + A - 6, Y + 14, 'left'); foe.per = 4; foe.w = 12
def mob():
    yield from foe.stand(12); yield from foe.pose_for('wind', 10, shake=4)
    a, far, last = 28, 99, None
    while a < 372:
        x, y = foe.x, foe.y; b = math.radians(a); v = 3.9 if a < 300 else 2.7; a += math.degrees(v / math.hypot(A * math.sin(b), B * math.cos(b)))
        b = math.radians(a); foe.x, foe.y = X + A * math.cos(b), Y + B * math.sin(b)
        foe.dir = ('right' if foe.x > x else 'left') if abs(foe.x - x) > abs(foe.y - y) * .8 else 'down' if foe.y > y else 'up'
        foe.steps += 1; foe.pose = foe.feet[foe.steps // 4 % 2]; far += math.hypot(foe.x - x, foe.y - y)
        if far >= 11: c.fire(x, y, 132 - c.t // 2); far = 0
        yield
    foe.dir = 'right'; foe.pose = 'walk1'; yield from until(lambda: me.act == 'idle' and me.x > 160); yield from foe.stand(6)
    yield from foe.pose_for('wind', 13, shake=5); yield from foe.leap('hit', 9, me.x - 6, me.y + 1, 13); c.dust(foe.x, foe.y, 7, 1)
    yield from foe.lunge('walk1', 40, 4)
def hero():
    yield from me.stand(13)
    for d, n in (('down', 9), ('left', 7)): me.dir = d; yield from me.stand(n)
    yield from me.walk(X - 37, Y + 2, 1.6); me.hurt(type('fire', (), {'x': me.x - 9, 'y': me.y}), 13); me.act = 'idle'
    yield from me.stand(7); me.dir = 'right'; yield from me.stand(2); yield from me.run(X + 30, Y + 2, 3.2); yield from me.roll('right', 44); yield from me.run(172, Y + 6); me.dir = 'left'
    yield from until(lambda: foe.pose == 'wind' and foe.x > 90); yield from me.stand(12); yield from me.roll('down', 26); me.dir = 'up'
    yield from until(lambda: foe.pose == 'walk1'); yield from me.stand(2); yield from me.swing(foe, last=True); yield from me.stand(40)
c.run(hero(), mob(), n=176); c.save(__file__); sheet(__file__, F)
