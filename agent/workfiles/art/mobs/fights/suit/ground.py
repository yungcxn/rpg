# ground.py: the air out of the suit's case, how he looks when his own runs out and how he throws himself on the land, as cells:
# the film and the game's sheet both take them here
import math
from show import Cell, ink, ground_, rot
import draw
LIGHT = ({}, {'W': 's', 's': 'o', 'o': 'u'}, {'W': 'o', 's': 'u', 'o': 'w'}, {'W': 'u', 's': 'w', 'o': 'n'}, {'W': 'b', 's': 'n', 'o': 'n'})
AIR = ({}, {'b': 'p'}, {'b': 'i', 'n': 'p'}, {'b': 'n'})
FAR = [(-.92, 4, 6, 1), (-.62, 9, 9, 2), (-.3, 17, 11, 3), (.05, 24, 11, 4), (.4, 18, 11, 5), (.7, 10, 9, 6), (.98, 5, 6, 7), (-.15, 8, 11, 8), (.3, 6, 10, 9), (-.45, 27, 5, 10), (.55, 30, 4, 11)]
NEAR = [(-.98, 3, 4.5, 2), (-.74, 5, 7, 3), (-.46, 6, 8, 4), (-.16, 5, 8.5, 5), (.16, 6, 8.5, 6), (.46, 6, 8, 7), (.74, 5, 7, 8), (1, 2, 4.5, 9)]
R = 32                                          # half as wide as his cloud
def lump(some, wide, k, t):                     # one body of gas, k of 1 out: its upper rim lit, its underside dark, a curl of light in each billow
    body, curl, n = set(), set(), wide / R
    for u, up, r, i in some:
        up *= n; r *= n; r *= k * (1 + .12 * math.sin(t * .11 + i * 1.9)); a = round(u * wide * (.4 + .6 * k) + 3 * math.sin(t * .05 + i * 1.3)); b = round(-up * (.3 + .7 * k) + 2 * math.sin(t * .07 + i * 2.3))
        if r < 1.4: continue
        for X in range(-13, 14):
            for Y in range(-11, 12):
                d = X * X + Y * Y * 1.4
                if d <= r * r: body.add((a + X, b + Y))
                if i % 2 and (r - 4) ** 2 < d <= (r - 3) ** 2 and X < 1 and Y < 1: curl.add((a + X, b + Y))
    body |= {(x + d, y) for x, y in body for d in (1, 2) if wide > 20 and (x + 3, y) in body or wide > 20 and (x + 4, y) in body}; body = {q for q in body if q[1] <= 2}; px = {}
    for x, y_ in body: px[x, y_] = 'i' if (x - 1, y_ - 1) not in body or (x, y_ - 2) not in body else 'n' if (x + 1, y_ + 2) not in body or (x + 2, y_ + 1) not in body else 'i' if (x, y_) in curl else 'p'
    return Cell(ink(px)) if px else None
def aired(F, n, dim, air):                      # frame n with that much light in the lamp and air in the skin; the lamp's middle a star
    a, b = F['_lamp'][n]; skin = F['_skin'][n]; light, breath = LIGHT[dim], AIR[air]
    px = {q: light.get(v, v) if abs(q[0] - a) + abs(q[1] - b) < 5 and v in 'Wso' else breath.get(v, v) if q in skin else v for q, v in F[n].px.items()}
    px[a, b] = '*'; return Cell(px)
def arched(q, h): return ground_(Cell({(x, y - round(h * ((x / 30) ** 2 if h > 0 else (x / 30) ** 2 - 1))): v for (x, y), v in q.px.items()}))   # both ends up, or the middle
LIES = 7                                        # px a lying body hangs under the ground it lies on
def baked(F, n, dim, air, arch=0, turn=0):
    q = aired(F, n, dim, air); q = arched(q, arch) if arch else q; q = ground_(rot(q, turn)) if turn else q; d = LIES if n[:3] == 'lie' and not turn else 0
    return Cell({(x, y + d): LIGHT[dim].get('W', 'W') if v == '*' else v for (x, y), v in q.px.items()})
GROWS = (.36, .62, .86)                         # what of the cloud is out, frame by frame, then it billows
BORN, BILLOWS = 150, (150, 132)                  # moments of the billowing at which no hole stands in it
def all_():
    F = draw.load(); out = {'lie1': Cell({}), 'lie2': Cell({})}
    for w in 'rdu': out[f'choke_{w}'] = baked(F, f'choke_{w}', 2, 2)
    for side, some in (('far', FAR), ('near', NEAR)):
        for k, (out_by, t) in enumerate([(g, BORN) for g in GROWS] + [(1, t) for t in BILLOWS]): out[f'fx_{side}{k + 1}'] = lump(some, R, out_by, t)
    out['fx_falls'] = baked(F, 'lie1', 0, 2, turn=45); out['fx_gasps'] = baked(F, 'lie1', 0, 2); out['fx_curls'] = baked(F, 'lie2', 0, 2, 4)
    out['fx_leaps'] = baked(F, 'lie1', 1, 2, -6); out['fx_dead'] = baked(F, 'lie2', 4, 3); return out
