# armsfx_moves.py: what Red Arms leaves for the game to lay by size, phase and angle. his fire is one drawn tongue (arms.py tongue), the same at every level
from game import *
import arms as base, arms_moves as A
from arms_moves import *
HEIGHTS = (4, 6, 8, 10, 12, 14, 16, 18, 21, 24); PHASES = 12; ANGLES = tuple(range(-90, 91, 15)); COMETS = ((9, 6), (13, 8), (18, 10)); FAT = (8, 12, 16, 20, 24)
def phased(i, rate=.55, n=PHASES): g = i * TAU / n; p = i * 13 / n; t = (7 * g - p) / (7 * rate - 2); return t, g - rate * t      # t and seed of a tongue on frame i of a round: its lick and the tip it sheds both close
def fire(h, i, w=None, drag=0): t, s = phased(i); return base.tongue(h, w, t, s, drag)
def one_(px): return Frame({'': px})
class Dummy(Him_): pass
def drawn(fn, n, level=1, seed=4):                   # what a function of the kit hangs into c.each draws, n frames of it, round the spot it was called for
    def s(me): random.seed(seed); me.p = me.rest; fn(me.c, me.x, me.y); yield from wait(n)
    return [k for k in film(make, s, level, 'right', lambda r, me: '' if r.name.endswith('<locals>.d') else None) if k.L]
def turf(r, i, n=5):                                 # a burn in the turf, as it cools and goes
    got = []
    def s(me): random.seed(r); base.scar(me.c, me.x, me.y, 3, r, 40); got.append(me.rig.marks[-1]); yield
    film(make, s, 1, 'right', lambda *a: None); px, _, _, _, _, then, seed = got[0]; k = (0, .3, .5, .7, .85)[i]
    return {q: (then.get(v, v) if k > .3 + .3 * noise2(q[0], q[1], 4) else v) for q, v in px.items() if noise2(q[0], q[1], seed) > (k - .45) * 1.85}
def grown(i, level):                                 # level 3: the grass lies down away from him
    px = {}
    for q in range(17):
        g = q / 17 * TAU + .13 * math.sin(q * 7); r = 20 + 3 * math.sin(q * 5.1) + 1.5 * math.sin(i * TAU / 12 + q)
        for u in range(6 + q % 3): x, y = round(math.cos(g + u * .03) * (r + u)), round(math.sin(g + u * .03) * (r + u) * .42 + u * .2); px[x, y] = 'g'; px.setdefault((x, y + 1), 'n' if 0 < u < 4 else 'g')
    return px
def thing(n, k): m = base.Held.THING[n]; return rot(Cell(ink({(x - 2, y - 2): v for y, r in enumerate(m) for x, v in enumerate(r) if v != '.'})), k * 45).px
NAMES = (*(f'fire{h}' for h in HEIGHTS), *(f'fat{h}' for h in FAT), *(f'comet{s + 1}_{k}' for s in range(3) for k in range(len(ANGLES))), 'blast1', 'blast2', 'blast3', 'splash1', 'splash2', 'burn3', 'burn6', 'burn11', 'grass', 'thing0', 'thing1', 'thing2')
ONLY = {n: ('right',) for n in NAMES if n[:6] != 'splash'}
def moves(name, f, level):
    stem = name.rstrip('0123456789').split('_')[0].rstrip('0123456789'); num = int(name.split('_')[0][len(stem):] or 0)
    if stem == 'fire': return [one_(fire(num, i)) for i in range(PHASES)]
    if stem == 'fat': return [one_(fire((26, 20, 17)[level - 1] * (.5 + .1 * FAT.index(num)) if num < 24 else (26, 20, 17)[level - 1], i, 3 + num * .62)) for i in range(PHASES)]
    if stem == 'comet': L, w = COMETS[num - 1]; return [one_(base.comet(L, w, ANGLES[int(name.split('_')[1])], i * TAU / 6 / .9)) for i in range(6)]
    if stem == 'blast': return drawn(lambda c, x, y: base.blast(c, x, y, (.45, .75, 1)[num - 1]), 11)
    if stem == 'splash': return drawn(lambda c, x, y: base.splash(c, x, y, 0, 3, dict(right=0, down=90, up=-90)[f], (.7, 1.1)[num - 1]), 7)
    if stem == 'burn': return [one_(turf(num, i)) for i in range(5)]
    if stem == 'grass': fr = [one_(grown(i, level)) for i in range(12)] if level > 2 else []; [setattr(k, 'ticks', 12) for k in fr]; return fr
    if stem == 'thing': return [one_(thing(num, k)) for k in range(8)] if level == 2 else []
