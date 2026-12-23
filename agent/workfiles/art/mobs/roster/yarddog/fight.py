import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
P = cells(__file__); q = lambda n, x=0, y=0: (P['part_' + n], x, y)
F = frames(__file__, 9, {'walk1_d': stack(q('body1_d'), q('head_d', 0, -6)), 'walk2_d': stack(q('body2_d'), q('head_d', 0, -4)),
    'walk1_u': stack(q('head_u', 0, -10), q('body1_u')), 'walk2_u': stack(q('head_u', 0, -10), q('body2_u'))})
if 'sheet' in sys.argv: sheet(__file__, F); sys.exit()
c = Clip(184, 96); c.prop('rock', 20, 88); c.prop('bush', 112, 24)
LONG = 82; post = (156, 62); me = c.hero(20, 62, 'right'); dog = c.mob(F, 138, 62); dog.per = 3; dog.high = 8; dog.w = 11; taut = {'on': False}
c.still.append((P['fx_post'], *post))
def chain(sc, t):                                          # links from the ring in the post to the collar, hanging as far as they are slack
    if dog.dead: a, up = dog.x - 5, 3
    elif dog.pose == 'jerk': a, up = dog.x + 2, 17 + dog.lift
    elif dog.pose == 'down': a, up = dog.x - 4, 5
    else: a, up = dog.x - 6, 9
    x, y, h = post[0] - 5, post[1], 13; far = math.hypot(a - x, dog.y - y); slack = max(0, LONG - 12 - far); n = max(4, round((far + slack * .35) / 5))
    for i in range(n + 1):
        u = i / n; lift = h + (up - h) * u - min(slack, 26) * 4 * u * (1 - u) * .8; wob = (1 if (i + t) % 2 else -1) if taut['on'] else 0
        sc.put(P['fx_link1' if i % 2 else 'fx_link2'], x + (a - x) * u, y + (dog.y - y) * u, lift=max(0, lift) + wob, shadow=False, z=1 if i > n - 3 else 0)
c.each.append(chain)
def lunge():
    yield from dog.pose_for('walk1', 12, shake=9); far = post[0] - LONG
    while dog.x - 3.6 > far: dog.x -= 3.6; dog.steps += 1; dog.pose = dog.feet[1 - dog.steps // 4 % 2]; dog.lift = 2 if dog.pose == 'walk2' else 0; yield
    dog.x = far; dog.pose = 'jerk'; taut['on'] = True; c.dust(dog.x - 4, dog.y, 6)
    for i in range(9): dog.x = far + 9 * out(i / 9); dog.lift = 9 * math.sin(math.pi * (i + 1) / 10); taut['on'] = i < 5; yield
    dog.lift = 0; dog.pose = 'down'; c.dust(dog.x, dog.y, 8)
def mob():
    yield from dog.stand(6); yield from lunge()
    for _ in range(18): yield
    dog.dir = 'left'; yield from dog.walk(134, 62, 2.6); dog.dir = 'left'; yield from dog.stand(4); yield from lunge()
def hero():
    yield from me.walk(47, 62, 1.5); yield from me.stand(76); yield from until(lambda: dog.pose == 'down' and c.t > 90)
    yield from me.walk(dog.x - 22, 63, 2.2); yield from me.swing(dog); yield from me.walk(dog.x - 20, 63, 2); yield from me.swing(dog, last=True); yield from me.stand(18)
c.run(hero(), mob(), n=168); c.save(__file__); sheet(__file__, F)
