# rig.py: the nightmare from its joints. A pose is written once in units of the giant (64); every size has its
# own thickness, head, strands and fingers, so each is drawn in its own pixels and none is a scaled picture.
from pen import *
SIZE = {  # upper arm, forearm, head w, head h, chest, strands, strand r, fingers, finger length, locks
 64: (2.7, 1.9, 6.6, 9.4, 7.0, 6, 2.3, 4, 12, 3), 52: (2.4, 1.7, 5.9, 8.0, 6.0, 5, 2.1, 4, 10, 3),
 36: (1.8, 1.4, 4.9, 6.2, 4.4, 4, 1.7, 3, 7.5, 2), 24: (1.3, 1.0, 3.9, 4.6, 3.0, 3, 1.3, 3, 5, 1),
 16: (0.8, 0.7, 3.2, 3.5, 1.5, 2, 0.7, 2, 3, 0)}
POSE = {  # ch chest, be belly, hd head, tl its tilt in degrees, jw jaw 0..1; near arm n1 n2 nw, far arm f1 f2 fw;
          # na fa the way the fingers point in degrees (90 down, 0 ahead), sp their spread, wd the hem's width
 'stand': dict(ch=(0, -51), be=(-4, -32), hd=(13, -41), tl=24, jw=0, n1=(14, -61), n2=(25, -37), nw=(18, -14), na=88,
               f1=(-15, -60), f2=(-23, -36), fw=(-14, -13), fa=92, sp=22, wd=11),
 'down':  dict(ch=(0, -51), be=(0, -32), hd=(2, -40), tl=20, jw=0, n1=(15, -61), n2=(25, -36), nw=(17, -14), na=90,
               f1=(-15, -60), f2=(-25, -38), fw=(-19, -14), fa=90, sp=22, wd=11),
 'heel':  dict(ch=(0, -46), be=(0, -28), hd=(1, -45), tl=12, jw=0, n1=(11, -46), n2=(17, -28), nw=(13, -6), na=90,
               f1=(-11, -46), f2=(-17, -29), fw=(-14, -7), fa=90, sp=30, wd=9),
 'up':    dict(ch=(-3, -52), be=(-5, -32), hd=(9, -47), tl=-14, jw=.8, n1=(12, -67), n2=(6, -85), nw=(20, -93), na=42,
               f1=(-17, -62), f2=(-23, -82), fw=(-10, -92), fa=50, sp=20, wd=10),
 'coil':  dict(ch=(-7, -50), be=(-7, -31), hd=(1, -48), tl=-24, jw=1, n1=(3, -68), n2=(-6, -86), nw=(4, -97), na=20,
               f1=(-20, -61), f2=(-27, -80), fw=(-15, -93), fa=30, sp=16, wd=9),
 'whip':  dict(ch=(6, -48), be=(-2, -30), hd=(18, -42), tl=10, jw=1, n1=(22, -62), n2=(46, -58), nw=(62, -36), na=40,
               f1=(16, -58), f2=(38, -50), fw=(54, -30), fa=45, sp=12, wd=12),
 'slam':  dict(ch=(10, -44), be=(0, -28), hd=(24, -36), tl=36, jw=1, n1=(30, -52), n2=(52, -20), nw=(74, -6), na=6,
               f1=(20, -46), f2=(40, -14), fw=(62, -5), fa=4, sp=26, wd=14),
 'drag':  dict(ch=(6, -47), be=(-2, -30), hd=(20, -36), tl=40, jw=.3, n1=(22, -58), n2=(38, -32), nw=(40, -8), na=70,
               f1=(8, -56), f2=(18, -34), fw=(22, -9), fa=75, sp=22, wd=13),
}
def parts(pts):  # the pieces that hang together
    pts = set(pts)
    while pts:
        run = [pts.pop()]; got = set(run)
        while run:
            x, y = run.pop()
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q in pts: pts.discard(q); got.add(q); run.append(q)
        yield got
def whole(px):  # no pinhole in the black, no crumb beside it, no lone fleck of light
    xs, ys = [x for x, _ in px], [y for _, y in px]; x0, x1, y0 = min(xs) - 1, max(xs) + 1, min(ys) - 1
    for g in parts((x, y) for x in range(x0, x1 + 1) for y in range(y0, 0) if (x, y) not in px):
        if len(g) < 9 and all(x0 < x < x1 and y0 < y for x, y in g) and max(y for _, y in g) < -3:
            for q in g: px[q] = 'k'
    for g in sorted(parts(px), key=len)[:-1]:
        for q in g: del px[q]
    for g in parts(q for q, c in px.items() if c == 'n'):
        if len(g) < 4:
            for q in g: px[q] = 'k'
    return px
def mix(a, b, t):
    f = lambda p, q: tuple(m + (n - m) * t for m, n in zip(p, q)) if isinstance(p, tuple) else p + (q - p) * t
    return {k: f(a[k], b[k]) for k in a}
def draw(H, pose, t=0, eyes=(1, 1), sag=0, light=1):
    """t the drip's phase, sag 0..1 sinks it into its own dark, light -1 when the cell is flipped after"""
    P = POSE[pose] if isinstance(pose, str) else pose; k = H / 64; p = Pen(); wx = k * {24: 1.15, 16: 1.45}.get(H, 1)
    ra, rf, hw, hh, rc, ns, rs, nf, fl, nl = SIZE[H]
    J = lambda q: (q[0] * wx * (1 + .12 * sag), q[1] * k * (1 - .22 * sag))
    def lit(pts, f=.5):
        p.limb('n', *[(x - light * r * .42, y - r * .42, max(r * f, .5)) for x, y, r in pts])
    def arm(sh, e1, e2, w, ang, near):
        run = [(*sh, ra * 1.25), (*e1, ra * .85), (*e2, rf), (*w, rf * .8)]
        for i in range(nl):  # locks hang from the bones, longest by the shoulder
            q = (i + .6) / (nl + .2); a, b = (e1, e2) if q > .45 else (sh, e1); u = (q - .45) / .55 if q > .45 else q / .45
            x, y = a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u; L = (15 - 3 * i) * k + 2
            p.tuft('k', x, y, math.sin(t + i * 1.7 + near) * 2 * k, L, 6 * k + 1)
        p.limb('k', *run)
        for i in range(nf):
            a = math.radians(ang + (i - (nf - 1) / 2) * P['sp']); b = a + math.radians(18 if i > (nf - 1) / 2 else -18) * .4
            mx, my = w[0] + math.cos(a) * fl * .5, w[1] + math.sin(a) * fl * .5
            tip = (mx + math.cos(b) * fl * .5, min(my + math.sin(b) * fl * .5, -1))
            p.limb('k', (*w, rf * .8), (mx, min(my, -1.5), rf * .55), (*tip, .5))
        if near and H > 16: lit(run[:3]); lit([run[2], run[3]], .45)
    ch, be, hd = J(P['ch']), J(P['be']), J(P['hd'])
    arm((ch[0] - 3 * k, ch[1] + 1), *[J(P[q]) for q in ('f1', 'f2', 'fw')], P['fa'], 0)
    wd = P['wd'] * k * (.7 if H == 16 else 1) * (1 + .5 * sag) + .6
    for i in range(ns):  # the mantle runs out in strands into the dark on the ground
        u = i / (ns - 1) * 2 - 1; s = math.sin(t + i * 2.1); x0 = be[0] + u * rc * .75
        x1 = be[0] * .6 + u * wd + s * 1.4 * k; foot = -1 if (i + 1) % 3 else -1 - (2.5 + 2 * s) * k
        p.limb('k', (x0, be[1], rs * 1.3), ((x0 + x1) / 2 + s * .5, be[1] * .5, rs), (x1, foot, max(rs * .55, .6)))
        if foot == -1 and H > 16: p.disc('k', x1, -.6, rs * 1.5 + s * .5, 1.2)
    p.limb('k', (ch[0], ch[1], rc), (be[0], be[1], rc * .92), (be[0] * .9, be[1] * .62, rc * .6))
    p.disc('k', ch[0] - 1 * k, ch[1] - 2.5 * k, rc * 1.1, rc)
    for i in range(3 if H > 24 else 0):  # torn edges down both sides
        u = (i + .4) / 3; x, y = ch[0] + (be[0] - ch[0]) * u, ch[1] + (be[1] - ch[1]) * u
        for g in (-1, 1): p.tuft('k', x + g * rc * .8, y, g * (4 + math.sin(t + i * 2 + g)) * k, (9 - i) * k, 7 * k)
    if H > 16:  # the light runs down it in locks of unequal length
        for i, (o, a, b) in enumerate(((-.55, -.25, .95), (-.1, -.45, .45), (.3, -.3, .1))[:3 if H > 36 else 2]):
            f = lambda u, off: (ch[0] + (be[0] - ch[0]) * u + light * off * rc, ch[1] + (be[1] - ch[1]) * u)
            p.limb('n', (*f(a, o), rc * .2), (*f((a + b) / 2, o - .05), rc * .17), (*f(b, o - .12), .5))
    arm((ch[0] + 2 * k, ch[1] - 1), *[J(P[q]) for q in ('n1', 'n2', 'nw')], P['na'], 1)
    a = math.radians(P['tl']); c, s = math.cos(a), math.sin(a)  # the head hangs off a slack neck
    q = lambda x, y: (hd[0] + x * c - y * s, hd[1] + x * s + y * c)
    top = q(0, -hh * .8); p.limb('k', (ch[0] + 1 * k, ch[1] - 2 * k, ra * 1.2), ((ch[0] + top[0]) / 2 + 2 * k, min(ch[1], top[1]) - 1.5 * k, ra), (*top, ra))
    def inside(i, j, sc, ox=0, oy=0):
        dx, dy = i - ox, j - oy; x, y = dx * c + dy * s, -dx * s + dy * c
        return (x / (hw * sc * (1 - .3 * max(0, y / hh)))) ** 2 + (y / (hh * sc)) ** 2 <= 1
    for j in range(-12, 13):
        for i in range(-12, 13):
            if inside(i, j, 1):
                rim = H > 24 and inside(i, j, .86) and not inside(i, j, .95, light * hw * .34, hh * .3)
                p.px[round(hd[0]) + i, round(hd[1]) + j] = 'n' if rim else 'k'
    dark = Cell(ink(whole({q: c for q, c in p.px.items() if q[1] < 0}))); g = {}
    hx, hy = round(hd[0]), round(hd[1]); big = 2 if H > 36 else 1
    if P['jw'] > .15 and H > 16:  # the mouth: a long slit that tears open, red inside
        m = Pen(); y0, y1 = hh * .2, hh * (.2 + .58 * P['jw']); w = max(hw * .2 * P['jw'], .5)
        m.limb('r', (*q(0, y0), .5), (*q(0, y0 + (y1 - y0) * .6), w), (*q(0, y1), .5)); g.update(m.px)
    ex, ey = hw * .5, hh * .2
    for on, sx, sy in ((eyes[0], -1, 0), (eyes[1], 1, 0)):
        x, y = q(sx * ex, -ey); x, y = round(x - (big - 1) / 2), round(y - (big - 1) / 2)
        if H <= 24: x, y = hx + (-2 if sx < 0 else 2) + (1 if H == 24 else 1), hy + (-1 if (sx < 0) == (P['tl'] > 0) else 0)
        for i in range(big):
            for j in range(big): g[x + i, y + j] = 'W' if on else 'k'
    return dark, Cell(g, True)
def put(s, d, x, y, flip=False, lift=0, shadow=True, z=0):
    s.put(d[0], x, y, flip=flip, lift=lift, shadow=shadow, z=z); s.put(d[1], x, y, flip=flip, lift=lift, shadow=False, z=z + .01)
