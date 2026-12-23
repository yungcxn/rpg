import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 8); F['hit3_r'] = F['hit2_r']
c = Clip(208, 112); c.prop('bush', 190, 24); c.prop('rock', 14, 108)
me = c.hero(112, 82, 'left'); foe = c.mob(F, 36, 82, 'right'); foe.w = 16; foe.high = 24
bike = c.mob(F, 0, 0, 'left'); bike.hidden = True; bike.pose = 'bike'
def ride(x, y, speed, pose, way=None, slow=0):
    foe.pose = pose
    while abs(x - foe.x) + abs(y - foe.y) > speed:
        d = math.hypot(x - foe.x, y - foe.y); foe.x += (x - foe.x) / d * speed; foe.y += (y - foe.y) / d * speed
        if pose[:3] == 'hit': foe.pose = 'hit1' if c.t % 4 < 2 else 'hit2'
        if c.t % 4 == 0: c.dust(foe.x - WAY[foe.dir][0] * 20, foe.y + 1, 8, WAY[foe.dir][0] or 1)
        speed = max(1.2, speed - slow); yield
def rev(n):
    foe.pose = 'walk1'
    for i in range(n):
        foe.lift = i // 2 % 2
        if i % 6 == 0: c.smoke(foe.x - WAY[foe.dir][0] * 26, foe.y - 6, 7)
        yield
    foe.lift = 0
def mob():
    yield from rev(16); foe.pose = 'hit1'; yield; yield; yield
    yield from ride(168, 82, 6.2, 'hit', slow=.1)
    foe.dir = 'up'; yield from ride(174, 74, 2.4, 'walk1'); yield from ride(172, 57, 2.2, 'walk1')
    foe.dir = 'left'; yield from rev(18); foe.pose = 'hit1'; yield; yield; yield
    foe.on = True; yield from ride(-60, 57, 6.2, 'hit')
def off(f):
    f.hurt(me); f.push = (0, 0, 0); f.fallen = True; bike.x, bike.y, bike.hidden = f.x, f.y, False
def riderless():
    yield from until(lambda: not bike.hidden)
    while bike.x > -40:
        bike.x -= 5.6; bike.lift = c.t // 2 % 2
        if c.t % 4 == 0: c.dust(bike.x + 18, bike.y + 1, 8, -1)
        yield
def foe_all():
    g = mob()
    while not getattr(foe, 'fallen', False): next(g); yield
    x = foe.x; foe.dir = 'right'; foe.w = 8; foe.high = 8; yield from foe.leap('off', 11, x + 12, 58, 14); c.dust(foe.x, foe.y, 9); yield from until(lambda: foe.dead)
def hero():
    yield from until(lambda: foe.x > 78); me.hurt(foe); me.push = (1.6, 3.4, 8); yield from me.stand(16)
    yield from me.walk(112, 62); me.dir = 'right'
    yield from until(lambda: foe.pose == 'hit1' and foe.dir == 'left'); yield from me.roll('down', 26); me.dir = 'up'
    yield from until(lambda: foe.x < 142); yield from me.swing(foe, on=off, reach=40)
    yield from me.stand(8); yield from me.walk(foe.x + 24, foe.y + 2); yield from me.stand(3); me.dir = 'left'; yield from me.swing(foe, last=True); yield from me.stand(16)
c.run(foe_all(), riderless(), hero(), n=160); c.save(__file__); del F['hit3_r']; sheet(__file__, F)
