import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 8)
c = Clip(208, 112); c.prop('bush', 26, 100); c.prop('rock', 186, 30)
CRAB = {f'walk{i + 1}': stage.mob('crab', i, True) for i in range(2)}; CRAB |= {'walk1_r': CRAB['walk1'].flip(), 'walk2_r': CRAB['walk2'].flip(), 'dead': None}
me = c.hero(84, 66, 'right'); crab = c.mob(CRAB, 116, 67, 'left'); crab.per = 3; crab.high = 6
birds = [c.mob(F, 0, 0) for _ in range(3)]; ring = {'r': 1.0, 'a': 0.0}
for i, b in enumerate(birds): b.hidden, b.up, b.high, b.i = True, True, 10, i
def weak(): return c.hearts < c.full / 2
def shades(sc, t):                  # high up they are only shadows: wide round everybody, close round the one who is low
    ring['r'] += ((.42 if weak() else 1) - ring['r']) * .09; ring['a'] += .045 if not weak() else .1
    for b in birds:
        if b.dead or not b.up: continue
        if b.hidden: a = ring['a'] + b.i * math.tau / 3; b.x, b.y = me.x + 14 * ring['r'] + math.cos(a) * 82 * ring['r'], me.y - 4 + math.sin(a) * 40 * ring['r']
        s = F['fx_shadow']; sc.flat(s.flip() if b.dir == 'left' else s, b.x, b.y)
c.each.append(shades)
def bite():
    yield from crab.pose_for('walk2', 7, shake=5); x = crab.x
    yield from crab.lunge('walk1', 3, -12); me.hurt(crab, 5); yield from crab.lunge('walk2', 5, x - crab.x + 2)
def small():
    yield from crab.stand(14); yield from bite(); yield from crab.stand(5); yield from bite()
    yield from until(lambda: crab.stun); yield from crab.stand(3); yield from crab.walk(236, 70, 3.2); crab.hidden = True
def bird(b, start):                 # over him, let go, down where he stood
    yield from until(start); b.up = True; x0, y0 = b.x, b.y; b.hidden = False; b.pose = 'soar'; b.shadow = False; b.solid = False
    for i in range(10): t = out((i + 1) / 10); b.x, b.y, b.lift = x0 + (me.x - x0) * t, y0 + (me.y - y0) * t, 116 - 60 * t; b.pose = 'soar'; yield
    b.set = True; b.pose = 'stoop'
    for i in range(9): b.lift = 56 * (1 - ((i + 1) / 9) ** 2); yield
    b.up = False; b.shadow = b.solid = True; b.face(me); b.dir = b.dir if b.dir in ('left', 'right') else 'right'; b.pose = 'hit'; c.dust(b.x, b.y, 7)
    if math.hypot(me.x - b.x, me.y - b.y) < 13: me.hurt(b)
    b.down = True
    for i in range(20):
        if b.dead: return
        yield
    if not b.dead: b.pose = 'walk1'
def hero():
    yield from until(lambda: weak()); yield from me.stand(5); yield from me.walk(crab.x - 21, 66); yield from me.swing(crab)
    for b, x, y, d in zip(birds, (26, 0, 27), (0, 25, 0), ('left', 'up', 'left')):
        yield from me.stand(2); yield from until(lambda: getattr(b, 'set', False)); yield from me.walk(me.x + x, me.y + y, 3, act='run'); me.dir = d; yield from me.stand(1)
        yield from until(lambda: getattr(b, 'down', False)); yield from me.stand(2); yield from me.swing(b, reach=30, last=True)
    yield from me.stand(22)
gone = lambda i: birds[i].dead
c.run(hero(), small(), bird(birds[0], lambda: crab.x > 170), bird(birds[1], lambda: gone(0)), bird(birds[2], lambda: gone(1)), n=178); c.save(__file__); sheet(__file__, F)
