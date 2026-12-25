# ground.py: the cursed swordsman for the game's sheet, all three levels: his bodies with nothing in the hand, the blade a layer of
# its own by how he holds it and its hunger, his lit eyes, the way a cut takes and the mark it leaves in the turf, and his end: the blade as it turns in
# the air and stands in the ground, his hat, what is left of him. Names: a level 1 to 3 first, then the hunger 0 to 3
import math, os, random, sys
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from show import Cell, ink, rot, ground_, parts
import draw
LEVELS = (1, 2, 3); WAYS = 'rdu'
ALL = {(lv, k): draw.load(lv, k) for lv in LEVELS for k in (-1, 0, 1, 2, 3)}
LEFT = tuple(ALL[1, 0])                         # every frame of draw.load goes on the sheet under a name of its own
PALE = {'s': 'y', 'u': 'b', 'r': 'w', 'n': 'b', 'p': 'b', 'i': 'y'}; TONES = {1: ('W', 'y', 'b'), 2: ('W', 'r', 'w'), 3: ('r', 'k', 'w')}
def bodies():                                   # empty handed; on his knees it is in him: a layer for each step of its red
    out = {}
    for lv in LEVELS:
        for n, c in ALL[lv, -1].items():
            pose, _, way = n.partition('_')
            if pose in ('walk1', 'walk2', 'wind', 'cut', 'far', 'turn'): out[f'{pose}_{lv}_{way}'] = c
            if pose == 'knees':
                out[f'{pose}_{lv}_{way}'] = c
                for k in range(4): out[f'fx_in_{lv}_{k}_{way}'] = Cell({q: v for q, v in ALL[lv, k][n].px.items() if c.px.get(q) != v})
        out[f'eaten_{lv}_r'] = ALL[lv, -1]['eaten']; out[f'pale_{lv}_r'] = ALL[lv, -1]['eaten'].recolour(PALE); out[f'husk_{lv}_r'] = ALL[lv, -1]['husk'].recolour(PALE)
    return out
# the blade from its guard out, the hand at 0, 0: the few ways he ever holds it, the rest of them mirror (degrees, clockwise on screen)
HOLDS = dict(low=(165, (0, 1, 2)), back=(191, (0, 1, 2)), out=(0, (0, 1, 2, 3)), down=(89, (0, 1, 2, 3)), up=(-81, (0, 1, 2, 3)))
ALONE = dict(stuck=(89, (0, 1, 2, 3)), flat=(0, (3,)), slant=(45, (3,)), rise=(-89, (3,)), lift=(-45, (3,)))    # out of his hands: with its grip
def steels():
    out = {}
    for lv in LEVELS:
        for n, (turn, reds) in (HOLDS | ALONE).items():
            for k in reds:
                m = draw.Man(lv, k); m.blade(0, 0, turn, 31, 1, n in ALONE); a = math.radians(turn); px = {q: v for q, v in m.p.px.items() if q[0] * math.cos(a) + q[1] * math.sin(a) > (-9 if n in ALONE else 1.5)}
                out[f'fx_{n}_{lv}_{k}'] = Cell(ink(px))
    return out
def eyes():                                     # what is lit in his face, by night
    out = {}
    for lv in LEVELS:
        for n, c in ALL[lv, -1].items():
            pose, _, way = n.partition('_'); lit = {1: 'o', 2: 'oW', 3: 'WyL'}[lv]
            if pose not in ('walk1', 'walk2', 'wind', 'cut', 'far') or way == 'u': continue
            hx, hy = head_at(lv, pose, way)
            px = {q: v if v != 'o' else 's' for q, v in c.px.items() if v in lit and hx <= q[0] < hx + 9 and hy + 1 <= q[1] < hy + 6}
            if px: out[f'fx_eyes_{pose}_{lv}_{way}'] = Cell(px, True)
    return out
def head_at(lv, pose, way):                     # where draw.py puts the face, read off its own call
    at = []; old = draw.Man.head
    def spy(s, art, x, y): at.append((round(x), round(y))); old(s, art, x, y)
    draw.Man.head = spy; draw.fig(lv, way, pose, -1); draw.Man.head = old
    return at[0] if at else (0, -36)
def smear(a0, a1, r, wide, flat, cx, cy, tones):    # fight.py's, the way the blade took, its near end left out
    px = {}
    for i in range(420):
        t = i / 419; a = math.radians(a0 + (a1 - a0) * t); w = wide * t ** 1.4 * min(1, (1 - t) * 9) ** .5
        if t < .3: continue
        for j in range(int(w * 2) + 1): q = r - j / 2; px[round(cx + math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = tones[0] if j < w * .45 else tones[1] if j < w * 1.1 else tones[2]
    px = {q: v for q, v in px.items() if sum((q[0] + x, q[1] + y) in px for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}
    return Cell(ink(px), True)
def sweeps():
    out = {}
    for k in (1, 2, 3):
        arcs = dict(r=(165, -8, (56, 64, 74)[k - 1], 8 + 3 * k, .42, 0, -12), d=(200, 66, (37, 45, 57)[k - 1], 8 + 2 * k, .72, 0, -6), u=(34, -86, (44, 50, 62)[k - 1], 8 + 2 * k, 1, 0, -14))
        for w, a in arcs.items(): out[f'fx_sweep{k}_{w}'] = smear(*a, TONES[k])
    return out
def scar(k, way, l):                            # a cut in the turf along the arc, its middle at 0, 0; fades by falling apart
    px = {}
    for i in range(l):
        u = i - l // 2; q = {'r': (-(u / 7) ** 2, u * .55), 'd': (u, -(u / 9) ** 2 * 1.2), 'u': (u, (u / 9) ** 2 * 1.2)}[way]; q = (round(q[0]), round(q[1])); px[q] = 'k' if k == 3 and 3 < i < l - 4 else 'w'
        if 2 < i < l - 3: px.setdefault((q[0], q[1] + 1), 'w')
        px.setdefault((q[0], q[1] + 2), 'g')
    return px
def scars():
    out = {}
    for k, l in ((1, 15), (2, 23), (3, 33)):
        for w in WAYS:
            px = scar(k, w, l); out[f'fx_scar{k}_{w}'] = Cell(px); out[f'fx_faint{k}_{w}'] = Cell({q: v for q, v in px.items() if (q[0] * 7 + q[1] * 5) % 11 > 5})
    return out
def stain():                                    # he bleeds black, it stays where he knelt
    full = {}
    for cx, cy, w, h in ((0, 0, 9, 3), (-10, 1, 4, 1.7), (9, -2, 3, 1.4), (13, 2, 2.4, 1.2), (-16, -1, 1.6, 1)):
        for i in range(-20, 21):
            for j in range(-5, 6):
                e = ((i - cx) / w) ** 2 + ((j - cy) / h) ** 2 + .2 * math.sin(i * 1.3)
                if e < 1: full[i, j] = (min(1, e * .5 + abs(cx) / 26), 'r' if j < cy and e > .55 else 'w')
    steps = [Cell({q: v for q, (e, v) in full.items() if e < s}) for s in (.25, .5, 1.1)]
    return {f'fx_stain{i + 1}': c for i, c in enumerate(steps + [Cell({q: v for q, v in steps[2].px.items() if (q[0] * 7 + q[1] * 5) % 11 > 5})])}
def heap(c, share, seed=5):                     # the husk comes down in lumps: share 0 stands, 1 lies flat
    r = random.Random(seed); px = {}
    for lump, mx, my in parts(c, 15, 8):
        fall = min(1, share * (1.1 + .5 * r.random())); dx = round(mx * .35 * fall); low = max(b for _, b in lump); y = round(my + (-low - my) * fall)
        for (a, b), v in lump.items(): px[round(mx) + a + dx, min(0, y + b)] = v
    return ground_(Cell(ink({q: v for q, v in px.items() if v != 'k'})))
def last():
    out = {}
    for lv in LEVELS:
        F = ALL[lv, 3]
        out[f'fx_hat_{lv}'] = F['fx_hat']; out[f'fx_tilt_{lv}'] = rot(F['fx_hat'], 18)
        husk = ALL[lv, -1]['husk'].recolour(PALE)
        for i, s in enumerate((.45, 1)): out[f'fx_heap_{lv}_{i + 1}'] = heap(husk, s)
    out['fx_old1'] = Cell(draw.ink({**{(i, j): 'yb'[j] for i in range(-7, 5) for j in (0, 1)}, **{(5, j): 'o' for j in (-2, -1, 0, 1, 2, 3)}, **{(i, j): 'wr'[j] for i in range(6, 12) for j in (0, 1)}}))
    out['fx_old2'] = rot(out['fx_old1'], 45); out['fx_old3'] = rot(out['fx_old1'], 90)
    for i, a in enumerate((0, 50)): out[f'fx_slip{i + 1}'] = rot(Cell(draw.ink({(x, y): 'r' if (x, y) in ((0, 1), (1, 3), (0, 4)) else 'W' for x in (-1, 0, 1) for y in range(6)})), a)
    return out
def gleam():
    star = {**{(i, 0): 'W' for i in range(-4, 5)}, **{(0, i): 'W' for i in range(-4, 5)}}
    return {'fx_gleam1': Cell({q: v for q, v in star.items() if abs(q[0]) + abs(q[1]) < 3}, True), 'fx_gleam2': Cell(star, True)}
def steel():                                    # px from his feet to the blade's guard and tip, a pose and way: for the play's sparks
    return {n: v for n, v in ALL[1, 0]['_steel'].items()}
def all_(): return {n: c for n, c in (bodies() | steels() | eyes() | sweeps() | scars() | stain() | gleam() | last()).items() if c.px}
if __name__ == '__main__':
    for n, (x, y, a, l) in steel().items(): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); print(n, (round(x + 4 * c), round(y + 4 * s)), (round(x + l * c), round(y + l * s)))
    draw.contact([(n, c) for n, c in all_().items() if n[:3] == 'fx_'], '/home/can/Documents/rpg/agent/scratch/mobs/parts/cursed/ground.png', 3, 420)
