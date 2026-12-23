import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(208, 104, seed=5); c.prop('rock', 20, 96); c.prop('bush', 190, 92)
me = c.hero(74, 70, 'right'); doc = c.mob(F, 148, 70, 'left'); doc.per = 6; clouds = []
SPIN = [F['fx_flask1'], F['fx_flask2'], F['fx_flask1'].flip(), F['fx_flask2'].flip()]
def throw(x, y, n=17):
    def burst(_):
        c.spark(x, y - 3); c.cloud(x, y, 104, 'p', 17, .11); c.cloud(x + 3, y + 7, 100, 'p', 12, .11); clouds.append((x, y, c.t))
    c.spot(x, y, n, 9); c.shot(SPIN, doc.x + (-12 if doc.dir == 'left' else 12), doc.y, (x - doc.x + 12) / n, (y - doc.y) / n, lift=18, n=n, high=17, on=burst)
def hero():
    yield from until(lambda: clouds); yield from me.stand(3); me.hurt(doc, 0, blood=False); yield from me.stand(8)
    me.dir = 'down'; yield from me.roll('down', 26); me.dir = 'right'; yield from me.stand(8)
    yield from me.run(104, 92); yield from until(lambda: len(c.shots) > 1); me.dir = 'right'
    yield from me.stand(5); yield from me.run(doc.x - 21, doc.y + 1); me.dir = 'right'; yield from me.swing(doc)
    yield from me.stand(5); yield from me.walk(doc.x - 20, doc.y + 1); yield from me.swing(doc, last=True); yield from me.stand(40)
def mob():
    yield from doc.stand(14); yield from doc.pose_for('wind', 14, shake=4); throw(74, 70); yield from doc.lunge('hit', 18, -4)
    yield from doc.stand(16); yield from doc.walk(148, 60); doc.dir = 'left'
    yield from until(lambda: me.x > 98); yield from doc.pose_for('wind', 14, shake=4)
    if not doc.stun: throw(100, 88); yield from doc.lunge('hit', 24, -4)
    if not doc.dead: doc.pose = 'walk1'
c.run(hero(), mob(), n=164); c.save(__file__); sheet(__file__, F)
