import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 6)
for n in F:
    if n != '_count': F[n].glow = True                   # she is pale by night too
c = Clip(192, 104, night=True, seed=3); c.prop('dark', 112, 62); c.prop('bush', 20, 36)
me = c.hero(58, 74, 'right'); she = c.mob(F, 160, 60, 'left'); she.pose = 'float'; she.shadow = False; she.feet = ('float',); go = []
def drift(x, y, speed=1.3):                              # she hangs in the air: up and down, no step, no weight
    side = 'left' if x < she.x else 'right'
    d = math.hypot(x - she.x, y - she.y); n = max(1, round(d / speed)); a, b = she.x, she.y; she.pose, she.dir = 'float', side
    for i in range(1, n + 1): k = i / n; k = k * k * (3 - 2 * k); she.x, she.y = a + (x - a) * k, b + (y - b) * k; yield
def hang():
    while not she.dead: she.lift = 4 + round(2 * math.sin(c.t * .16)); yield
def hero():
    yield from until(lambda: she.x < 86); yield from me.swing(on=None); yield from me.stand(3); yield from me.swing()
    yield from me.stand(6); yield from until(lambda: 'touch' in go); me.hurt(she, 13); 
    for _ in range(8): me.act = 'hurt'; yield
    me.act = 'idle'; yield from me.stand(10); me.dir = 'right'; yield from me.stand(6)
    yield from until(lambda: 'open' in go); yield from me.stand(4); yield from me.swing(she, reach=32, on=burst); yield from me.stand(40)
def burst(f):
    f.dead = f.hidden = True; x, y = f.x + 4, f.y
    c._add(3, lambda t: c.sc.put(Cell({p: 'W' for p in F['open_r'].px}, True).flip(), x, y, lift=5, shadow=False))
    def fall(t):
        k = t - 3
        if 0 <= k < 7: c.sc.put(F['fx_splash'], x, y, shadow=False, lift=0)
        if k >= 5: c.sc.flat(F['fx_pool'], x, y + 1)
    c._add(300, fall)
def mob():
    yield from drift(80, 74, 1.8); yield from until(lambda: me.act == 'idle'); yield from until(lambda: c.t > 76)
    yield from she.pose_for('open', 13, shake=6); go.append('touch'); yield from she.lunge('open', 14, -8)
    yield from drift(118, 60, 2.2); she.dir = 'left'
    for _ in range(4): yield
    yield from drift(me.x + 25, 74, 1.7); go.append('open'); yield from she.pose_for('open', 13, shake=6)
c.run(hero(), mob(), hang(), n=182); c.save(__file__); sheet(__file__, F)
