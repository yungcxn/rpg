import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 3)
c = Clip(208, 112)
for y in (22, 50, 78, 106): c.prop('bush', 16, y); c.prop('bush', 192, y)
me = c.hero(126, 106, 'up')
all_ = [c.mob(F, 82 + 26 * k, 24 + 20 * r) for r in (0, 1) for k in range(4)]
back, front = all_[:4], all_[4:]
alive = lambda: [m for m in all_ if not m.dead]
way = 1; beat = 0
def march():
    global way, beat
    while alive():
        l = alive(); x = [m.x for m in l]; down = max(x) + 6 > 172 if way > 0 else min(x) - 6 < 36
        if down: way = -way
        beat += 1
        for i in range(2):
            for m in l:
                if m.dead: continue
                if down: m.y += 7
                else: m.x += 3 * way
                m.pose = 'walk2' if beat % 2 else 'walk1'
            yield
        for _ in range(max(0, len(l) - 2)): yield
def crush(m):                                           # dry bone: it bursts, no pool
    m.hurt(me, 5, blood=False); m.dead, m.pose = True, 'dead'; c.dust(m.x, m.y + 1, 7); c.spark(m.x, m.y - 6)
def beside(a, b): return (a.x + b.x) / 2
def step(x, y, speed):
    a, b = x - me.x, y - me.y; d = math.hypot(a, b)
    if d > speed: me.x += a / d * speed; me.y += b / d * speed
    return d > speed
def follow(x, y, stop, speed=1.7):                      # keeps to a moving place until stop()
    while not stop():
        if step(x(), y(), speed): me.act = 'walk'; me.steps += 1; me.i = me.steps // 3
        else: me.act, me.i = 'idle', 0
        yield
def cut(x, *foes):                                      # he goes along with them while he cuts
    for _ in me.swing(*foes, on=crush, reach=34): step(x(), me.y, 1.2); yield
def pair(r, stand):
    x = lambda: beside(r[1], r[2]); yield from follow(x, stand, lambda: abs(x() - me.x) < 3 and abs(stand() - me.y) < 3); yield from cut(x, r[1], r[2])
def hero():
    yield from me.stand(10)
    yield from pair(front, lambda: front[0].y + 24); yield from pair(back, lambda: back[0].y + 24)
    y0 = back[0].y; g = lambda: beside(back[0], back[3]); y = me.y - 2
    yield from follow(g, lambda: y, lambda: back[0].y > y0 + 20)
    for k in (3, 0):
        side = 1 if k else -1; me.dir = 'right' if k else 'left'
        l = [m for m in (back[k], front[k]) if k or m is front[0]]
        yield from follow(lambda: l[0].x - 19 * side, lambda: sum(m.y for m in l) / len(l) + 2, lambda: abs(l[0].x - me.x) < 23 and abs(l[0].y - me.y) < 14, 2.6)
        yield from cut(lambda: l[0].x - 19 * side, *l)
    l = back[0]; me.act, me.i = 'idle', 0
    while not l.dead:
        me.face(l); step(me.x, l.y + 1, 1.6)
        if abs(l.x + 9 * way - me.x) < 24 and abs(l.y - me.y) < 12: yield from me.swing(l, on=crush, reach=30)
        else: yield
    yield from me.stand(5)
c.run(hero(), march(), n=180); c.save(__file__); sheet(__file__, F)
# print([(round(m.x), round(m.y), m.dead) for m in all_])
