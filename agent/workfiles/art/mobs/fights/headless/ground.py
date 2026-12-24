# ground.py: the headless man for the game's sheet: his second blind step, the axe's way through the air, how he goes over, the rings a noise makes
import math
from show import Cell, ink, rot, ground_
from moves import ring
import draw
R = draw.R; GREY = draw.GREY
ARC = {'r': (-122, 30, 37, 10, .85, -20), 'd': (-140, -268, 30, 9, .95, -14), 'u': (-160, -50, 32, 9, .85, -22)}
def steps():                                    # the other foot, his free hand feeling ahead of him
    return {'blind2_r': R.side(R.pose(hip=(0, -13), chest=(4, -23), near=(-3, 0), far=(3, 0), fist=(18, -22), head=None, hand=(-7, -14), ang=150, coat=1)),
            'blind2_d': R.upright(step=1, fist=(17, -16), elbow=(15, -21), head=None, wide=1, sway=2), 'blind2_u': R.upright(True, 1, (15, -22), None, 1, (17, -18), sway=2)}
def headed():                                   # the axe up and down with his head still in the other hand
    U, H = draw.UP, draw.HIT; raised = dict(wide=2, grip=(-12, -37), ang=-104, bend=(-15, -28), hold=(7, 13))
    return {'up_head_r': R.side(R.pose(**U, fist=(14, -24))), 'hit_head_r': R.side(R.pose(**H, fist=(-13, -24), fbend=-1)),
            'up_head_d': R.upright(fist=(17, -23), **raised), 'up_head_u': R.upright(True, 0, (17, -23), 'back', **raised),
            'hit_head_d': R.upright(fist=(17, -29), wide=3, grip=(-5, -13), ang=74, bend=(-12, -17), hold=(7, 14), sway=1), 'hit_head_u': R.upright(True, 0, (17, -18), 'back', 3, grip=(-14, -23), ang=-66, bend=(-14, -20), hold=(5, 14))}
def smear(a0, a1, r, wide, flat, cy):           # the crescent of the film, as broad as the axe's head
    px = {}
    for i in range(220):
        t = i / 219; a = math.radians(a0 + (a1 - a0) * t); w = wide * t ** 1.2 * min(1, (1 - t) * 8) ** .5
        for j in range(int(w * 2) + 1): q = r - j / 2; px[round(math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = 'W' if j < w * .7 else 'y' if j < w * 1.4 else 'b'
    return Cell(ink({q: v for q, v in px.items() if sum((q[0] + x, q[1] + y) in px for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}), True)
def falls(deg): return ground_(rot(draw.load()['blind_r'], deg))
def noise(i):                                   # a footfall in the turf, red as it is made
    r = 4 + 5.5 * i; return Cell({q: v for q, v in ring(r, 'r' if i < 2 else 'w', .42).items() if i < 2 or (q[0] + q[1]) % 2}, True)
def all_():
    F = {n: c.recolour(GREY) for n, c in (steps() | headed()).items()}
    for w, a in ARC.items(): F['fx_smear_' + dict(r='side', d='down', u='back')[w]] = smear(*a)
    F['fx_falls1'] = falls(-28); F['fx_falls2'] = falls(-62); F['fx_lies'] = draw.load()['dead'].flip()
    for i in range(5): F[f'fx_ring{i + 1}'] = noise(i)
    return F
LEFT = ('dead',)
