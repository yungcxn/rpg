import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(208, 112); ARM = 45                            # how far the fire reaches, four ways
def turn(cell, n):
    px = cell.px
    for _ in range(n): px = {(-y, x): v for (x, y), v in px.items()}
    return Cell(px, True)
PIECE = {(p, a, n): turn(F[f'fx_{p}{a}'], n) for p in ('mid', 'beam', 'end') for a in (0, 1, 2) for n in range(4)}
me = c.hero(56, 56, 'right'); foe = c.mob(F, 150, 56, 'left')
def blast(x, y, *who):
    y -= 4
    def draw(t):
        a = 0 if t < 3 else 1 if t < 9 else 2
        for n, (i, j) in enumerate(((1, 0), (0, 1), (-1, 0), (0, -1))):
            for p, d in (('beam', 5), ('end', 21)) if t < 2 else (('beam', 5), ('beam', 21), ('end', 37)):
                c.sc.put(PIECE[p, a, n], x + i * d, y + j * d, shadow=False, z=40)
        c.sc.put(PIECE['mid', a, 0], x, y, shadow=False, z=41)
    def black(t):                                       # the turf glows out and is green again
        if t < 10: return
        for n, (i, j) in enumerate(((1, 0), (0, 1), (-1, 0), (0, -1))):
            for p, d in (('beam', 5), ('beam', 21), ('end', 37)): c.sc.flat(PIECE[p, 2, n].flat('w'), x + i * d, y + j * d)
        c.sc.flat(PIECE['mid', 2, 0].flat('w'), x, y)
    c._add(13, draw); c._add(24, black)
    for i, j in ((0, 0), (30, 0), (-30, 0), (0, 26), (0, -22)): c.smoke(x + i, y + j + 8, 9)
    for m in who:
        a, b = abs(m.x - x), abs(m.y - 4 - y)
        if (a < ARM and b < 10) or (b < ARM and a < 11): m.die(Spot(x, y)) if m is foe else m.hurt(Spot(x, y), 20)
class Spot:
    def __init__(s, x, y): s.x, s.y = x, y
def charge(x, y, n):                                    # it lies and fizzes, swelling once before it goes
    c._add(n, lambda t: c.sc.put(F['fx_keg1' if t // 3 % 2 else 'fx_keg2'], x + (t % 2 if t > n - 9 else 0), y))
    for _ in range(n): yield
    blast(x, y, me, foe)
live = []
def lay(n):                                             # the keg over his head, then down it goes
    yield from foe.pose_for('wind', 13, shake=4); foe.pose = 'hit'; x = foe.x + 14 * (1 if foe.dir == 'right' else -1)
    live.append(charge(x, foe.y + 1, n)); c.dust(x, foe.y + 2, 4)
    for _ in range(9): yield
def fuses():
    while True:
        for g in list(live):
            try: next(g)
            except StopIteration: live.remove(g)
        yield
def sapper():
    yield from foe.stand(6); yield from foe.walk(110, 56, 1.8); yield from lay(33)
    yield from foe.walk(150, 78, 1.9); foe.dir = 'left'; yield from foe.stand(12)
    yield from foe.walk(134, 78, 1.5); yield from lay(39)
    foe.dir = 'right'
    for _ in range(40):
        if foe.stun: break
        foe.x += 1.9; foe.steps += 1; foe.pose = foe.feet[foe.steps // 5 % 2]; yield
    foe.pose = 'hit'; foe.dir = 'left'
def hero():
    yield from until(lambda: foe.pose == 'hit'); yield from me.stand(4); yield from me.walk(70, 84, 1.7); me.dir = 'up'; me.act = 'idle'
    yield from until(lambda: foe.x > 148 and foe.y > 75); yield from me.stand(10)
    yield from me.walk(100, 104, 1.5); yield from until(lambda: len(live) and foe.pose == 'hit')
    yield from me.run(148, 106, 3.2); me.dir = 'up'; yield from me.swing(foe, reach=33); yield from me.stand(40)
c.run(hero(), sapper(), fuses(), n=170); c.save(__file__); sheet(__file__, F); print(c.hearts, foe.dead)
