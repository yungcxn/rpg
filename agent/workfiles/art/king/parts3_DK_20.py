# parts3_DK_20.py: what DK_20, DK_21, DK_23 share: a dressed man from three sides out of one table, a leaning head, limbs that reach
from parts3_DK_3 import *
from parts2_o import hemmed
from parts3_DK_1 import turnq
def man(fr, t, lv, P):                                # layers below his head, lower first; P: cape, coat, arm, leg by side
    d, walk, b = fr.dir, fr.act == 'walk', fr.bob; side = d == 'right'; k = 'SFB'[('right', 'down', 'up').index(d)]
    s0 = hang(fr, t, P.get('amp', 2.2) * (.7 + .15 * lv), .5); sw = (lambda v: -abs(s0(v)) - (1.5 * v if walk else 0)) if side else s0
    c = {}
    if lv in P['cape' + k]:
        c = cloth(P['cape' + k][lv], P['fold' + k], sw, b); cut_ = P['cut' + k].get(lv)
        if cut_: c = tongues(c, fingers(t, walk, *cut_), P['hem'][lv])
        c = biggest(c)
    lg = legs(fr, *P['leg']); s1 = hang(fr, t, 1., .3, .3)
    ck, fd = P['coat' + ('S' if side else 'F')][lv]; coat = cloth(ck, fd, (lambda v: -abs(s1(v)) * v) if side else (lambda v: s1(v) * v), b)
    if P.get('coathem'): coat = hemmed(coat, P['coathem'], 1)
    return dict(cape=c, legs=lg, coat=coat)
def lean(px, k, x0=-.5, y0=-11): return {(x + round(-k * (y - y0) * .6), y + round(k * (x - x0))): c for (x, y), c in px.items()}   # a head that sits askew: rows and columns slide
def reach(pts, w, tone, n=60):                        # a limb along points, w wide, tone(s, v)
    from parts_e import curve as line
    return ribbon(line(*pts), (lambda s: w) if not callable(w) else w, tone, n)
def fade(px, t, amount, seed=7):                      # cloth that comes apart towards its end: amount(x, y) 0 whole .. 1 gone, in clumps of 2 px
    o = {}
    for (x, y), c in px.items():
        a = amount(x, y); r = random.Random((x // 2) * 71 + ((y + t // 4) // 2) * 131 + seed).random()
        if r >= a: o[x, y] = c
    return o
