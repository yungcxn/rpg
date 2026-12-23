import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 6)
c = Clip(208, 112)
STOP = [(176, 48), (36, 66), (122, 30)]                 # what it turns at
c.prop('rock', *STOP[0]); c.prop('stump', *STOP[1]); c.prop('bush', *STOP[2])
me = c.hero(104, 74, 'up')
GAP, ROW = 9, 18
class Chain:                                            # the head finds the way, every link walks in its track
    all = []
    def __init__(s, segs, track, way, down=0): s.segs, s.track, s.way, s.down, s.wait = segs, track, way, down, 0; Chain.all.append(s)
    def go(s, v):
        for _ in range(v):
            x, y, _ = s.track[0]
            if not s.down and (any(abs(y - b) < 9 and 0 < (a - x) * s.way < 17 for a, b in STOP) or not -60 < x + s.way * 12 < 200): s.down = ROW
            if s.down: k = 1 if s.down > 0 else -1; s.down -= k; s.track.insert(0, (x, y + k, 'down' if k > 0 else 'up')); s.way *= -1 if not s.down else 1
            else: s.track.insert(0, (x + s.way, y, 'right' if s.way > 0 else 'left'))
        for i, m in enumerate(s.segs):
            m.x, m.y, d = s.track[min(i * GAP, len(s.track) - 1)]; k = (c.t // 4 + i) % 2
            if i == 0: m.dir, m.pose = d, 'head'; m.z = 1
            else: m.pose = 'link'; m.dir = 'down' if d in ('down', 'up') else ('right', 'left')[k]; m.turned = m.dir == 'down' and k; m.z = 0
    def hit(s, m):                                      # what is behind the cut turns round and has its own head
        i = s.segs.index(m); m.die(me); rest = s.segs[i + 1:]; at = s.track[(i + 1) * GAP:]
        s.segs = s.segs[:i]
        if not rest: return
        if i == 0: s.segs, s.track, s.wait = rest, at, 14
        else: Chain(rest, at, s.way, -ROW)
def link(i):
    m = c.mob(F, -99, -99); m.turned = False; m.pose = 'link'; m.high = 5
    m.cell = lambda: Act.cell(m).flip() if m.turned else Act.cell(m)
    return m
Chain([link(i) for i in range(10)], [(74 - i, 48, 'right') for i in range(100)], 1)
def crawl():
    while True:
        for s in list(Chain.all):
            s.wait -= 1
            if s.segs: s.go(0 if s.wait > 0 else 2)
        yield
def cut(pick):
    k = 0
    for _ in me.swing():
        if k == 3:
            s, m = pick(); s.hit(m)
        k += 1; yield
def hero():
    one = Chain.all[0]; yield from me.stand(8)
    yield from until(lambda: one.segs[4].x > me.x + 2); yield from cut(lambda: (one, min(one.segs[1:], key=lambda m: abs(m.x - me.x))))
    yield from me.stand(6); yield from me.walk(96, 68, 1.6); me.dir = 'right'; me.act = 'idle'
    for _ in range(5):
        yield from until(lambda: one.segs and 0 < one.segs[0].x - me.x < 28 and abs(one.segs[0].y - me.y) < 12)
        yield from cut(lambda: (one, one.segs[0]))
    yield from me.stand(12)
c.run(hero(), crawl(), n=164); c.save(__file__); sheet(__file__, F)
