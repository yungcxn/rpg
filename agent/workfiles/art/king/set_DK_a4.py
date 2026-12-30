# set_DK_a4.py: DK_a3 with another man under it (the user 2026-12-30: his 4E, the man in the look of DK_h3): black smoke, cold blue eyes; crown, stone, light and train are DK_a3's px
from parts5_DK_l5 import *
base = again('DK_a3')
from set_DK_a3 import *
NAME = base.NAME
LINE = 'An iron crown, too heavy for a man of black smoke: again and again it sinks over his eyes, and then its stone lights up. Behind him lies a long train of shadow.'
LEVELS = base.LEVELS
def cold(px, y1=-4): return {p: c for p, c in edged(px).items() if p[1] <= y1 and c in 'bp' and px[p] in 'kn'}     # DK_h3's two edges on his cloth, above the train and never on the crown's light
def dress(fr, lv, t):
    if fr.dir == 'left':
        q = dress(at(fr.act, 'right', t), lv, t); g = q.ground if lv > 1 else None; q = Look(*(mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)))
        if lv == 1: q.ground = ground(fr, 1, t, 'left')
        return q
    d, walk = fr.dir, fr.act == 'walk'; b = fr.bob; cr = OLD(fr, lv, t).front
    head = {**{p: 'k' for p, c in fr.px.items() if fr.head[3] <= p[1] <= -9 + b and p not in headpx(fr)}, **smokehead(fr)}
    if lv == 1: c = first.gown(1, t, d, walk); body = {}
    else:
        c = redden(old.cape(lv, d, t, walk, b), lv, t, walk)
        body = {p: 'n' if fr.px[p] in 'uorw' else 'k' for p, v in own(fr, {}, -9).items()}
        if lv == 3 and d != 'up': body = {**{p: v for p, v in body.items() if p[1] > -4}, **swap(old.trunk(fr, d, walk, b), 'uw', 'bn')}
    ink = {p for p in c if any((p[0] + a, p[1] + e) not in c for a, e in ((1, 0), (-1, 0), (0, 1), (0, -1)))}; within = {p: v for p, v in c.items() if p not in ink}
    if d != 'right' or lv < 3: c = {**c, **cold(within)}
    elif body: tr = {p: v for p, v in body.items() if p[1] < -4 and v != 'k'}; body.update({p: 'p' for p in tr if (p[0] + 1, p[1]) not in tr and p[0] > 0})
    if lv == 1: q = Look({**c, **head}, {}, cr)
    elif lv == 2: q = Look({**{p: v for p, v in body.items() if p[1] > -3}, **c, **head}, {}, cr)
    elif d == 'down': q = Look({**redden(old.warm(body, b), lv, t, walk), **head}, c, cr)
    else: q = Look({**body, **c, **head}, {}, cr)
    if d == 'down' and lv == 3: q.body.update({(x, -5 + b): 'b' if x < 1 else 'k' for x in range(-4, 4)})
    q.ground = ground(fr, lv, t, d); return seal(q)
def steel(g, low):                                     # his spikes are iron a light falls on, not hair: blue to sky above the band
    r = g.split(); return '\n'.join([x.replace('b', 'y') if i < len(r) - 4 else x for i, x in enumerate(r)])
G3 = base.CROWN[3].split(); G3[4:6] = ['kbuk.kiirrk.kuwk', 'kbnukkiirrkkuknk']; base.CROWN[3] = '\n'.join(G3)
for l_ in (1, 2, 3): base.CROWN[l_] = steel(base.CROWN[l_], 4)
base.SINK[1] = (0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 3, 2, 0); base.SINK[2] = (0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 3, 3, 1, 0)      # it is the blind crown: at every level it goes over his eyes
OLD = base.dress
