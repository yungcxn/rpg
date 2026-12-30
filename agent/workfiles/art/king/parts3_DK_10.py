# parts3_DK_10.py: what DK_10, DK_11, DK_12 share: a mass with a relief that takes light, petals, tones by light, a small coat
from parts3_DK_26 import *
from parts3_DK_1 import tongues, fingers, ringed, clock, biggest
from parts2_o import cloth, folds, hang
def rnd(*k): return random.Random(repr(k)).random()
def ell(cx, cy, rx, ry, rough=0., seed=0):            # the px of a lying oval with a soft uneven edge
    o = set()
    for x in range(math.floor(cx - rx - 3), math.ceil(cx + rx + 4)):
        for y in range(math.floor(cy - ry - 3), math.ceil(cy + ry + 4)):
            a = math.atan2((y - cy) / ry, (x - cx) / rx); k = 1 + rough * (math.sin(5 * a + seed) + .6 * math.sin(8 * a + 2.1 * seed))
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= k * k: o.add((x, y))
    return o
def relief(cells, bumps, tones='Wei p', cut=(.55, .12, -.32), edge='p'):    # bumps (x, y, rx, ry, high): lit from the upper left; tones light, body, shade, dark
    tones = tones.replace(' ', '')
    def h(x, y): return max([0] + [b * max(0, 1 - ((x - a) / rx) ** 2 - ((y - c) / ry) ** 2) ** .5 for a, c, rx, ry, b in bumps])
    o = {}
    for x, y in cells:
        d = h(x, y) - h(x - 1, y - 1); d = d * .8 + (h(x, y) - h(x, y - 1)) * .4
        if (x, y - 1) not in cells or (x - 1, y) not in cells and (x, y + 1) in cells: d += .25
        c = tones[0] if d > cut[0] else tones[1] if d > cut[1] else tones[2] if d > cut[2] else tones[3]
        if (x, y + 1) not in cells: c = edge
        o[x, y] = c
    return o
PETAL = ('.WW. WeeW .eei', '.We Weei .ip', 'We. eei .ei .ip', '.eW. ieee .ii.')      # a petal in the air, turned as it falls
def petal(x, y, k): return rows(round(x), round(y), PETAL[k % 4])
