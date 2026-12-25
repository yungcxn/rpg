"""ringfx.py: what the pack leaves, out of the picked clip's own drawing (pack.py blades, Field._way, _hair, plume, rip, PRINT; claws.py gash), as clawfx.py's sheet:
ringfx_<level>.png, .txt; tight.py ringfx_1 ringfx_2 ringfx_3 after it. blades_<left|mid|right>_<n in LEANS>: 8 px of the grass that stands before a wolf, frame n for
the place's px 8 n on, few of them, it grows there and not on him; rags_*: the same out of his own dark, where no grass grows; pressed_<way><n>: the grass his way presses down, rises again
from its edge (a frame shows 153 pictures at most, engine Live.zig: few takes, long steps); trod_<way>: prints on bare ground; tuft<n>: what comes off his coat (levels 2 and 3); plume<n>: his breath, low; rip<n>: what teeth tear loose; cut_*: his claws' cut on
a foe; wade: the water round one that stands in it"""
from game import *
import clawfx, claws, pack
from types import SimpleNamespace as NS
SPAN, PLACES = 8, dict(left=3, mid=5, right=3)
LEANS = (-3, -1.5, 0, 1.5, 3)
WAYS = dict(right=(1, 0), slant=(.8, .6), down=(0, 1), rise=(.8, -.6))
DARK = {1: dict(g='w', l='k'), 2: dict(g='n', l='k'), 3: dict(g='p', l='k')}
def blade_row(l, side, lean, tall=1.15, dark=False): # px of PLACES spans of the place, each drawn round its own left edge. his own dark has no floor under it: torn below as above
    for n in range(PLACES[side]):
        px = {}
        for i in range(SPAN):
            w = n * SPAN + i; near = i + 2 if side == 'left' else SPAN + 1 - i if side == 'right' else 9; h = max(1, round(pack.BL(w) * tall * min(1, .3 + .13 * near))); c = pack.NOW3[w * 7 % 5]
            if noise2(w, 3) < ((.34, .3, .26) if dark else (.16, .22, .3))[l - 1]: continue
            low = round(3.4 * noise2(w, 5) ** 1.5) if dark else 1
            for j in range(h + low): px[i - round(lean * (j / 4) ** 1.4), low - j] = 'g' if j == h + low - 1 and c == 'l' else c
        yield px
def way_of(l, ux, uy, n):                            # Field._way at the age of each picture
    life = (30, 36, 44)[l - 1]; steps = 5; r = (2, 3, 4)[l - 1]; sx, sy = 37 * n, 23 * n
    for q in range(steps):
        k = q / steps; px = {}
        for a in range(-4 - l, 5 + l):
            for b in range(-r, r + 1):
                e = soft((sx + a) * 1.3, (sy + b) * 2.2, 3)
                if e < k * 1.25 - .1 or abs(b) > r - (noise2(a, n) > .5): continue
                at = round(a * ux - b * uy), round(a * uy * .8 + b * abs(ux) * .8)
                if abs(b) == r: px[at] = 'g'
                elif l == 1: px[at] = 'g' if (a + n) % 4 < 2 and b % 2 else 'l'
                elif l == 2: px[at] = 'n' if e > .8 and abs(b) < 2 else 'g' if (a + b + n) % 3 else 'l'
                else: px[at] = 'k' if e > .72 and k < .6 else 'w' if e > .42 and abs(b) < 3 else 'g'
        yield px, round(life * 2 / steps)
def trod(ux, uy):                                    # two paws, one before the other, toes ahead
    px = {}
    for x0, y0 in ((-3, -1), (3, 2)):
        for a, b in pack.PRINT: px[round(x0 * ux - y0 * uy - b * ux - a * uy), round((x0 * uy + y0 * abs(ux) - b * uy + a * abs(ux)) * .8)] = 'u'
    return px
def tuft(l, n):
    life = 20 if l == 2 else 28
    for t in range(0, life, 3):
        k = t / life; L = (4 if l == 2 else 6) * min(1, k * 5 + .4) * (1 - max(0, k - .55) * 2); a = n + t * .07; px = {}
        for i in range(max(1, round(L))):
            u = i / max(1, L); w = (1.4 if l == 3 else .7) * math.sin(min(1, u + .25) * math.pi)
            for j in range(-round(w), round(w) + 1): px[round(math.cos(a + u * 1.3) * i), round(math.sin(a + u * 1.3) * i) + j] = 'k' if l == 3 else 'n'
        if l == 3: px.update({(x, y - 1): 'p' for x, y in list(px) if (x, y - 1) not in px and (x + n) % 3})
        else: px.update({q: 'b' for q in list(px)[::3]})
        yield px, 6
def wade(l):                                         # the water broken along its belly, torn rings of light a step out, and the next is there
    for t in range(4):
        px = {}
        for d in range(-12, 193, 2):
            for rx, ry, c, gap in ((14 + l, 1.2, 'W', .5), (16 + l + t * 1.5, 2.4 + t * .8, 'y' if t > 1 else 'W', .5 + .07 * t)):
                a = math.radians(d)
                if soft(d / 7 + rx, t * 5 + ry, 5) > gap: px[round(math.cos(a) * rx), round(math.sin(a) * ry)] = c
        yield px, 8
def rows(l):
    for kind, tones in (('blades', None), ('rags', DARK[l])):
        for side in ('left', 'mid', 'right'):
            for at, lean in enumerate(LEANS): yield f'{kind}_{side}_{at}', 'right', [(px if tones is None else {q: tones[c] for q, c in px.items()}, 2) for px in blade_row(l, side, lean, 1.15 if tones is None else .9, tones is not None)]
    for w, (ux, uy) in WAYS.items():
        for n in range(2 if w != 'rise' else 0): yield f'pressed_{w}{n}', 'right', list(way_of(l, ux, uy, n))
        px = trod(ux, uy); yield f'trod_{w}', 'right', [(px, 60)] + [(claws.eroded(px, (k + 1) / 5, 3), 10) for k in range(4)]
    if l > 1:
        for n in range(2): yield f'tuft{n}', 'right', list(tuft(l, n * 23))
    for n in range(2):
        random.seed(20 + n); c, shot = clawfx.tape(); pack.Field.plume(c, 0, 0, 9, l, 1); yield f'plume{n}', 'right', clawfx.shots(c, shot, 11)
    for n in range(3):
        random.seed(30 + n); c, shot = clawfx.tape(); pack.rip(c, 0, 0, 0, l, 1); yield f'rip{n}', 'right', clawfx.shots(c, shot, 5)
    foe = NS(x=0, y=-2, high=0, lift=0)
    for n, ang, size in (('cut_down', 30, 1), ('cut_up', -40, 1), ('cut_skull', -62, 1.4)): c, shot = clawfx.tape(); claws.gash(c, foe, ang, l, size); yield n, 'right', clawfx.shots(c, shot, 7)
    yield 'wade', 'right', list(wade(l))
if __name__ == '__main__': [clawfx.sheet(l, rows, 'ringfx') for l in (1, 2, 3)]
