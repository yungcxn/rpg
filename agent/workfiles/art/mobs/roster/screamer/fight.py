import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 7); DOG = cells(os.path.join(HERE, 'hellhound', 'fight.py')); WAVE = [F[f'fx_wave{i}'] for i in (1, 2, 3)]
c = Clip(192, 104); c.prop('bush', 14, 34)
me = c.hero(34, 60, 'right'); foe = c.mob(F, 146, 57, 'left'); foe.feet = ('walk1',); foe.high = 14; foe.deadly = False
dog = c.mob(DOG, 134, 90, 'left'); dog.pose = 'dead'; dog.per = 4; dog.high = 8
def cry(sc, t):
    a = t - foe.t0
    for k in (0, 4, 8):
        b = a - k
        if 0 <= b < 11: i = min(2, b // 3); w = -1 if foe.dir == 'left' else 1; q = WAVE[i]; sc.put(q if w > 0 else q.flip(), foe.x + w * (6 + b * 3), foe.y, lift=15, shadow=False, z=3)
foe.t0 = -99; c.each.append(cry)
def alive(a, g):
    while not a.dead: next(g); yield
def mob():
    yield from foe.stand(6); yield from foe.walk(132, 58, .9); foe.dir = 'left'; yield from foe.pose_for('wind', 15, shake=5); foe.pose = 'hit'; foe.t0 = c.t
    for i in range(24):
        foe.shake = i < 18
        if i % 4 == 1 and i < 18: c.dust(foe.x - 16 - i * 3, foe.y + 3, 6)
        if i == 6: me.hurt(foe, 26)
        yield
    foe.shake = 0; yield from foe.stand(12); yield from until(lambda: dog.dead); yield from foe.stand(8); yield from foe.pose_for('wind', 60)
def hound():
    while not (foe.t0 > 0 and c.t >= foe.t0 + 8): dog.lift = c.t // 14 % 2; yield
    dog.lift = 0; yield from dog.pose_for('wind', 9, shake=6); yield from dog.stand(4)
    yield from dog.walk(me.x + 42, me.y + 2, 2.6); dog.face(me); yield from dog.pose_for('wind', 9); yield from dog.leap('hit', 9, me.x + 13, me.y, 9); yield from dog.stand(30)
def hero():
    yield from me.stand(4); yield from me.walk(84, 60, 1.6); yield from until(lambda: me.stun == 1); yield from me.stand(12); me.dir = 'right'
    yield from until(lambda: dog.pose == 'hit'); yield from me.stand(5); yield from me.swing(dog, last=True); yield from until(lambda: foe.pose == 'wind'); yield from me.stand(2)
    yield from me.run(foe.x - 17, 60, 3); yield from me.swing(foe, last=True); yield from me.stand(40)
c.run(hero(), alive(foe, mob()), alive(dog, hound()), n=152); c.save(__file__); sheet(__file__, F)
