# figure.py: the knife thrower's body, part by part -> cells.txt (run it after a change, never edit cells.txt)
from kit import *
FRONT = '''
...knnkk...
.knnkknnkk.
knnkkkknnkk
kneeekeeokk
yeeueeeeooy
yekkkekkkoy
yeWkeeokWoy
.oeueeoouu.
.oouueooou.
..uuouuuu..'''
SIDE = '''
...knnkk....
.knnnkkkkk..
knnkknnnkee.
kkknnnkkeee.
kkkkkkeueee.
kkkkyyekkkk.
kkkkyyeoWko.
kkk.ouoeueee
kk..oouooo..
...ouuuuuu..'''
CHEST = '''
.ssseeeoss.
ssssseossso
sWwssssssoo
swWwwsssoou
.sswWwwsoo.
.sssswWwoo.
.ossssswWw.
..wuuysuw..'''
SKIN, VEST, LEG, BOOT = ('e', 'o', 'u'), ('s', 's', 'o'), ('u', 'w', 'w'), ('n', 'k', 'k')
def head(f, x, y, side=True): return f.grid(x - (6 if side else 5), y, SIDE if side else FRONT)
def asleep(f, x, y): return f.grid(x - 6, y, SIDE.replace('eoWko.', 'eokko.'))
def arm(f, *pts):          # a rolled sleeve, a bare thick forearm, a fist
    n = len(pts) // 2; f.bar(SKIN, *pts[n - 1:], w=3); f.bar(('W', 'y', 'b'), *pts[:n + 1][:2], w=3)
    if len(pts) > 2: f.bar(SKIN, *pts[1:], w=3)
    return f
def leg(f, *pts):
    f.bar(LEG, *pts, w=4); x, y = pts[-1]; return f.grid(x - 1, y + 1, 'nnkk.\nnkkkk')
def fan(f, x, y, mid, count=5, spread=32, n=8, fist=True):
    order = {5: [0, 4, 1, 3, 2], 4: [0, 3, 1, 2], 3: [0, 2, 1], 2: [0, 1], 1: [0], 0: []}[count]
    for i in order: f.knife(x, y, mid + (i - (count - 1) / 2) * spread, n, 6)
    return f.bar(SKIN, (x, y), (x, y), w=3) if fist else f
def torso(f, *pts, strap=None):
    f.form(VEST, *pts)
    if strap:
        (x0, y0), (x1, y1) = strap; n = max(abs(x1 - x0), abs(y1 - y0))
        for i in range(n + 1):
            p = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
            for q, c in ((p, 'W' if i % 3 == 1 else 'w'), ((p[0], p[1] + 1), 'w')):
                if f.px.get(q) in ('s', 'o'): f.px[q] = c
    return f
def down(up=0, tilt=0, count=5, spread=30):
    f = Fig(); leg(f, (-4, -5), (-4, -3)); leg(f, (3, -5), (3, -3))
    arm(f, (6, -12 - up), (8, -8 - up), (7, -5 - up)); arm(f, (-6, -12 - up), (-9, -9 - up), (-11, -11 - up))
    f.grid(-5, -14 - up, CHEST); head(f, 0, -24 - up, False); return fan(f, -12, -13 - up, 132 + tilt, count, spread)
def right(up=0, tilt=0, count=5, spread=30):
    f = Fig(); arm(f, (-4, -12 - up), (-6, -8 - up), (-5, -5 - up)); leg(f, (-3, -5), (-3, -3)); leg(f, (1, -5), (1, -3))
    torso(f, (-5, -14 - up), (3, -14 - up), (4, -10 - up), (3, -5), (-4, -5), strap=((-3, -14 - up), (3, -8 - up)))
    head(f, 0, -24 - up); arm(f, (0, -11 - up), (4, -8 - up), (8, -10 - up)); return fan(f, 10, -12 - up, 44 + tilt, count, spread)
def cocked(count=5, deep=0):
    f = Fig(); arm(f, (-7, -13), (-11, -14), (-11 - deep, -19)); f.knife(-12 - deep, -20, 152, 10)
    leg(f, (-5, -6), (-7, -3)); leg(f, (0, -6), (4, -5), (6, -3))
    torso(f, (-8, -14), (0, -14), (2, -10), (2, -6), (-5, -5), strap=((-6, -14), (1, -8)))
    head(f, -4 - deep, -24); arm(f, (0, -11), (5, -8), (8, -9)); return fan(f, 10, -11, 52, count)
def thrown(count=4, loose=False):    # loose: the hand still out where the knife has just left it
    f = Fig(); arm(f, (-1, -12), (-6, -10), (-9, -12)); fan(f, -11, -13, 136, count)
    leg(f, (-3, -6), (-8, -4), (-11, -3)); leg(f, (3, -6), (7, -5), (8, -3))
    torso(f, (-1, -13), (7, -13), (7, -7), (2, -5), (-4, -6), strap=((1, -13), (6, -7))); head(f, 6, -22)
    return arm(f, (5, -10), (11, -7), (15, -9)) if loose else arm(f, (5, -10), (11, -9), (14, -6))
def ready():       # between the throws, no fan to hide him
    return right(count=0)
def wound(deep=0):
    f = Fig(); f.knife(-18 - deep, -14 + deep, 116.6, 11); arm(f, (-8, -14), (-13, -11 + deep), (-18 - deep, -13 + deep))
    leg(f, (-3, -8), (-4, -3)); torso(f, (-10, -16), (-3, -17), (2, -11), (1, -7), (-6, -7), strap=((-8, -16), (0, -9)))
    f.bar(LEG, (0, -8), (7, -12), (7, -8), w=4); f.grid(6, -7, 'nnkk.\nnkkkk')
    head(f, -7 - deep, -27); return arm(f, (-4, -13), (1, -10), (5, -14))
def heaved(loose=False):      # the sixth let go: laid out flat over the front knee; loose: the hand still up beside the head
    f = Fig(); arm(f, (0, -12), (-6, -12), (-10, -9)); leg(f, (-3, -6), (-10, -4), (-15, -3)); leg(f, (5, -6), (11, -6), (12, -3))
    torso(f, (0, -13), (9, -12), (10, -7), (4, -5), (-4, -6), strap=((3, -13), (8, -7))); head(f, 11, -20)
    return arm(f, (9, -9), (16, -7), (21, -11)) if loose else arm(f, (9, -9), (16, -7), (20, -4))
def kneel(low=0, knife=False):  # one knee on the ground, one hand out; knife: his own in the chest
    f = Fig(); arm(f, (-5, -11), (-7, -7), (-4, -5)); f.bar(LEG, (-3, -5), (-5, -2), (-9, -2), w=4); f.grid(-13, -3, 'nn\nkk\nkk')
    torso(f, (-6, -13), (2, -13), (4, -9), (2, -4), (-4, -4), strap=((-4, -13), (2, -7))); leg(f, (2, -5), (6, -6), (6, -3))
    head(f, 2 + low, -22 + low); arm(f, (3, -10), (9, -8), (12, -7 + low)); return haft(f, 2, -12) if knife else f
def drawn(knife=True):       # the last knife out of the belt, held low by its point: no fan, all quiet
    f = Fig(); arm(f, (-4, -12), (-7, -9), (-9, -6)) if knife else arm(f, (-4, -12), (-7, -9), (-6, -5))
    if knife: f.knife(-9, -7, 207, 10, 4); f.bar(SKIN, (-9, -7), (-9, -7), w=3)
    leg(f, (-4, -5), (-5, -3)); leg(f, (2, -5), (3, -3))
    torso(f, (-5, -14), (3, -14), (4, -10), (3, -5), (-4, -5), strap=((-3, -14), (3, -8))); head(f, 0, -24)
    return arm(f, (0, -11), (3, -7), (4, -5))
def haft(f, x, y): return f.grid(x, y, 'wuuuu\nwuuww').add({(x - 1, y): 'W', (x - 1, y + 1): 'y'}, line=False)   # a knife in to the guard
def hurt(knife=False):     # thrown back on his heels
    f = Fig(); arm(f, (-8, -13), (-12, -10), (-15, -13)); leg(f, (-2, -6), (-3, -3)); leg(f, (2, -6), (6, -5), (8, -3))
    torso(f, (-10, -14), (-2, -15), (3, -8), (2, -5), (-4, -5), strap=((-8, -14), (1, -7))); head(f, -8, -24)
    arm(f, (-2, -12), (3, -13), (7, -11))
    if knife: haft(f, 0, -13)
    return f
def dead():        # sat down where he stood, the chin on the chest
    f = Fig(); arm(f, (-7, -10), (-10, -6), (-10, -3)); torso(f, (-9, -12), (-1, -12), (2, -7), (2, -2), (-7, -2), strap=((-7, -12), (1, -5)))
    leg(f, (0, -3), (9, -3)); asleep(f, -2, -20); arm(f, (-5, -8), (-2, -4), (2, -2)); return haft(f, 1, -9)
def flying(n=11, tail=0):  # point first to the right, the hand's end at the left
    f = Fig().knife(-7, 0, 0, n, 5)
    for i in range(tail): f.px[-9 - i, 0] = 'W' if i < tail * .6 else 'y'
    return f
TILT = (128, 108, 84, 118, 97)    # the five in the ground, each as it came
def stuck(deg):          # five px of blade left over the turf, then the handle
    a = math.radians(deg); f = Fig(); px = {}
    for i in range(10):
        p = round(math.cos(a) * i), round(-math.sin(a) * i); q = p[0] + 1, p[1]
        px[p], px[q] = ('W', 'y') if i < 5 else ('u', 'w')
    return f.add(px)
def turf(): return Fig().grid(-4, 0, '...www.\nuwkkkkwu\n.uuwwuu.', line=False)       # the cut it made
def cast(deg): d = 1 if deg > 90 else -1; return Fig().add({(d * i, j): 'g' for i in range(2, 9) for j in (1, 2) if j == 1 or 3 < i < 8}, line=False)
def intree(d=0): return Fig().add({(i - 5, j): 'Wy'[j] for i in range(5) for j in (0, 1)}).bar(('u', 'w', 'w'), (-6, d), (-10, d + (d > 0)), w=2)
def lying(deg): return Fig().knife(0, 0, deg, 10, 5)
CLOD = ['uu....u\nwu...uu\n.......', 'uu...uu\nww...uw\n..uu...\n..ww...', 'u.....uu\n........\n......w.\nww......']
def figs():
    F = {}
    for n in range(6): F[f'right{n}'], F[f'cocked{n}'], F[f'thrown{n}'] = right(0, 0, n), cocked(n), thrown(n)
    F['low2'] = right(-1, 2, 2)
    for u, (n, w) in enumerate(((5, 30), (4, 24), (3, 16), (2, 7))): F[f'idle_down{u}'], F[f'idle_right{u}'] = down(-(u > 1), 0, n, w), right(-(u > 1), 0, n, w)
    F |= {'cocked_deep%d' % n: cocked(n, 1) for n in range(6)}
    F |= dict(empty=drawn(False), drawn=drawn(), wound0=wound(), wound1=wound(1), heaved=heaved(), kneel0=kneel(), kneel1=kneel(1), hurt=hurt(), sag=kneel(2, True), hurt_knife=hurt(True), dead=dead(),
              fly=flying(), fly_long=flying(12, 9), tree0=intree(), tree1=intree(1), tree2=intree(-1), loosed=heaved(True), turf=turf(), lie0=lying(10), lie1=lying(160), lie2=lying(200))
    F |= dict(his_right=Fig().knife(5, -9, 58), his_left=Fig().knife(-6, -9, 126), his_back=Fig().knife(4, -15, 38))   # one of them in the player's hand
    for n in range(6): F[f'loose{n}'] = thrown(n, True)
    for i, d in enumerate(TILT): F[f'stuck{i}'], F[f'stuck{i}a'], F[f'stuck{i}b'], F[f'cast{i}'] = stuck(d), stuck(d + 14), stuck(d - 9), cast(d)
    for i in range(3): F[f'clod{i}'] = Fig().grid(-3, -3 - 2 * i, CLOD[i])
    return F
if __name__ == '__main__':
    F = figs(); dump(__file__, F, 'made by figure.py: change the parts there')
    look('/tmp/bee_knife.png', [player('idle', 'down'), F['idle_down0'].cell(), player('idle', 'right'), *[F[k].cell() for k in ('right5', 'cocked4', 'thrown3', 'drawn', 'wound0', 'heaved', 'kneel0', 'hurt_knife', 'dead', 'fly_long', 'stuck0', 'stuck2', 'tree0', 'idle_down2', 'right3', 'loose4', 'loosed', 'turf')]], 270, 180, 6, 44, 6)
