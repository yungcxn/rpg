# the eight sets of r6_spider: Low (base.py, untouched) and one gimmick each, laid on as layers of its own
#   python3 sets.py [a1 ..]
import math
import sys
import base  # noqa: F401
from spider import BELLY, HEAD, SETS, ball, figure, glyph, rows

G = {}


def put(c, px, down, line=True, keep=True):
    c.put(px, line=line, keep=keep)
    if down:
        c.put({(63 - x, y): k for (x, y), k in px.items()}, line=line, keep=keep)


# a tapering stroke along a bezier: w = widths along it, tones = across it from its left to its right side
# (seen along its way), tip = (share from, colour)
def stroke(pts, w, tones, tip=None):
    def at(t):
        q = [tuple(p) for p in pts]
        while len(q) > 1:
            q = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for a, b in zip(q, q[1:])]
        return q[0]
    n = 90
    line = [at(k / n) for k in range(n + 1)]
    out = {}
    xs, ys = [p[0] for p in line], [p[1] for p in line]
    for y in range(int(min(ys)) - 5, int(max(ys)) + 6):
        for x in range(int(min(xs)) - 5, int(max(xs)) + 6):
            k = min(range(n + 1), key=lambda k: (line[k][0] - x) ** 2 + (line[k][1] - y) ** 2)
            t = k / n
            i = t * (len(w) - 1)
            j = min(int(i), len(w) - 2)
            wide = max(0.55, (w[j] + (w[j + 1] - w[j]) * (i - j)) / 2)
            d = math.hypot(line[k][0] - x, line[k][1] - y)
            if d > wide:
                continue
            a, b = line[max(0, k - 1)], line[min(n, k + 1)]
            s = (b[0] - a[0]) * (y - line[k][1]) - (b[1] - a[1]) * (x - line[k][0])
            u = (math.copysign(d, s) / wide + 1) / 2
            out[x, y] = tones[min(len(tones) - 1, int(u * len(tones)))]
            if tip and t >= tip[0]:
                out[x, y] = tip[1]
    return out


# drawn px laid on
def iron(spots, down, on=None):
    def fn(c, i):
        for x, y, text, *one in spots:
            put(c, rows(x, y + (on[i] if on else 0), text), down and not one)
    return fn


def hump(x, y, rx, ry, fur):
    def fn(c, i):
        c.put(ball(x, y + BELLY[i], rx, ry, "kwwu", (-0.35, 0.35, 0.86), 2.0, 0, fur), keep=True)
    return fn


def both(*fns):
    def fn(c, i):
        for f in fns:
            f(c, i)
    return fn


# ---- a brood ----
YOUNG = {"o": ".oo.|ouuo|{0}uu{0}", "c": ".oo.|ouuw|uuuw"}


# one of the young: 5 x 4 px, two eyes or none, and its legs as ink past the rim
def young(c, x, y, eyes, look, out=0):
    body = rows(x, y, look.replace("E", "W" if eyes else look[0]).replace("|", " "))
    for a, b in {-1: ((-2, 0), (-1, 2), (-2, 3)), 1: ((6, 0), (5, 2), (6, 3)), 0: ()}[out]:
        c.put({(x + a, y + b): "k"}, line=False, keep=True)
    c.put(body, keep=True)


LOOK = ".oou.|ouuuw|uEuEw"
LOOK2 = ".oou.|ouuuw|wuEuE"


def brood(spots, look):
    def fn(c, i):
        for k, (x, y, out, still) in enumerate(spots):
            opened = still or (i + k * 3) % 8 < 5
            young(c, x, y + BELLY[i], opened, look, out)
    return fn


G["a1"] = dict(down=dict(mid=brood([(29, 31, 0, 1), (25, 33, -1, 1), (33, 33, 1, 0)], LOOK)),
               right=dict(mid=brood([(23, 32, 0, 1), (19, 34, -1, 1), (27, 34, 0, 0)], LOOK2)))
G["a2"] = dict(
    down=dict(mid=brood([(26, 24, -1, 0), (32, 24, 1, 1), (23, 27, -1, 1), (29, 27, 0, 1), (35, 27, 1, 0), (26, 30, 0, 0),
                         (32, 30, 0, 1)], LOOK)),
    right=dict(mid=brood([(20, 25, -1, 0), (26, 25, 1, 1), (17, 28, -1, 1), (23, 28, 0, 1), (29, 29, 1, 0), (20, 31, 0, 0),
                          (26, 32, 0, 1)], LOOK2)))
G["a3"] = dict(
    down=dict(mid=both(hump(29.5, 19, 9, 7, None), brood([(27, 10, 0, 0), (33, 12, 1, 1), (22, 13, -1, 1), (28, 14, 0, 1), (37, 16, 1, 0), (18, 16, -1, 0), (24, 17, 0, 0),
                         (31, 17, 0, 1), (20, 20, -1, 1), (26, 21, 0, 1), (32, 21, 0, 0), (38, 20, 1, 1)], LOOK)),
              ruff=brood([(23, 25, 0, 1), (35, 24, 0, 0)], LOOK),
              top=brood([(13, 24, -1, 1), (45, 23, 1, 0), (47, 29, 1, 1)], LOOK)),
    right=dict(mid=both(hump(16, 22, 9.4, 7, None), brood([(14, 13, 0, 0), (9, 16, -1, 1), (19, 15, 1, 1), (5, 20, -1, 0), (13, 17, 0, 1), (23, 19, 0, 1),
                          (17, 20, 0, 0), (10, 21, 0, 0), (6, 25, -1, 1), (22, 23, 0, 0), (15, 24, 0, 1), (11, 27, 0, 1), (18, 28, 0, 0)], LOOK2)),
               ruff=brood([(29, 20, 0, 1), (27, 25, 0, 0)], LOOK2),
               top=brood([(46, 21, 1, 1), (19, 36, 1, 0)], LOOK2)))

# ---- b silk ----
THREAD = ("W", "y")


# thread wound round a leg: what of the figure lies in the box, but its ink, in turns of white
def wraps(boxes, down):
    def fn(c, i):
        for x, y, w, h in boxes:
            for m in ((0, 1) if down else (0,)):
                for a in range(x, x + w):
                    for b in range(y, y + h):
                        q = (63 - a if m else a, b)
                        if c.px.get(q, "k") != "k":
                            c.px[q] = "Wy"[(b - y + a - x) % 3 == 2]
    return fn


# a wrapped bundle, a man's length: head, shoulders, legs, toes up; white on top, blue below, dark turns of thread
def cocoon(y, head, pts, w, toes, step=4):
    def fn(c, i):
        px = {**stroke(pts, w, "W"), **ball(*head, "W", ())}
        for q in toes:
            px[q] = "W"
        out = {}
        for a in {a for a, b in px}:
            col = sorted(b for x, b in px if x == a)
            for k, b in enumerate(col):
                f = (k + 0.5) / len(col)
                out[a, b + BELLY[i]] = "W" if f < 0.5 else "y" if f < 0.76 else "b"
        for (a, b), k in list(out.items()):
            if (a + (b - y - BELLY[i]) // 2) % step == 0 and math.hypot(a - head[0], b - BELLY[i] - head[1]) > head[2] - 1:
                out[a, b] = "b" if k != "b" else "n"
        c.put(out)
    return fn


# a thread that hangs: one px, its shade beside it, its end wound silk; it swings a px in the idle
def hang(spots, down):
    def fn(c, i):
        for x, y, n in spots:
            w = (0, 0, 0, 1, 1, 1, 0, 0)[i]
            for m in ((0, 1) if down else (0,)):
                for k in range(n):
                    a = x + (w if k > n // 2 else 0)
                    c.put({(63 - a if m else a, y + k): "W"}, line=False, keep=True)
                    for b in (a - 1, a + 1):
                        q = (63 - b if m else b), y + k
                        if q not in c.px:
                            c.px[q] = "k"
                a = x + w
                c.put({(63 - a if m else a, y + n): "W", (63 - a if m else a, y + n + 1): "y"}, keep=True)
    return fn


# a taut thread from the bundle to the body
def tie(lines, down):
    def fn(c, i):
        for a, b in lines:
            px = stroke([(a[0], a[1] + BELLY[i]), b], (1, 1), "W")
            put(c, px, down, line=True)
    return fn


TURNS = [(a, 1) for a in range(8, 60, 5)]
G["b1"] = dict(down=dict(top=iron([(40, 41, "WW Wy"), (39, 32, "WW Wy")], True)),
               right=dict(top=iron([(28, 42, "WW Wy"), (21, 42, "WW Wy"), (41, 42, "WW Wy")], False)))
G["b2"] = dict(down=dict(mid=cocoon(28, (28, 27.5, 3.4, 3.4), [(28, 27.5), (34, 27.5), (39, 29.5)], (7, 8.4, 3), []),
                         top=wraps([(40, 39, 7, 4), (36, 41, 5, 3)], True)),
               right=dict(mid=cocoon(29, (27, 28.5, 3.4, 3.4), [(27, 28.5), (21, 28.5), (15, 31)], (7, 8.4, 3), []),
                          top=wraps([(42, 40, 6, 3), (26, 40, 4, 4), (17, 40, 4, 4)], False)))
G["b3"] = dict(
    down=dict(mid=cocoon(19, (19.5, 17.5, 3.7, 3.5), [(23, 18.5), (29, 18.5), (37, 19), (46, 20)], (6, 11, 9.5, 8, 5), [(46, 16), (47, 16), (47, 17)]),
              top=both(wraps([(45, 28, 7, 3), (44, 34, 7, 3), (39, 40, 4, 2)], True), hang([(50, 37, 4)], True))),
    right=dict(mid=cocoon(21, (31, 18.6, 3.7, 3.5), [(27.5, 19.5), (22, 20.5), (15, 21.5), (8, 23.5)], (6, 11, 9.5, 8, 5), [(8, 19), (7, 19), (7, 20)]),
               top=both(wraps([(13, 36, 6, 4), (22, 39, 6, 4), (50, 25, 6, 4)], False), hang([(8, 28, 7), (48, 27, 6)], False))))

# ---- c scythes ----
EDGE = ("W", "e", "u")
SHAFT = ("u", "w")


def scythe(shaft, edge, w, down, far=False, sway=1):
    def fn(c, i):
        d = HEAD[i] * sway
        up = [shaft[0]] + [(x, y + d) for x, y in shaft[1:]]
        bl = [(x, y + (d if k == 0 or d and k < len(edge) - 1 else 0)) for k, (x, y) in enumerate(edge)]
        t = ("e", "u", "w") if far else EDGE
        put(c, stroke(bl, w, t[::-1]), down)
        put(c, stroke(up, (2.6, 3) if w[0] > 2.4 else (1.6, 1.8), ("w", "n") if far else SHAFT[::-1]), down)
    return fn


G["c1"] = dict(down=dict(skip=(0,), neck=scythe([(36, 41), (39, 36)], [(39, 36), (44, 37), (39, 47)], (2, 2.6, 1), True)),
               right=dict(skip=(0,), back=scythe([(36, 38), (39, 33)], [(39, 33), (45, 34), (43, 44)], (2, 2.4, 1), False, True),
                          neck=scythe([(37, 41), (41, 36)], [(41, 36), (48, 37), (44, 47)], (2, 2.6, 1), False)))
G["c2"] = dict(down=dict(skip=(0,), neck=scythe([(37, 39), (42, 27)], [(42, 27), (53, 27), (51, 43)], (3, 4, 1), True)),
               right=dict(skip=(0,), back=scythe([(37, 36), (43, 25)], [(43, 25), (52, 25), (52, 39)], (3, 3.6, 1), False, True),
                          neck=scythe([(38, 40), (45, 28)], [(45, 28), (57, 28), (54, 45)], (3, 4, 1), False)))
G["c3"] = dict(down=dict(skip=(0,), neck=scythe([(40, 34), (43, 26), (49, 17)], [(49, 17), (63, 18), (58, 45)], (3.4, 6.4, 1), True)),
               right=dict(skip=(0,), back=scythe([(39, 32), (40, 24), (45, 15)], [(45, 15), (57, 14), (55, 38)], (3, 5.6, 1), False, True),
                          neck=scythe([(39, 38), (43, 28), (48, 19)], [(48, 19), (63, 18), (59, 45)], (3.4, 6.4, 1), False)))

# ---- d venom ----
SAC = ("wppi", (-0.35, 0.35, 0.8))


def sacs(spots, down, on):
    def fn(c, i):
        for x, y, rx, ry in spots:
            px = ball(x, y + on[i], rx, ry, "wppi", (-0.45, 0.2, 0.8 - 0.25 * (i in (3, 4, 5))))
            put(c, px, down)
    return fn


def fangs(x, y, text, down):
    def fn(c, i):
        put(c, rows(x, y + HEAD[i], text), down)
    return fn


DROP = ["", "p", "p p", "i p", "i pp p", "i p", "p p", "p"]


def drop(x, y, down):
    def fn(c, i):
        if DROP[i]:
            put(c, rows(x, y + HEAD[i], DROP[i]), down)
    return fn



# the belly itself, swollen: its own furred skin, split over the light of the sac; the light swells in the idle
def sac(x, y, rx, ry, fur, slits):
    def fn(c, i):
        dy, r = BELLY[i], (0, 0, 0, 1, 1, 1, 0, 0)[i]
        c.put(ball(x, y + dy, rx + r * 0.4, ry + r * 0.4, "kwu", (-0.45, 0.45), 2.0, 0, fur))
        for a, b, w, h, bend in slits:
            px = {}
            for q, k in ball(a, b + dy, w, h, "ppi", (-0.2, 0.75 - 0.35 * r)).items():
                px[q[0] + int(bend * ((q[1] - b - dy) / h) ** 2 + 0.5) * (1 if bend > 0 else 1), q[1]] = k
            c.put(px, line=True)
    return fn


G["d1"] = dict(down=dict(top=fangs(33, 41, "pw .e .e", True), mid=sac(31.5, 37, 5.4, 3.8, None, [(31.5, 36, 1.2, 2, 0)])),
               right=dict(top=fangs(36, 42, "ppw .pe ..e", False), mid=sac(26, 38, 6.4, 3.8, None, [(24, 37, 1.6, 1.8, 0)])))
G["d2"] = dict(down=dict(mid=sac(31.5, 32.5, 8, 6, (9, 0.35), [(31.5, 30.5, 1.8, 3.4, 0), (26.6, 31.5, 1.2, 2.8, 0), (36.4, 31.5, 1.2, 2.8, 0)]),
                         top=fangs(33, 40, "pppw .ppw .ee. .We. ..W.", True)),
               right=dict(mid=sac(24, 34, 9, 6, (9, 0.35), [(24, 32.5, 2, 3.6, 0), (18.5, 33, 1.4, 3, 0), (29, 33, 1.2, 2.8, 0)]),
                          top=fangs(36, 39, "ppppw .pppw ..ee. ..We. ..W..", False)))
G["d3"] = dict(down=dict(mid=sac(31.5, 21, 13.4, 10, (11, 0.4), [(31.5, 16, 2.8, 6, 0), (24, 17.8, 2, 5, 0), (39, 17.8, 2, 5, 0), (18.6, 21, 1.2, 3, 0), (44.4, 21, 1.2, 3, 0)]),
                         top=both(fangs(33, 38, "ippw. ipppw .ppw. .WWe. ..We. ..W..", True), drop(35, 44, True))),
               right=dict(mid=sac(18, 24, 12.4, 9.8, (11, 0.4), [(19.6, 19.6, 2.8, 6, 0), (12, 21.4, 2, 5, 0), (26, 20.6, 1.6, 4.4, 0), (6.8, 24.6, 1, 2.8, 0)]),
                          top=both(fangs(37, 35, "ipppww. ippppww .ppppww ..kWWe. ...WWe. ...WWe. ....We. ....W..", False), drop(41, 43, False))))

# ---- e trapdoor ----
# the lid: a thick disc of earth on the belly, its edge first, then the sawn top with its rings; roots hang off the edge
def lid(x, y, rx, ry, deg, thick, rings, roots, down, notch=0):
    def fn(c, i):
        dy = BELLY[i]
        fur = (9, 0.12) if rx > 7 else None
        for k in range(thick, 0, -1):
            c.put(ball(x, y + dy + k, rx, ry, "w", (), 2.2, deg, fur))
        for a, b, text in roots:
            put(c, rows(a, b + dy, text), down)
        top = ball(x, y + dy, rx, ry, "wuuo", (-0.4, 0.1, 0.8), 2.2, deg, fur)
        c.put(top)
        for q in top:
            if any(p not in top for p in ((q[0], q[1] - 1), (q[0] - 1, q[1]))):
                c.px[q] = "s"
        for k in range(notch):
            u = (k + 0.5) / notch * 2 * math.pi
            for r in (0.8, 0.88, 0.96):
                p, z = math.cos(u) * rx * r, math.sin(u) * ry * r
                g = math.radians(deg)
                q = (round(x + p * math.cos(g) - z * math.sin(g)), round(y + dy + p * math.sin(g) + z * math.cos(g)))
                if q in top:
                    c.px[q] = "w"
        if notch:
            g = math.radians(deg)
            for k, w in enumerate((0, 0, 1, 1, 2, 3, 3)):
                for z in range(-(w // 2), w - w // 2 + 1):
                    p, q = rx * (0.46 + 0.09 * k), -ry * 0.42 - (k > 3) + z
                    s = round(x + p * math.cos(g) - q * math.sin(g)), round(y + dy + p * math.sin(g) + q * math.cos(g))
                    if s in top or k > 4:
                        c.px[s] = "k"
        for a in rings:
            o, n = ball(x, y + dy, rx * a, ry * a, "w", (), 2.0, deg), ball(x, y + dy, max(0.1, rx * a - 1), max(0.1, ry * a - 0.9), "w", (), 2.0, deg)
            c.put({q: "w" for q in o if q not in n}, line=False)
    return fn


ROOT, ROOTS = "u u .u", "uu uw u. .u"
G["e1"] = dict(down=dict(mid=lid(31.5, 34, 5, 1.9, 0, 2, [0.5], (), 1)),
               right=dict(mid=lid(23, 35, 4.8, 1.9, 0, 2, [0.5], (), 0)))
G["e2"] = dict(down=dict(mid=lid(31.5, 29.5, 9.4, 4, 0, 3, [0.6], [(37, 34, ROOT)], 1)),
               right=dict(mid=lid(22, 30, 9, 3.4, -10, 3, [0.55], [(15, 35, ROOT), (21, 35, ROOT)], 0)))
G["e3"] = dict(down=dict(mid=lid(31.5, 18, 16, 7.6, 0, 5, [0.76, 0.36], [(38, 26, ROOTS), (43, 24, ROOTS), (46, 21, ROOTS)], 1, 14)),
               right=dict(mid=lid(19.5, 20, 15, 5.6, -12, 5, [0.74, 0.36], [(8, 27, ROOTS), (13, 28, ROOTS), (18, 28, ROOTS), (29, 25, ROOTS)], 0, 14)))


# ---- f many eyes ----
# an eye like the Hunter's own: a slanted slit under a lid that ends in a thorn; it lights in its turn. drawn for facing right
def eyes(spots, down, on):
    def fn(c, i):
        for x, y, size, turn in spots:
            a, b, d = (("o", "s", "r"), ("r", "o", "r"), ("r", "r", "w"))[{0: 0, 1: 0, 2: 1, 7: 1}.get((i - turn) % 8, 2)]
            text = {1: f"{a}. {d}{a}", 2: f"uw.. {a}{b}w. .{d}{a}{a}",
                    3: f"u..... uuw... w{a}{a}ww. .{a}{b}{b}{a}w ..{d}{a}{a}{a}",
                    4: f"u....... uu...... .uuw.... wu{a}{a}ww.. .w{a}{b}{b}{a}ww ..{a}{a}{b}{b}{a}w ...{d}{d}{a}{a}{a}"}[size]
            put(c, rows(x, y + on[i], text, down), down)
    return fn


G["f1"] = dict(down=dict(mid=eyes([(33, 33, 2, 0)], True, BELLY)),
               right=dict(mid=eyes([(27, 34, 2, 0), (22, 34, 2, 3)], False, BELLY)))
G["f2"] = dict(down=dict(mid=eyes([(33, 26, 3, 4), (37, 30, 3, 1)], True, BELLY)),
               right=dict(mid=eyes([(13, 27, 3, 6), (19, 25, 3, 3), (25, 27, 3, 0)], False, BELLY)))
G["f3"] = dict(down=dict(mid=both(hump(31.5, 20, 10.6, 9.4, (11, 0.3)), eyes([(33, 7, 4, 6), (38, 13, 4, 4)], True, BELLY)),
                         ruff=eyes([(33, 21, 3, 2), (38, 25, 3, 0)], True, HEAD)),
               right=dict(mid=both(hump(19.5, 25, 11.4, 8, (11, 0.3)), eyes([(5, 17, 4, 6), (13, 13, 4, 5), (21, 14, 4, 4)], False, BELLY)),
                          ruff=eyes([(28, 18, 3, 2), (34, 21, 3, 0)], False, HEAD)))


# ---- g scrap ----
# a torn slab of iron: dark, its upper left edge lit, rust at its foot and in patches
def slab(pts, rust):
    def fn(c, i):
        dy = BELLY[i]
        px = {}
        xs, ys = [p[0] for p in pts], [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            for x in range(int(min(xs)), int(max(xs)) + 1):
                n = False
                for (a, b), (d, e) in zip(pts, pts[1:] + pts[:1]):
                    if (b > y + 0.5) != (e > y + 0.5) and x + 0.5 < (d - a) * (y + 0.5 - b) / (e - b) + a:
                        n = not n
                if n:
                    px[x, y + dy] = "n"
        for x, y in list(px):
            if (x, y - 1) not in px:
                px[x, y] = "y"
            elif (x - 1, y) not in px or (x - 2, y) not in px:
                px[x, y] = "b"
        for x, y in list(px):  # rust eats up from the foot, in steps
            if y - dy >= rust - (0, 0, 1, 2, 2, 1, 3, 3)[x % 8]:
                px[x, y] = "u" if px[x, y] != "b" else "o"
        c.put(px)
    return fn


# an iron bar, bent and broken off, its end rust
def bar(pts):
    def fn(c, i):
        d = BELLY[i]
        px = {}
        for a, b in zip(pts, pts[1:]):
            px.update(stroke([(a[0], a[1] + d), (b[0], b[1] + d)], (2, 2), "bn"))
        x, y = pts[-1]
        px.update({q: "u" for q in px if math.hypot(q[0] - x, q[1] - d - y) < 2.5})
        c.put(px, keep=True)
    return fn


LAMP = ["u", "u", "o", "o", "o", "o", "u", "u"]


# the lamp of an old machine: an upright glass in three panes, the lowest cracked; its light is dull and wavers
def lamp(x, y):
    def fn(c, i):
        a = LAMP[i]
        b = "s" if a == "o" else "o"
        t = f"{a}{b}{a} {a}{b}{a} kkk {a}{b}{a} {a}{a}{a} kkk {a}k{a} kuk"
        c.put(rows(x, y + BELLY[i], t), keep=True)
    return fn


SHIN = "ybn. bbnn bnnn uunn .kk. ybnn bnnn uunn"
G["g1"] = dict(down=dict(top=iron([(40, 40, "yyb bbn", 1)], False)), right=dict(top=iron([(20, 43, "yyb bbn")], False)))
G["g2"] = dict(down=dict(mid=both(slab([(33, 35), (34, 25), (36, 28), (38, 26), (41, 30), (39, 37)], 34),
                                  slab([(23, 35), (22, 27), (25, 28), (28, 24), (31, 26), (34, 25), (35, 35)], 32)),
                         top=iron([(40, 40, "yybn bnnn", 1), (22, 40, "yybn bnnn", 1)], False)),
               right=dict(mid=both(slab([(22, 36), (24, 26), (26, 29), (29, 27), (32, 31), (31, 37)], 35),
                                   slab([(16, 35), (14, 28), (17, 29), (20, 25), (23, 27), (25, 26), (26, 35), (24, 38), (22, 35), (19, 38)], 33)),
                          top=iron([(26, 41, "ybn bnn"), (45, 42, "ybn bnn")], False)))
G["g3"] = dict(down=dict(mid=both(bar([(24, 20), (19, 12), (13, 11)]),
                                  slab([(33, 26), (37, 9), (39, 13), (42, 9), (44, 14), (49, 14), (45, 28)], 20),
                                  slab([(16, 27), (17, 16), (20, 18), (24, 11), (27, 14), (30, 12), (32, 17), (40, 18), (41, 28)], 24), lamp(23, 17)),
                         top=iron([(37, 35, SHIN)], True)),
               right=dict(mid=both(bar([(12, 22), (9, 13), (4, 12)]),
                                   slab([(18, 28), (21, 10), (23, 14), (26, 10), (28, 15), (33, 16), (30, 30)], 22),
                                   slab([(8, 30), (5, 19), (8, 21), (12, 14), (15, 17), (18, 15), (20, 20), (26, 21), (27, 31), (24, 34), (21, 32), (17, 34), (13, 32)], 28), lamp(12, 20)),
                          top=iron([(15, 35, SHIN), (43, 37, "ybnn bnnn uunn")], False)))


# ---- h mane ----
def hairs(spots, down, tones, tip, lift):
    def fn(c, i):
        r = (0, 0, 1, 2, 3, 3, 2, 1)[i] / 3 * lift
        for x, y, dx, dy, w in spots:
            n = math.hypot(dx, dy)
            e = (x + dx * (1 + r / n), y + dy * (1 + r / n))
            m = (x + dx * 0.45, y + dy * 0.65)
            px = stroke([(x, y), m, e], (w, w * 0.8, 0.8), tones, tip)
            if down and dx == 0:  # the one in the middle leans a little and stands alone
                c.put(stroke([(31, y), (31, m[1]), (30.4, e[1])], (w + 0.6, w, 0.8), tones, tip))
            else:
                put(c, px, down, keep=False)
    return fn


# a coat of long hair: tufts in rings, the outer first, each a stroke that ends in a point; a: from up, right is plus
def coat(x, y, rings, back=0):
    def fn(c, i):
        r = (0, 0, 0, 1, 1, 1, 0, 0)[i]
        for a0, a1, n, r0, r1, flat, w, tones in rings:
            order = sorted(range(n), key=lambda k: -abs(a0 + (a1 - a0) * k / (n - 1)))
            for k in order:
                a = math.radians(a0 + (a1 - a0) * k / (n - 1))
                s, z = math.sin(a), -math.cos(a)
                e = (x + s * (r1 + r) + back, y + z * (r1 + r) * flat + 2 * abs(s) + abs(back) * 0.5)
                m = (x + s * (r0 + r1) * 0.5, y + z * (r0 + r1) * 0.55 * flat - 1)
                hue = tones[0] if math.degrees(a) < 25 else tones[1]
                c.put(stroke([(x + s * r0, y + BELLY[i] + z * r0 * flat), m, e], (w, w, 1), hue))
    return fn


HAIR, TIP = ("u", "w"), (0.62, "s")
WARM, DARK = (("uo", "wu"), ("ww", "ww")), (("wu", "ww"), ("ww", "ww"))
G["h1"] = dict(down=dict(back=hairs([(32, 35, 0, -6, 1), (34, 36, 3, -5, 1), (36, 37, 5, -3, 1)], True, HAIR, TIP, 1)),
               right=dict(back=hairs([(31, 37, -3, -5, 2), (27, 36, -4, -5, 2), (23, 37, -5, -4, 2)], False, HAIR, TIP, 1)))
G["h2"] = dict(down=dict(back=hairs([(32, 30, 0, -10, 1.2), (36, 32, 7, -8, 1.4), (39, 35, 9, -3, 1.4)], True, HAIR, TIP, 2),
                         mid=coat(31.5, 34, [(-95, 95, 9, 3, 10, 0.8, 3, WARM[0]), (-65, 65, 6, 2, 7, 0.8, 3, WARM[0])])),
               right=dict(back=hairs([(31, 33, -2, -10, 1.4), (24, 32, -6, -9, 1.4), (19, 33, -8, -5, 1.4)], False, HAIR, TIP, 2),
                          mid=coat(25, 35, [(-95, 80, 9, 3, 10, 0.75, 3, WARM[0]), (-70, 70, 5, 1, 7, 0.7, 3, WARM[0])], -2)))
G["h3"] = dict(down=dict(back=hairs([(32, 24, 0, -20, 1.2), (35, 24, 8, -18, 1.4), (39, 26, 14, -13, 1.4), (42, 29, 17, -6, 1.4)], True, HAIR, TIP, 2),
                         mid=coat(31.5, 27, [(-112, 112, 13, 6, 19, 0.85, 4, WARM[0]), (-95, 95, 9, 4, 14, 0.8, 4, WARM[0]), (-70, 70, 5, 2, 9.6, 0.8, 4, WARM[0])])),
               right=dict(back=hairs([(35, 26, -4, -20, 1.4), (27, 25, -6, -19, 1.4), (20, 26, -11, -15, 1.4), (15, 28, -10, -8, 1.4)], False, HAIR, TIP, 2),
                          mid=coat(24, 28, [(-105, 70, 12, 5, 18, 0.85, 4, WARM[0]), (-95, 75, 9, 3, 13, 0.8, 4, WARM[0]), (-70, 70, 5, 1, 9, 0.8, 4, WARM[0])], -3)))

if __name__ == "__main__":
    for key in sys.argv[1:] or list(G):
        for f in ("down", "right"):
            cells = [figure(SETS["f" + key[1]], f, i, G[key][f]) for i in range(8)]
            glyph.save(cells, "r6_spider", f"{key[0]}_{f}_{key[1]}")
