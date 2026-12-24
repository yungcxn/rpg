# show_levels.py: the clips every level set (levels/<name>.py) is judged by, the same script for each: WOLF_LOOK=<name> build.py show_levels
# glance (1 2 3 in one picture), rest (four sides), move, fight at a level, peak: the set's own scene of its level 3 (PEAK in its file)
import body
from scene import *
Him = body.Him
RAKE_W = P(tilt=-14, twist=-28, rh=(9, -3, 20), lh=(7, 9, 3), chest=(0, -2, 0), rf=(5, -8, 0), lf=(5, -2, 0), jaw=.3)
RAKE = P(tilt=6, twist=30, rh=(1, 17, 8), lh=(8, 4, 3), chest=(0, 3, -1), rf=(5, -9, 0), lf=(5, 1, 0), jaw=1)
LOW = P(tilt=10, twist=36, rh=(-5, 13, 3), lh=(8, 0, 5), chest=(0, 3, -2), rf=(5, -9, 0), lf=(5, 1, 0), jaw=1)
RAKE2_W = P(tilt=-14, twist=28, lh=(9, -3, 20), rh=(7, 9, 3), chest=(0, -2, 0), rf=(5, -2, 0), lf=(5, -8, 0), jaw=.3)
RAKE2 = P(tilt=6, twist=-30, lh=(1, 17, 8), rh=(8, 4, 3), chest=(0, 3, -1), rf=(5, 1, 0), lf=(5, -9, 0), jaw=1)
REAR = P(tilt=-46, rh=(8, 6, 32), lh=(8, 8, 33), chest=(0, -2, 1), head=(0, 1, 0), pitch=-10, jaw=1, mane=1.6, rf=(5, -6, 0), lf=(5, -3, 0))
FALL = P(tilt=20, squat=3, rh=(5, 15, 1.8), lh=(5, 17, 1.8), chest=(0, 3, -5), rf=(5, -7, 0), lf=(5, -4, 0), jaw=1, mane=1.4)
def glance(level):                                  # 1 2 3, facing us and facing right
    c = Stage(176, 104); [Wolf(c, x, y, l, d) for y, d in ((46, 'down'), (96, 'right')) for x, l in ((30, 1), (88, 2), (146, 3))]
    return c.film(wait(142), n=144)
def rest(level):                                    # long enough for what lives on him
    c = Stage(176, 100); [Wolf(c, x, 64, level, d) for d, x in (('right', 28), ('down', 70), ('left', 112), ('up', 152))]
    return c.film(wait(142), n=144)
def move(level):                                    # a walk round, every way once, then the gallop, the halt and the bound
    c = Stage(176, 100); me = Him(c, 34, 44, level)
    def s():
        yield from me.stand(10); yield from me.go(100, speed=1.5); yield from me.go(0, 36, speed=1.4); yield from me.go(-100, speed=1.5); yield from me.go(0, -30, speed=1.4); me.dir = 'right'; yield from me.stand(6)
        yield from me.play(Key(COIL, 3, -1, 'both')); yield from me.go(98, run=True); yield from body.halt(me); me.dir = 'left'; yield from me.play(Key(body.WHIP, 2)); yield from me.dash(-52); yield from me.go(34 - me.x, 44 - me.y, run=True); me.dir = 'right'; yield from me.settle(5); yield from me.stand(16)
    return c.film(s(), n=300)
def rake(me, foe=(), left=False, hard=1.6):
    a, b = (RAKE2_W, RAKE2) if left else (RAKE_W, RAKE); h = 'l' if left else 'r'
    yield from me.play(Key(a, 6, -2)); yield from me.play(Key(b, 2, 8, 'line', h))
    for f in foe:
        if abs(f.x - me.x) < 40 and (f.x - me.x) * me.f > 0 and not f.hidden: f.hit(hard * me.f, 0, 1.4, cut=30 if left else -30)
    yield from me.play(Key(b, 6, 1))
def crash(me, foe=()):                              # rears up, falls on them with both paws
    c = me.c; yield from me.play(Key(REAR, 11, -3, 'both')); yield from me.play(Key(P(REAR, tilt=-50), 5)); yield from me.play(Key(FALL, 3, 16, 'into', 'rl')); c.thud(me.x + 14 * me.f, me.y + 2, 1.4); c.stop = 2
    for f in foe:
        if abs(f.x - me.x - 16 * me.f) < 34 and not f.hidden: f.hit(2.4 * (1 if f.x > me.x else -1), 0, 3.2, stun=26, spin=14, size=1.6) if f.big or f.hits < 3 else f.wreck(2.4, 14, me.f)
    yield from me.play(Key(FALL, 9)); yield from me.settle(7)
def fight(level):                                   # bare claws, no weapon: two rakes, a gallop in, the crash; two crabs and a banger
    c = Stage(176, 100); me = Him(c, 34, 62, level); a = Foe(c, 94, 62); b = Foe(c, 112, 73); g = Foe(c, 140, 58, big=True)
    def pen(sc, t):
        for f, x in ((a, 146), (b, 150), (g, 142)): f.x = min(f.x, x)
    c.each.append(pen)
    a.way = lambda: (me.x + 26 * (1 if a.x > me.x else -1), me.y); b.way = lambda: (me.x + 34, me.y + 9)
    def s():
        yield from me.stand(12); yield from me.play(Key(COIL, 3, -1, 'both')); yield from me.go(a.x - 30 - me.x, run=True); a.way = None; yield from me.settle(3); yield from rake(me, [a, b]); yield from rake(me, [a, b], True, 2.2); yield from me.settle(5); b.way = None; me.dir = 'right'
        yield from me.play(Key(COIL, 3, -1, 'both')); yield from me.go(max(4, min(a.x, b.x) - 30 - me.x), run=True); yield from crash(me, [a, b, g]); yield from me.go(108 - me.x) if me.x < 106 else iter(()); yield from me.stand(14); yield from rake(me, [g], False, 1.4); yield from rake(me, [g], True, 1.4); yield from crash(me, [g, a, b]); yield from me.stand(16)
        g.wreck(1.8, 16, 1) if g.hits > 3 else None; [f.wreck(1.6) for f in (a, b) if not f.hidden and f.hits > 1]; yield from me.stand(20); yield from me.go(34 - me.x, speed=1.9); me.dir = 'right'; yield from me.stand(18)
    return c.film(s(), n=300)
def peak(level): return beast.LOOK.PEAK(level) if beast.LOOK else rest(level)
SCENES = dict(glance=glance, rest=rest, move=move, fight=fight, peak=peak); LEVELS = dict(glance=(3,), rest=(2, 3), move=(2, 3), fight=(2, 3), peak=(3,))
