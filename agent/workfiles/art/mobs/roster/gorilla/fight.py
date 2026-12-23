import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *; from kit import _r
F = frames(__file__, 13); ROCK = F['fx_rock']
c = Clip(208, 104); c.prop('bush', 14, 40)
me = c.hero(50, 70, 'right'); ape = c.mob(F, 162, 70, 'left'); ape.per = 8; ape.high = 20; ape.w = 14; held = {'up': None}
pit = Cell({q: 'w' if q[1] < 1 else 'u' for q in _r.poly((-9, 0), (-6, -3), (4, -4), (10, -1), (6, 3), (-4, 3))})
c.each.append(lambda sc, t: sc.put(ROCK, ape.x + (3 if ape.dir == 'left' else -3), ape.y, lift=held['up'], shadow=False, z=-1) if held['up'] is not None else None)
def land(_):
    c.dust(52, 72, 12); c.floor(ROCK, 52, 72)
    for i in range(4): c.shot([_r.clod(i), _r.clod(i + 1)], 52, 72, (-2, 2.4, -1, 1.2)[i], (.4, .2, -.6, .7)[i], n=13, high=12 + i * 3)
def mob():
    yield from ape.walk(150, 70, .8); ape.pose = 'hit'; c.dust(126, 74, 8); yield from ape.pose_for('hit', 12, shake=8)
    c.floor(pit, 128, 70); held['up'] = 46; yield from ape.pose_for('wind', 14)
    held['up'] = None; c.shot(ROCK, 142, 70, -90 / 17, 2 / 17, lift=44, n=17, high=12, on=land); c.spot(52, 72, 17, 10)
    yield from ape.pose_for('hit', 20)
    while not ape.dead:
        for p in ('chest1', 'chest2'):
            if not ape.dead: yield from ape.pose_for(p, 5)
def hero():
    yield from me.walk(56, 70, .8); yield from until(lambda: any(not q.gone and q.cell is ROCK for q in c.shots)); yield from me.stand(3)
    yield from me.roll('down', 26); me.dir = 'right'; yield from until(lambda: ape.pose == 'chest1'); yield from me.stand(3)
    yield from me.run(ape.x - 26, 75); me.dir = 'right'
    yield from me.swing(ape, reach=34); yield from me.walk(ape.x - 27, 75); me.dir = 'right'; yield from me.swing(ape, reach=34)
    yield from me.walk(ape.x - 27, 75); me.dir = 'right'; yield from me.swing(ape, last=True, reach=34); yield from me.stand(40)
c.run(hero(), mob(), n=172); c.save(__file__); sheet(__file__, F)
