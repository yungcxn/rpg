import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 10)
c = Clip(208, 104); c.prop('bush', 20, 34)
me = c.hero(36, 60, 'right'); foe = c.mob(F, 148, 56, 'down'); foe.per = 7
bee = dict(x=148., y=57., up=20., vx=0, vy=0, out=False, rest=0, gone=0)
def swarm(sc, t):                                        # two small frames; it flies on, always turning after you, a little slower than you run
    b = bee
    if b['gone']: return
    if not b['out']: b['x'], b['y'] = foe.x + math.sin(t * .17) * 3, foe.y + 1; b['up'] = 21 + math.cos(t * .23) * 2
    else:
        d = math.hypot(me.x - b['x'], me.y - b['y']) or 1; sp = 1.9 if b['rest'] < 1 else .5
        b['vx'] += ((me.x - b['x']) / d * sp - b['vx']) * .16; b['vy'] += ((me.y - b['y']) / d * sp - b['vy']) * .16
        b['x'] += b['vx']; b['y'] += b['vy']; b['up'] += (13 + math.sin(t * .3) * 2 - b['up']) * .12; b['rest'] -= 1
        if d < 8 and b['rest'] < 1: b['rest'] = 26; me.hurt(foe, 6)
    sc.put(F[('fx_bees1', 'fx_bees2')[t // 2 % 2]], b['x'], b['y'], lift=b['up'], z=2, flip=b['vx'] < 0, shadow=b['out'])
c.each.append(swarm)
def hero():
    yield from me.stand(10); yield from me.walk(56, 62, 1.1); yield from until(lambda: me.stun); yield from me.stand(9)
    yield from me.run(66, 92, 2.5); yield from me.run(136, 92, 2.5)
    while math.hypot(foe.x - me.x, foe.y - me.y) > 22: yield from me.run(me.x + (foe.x - me.x) * .12, me.y + (foe.y - me.y) * .12, 2.4)
    me.face(foe); yield from me.swing(foe, last=True); drop(); yield from me.stand(40)
def drop():                                              # he falls and every bee drops where it was
    bee['gone'] = c.t; x, y, up = bee['x'], bee['y'], bee['up']
    def d(t):
        h = up - t * t * .5
        if h > 0: c.sc.put(F['fx_bees1'], x, y, lift=h)
        else: c.sc.flat(F['fx_fallen'], x, y)
    c._add(400, d)
def mob():
    yield from foe.stand(22); foe.dir = 'left'; yield from foe.pose_for('cast', 13, shake=4)
    bee['out'] = True; bee['vx'] = -2; yield from foe.lunge('cast', 26, -4)
    yield from foe.walk(172, 60, .5); yield from foe.walk(172, 48, .5); foe.dir = 'down'; yield from foe.stand(50)
c.run(hero(), mob(), n=170); c.save(__file__); sheet(__file__, F)
