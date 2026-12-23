import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 10)
c = Clip(176, 96); c.prop('stump', 158, 30); c.floor(prop('tall'), 116, 30); c.floor(prop('tall'), 130, 36); c.prop('bush', 14, 40)
me = c.hero(46, 66, 'right'); snake = c.mob(F, 164, 66, 'left'); snake.per = 6; snake.high = 24
def spit(tx, ty):                                        # out of the mouth in an arc to where he stands now
    snake.pose = 'hit'; x = snake.x - 26
    def land(_):
        c.floor(F['fx_pool'], tx, ty); c.cloud(tx, ty, 20, 'p', 8)
        if abs(me.x - tx) < 12 and abs(me.y - ty) < 9: me.hurt(snake, 12)
    c.shot(F['fx_spit'].flip(), x, 66, (tx - x) / 13, (ty - 66) / 13, lift=22, n=13, high=9, on=land)
def mob():
    yield from snake.walk(134, 66, 1.5); yield from snake.pose_for('wind', 13, shake=4); spit(me.x, me.y); yield from snake.pose_for('hit', 18)
    yield from snake.walk(108, 66, 1); yield from snake.pose_for('wind', 14, shake=4); spit(me.x, me.y); yield from snake.pose_for('hit', 60)
def live(a, g):
    while not a.dead and next(g, 1) is None: yield
def hero():
    yield from until(lambda: me.stun); yield from me.stand(12); yield from me.walk(40, 80, 1.2, act='walk'); me.dir = 'right'; yield from me.stand(6)
    yield from until(lambda: snake.x <= 108 and snake.pose == 'hit'); yield from me.stand(2); yield from me.roll('right', 34)
    yield from me.run(86, 68, 2.6); me.dir = 'right'; yield from me.swing(snake, last=True); yield from me.stand(40)
c.run(hero(), live(snake, mob()), n=150); c.save(__file__); sheet(__file__, F)
