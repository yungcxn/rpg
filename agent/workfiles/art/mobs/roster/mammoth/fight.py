import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *; from kit import _r
F = frames(__file__, 10)
c = Clip(208, 112); me = c.hero(128, 72, 'left'); big = c.mob(F, -8, 74, 'right'); big.per = 9; big.high = 26
cow = stage.mob('grazer'); low = min(y for _, y in cow.px)
beast = c.mob({'walk1_r': cow, 'walk2_r': stage.mob('grazer', 1), 'dead': Cell({(x, low - y): v for (x, y), v in cow.px.items()})}, 170, 73, 'left'); beast.high = 6
tree, stump = prop("tree"), prop("stump"); state = {'tree': None}
def wood(sc, t):
    a = state['tree']
    if a is None or t - a < 5: sc.put(tree, 84 + (0 if a is None else (2, 0, 3, 1, 4)[t - a]), 73)
    else: sc.put(stump, 84, 73)
c.each.append(wood)
def bits(x, y, n, way=1):
    for i in range(n): c.shot([_r.chip(i), _r.chip(i + 1)], x, y - i % 3, way * (3.2, -1.2, 2.2, .6, -2.2, 1.4)[i % 6], (i % 3 - 1) * .8, lift=6 + i * 5, n=14 + i % 3 * 3, high=10 + i % 4 * 5, spin=4)
def go(x):
    while big.x < x: big.x += 1.5; big.steps += 1; big.pose = big.feet[big.steps // 9 % 2]; big.steps % 9 == 0 and c.dust(big.x + (14 if big.steps % 2 else -18), 76, 5); yield
def mob():
    yield from go(38); state['tree'] = c.t
    yield from go(46); bits(86, 72, 6); c.dust(96, 76, 13); yield from go(124)
    beast.flash = 3; c.blood(beast.x, 73, 1, 8); state['beast'] = 1
    yield from until(lambda: big.stun); yield from big.pose_for('wind', 15); big.pose = 'hit'; big.x += 4
    for d in (-6, 18, 40): c.dust(big.x + d, 78, 11, 1 if d > 0 else -1)
    bits(big.x + 12, 78, 5, -1); yield from big.pose_for('hit', 16, shake=0); yield from go(290)
def herd():
    yield from until(lambda: 'beast' in state); yield from beast.leap('walk1', 11, 186, 34, 16); beast.dead = True; beast.pose = 'dead'; c.pool(beast.x, beast.y, 7)
    yield from beast.pose_for('dead', 200)
def hero():
    yield from me.stand(20); yield from until(lambda: state['tree']); yield from me.stand(6); yield from me.run(136, 98); me.dir = 'up'
    yield from until(lambda: 'beast' in state); yield from me.stand(6); yield from me.walk(134, 88); me.dir = 'up'
    yield from me.swing(on=None); yield from me.roll('down', 16); me.dir = 'right'; yield from me.stand(60)
def cut():
    yield from until(lambda: me.act == 'swing' and me.i == 1); big.flash = 2; big.stun = 1; c.blood(big.x + 8, 77, 1, 10)
c.run(hero(), mob(), herd(), cut(), n=178); c.save(__file__); sheet(__file__, F)
