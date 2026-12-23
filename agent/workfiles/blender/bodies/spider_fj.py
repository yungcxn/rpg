# the five later body sets of the spider (f to j), idle facing down and right, three levels, laid
# out of drawn parts like spider.py (its helpers are used), no blender: a leg of 2 px stays 2 px.
#   python3 agent/workfiles/blender/bodies/spider_fj.py [f1 g3 ..] -> scratch/bodies/spider_fj/
# facing down is drawn on x >= 32 and mirrored on 31.5; frames move by the tables of each set
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spider import Cell, LIGHT, ball, glyph, leg, rows  # noqa: E402

ART = "spider_fj"


def mirror(px):
    return {(63 - x, y): c for (x, y), c in px.items()}


def move(px, dx=0, dy=0):
    return {(x + dx, y + dy): c for (x, y), c in px.items()}


class Fig(Cell):
    def both(self, px, **more):
        self.put(px, **more)
        self.put(mirror(px), **more)

    # a leg on one side (n: its points) or on both
    def leg(self, pts, wide, tones, side=-1, both=False, **more):
        n = len(pts) - 1
        wide = wide if isinstance(wide, (tuple, list)) else (wide,) * n
        tones = tones if isinstance(tones, list) else [tones] * n
        if both:
            self.put(mirror(leg(pts, wide, tones, side, flip=True, **more)))
        self.put(leg(pts, wide, tones, side, **more))


# a bent round part: points and a radius each; bands: (from, to, ramp), shares of its length
def tube(pts, radii, ramp, cuts, bands=(), step=0.25):
    way, total = [], 0.0
    for (a, b), (r, q) in zip(zip(pts, pts[1:]), zip(radii, radii[1:])):
        n = math.dist(a, b)
        k = 0.0
        while k <= n:
            t = k / n
            way.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, r + (q - r) * t,
                        total + k))
            k += step
        total += n
    out = {}
    x0, x1 = min(p[0] for p in pts) - 9, max(p[0] for p in pts) + 9
    y0, y1 = min(p[1] for p in pts) - 9, max(p[1] for p in pts) + 9
    for y in range(int(y0), int(y1) + 1):
        for x in range(int(x0), int(x1) + 1):
            d, r, at, u, v = min((math.dist((x, y), w[:2]) / w[2], w[2], w[3], x - w[0], y - w[1])
                                 for w in way)
            if d > 1:
                continue
            n = u / r, v / r, math.sqrt(1 - d * d)
            tone = ramp
            for f, t, other in bands:
                if f <= at / total <= t:
                    tone = other
            t = sum(a * b for a, b in zip(n, LIGHT))
            out[x, y] = tone[sum(t > c for c in cuts)]
    ends = pts[0], pts[-1]
    nibs = [(x, y) for x, y in out if min(math.dist((x, y), e) for e in ends) > 2.5 and sum(
        q in out for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))) < 2]
    return {q: c for q, c in out.items() if q not in nibs}


# ---------------------------------------------------------------- f cross
F_HEAD = (0, 0, 1, 1, 1, 1, 0, 0)
F_BELLY = (0, 0, 0, 1, 1, 1, 1, 0)
SAND, DUSK = ("s", "o"), ("o", "u")
F_FACE = "..uuuu.. .uuuuuw. uuuuuuww uuWuuWww .uwkkww. .ee..ee."
F_SIDE = "..uuuu.. .uuuuuuw uuuuuWuw uuuuuuuw .wwuuwwe ....wkee"
F_HAIR = "u... uu.. .uuw ..uw", "..u .uw uuw"
F_COAT = ("uoss", (-0.35, 0.05, 0.85)), ("uoos", (-0.35, 0, 0.72)), ("wrro", (-0.35, 0, 0.72))


F_HOOK = ".W. .WW WW."


# a leg of a bar: straight; its hairs stand off its upper edge; at level 3 the outer half is dark
# and the foot ends in a pale hook
def bar(c, pts, n, lv, flip):
    turn, tones = mirror if flip else dict, SAND if n % 2 else DUSK
    band = [(0, 0.5, 1, ("r", "w")), (1, 0, 1, ("r", "w"))] if lv == 3 else []
    if lv > 1 and n in (0, 2):
        (x0, y0), (x1, y1) = pts[:2]
        for t in (0.52, 0.88) if n == 0 else (0.6, 0.92)[: 4 - lv]:
            x, y = round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)
            c.put(turn(rows(x - 2, y - 4, F_HAIR[0]) if n == 0 else rows(x, y - 3, F_HAIR[1])))
    if lv == 3:
        c.put(turn(rows(pts[-1][0], pts[-1][1] - 2, F_HOOK)), keep=True)
    c.put(turn(leg(pts, (2, 2), [tones] * 2, -1, band, (1, None), flip)))


def cross(lv, facing, i):
    c, dy, late = Fig(), F_HEAD[i], F_BELLY[i]
    if facing == "down":
        bars = [((33, 32), (46, 21), (49, 20)), ((34, 35), (49, 24), (52, 24)),
                ((34, 34), (49, 41), (52, 41)), ((33, 37), (45, 45), (48, 46))]
        for n, b in enumerate(bars):
            bar(c, b, n, lv, True)
            bar(c, b, n, lv, False)
        hull = ball(31.5, 27.5 + late, 5.4, 6.8, *F_COAT[lv - 1])
        c.put(hull)
        for y in (24, 28, 32):
            c.put({q: "k" for q in hull if q[1] == y + late}, line=False)
        c.put(rows(28, 34 + dy, F_FACE), keep=True)
        return c.grid()
    bars = [((33, 31), (46, 20), (49, 19)), ((32, 32), (50, 23), (53, 23)),
            ((32, 35), (50, 41), (53, 41)), ((33, 36), (46, 45), (49, 46))]
    for n, b in enumerate(bars):
        bar(c, b, n, lv, True)
        bar(c, b, n, lv, False)
    hull = ball(22.5, 33 + late, 7, 4.2, *F_COAT[lv - 1])
    c.put(hull)
    for x in (18, 22, 26):
        c.put({q: "k" for q in hull if q[0] == x}, line=False)
    c.put(rows(29, 31 + dy, F_SIDE), keep=True)
    return c.grid()


# ---------------------------------------------------------------- g rearing
G_SWAY = (0, 0, 1, 1, 0, 0, -1, -1)
G_TIPS = (-1, 0, 0, 1, 1, 0, 0, -1)
G_COAT = ("kwwu", (-0.2, 0.3, 0.75))
COAL, SHADE = ("u", "w"), ("w", "w")
PEACH = ("e", "o")
G_FACE = """...wuuwww...
            .wwuuuwwwww.
            wwuuuwwwwwww
            wwwWwwwwWwww
            wwwwWwwWwwww
            .wwwwkkwwww.
            ..rrrkkrrw..
            ..rrrkkrrw..
            ..rrrkkrrw..
            ..rrrkkrrw.."""
G_SIDE = """..wuuuw...
            .wuuuwwww.
            wwuuwwwWww
            wwwwwwwwWw
            wwwwwwwwww
            .wwwwwrrrr
            ...kwwrrrw
            .....krrrw
            ......krrw"""


# a raised leg, its hard hairs behind it
def raised(c, pts, wide, tones, side, far, lv, first, flip=False):
    turn = mirror if flip else dict
    (kx, ky), (tx, ty) = pts[1:]
    if lv == 3 and first and not far:
        for t in (0.05, 0.55, 1.05):
            x, y = round(kx + (tx - kx) * t), round(ky + (ty - ky) * t)
            c.put(turn(rows(x + 1 + (side > 0) * 2, y - 1, "..e uee")), keep=True)
    if lv > 1 and first:
        hook = ("W..", "eW.", ".ee") if side > 0 else ("..W", ".We", "ee.")
        dx = 1 if side > 0 else -4
        c.put(turn(rows(tx + dx, ty, " ".join(hook[::-1]))), keep=True)
    band = [(1, 0.3, (0.65, 0.55, 0.55)[lv - 1], PEACH)]
    c.put(turn(leg(pts, (2, wide), [tones, tones], side, () if far else band, (1, None), flip)))


def rearing(lv, facing, i):
    c, s, t = Fig(), G_SWAY[i], G_TIPS[i]
    wide = 2 if lv == 1 else 3
    if facing == "down":
        c.leg([(35, 38), (45, 34), (50, 45)], 2, SHADE, both=True)
        c.leg([(35, 41), (41, 37), (43, 46)], 2, COAL, both=True)
        c.put(ball(31.5, 40, 6.6, 5.8, *G_COAT))
        for hip, knee, tip in ((36, 34), (46, 29), (45, 20)), ((34, 31), (39, 26), (37, 20)):
            for k in (-1, 1):
                pts = [(hip[0] + s * k, hip[1]), (knee[0] + s * k, knee[1]),
                       (tip[0] + t * k, tip[1])]
                raised(c, pts, wide, COAL, -1, False, lv, hip[0] == 36, k < 0)
        c.put(ball(31.5 + s, 33, 5.6, 5, *G_COAT))
        c.put(rows(26 + s, 28, G_FACE), keep=True)
        for k in (-1, 1) if lv > 1 else ():
            px = rows(36 + s * k, 36, "ee. .WW ..W" if lv == 2 else "ee.. eWW. ..WW ...W")
            c.put(mirror(px) if k < 0 else px, keep=True)
    else:
        c.leg([(27, 38), (37, 38), (41, 45)], 2, SHADE, 1)
        c.leg([(18, 38), (9, 35), (6, 45)], 2, SHADE, 1)
        raised(c, [(33 + s, 34), (38 + s, 27), (36 + t, 20)], wide, SHADE, 1, True, lv, False)
        raised(c, [(28 + s, 31), (24 + s, 26), (27 + t, 20)], wide, SHADE, 1, True, lv, False)
        c.put(ball(15, 40, 6.4, 5.4, *G_COAT))
        c.put(ball(26, 36, 6.4, 4.6, "kwww", G_COAT[1], 2, -45))
        c.leg([(24, 39), (30, 39), (32, 46)], 2, COAL, 1)
        c.leg([(20, 40), (16, 39), (14, 46)], 2, COAL, 1)
        raised(c, [(29 + s, 38), (47 + s, 33), (47 + t, 21)], wide, COAL, -1, False, lv, True)
        c.put(rows(27 + s, 26, G_SIDE), keep=True)
        if lv > 1:
            c.put(rows(37 + s, 32, "eWW ..W" if lv == 2 else "eWW. ..WW ...W"), keep=True)
        raised(c, [(37 - s, 34), (46 - s, 30), (45 - t, 20)], wide, COAL, -1, False, lv, True,
               True)
    return c.grid()


# ---------------------------------------------------------------- h sickle
H_HEAD = (0, 0, 1, 1, 1, 0, 0, 0)
H_BELLY = (0, 0, 0, 1, 1, 1, 0, 0)
H_JAWS = (0, 0, 0, 1, 1, 1, 0, 0)
WINE, GLOOM = ("r", "w"), ("w", "w")
H_COAT = ("kwrr", (-0.3, 0.45, 0.8))
H_FACE = "..wwww.. .rrwwww. rrwwwwww wswwwwsw wwswwsww .wwwwww. ..wkkw.."
H_SIDE = "..wwww.. .rrwwww. rrwwwwww wwwwwsww wwwwwwsw .wwwwwww ...wwwww"
H_BONE = ("ooss", (-0.6, -0.4, 0.8))
H_SPUR = "..W .WW ee.", "...W ..WW .WWe eee."


# a jaw: a crescent that thins to its point; teeth: spots on it and a px or two inward
def jaw(c, arc, lv, ramp, teeth=(), turn=dict, thin=1):
    r = (1.3, 1.8, 2.2)[lv - 1] * (thin if lv > 1 else 1)
    px = tube(arc, [r, r, r, *[r * 0.85] * (len(arc) - 4), 0.7], ramp, H_BONE[1])
    for x, y, text in teeth:
        px = {**rows(x, y, text), **px}
    c.put(turn(px), keep=True)


def sickle(lv, facing, i):
    c, dy, late, gape = Fig(), H_HEAD[i], H_BELLY[i], H_JAWS[i]
    if facing == "down":
        if lv > 1:
            c.both(rows(42, 18, H_SPUR[0]), keep=True)
        if lv == 3:
            c.both(rows(46, 21, H_SPUR[1]), keep=True)
        c.leg([(35, 31), (41, 21), (48, 32)], 2, GLOOM, both=True)
        c.leg([(35, 32), (45, 25), (52, 38)], 2, WINE, both=True)
        c.leg([(35, 34), (47, 30), (53, 43)], 2, GLOOM, both=True)
        c.leg([(35, 35), (46, 34), (49, 46)], 2, WINE, both=True)
        c.put(ball(31.5, 27 + late, 6.6, 6, *H_COAT))
        x = 34 + gape
        arc = [(35, 37 + dy), (x + 5, 35 + dy), (x + 9, 38 + dy), (x + 8, 41), (x + 4, 44)]
        teeth = ((), ((x + 4, 40, "WWW .WW"),),
                 ((x + 4, 39, "WWW .WW"), (x + 11, 34, "...W ..WW ssW. ss..")))
        for turn in (dict, mirror):
            jaw(c, arc, lv, H_BONE[0], [(a, b + dy, text) for a, b, text in teeth[lv - 1]], turn)
        c.put(rows(28, 32 + dy, H_FACE), keep=True)
    else:
        if lv > 1:
            c.put(rows(9, 20, H_SPUR[0], True), keep=True)
        if lv == 3:
            c.put(rows(17, 18, H_SPUR[1], True), keep=True)
        for q in ([(24, 33), (12, 23), (7, 41)], [(25, 32), (21, 21), (16, 41)],
                  [(28, 33), (30, 21), (33, 41)], [(29, 33), (36, 25), (37, 40)]):
            c.leg(q, 2, GLOOM, 1)
        c.put(ball(17, 31 + late, 7, 5.6, *H_COAT))
        c.put(ball(26, 35, 4.6, 3.6, *H_COAT))
        x, y = 36, dy
        up, low = y - gape, gape
        far = [(x, 35 + y), (x + 4, 30 + up), (x + 9, 28 + up), (x + 14, 31 + up)]
        near = [(x, 37 + y), (x + 4, 40 + low), (x + 9, 41 + low), (x + 14, 38 + low)]
        teeth = ((), ((6, 31, "sWW ..W"),), ((6, 31, "sWW ..W"), (10, 25, "..W .WW ss.")))
        jaw(c, far, lv, "uoos", [(x + a, b + up, text) for a, b, text in teeth[lv - 1]], thin=0.8)
        jaw(c, near, lv, H_BONE[0], [(x + 6, 37 + low, "..W sWW")] if lv > 1 else (), thin=0.8)
        c.put(rows(29, 32 + dy, H_SIDE), keep=True)
        for q in ([(23, 37), (12, 34), (9, 46)], [(24, 38), (18, 37), (17, 46)],
                  [(27, 38), (25, 40), (25, 46)], [(29, 38), (33, 40), (33, 46)]):
            c.leg(q, 2, WINE, 1)
    return c.grid()


# ---------------------------------------------------------------- i stalker
I_SINK = (0, 1, 1, 1, 1, 0, 0, 0)
I_TUFT = (0, 0, 1, 1, 1, 1, 0, 0)
SKY, NIGHT = ("b", "n"), ("n", "n")
I_COAT = ("knnb", (-0.2, 0.35, 0.8))
I_FACE = """..bbbbnnnnnnnnnn..
            .bbbbnnnnnnnnnnnn.
            bbbnnnnnnnnnnnnnnn
            bbnnnnnnnnnnnnnnnn
            kkkkkknnnnnnkkkkkk
            nnnkkkkkkkkkkkknnn
            nnnWkWWkkkkWWkWnnn
            nnnkkkkkkkkkkkknnn
            .nnnnnnnnnnnnnnnn.
            ..nnyyyykkyyyynn..
            ...nyybbkkyybbn...
            ....ybbbkkybbb....
            ....bbbb..bbbb...."""
I_SIDE = """..bbbbbnnnnnn...
            .bbbbbnnnnnnnnn..
            bbbbbnnnnnnnnnnnn
            bbbbnnnnnnnnnnnnnn
            bbbnnnnnnnnnnnnnnn
            bbnnnnnnnkkkkkkkk.
            nnnnnnnnkkkkkkkk.
            nnnnnnnnkkWkWWk.
            nnnnnnnnnkkkkkk.
            .nnnnnnnnnnnnnn.
            ..nnnnnnnnyyyyy.
            ....nnnnnnyybbb.
            ..........ybbbb.
            ..........bbbb.."""
I_HORN = (".....b ....bb ...bbn ..bnn. .bnnn. bnnn.. nnn...",
          ".......b ......bb .....bbn ....bbn. ..bbnn.. .bbnnn.. .bnnn... bnnn.... nnn.....")
I_CHEVRON = "...yy... .yyyyyy. yyy..yyy"
I_FANG = "kWWk kkWk ..k."


# the front leg: plain, stout, then in a heavy fringe like a boot
def foreleg(c, x, y, lv, flip=False, side_on=False):
    turn = mirror if flip else dict
    wide = (4, 5, 5)[lv - 1]
    px = leg([(x - 1, y), (x + 1, y - 1), (x, 46)], (wide, wide), [SKY, SKY], -1, (), (1, None),
             flip)
    if lv == 3:
        boot = "..bbnnn. .bbbnnnn bbbbnnnn bbbnnnnn bbbnnnnn .bbnnnn. .yybbb.. ..bnn..."
        if side_on:
            boot = "..bbnnnn .bbbnnnn bbbbnnnn bbbnnnnn bbbnnnnn .bbnnnnn .yybbbb. ..bnn..."
        px = {**px, **rows(x - 4, y, boot)}
    c.put(turn(px))


def stalker(lv, facing, i):
    c, dy, late = Fig(), I_SINK[i], I_TUFT[i]
    if facing == "down":
        c.put(ball(31.5, 29 + late, 5.6, 3.6, *I_COAT))
        if lv == 3:
            c.put(rows(28, 26 + late, I_CHEVRON), line=False)
        c.leg([(36, 34 + dy), (47, 30 + dy), (51, 42)], 2, NIGHT, both=True)
        c.leg([(38, 38 + dy), (46, 35 + dy), (47, 45)], 2, SKY, both=True)
        c.leg([(35, 40), (36, 42), (35, 45)], 2, NIGHT, both=True)
        if lv > 1:
            c.both(rows(37, (26, 24)[lv - 2] + late, I_HORN[lv - 2]))
        c.put(rows(23, 30 + dy, I_FACE), keep=True)
        if lv == 3:
            c.both(rows(32, 43 + dy, I_FANG), line=False, keep=True)
        for flip in (True, False):
            foreleg(c, 41 + (lv > 1), 38 + dy, lv, flip)
    else:
        c.leg([(40, 38 + dy), (45, 37 + dy), (46, 45)], (3, 4, 4)[lv - 1], NIGHT, 1)
        c.leg([(24, 36 + dy), (18, 32 + dy), (14, 45)], 2, NIGHT, 1)
        c.put(ball(21, 35 + late, 5.4, 4.6, *I_COAT))
        if lv == 3:
            c.put(rows(18, 31 + late, ".yyyy. yyyyyy yy..yy"), line=False)
        c.leg([(28, 38 + dy), (22, 36 + dy), (20, 46)], 2, SKY, 1)
        if lv > 1:
            x, y, text = 39, (25, 24)[lv - 2] + late, I_HORN[lv - 2]
            c.put({q: "n" for q in rows(x, y, text)})
            c.put(rows((25, 22)[lv - 2], y, text, True))
        c.put(rows(26, 27 + dy, I_SIDE), keep=True)
        c.leg([(31, 38 + dy), (25, 38 + dy), (25, 46)], 2, SKY, 1)
        if lv == 3:
            c.put(rows(36, 41 + dy, I_FANG), line=False, keep=True)
        foreleg(c, 34 - 2 * (lv == 3), 38 + dy, lv, side_on=True)
        c.put({(36, 37 + dy): "k"}, line=False)
    return c.grid()


# ---------------------------------------------------------------- j horned
J_SINK = (0, 1, 1, 1, 0, 0, 0, 0)
J_SHELL = (0, 0, 1, 1, 1, 0, 0, 0)
BARK, SOOT = ("u", "w"), ("w", "w")
J_COAT = ("ueWW", (-0.35, 0.12, 0.8))
J_HORN = ("kwwu", (-0.45, 0.2, 0.5))
J_TIP = "wrro", "wroo"
J_GLOW = (0, 0, 0, 1, 1, 1, 0, 0)
J_FACE = "..uuuu.. .uuuuuw. uuuuuuww uusuusww .uwkkww. ..e..e.."
J_SIDE = "..uuu... .uuuuuw. uuuuuusw uuuuuuuw .wwwwuuw .....kee"


def horn(pts, lv, r, glow=0):
    bands = [(0.7, 1, J_TIP[glow])] if lv == 3 else []
    if lv > 1:
        bands.append((0, 0.32, "ueeW"))
    return tube(pts, [r, r, r, r * 0.75, 0.8], *J_HORN, bands)


# the back: horns and bone in one piece, the bone in plates that lap toward the head; seams: how far
# each plate's edge lies from the front edge (at: the hull's front edge in its middle)
def shell(hull, facing, horns, seams, at):
    front = {}
    for x, y in hull:
        front[y] = max(front.get(y, 0), x)
    for (x, y), tone in list(hull.items()):
        off = front[y] - x if facing == "right" else round(at - 0.04 * (x - 31.5) ** 2 - y)
        if off in seams:
            hull[x, y] = "u"
        elif off - 1 in seams and tone == "W":
            hull[x, y] = "e"
    return {**horns, **hull}


def horned(lv, facing, i):
    c, dy, late = Fig(), J_SINK[i], J_SHELL[i]
    r = (2.0, 2.4, 2.8)[lv - 1]
    if facing == "down":
        c.leg([(36, 38), (47, 34), (52, 44)], 2, SOOT, both=True)
        c.leg([(36, 39), (45, 37), (48, 45)], 2, BARK, both=True)
        arc = [[(5, 31), (10, 30), (13.5, 28), (15, 26), (15, 22.5)],
               [(5, 31), (11, 30), (15, 27), (16.5, 23), (14, 20)],
               [(5, 32), (11, 31.5), (16, 28), (17, 22.5), (11, 19.8)]][lv - 1]
        horns = {}
        for k in (-1, 1):
            horns.update(move(horn([(31.5 + k * x, y) for x, y in arc], lv, r, J_GLOW[i]), 0, late))
        c.put(shell(ball(31.5, 32 + late, 8.4, 5, *J_COAT, 2.6), facing, horns, (3, 6), 37 + late))
        c.leg([(35, 40), (41, 39), (43, 46)], 2, BARK, both=True)
        c.leg([(34, 42), (37, 42), (37, 46)], 2, BARK, both=True)
        c.put(rows(28, 37 + dy, J_FACE), keep=True)
    else:
        for q in ([(33, 38), (43, 33), (49, 44)], [(32, 38), (37, 33), (41, 44)],
                  [(28, 38), (24, 34), (21, 44)], [(27, 38), (15, 34), (9, 44)]):
            c.leg(q, 2, SOOT, 1)
        arc = [[(0, 0), (4, -1), (7, -3.5), (8, -6.5), (7.5, -9)],
               [(0, 0), (5, -1), (8.5, -4), (9.5, -8), (8.5, -11)],
               [(0, 0), (5, -1), (9.5, -4), (11, -8), (12.5, -11)]][lv - 1]
        far = move(horn([(22 + x, 30 + y) for x, y in arc], lv, r, J_GLOW[i]), 0, late)
        near = move(horn([(11 + x, 31 + y) for x, y in arc], lv, r, J_GLOW[i]), 0, late)
        near = {q: k for q, k in near.items() if q[0] > 15}
        c.put(far)
        near.update({q: k for q, k in far.items() if k in "eW"})
        c.put(shell(ball(19, 33 + late, 8.6, 5, *J_COAT, 2.1, 6), facing, near, (4, 9), 0))
        c.put(rows(31, 32 + dy, J_SIDE), keep=True)
        for q in ([(33, 40), (42, 38), (45, 46)], [(31, 40), (35, 39), (37, 46)],
                  [(29, 40), (25, 38), (25, 46)], [(28, 40), (18, 38), (14, 46)]):
            c.leg(q, 2, BARK, 1)
    return c.grid()


SETS = dict(f=cross, g=rearing, h=sickle, i=stalker, j=horned)

if __name__ == "__main__":
    for key in sys.argv[1:] or [s + n for s in SETS for n in "123"]:
        for facing in ("down", "right"):
            cells = [SETS[key[0]](int(key[1]), facing, i) for i in range(8)]
            glyph.save(cells, ART, f"{key[0]}_{facing}_{key[1]}")
