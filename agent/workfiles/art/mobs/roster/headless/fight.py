import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 14)
c = Clip(208, 104); c.prop('stump', 190, 38)
me = c.hero(50, 60, 'right'); foe = c.mob(F, 158, 60, 'left'); foe.per = 7
OUT, BACK = 17, 21; head = dict(t=-1, hit=False); TURN = [F[f'fx_head{i}'] for i in (1, 2, 3, 4)]
def flight(sc, t):                                       # out in a line and quick, a moment's hang, back in a bow and quicker
    h = head
    if h['t'] < 0: return
    if foe.dead:                                         # he falls, and it drops and rolls out
        h['fall'] = f = h.get('fall', -1) + 1; up = max(0, 14 - f * f * .6)
        if f < 12: h['x'] += 1.2
        sc.put(TURN[f // 3 % 4] if f < 12 else TURN[1], h['x'], h['y'] + 1, lift=up - 3 * (f >= 12)); return
    h['t'] += 1; k = h['t']; far = -96
    if k <= OUT: u = 1 - (1 - k / OUT) ** 2; h['x'], h['y'] = h['x0'] + far * u, h['y0']
    elif k <= OUT + BACK: u = ((k - OUT) / BACK) ** 1.6; h['x'], h['y'] = h['x0'] + far * (1 - u), h['y0'] + 26 * math.sin(math.pi * min(1, u))
    else: h['t'] = -1; return
    sc.put(TURN[k // 2 % 4].flip(), h['x'], h['y'] + 1, lift=11)
    if me.solid and not h['hit'] and abs(me.x - h['x']) < 9 and abs(me.y - h['y']) < 9: h['hit'] = True; me.hurt(foe, 10)
c.each.append(flight)
def throw():
    yield from foe.pose_for('wind', 13, shake=4); foe.pose = 'blind'; head.update(t=0, x0=foe.x - 18, y0=foe.y, x=foe.x - 18, y=foe.y, hit=False)
    x = foe.x; foe.x -= 4; g = 0
    while head['t'] >= 0 and not foe.dead: g += 1; foe.x = x - 4 + round(math.sin(g * .3) * 1.5); yield     # he feels his way, blind
    if not foe.dead: foe.x = x; foe.pose = 'walk2'; yield; yield; yield; yield
def mob():
    yield from foe.stand(8); yield from foe.walk(148, 60, .8); yield from throw(); yield from foe.stand(20); yield from throw()
def hero():
    yield from me.stand(12); yield from me.walk(66, 60, 1.2); yield from until(lambda: head['t'] > 1); yield from me.roll('down', 26); me.dir = 'right'
    yield from me.walk(100, 84, 1.7); yield from me.stand(12) if me.stun else until(lambda: me.stun)
    yield from until(lambda: head['t'] < 0); yield from me.stand(6); me.dir = 'right'; yield from me.walk(80, 60, 1.6, turn=False); me.act = 'idle'
    yield from until(lambda: head['t'] > 1); yield from me.roll('right', 40); yield from me.run(foe.x - 21, 61, 2.8); yield from me.swing(foe, last=True); yield from me.stand(40)
c.run(mob(), hero(), n=170); c.save(__file__); sheet(__file__, F)
