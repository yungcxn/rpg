import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 8)
c = Clip(208, 104, night=True); c.prop('pine', 196, 40)
me = c.hero(104, 82, 'left'); it = c.mob(F, 148, 80, 'left'); it.per = 7; it.size = None
SIZE = {'big': ('big1', 'big2'), 'mid': ('mid1', 'mid2'), 'small': ('small', 'small')}
def size(name):                                          # the change of size as the old games did it: the two shapes flicker, then it stays
    old = it.size; it.size = name; it.feet = SIZE[name]
    for i in range(9): it.pose = SIZE[name if i % 4 > 1 or i > 6 else old][0]; yield
def hero():
    yield from me.stand(12); yield from me.walk(58, 82, 1.2); me.dir = 'right'; yield from me.stand(2)
    me.act = 'idle'; yield from until(lambda: it.pose == 'hit'); yield from until(lambda: me.push[2] == 0 and it.stun == 1)
    yield from me.stand(8); yield from me.run(100, 82); yield from me.stand(3); yield from until(lambda: it.size == 'small' and it.lift > 0); yield from me.stand(14)
    yield from me.walk(it.x - 21, 82, 1.6); yield from me.swing(it, last=True); yield from me.stand(30)
def mob():
    it.size = 'mid'; it.feet = SIZE['mid']; yield from it.stand(16)
    yield from it.walk(142, 80, .4); yield from until(lambda: it.x - me.x > 70); yield from size('big')
    yield from it.walk(127, 80, .8); yield from it.pose_for('wind', 14, shake=5)
    it.pose = 'hit'; yield; me.hurt(it, 14); c.dust(74, 82, 6, -1); it.stun = 1; yield from it.pose_for('hit', 20)
    yield from it.pose_for('big1', 6); it.pose = 'big1'
    yield from until(lambda: it.x - me.x < 62); it.steps = 0; yield from size('mid')
    yield from it.walk(it.x + 8, 80, 1, turn=False); yield from until(lambda: it.x - me.x < 48); yield from size('small')
    for d in ('right', 'left', 'right', 'left', 'right'):
        for h in (2, 3, 3, 2, 0, 0, 0, 0):
            if it.dead: it.lift = 0; return
            it.dir, it.pose, it.lift = d, 'small', h; it.x += .5 * (h > 0); yield
def flash():                                               # the kit flashes all but the ink, and this one is ink: let it flash whole
    while c.t < 170: it.tint = {'k': 'W', 'r': 'W', 'n': 'y'} if it.flash > 1 else None; yield
c.run(flash(), hero(), mob(), n=178); c.save(__file__); sheet(__file__, F)
