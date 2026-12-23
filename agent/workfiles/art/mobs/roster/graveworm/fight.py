import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 5)
c = Clip(176, 96); c.prop('stump', 158, 86); c.prop('bush', 86, 24); c.floor(prop('tall'), 20, 90); c.floor(prop('tall'), 34, 86)
me = c.hero(50, 62, 'right'); worm = c.mob(F, 150, 44, 'left'); worm.high = 20; track = []
def under(speed, off):                                   # the mound runs after him and leaves its clods lying
    while math.hypot(me.x + off - worm.x, me.y + 1 - worm.y) > 3:
        d = math.hypot(me.x + off - worm.x, me.y + 1 - worm.y); worm.x += (me.x + off - worm.x) / d * speed; worm.y += (me.y + 1 - worm.y) / d * speed
        if c.t % 8 == 0: track.append((worm.x, worm.y))
        while track and math.hypot(track[0][0] - worm.x, track[0][1] - worm.y) > 15: x, y = track.pop(0); left(x, y, len(c.live))
        worm.pose = worm.feet[c.t // 4 % 2]; yield
def left(x, y, n):                                       # lies a while, sinks in
    q = F['fx_clod'].flip() if n % 2 else F['fx_clod']; y += (0, 3, -2, 1, -3)[n % 5]
    c._add(46, lambda t: c.sc.flat(q if t < 38 else Cell({(a, b + 2): v for (a, b), v in q.px.items() if b < 0}), x, y))
def out_of_it(way):
    for i in range(11): worm.pose = worm.feet[i // 2 % 2]; worm.shake = i > 2; worm.lift = 0; yield
    worm.shake = 0; worm.dir = way; worm.pose = 'hit'; worm.shadow = False
    for q in (-14, 14): c.dust(worm.x + q, worm.y + 2, 9)
    for h in (24, 9, 0):
        worm.deep = h
        if h == 9 and abs(me.x - worm.x) < 16 and abs(me.y - worm.y) < 10: me.hurt(worm, 24)
        yield
    yield from worm.pose_for('hit', 9)
def mob():
    yield from under(2.3, 6); yield from out_of_it('right'); yield from worm.pose_for('bent', 16); yield from worm.sink(5, 34)
    worm.hidden = False; worm.pose = 'walk1'; worm.shadow = True; yield from under(2.1, -5)
    yield from out_of_it('right'); yield from worm.pose_for('bent', 60)
def live(a, g):
    while not a.dead and next(g, 1) is None: yield
def hero():
    yield from until(lambda: me.stun); yield from me.stand(18); me.dir = 'down'; yield from me.stand(2)
    yield from me.run(40, 84, 2.3); yield from me.run(112, 70, 2.5); yield from until(lambda: worm.shake); yield from me.stand(4)
    yield from me.roll('right', 40); me.dir = 'left'; yield from until(lambda: worm.pose == 'bent'); yield from me.stand(6); yield from me.walk(worm.x + 40, 70, 2)
    yield from me.swing(worm, reach=46, last=True); yield from me.stand(40)
c.run(hero(), live(worm, mob()), n=174); c.save(__file__); sheet(__file__, F)
