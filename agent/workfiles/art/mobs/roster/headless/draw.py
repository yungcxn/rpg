# writes cells.txt: the headless man out of the parts of ../../headless/body.py: with his head, winding up, blind without it; the head turning in flight
import os, sys; R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path[:0] = [os.path.join(R, 'nightmare')]
from pen import *
sys.path[:0] = [f'{MOBS}/headless']; from body import *
hair = lambda h: Cell({(x, y): (c if c in 'ksuwr' else 'suus'[(x * 2 + y // 3) % 4]) if y > 5 else c for (x, y), c in h.px.items()})
HEADS = {**M, 'back': Cell({(x, y): 's' if c in 'Wyk' and (x + y // 4) % 3 else 'u' if c in 'Wyk' and 0 < y < 13 and abs(x) < 4 else c for (x, y), c in M['down'].px.items()})}
def turn(c, q):                                          # a quarter turn, the light left where it is on the hair as good as it goes
    for _ in range(q): c = Cell({(-y, x): l for (x, y), l in c.px.items()})
    return c
FEET = [((-8, 0), (2, -3)), ((-8, -3), (2, 0))]
def upright(back=False, step=0, fist=(18, -27), head='down', wide=0, elbow=(13, -19), sway=0, grip=(-13, -13), ang=106, bend=(-12, -18), hold=(8, 9)):   # grip, ang, bend, hold: the axe hand, its axe, its elbow
    m = -1 if back else 1; f = lambda *q: poly(*[(x * m, y) for x, y in q]); L = lambda w, *q: limb(w, *[(x * m, y) for x, y in q]); px = {}; w = wide
    def arm():
        lay(px, L(4.4, (8, -23), elbow, fist), 'ouw')
        if head:
            for (x, y), c in HEADS[head].px.items(): px[fist[0] * m + x, fist[1] + y] = c
        lay(px, fisted(fist[0] * m, fist[1]), HAND)
    if back: axe(px, (-grip[0], grip[1]), 180 - ang, *hold, -1); arm()
    if not back and head: arm()
    for k, tone in ((0, BOOT), (1, 'nnk')):
        y = FEET[step][k][1]; s = -1 if k == 0 else 1; lay(px, poly((s * 7 + s * w, -8), (s * 2, -8), (s * 2 + s * w, y), (s * 8 + s * w, y), (s * 8 + s * w, y - 2)), tone)
    trunk = poly((-8, -26), (-3, -27), (3, -27), (8, -26), (9, -22), (7, -14), (9 + w + sway, -5), (2, -6), (0, -8), (-2, -6), (-9 - w + sway, -5), (-7, -14), (-9, -22)); lay(px, trunk, LEATHER, (1, 1), (3, 2))
    for q in limb(1, (0, -13 if not back else -21), (0, -8)): px[q] = 'k'
    stump(px, 0, -28, 0)
    if back: lay(px, poly((-8, -28), (-4, -27), (0, -26), (4, -27), (8, -28), (8, -25), (4, -22), (-4, -22), (-8, -25)), COLLAR)
    else:
        for s in (-1, 1): lay(px, poly((s * 8, -28), (s * 4, -27), (0, -23), (s * -1, -20), (s * 4, -22), (s * 8, -25)), COLLAR)
    for q in limb(1.6, (-7, -14), (7, -14)) & trunk: px[q] = 'k'
    if not back:
        for q in poly((-1, -15), (1, -15), (1, -13), (-1, -13)): px[q] = 's'
        axe(px, grip, ang, *hold, 1)
        if not head: arm()
    lay(px, L(5, (-8, -23), bend) | L(4, bend, grip), 'ouw'); lay(px, fisted(grip[0] * m, grip[1] + 1), HAND)
    return Cell(ink(px))
W1 = side(pose(near=(-3, 0), far=(4, 0))); W2 = side(pose(near=(-8, 0), far=(8, 0), hip=(0, -13), chest=(2, -24), fist=(17, -25), hand=(-7, -13), coat=2))
WIND = side(pose(hip=(-1, -12), chest=(-5, -23), near=(-8, 0), far=(6, 0), fist=(-17, -34), fbend=-1, hand=(7, -15), ang=60, hold=(8, 10), side=-1, coat=1))
BLIND = side(pose(hip=(-1, -12), chest=(3, -22), near=(-7, 0), far=(6, 0), fist=(18, -25), head=None, hand=(-8, -13), ang=150, coat=2))
flying = Cell({(x, y - 8): c for (x, y), c in HEADS['right'].px.items()})
def fly(q): c = turn(flying, q); return Cell({(x, y - 6): l for (x, y), l in c.px.items()})
if __name__ == '__main__': dump('headless', {'walk1_d': upright(sway=-1), 'walk2_d': upright(step=1, fist=(17, -24), sway=2), 'wind_d': upright(fist=(14, -45), elbow=(15, -31), wide=2), 'blind_d': upright(fist=(17, -13), elbow=(15, -21), head=None, wide=2),
      'walk1_r': W1, 'walk2_r': W2, 'wind_r': WIND, 'blind_r': BLIND, 'walk1_u': upright(True, head='back', sway=-1), 'walk2_u': upright(True, 1, (17, -24), 'back', sway=2),
      'wind_u': upright(True, 0, (14, -45), 'back', 2, (15, -31)), 'blind_u': upright(True, 0, (15, -25), None, 2, (17, -18)), 'dead': lying(), 'fx_head1': fly(0), 'fx_head2': fly(1), 'fx_head3': fly(2), 'fx_head4': fly(3)})
