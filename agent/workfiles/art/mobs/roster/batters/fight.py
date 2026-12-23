import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 5)
c = Clip(208, 112); ROW, V = 62, 4.6
a = c.mob(F, 34, ROW, 'right'); b = c.mob(F, 176, 82, 'left'); b.tint = {'n': 'w'}        # the brother: the same frames, other trousers
me = c.hero(112, ROW + 1, 'left')
OFF = 26                                                # where the bat meets the ball, from his feet
state = {}
class Spot:
    def __init__(s, x, y): s.x, s.y = x, y
def drive(way): return c.shot(F['fx_ball'], (a if way > 0 else b).x + OFF * way, ROW, V * way, 0, lift=8, n=300)
def blow(m, ball=None):                                 # wind, then the bat goes through on this very frame
    yield from m.pose_for('wind', 13, shake=3); m.pose = 'hit'
    if ball: ball.gone = True
    c.spark(m.x + (OFF if m is a else -OFF), ROW - 11); state['ball'] = drive(1 if m is a else -1)
    m.x += 3 if m is a else -3
    for _ in range(12): yield
    m.x -= 3 if m is a else -3; m.pose = 'walk1'
def near(m, n):                                         # n frames before it is there
    side = 1 if m is a else -1; return until(lambda: state.get('ball') and state['ball'].dx * side < 0 and (state['ball'].x - m.x) * side - OFF < V * n)
def first():
    yield from a.stand(8); yield from blow(a); yield from near(a, 13); yield from blow(a, state['ball'])
def second():
    yield from b.walk(176, ROW, .8, turn=False); b.dir = 'left'; yield from near(b, 13); yield from blow(b, state['ball'])
    yield from until(lambda: a.dead); yield from b.stand(8)
    yield from b.walk(180, ROW, .4, turn=False)
def hero():
    yield from until(lambda: 'ball' in state and state['ball'].x > me.x - 9)      # in line: it goes through him
    me.hurt(Spot(me.x - 6, ROW - 16), 26); yield from until(lambda: me.push[2] <= 0); yield from me.stand(4); me.dir = 'up'
    yield from until(lambda: a.pose == 'wind' and c.t > 50); yield from me.run(118, ROW + 1); me.dir = 'left'; me.act = 'idle'
    yield from until(lambda: state['ball'].dx > 0 and me.x - state['ball'].x < 34)
    k = 0
    for _ in me.swing():
        if k == 3: q = state['ball']; q.gone = True; c.spark(me.x - 20, ROW - 10); back = c.shot(F['fx_fast'].flip(), me.x - 20, ROW, -11, 0, hit=[a], lift=8, n=60, on=struck)
        k += 1; yield
    yield from me.stand(12); yield from me.run(b.x - 24, ROW + 1, 2.8); me.dir = 'right'
    yield from me.swing(b, reach=32); b.push = (0, 0, 0); yield from me.stand(2); yield from me.swing(b, last=True, reach=36); yield from me.stand(16)
def struck(m):
    m.die(me); m.push = (-1.5, 0, 8); c.spark(m.x + 6, ROW - 10); c.shot(F['fx_ball'], m.x + 10, ROW, 1.3, .35, lift=8, n=22, high=9, on=lambda _: c.floor(F['fx_ball'], m.x + 10 + 22 * 1.3, ROW + 7))
c.run(hero(), first(), second(), n=148); c.save(__file__); sheet(__file__, F)
