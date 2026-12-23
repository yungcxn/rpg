# moves.py: the pirate's own key poses, shared by the hats: guard, cuts, stabs, shots, blows. y up is negative
from scene import *
P = Pose
GUARD = P(near=(5, -7), feet=((4, 0), (-4, 0)), lean=.03)
WIND = P(sink=1, lean=-.2, near=(-8, -13), feet=((3, 0), (-6, 0)), head=(0, 0))
WINDHIGH = P(sink=0, lean=-.28, near=(-6, -19), feet=((5, -2), (-5, 0)), far=(6, -11))
CUT = P(sink=2, lean=.32, near=(8, -6), feet=((9, 0), (-8, 0)), far=(-6, -6))
CUTLOW = P(sink=2, lean=.3, near=(6, -6), feet=((9, 0), (-8, 0)), far=(-6, -7))
BACKWIND = P(sink=2, lean=.12, near=(-5, -4), feet=((7, 0), (-7, 0)), elbow=-1)
RISE = P(sink=0, lean=.08, near=(8, -14), feet=((8, 0), (-7, -1)), far=(-6, -5))
RISEN = P(sink=0, lean=-.1, near=(3, -19), feet=((6, 0), (-6, 0)), far=(-6, -6))
STABWIND = P(sink=2, lean=-.12, near=(-8, -8), feet=((3, 0), (-7, 0)), far=(7, -9), elbow=-1)
STAB = P(sink=3, lean=.4, near=(11, -9), feet=((11, 0), (-10, 0)), far=(-8, -10))
AIM = P(sink=1, lean=.02, near=(-7, -8), far=(10, -11), feet=((5, 0), (-5, 0)))
RECOIL = P(sink=1, lean=-.3, near=(-9, -9), far=(5, -16), feet=((7, -1), (-6, 0)), hat=(-1, -1), elbow=1)
def pistol(at, ang, big=False):                     # a flintlock: wood butt, brass lock, blued barrel; big: a brass bell mouth
    L = 11 if big else 9
    def fn(u, v):
        if u < 0: return 'u' if -2.6 < u and -1 < v + u * .9 < 1.7 and v < 4 else None
        if 1 <= u < 3 and -2.4 < v < -.8: return 's'
        w = 1.1 + (max(0, u - 7) * .55 if big else 0)
        if u > L or abs(v) > w + .1: return
        return ('s' if v < 0 else 'o') if big and u > 5 else ('y' if v < 0 else 'b') if u > 2.5 or v < 0 else 'u'
    return ink(shape(fn, ang, (L, 4), at))
def chop(me, foes, on, n=(5, 2, 2, 5), go=5, stop=2, ang=(-150, 22, 34)):      # down across, from the shoulder
    yield from me.play(Key(WIND, n[0], ang[0], -1, 'out'), Key(CUT, n[1], ang[1], go, 'line', True)); on(35); me.c.stop = max(me.c.stop, stop)
    yield from me.play(Key(CUTLOW, n[2], ang[2], 1, 'out', True), Key(CUTLOW, n[3], ang[2] + 4, 0, 'out'))
def rise(me, foes, on, n=(3, 2, 2, 5), go=5, stop=2):                          # back up, out of the low hand
    yield from me.play(Key(BACKWIND, n[0], 160, 0, 'out'), Key(RISE, n[1], -20, go, 'line', True)); on(-35); me.c.stop = max(me.c.stop, stop)
    yield from me.play(Key(RISEN, n[2], -75, 1, 'out', True), Key(RISEN, n[3], -92, 0, 'out'))
def wait(n):
    for _ in range(n): yield
def after(n, g): yield from wait(n); yield from g
