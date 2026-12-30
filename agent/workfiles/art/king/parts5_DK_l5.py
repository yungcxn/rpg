# parts5_DK_l5.py: what DK_l5, DK_a4 and DK_o4 share: an old set loaded once more to change one part of it, the smoke man of DK_h3 as a head and as cloth, a man's shadow laid on the grass
import importlib.util
from kingkit import *
from eyes3 import eyes
from set_DK_h2 import FACE
from parts_a import lerp
def again(key):                                       # a private copy of an old set: what is changed in it stays here, the old one is untouched
    s = importlib.util.spec_from_file_location(f'{key}_again', f'{HERE}/set_{key}.py'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); return m
def edged(px, own=None, lit='b', far='p', on='kn'):   # the two edges of DK_h3: blue where the light falls, violet away from it, on the px inside the ink
    own = px if own is None else own; o = dict(px); free = lambda p: p not in own
    for (x, y), c in px.items():
        if c not in on: continue
        if free((x - 1, y)): o[x, y] = lit
        elif free((x + 1, y)): o[x, y] = far
    return o
def smokehead(fr, blink=False):                       # his head: the player's px in the letters of DK_h3, its eyes, and the edges that lift it off a black ground
    h = headpx(fr); o = {p: FACE.get(c, 'k') for p, c in h.items()}; skin = {p for p in h if fr.part[p] != 'ink'}
    for x, y in skin:
        if fr.part[x, y] != 'hair': continue
        if (x - 1, y) not in skin: o[x, y] = 'b'
        elif (x + 1, y) not in skin: o[x, y] = 'p'
    if not blink: o.update(eyes(fr, 'W', 'b'))
    return o
def hold(t, a, b, c, d):                              # 0, up from a to b, held, down from c to d, eased, once in 24
    t %= N; e = lambda k: k * k * (3 - 2 * k); return 0. if t <= a or t >= d else e((t - a) / (b - a)) if t < b else 1. if t <= c else e((d - t) / (d - c))
def mask(limbs):                                      # px under a set of limbs (x, y, r) -> (x, y, r), thick to thin
    o = set()
    for (x, y, r), (u, v, s) in limbs:
        R = max(r, s) + 1; L = (u - x) ** 2 + (v - y) ** 2
        for i in range(math.floor(min(x, u) - R), math.ceil(max(x, u) + R) + 1):
            for j in range(math.floor(min(y, v) - R), math.ceil(max(y, v) + R) + 1):
                k = max(0., min(1., ((i - x) * (u - x) + (j - y) * (v - y)) / L)) if L else 0.
                if math.hypot(i - x - (u - x) * k, j - y - (v - y) * k) <= r + (s - r) * k: o.add((i, j))
    return o
def thinman(U, V, tall, stride=0., nod=0., lift=0., out=None):   # a thin man's shadow, it begins under the king's feet and runs along U, V across it; nod: the small head turns; lift: the angle the near arm leaves his side by; out: (elbow, wrist, how far) of the near arm
    k = min(1.1, tall / 31); W = .4 + .6 * k; z = min(10.6, 3.4 + tall * .22); g = min(1., .3 + .7 * k); sh = tall - z; hip = sh * .53; n = sh * .31
    def q(s, h, r=0): return U[0] * h + V[0] * s, U[1] * h + V[1] * s, r
    L = [(q(m * (2.6 + m * stride), 0, 1.), q(m * 1.2, hip, 1.15 * W)) for m in (-1, 1)] + [(q(m * 1.1, hip - 1, 1.1 * W), q(m * 2.3 * W, sh - 1, .9 * g)) for m in (-1, 1)] + [(q(0, hip, 1.1 * g), q(0, sh - 1, 1.5 * g))]
    L += [(q(0, sh + 1.4, 1.2), q(m * 5. * W, sh - .9, 1.)) for m in (-1, 1)] + [(q(0, sh, 1.1), q(nod * .4, tall - 5.4, 1.)), (q(nod, tall - 4.2 * g, 2.5 * g), q(nod * 1.3, tall - 2.6 * g, 2.7 * g))]
    for m in (-1, 1):
        a = lift if m < 0 else 0.; b = a * 1.3; S = (m * 5.2 * W, sh - 1.4); E = (S[0] + m * (2.3 + n * math.sin(a)), S[1] - n * math.cos(a)); H = (E[0] + m * (n * math.sin(b) - .9), E[1] - n * math.cos(b)); S, E, H = q(*S), q(*E), q(*H)
        if m < 0 and out: E, H = ((lerp(p[0], g[0], out[2]), lerp(p[1], g[1], out[2])) for p, g in zip((E, H), out))
        L += [((*S[:2], 1.), (*E[:2], .85)), ((*E[:2], .85), (*H[:2], .8)), ((*H[:2], 1.1 + .4 * (a > .5)), (*H[:2], 1.1 + .4 * (a > .5)))]
        if m < 0: w = H
    return L, w
def flatshade(o, U, tall):                            # flat n, a broken violet line along the edge away from him, and violet where the far end thins out
    px = {}
    for x, y in o:
        h = x * U[0] + y * U[1]
        thin = h > tall - 2.4 and (x + (1 if U[0] > 0 else -1), y) not in o
        px[x, y] = 'p' if thin or (x, y + 1) not in o and round(h) % 9 < 5 and h > 6 else 'n'
    return px
PALM = ("""nnn..
nnnnn
nnnnn
.nnn.""", """...nn....
..nnn....
nnnnnnn..
nnnnn..n.
nnnnnnn..
.nnnn..n.
..nnnn...""", """.....nnn.....
...nnn.......
..nnn.nnn....
nnnnnnn..nn..
nnnnnn.......
nnnnnnnnnn...
.nnnnn....nn.
..nnnnnnn....
...nn....nnn.
....nnnn.....
........nn...""")
def laidhand(x, y, wide, way=1):                      # his hand on the ground from the wrist on: shut, half open, open: four long fingers side by side, a bit bent, and a thumb
    g = PALM[min(2, int(wide * 2.99))]; n = len(g.split()); return {(round(x) + way * i, round(y) + j): c for (i, j), c in rows(0, -(n // 2), g).items()}
