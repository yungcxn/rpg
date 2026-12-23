# the five body sets of the spider, idle facing down and right, three levels: laid out of parts on
# one drawn skeleton (hip, knee, ankle, foot a leg), no blender: a leg is 2 px and must stay 2 px.
#   python3 agent/workfiles/blender/bodies/spider.py [a1 b3 ..]   -> agent/scratch/bodies/spider/
# letters: glyph.py there. a part inks its edge into what lies under it; facing down is drawn on
# x >= 32 and mirrored on 31.5
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../../../scratch/bodies"))
import glyph  # noqa: E402

LIGHT = (-0.5, -0.68, 0.54)
HEAD = (0, 0, 1, 1, 1, 1, 0, 0)
BELLY = (0, 0, 0, 1, 1, 1, 1, 0)


class Cell:
    def __init__(self):
        self.px, self.kept = {}, set()

    # keep: drawn px (a face, claws) that the sweep for lone px leaves alone
    def put(self, px, line=True, keep=False):
        if line:
            for x, y in px:
                for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if q not in px:
                        self.px[q] = "k"
                        self.kept.discard(q)
        self.px.update(px)
        (self.kept.update if keep else self.kept.difference_update)(px)

    def sweep(self):
        old = dict(self.px)
        for (x, y), c in old.items():
            ring = [old.get((x + a, y + b), ".") for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
            if c == "k" or c in ring or (x, y) in self.kept:
                continue
            near = [old.get(q, ".") for q in ((x - 1, y), (x, y - 1), (x + 1, y), (x, y + 1))]
            near = [q for q in near if q not in "k."]
            self.px[x, y] = near[0] if near else "k"

    def grid(self):
        self.sweep()
        for x in range(1, 63):
            for y in range(1, 46):
                near = ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
                if (x, y) not in self.px and all(q in self.px for q in near):
                    self.px[x, y] = "k"
        return ["".join(self.px.get((x, y), ".") for x in range(64)) for y in range(48)]


# fur: (teeth, depth) of a ragged rim, alike left and right
def ball(x, y, rx, ry, ramp, cuts, power=2.0, deg=0, fur=None):
    out, r = {}, int(max(rx, ry)) + 2
    co, si = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    for py in range(int(y) - r, int(y) + r + 2):
        for px in range(int(x) - r, int(x) + r + 2):
            u = ((px - x) * co + (py - y) * si) / rx
            v = ((py - y) * co - (px - x) * si) / ry
            d = abs(u) ** power + abs(v) ** power
            rim = 1.0
            if fur:
                turn = abs(math.atan2(px - x, y - py)) / math.pi * fur[0]
                rim = 1 + fur[1] * (1 - 2 * abs(turn % 1 - 0.5))
            if d <= rim:
                d = min(d, 1.0)
                n = u * co - v * si, u * si + v * co, math.sqrt(1 - d)
                t = sum(a * b for a, b in zip(n, LIGHT))
                out[px, py] = ramp[sum(t > c for c in cuts)]
    return out


def rows(x, y, text, flip=False):
    lines = text.split()
    return {(x + (len(r) - 1 - i if flip else i), y + j): c
            for j, r in enumerate(lines) for i, c in enumerate(r) if c != "."}


def walk(a, b):
    n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1)
    return [(math.floor(a[0] + (b[0] - a[0]) * k / n + 0.5),
             math.floor(a[1] + (b[1] - a[1]) * k / n + 0.5)) for k in range(n + 1)]


# a leg: points, a width a segment, two tones a segment; side: where its breadth lies (-1 left);
# bands: (segment, from, to, tones), shares of it; tip: how many last px are one wide, their colour
def leg(points, wide, tones, side, bands=(), tip=(2, None), flip=False):
    lit, dark = {}, {}
    last = len(wide) - 1
    for s, (a, b, w, tone) in enumerate(zip(points, points[1:], wide, tones)):
        steep = abs(b[1] - a[1]) >= abs(b[0] - a[0])
        line = walk(a, b)
        for k, (x, y) in enumerate(line):
            hi, lo = tone
            for at, t0, t1, other in bands:
                if at == s and t0 <= k / max(1, len(line) - 1) <= t1:
                    hi, lo = other
            n = w
            if s == last and k >= len(line) - tip[0]:
                n, hi = 1, tip[1] or hi
            run = sorted((x + side * j, y) for j in range(n)) if steep else [
                (x, y + j) for j in range(n)]
            if steep and flip:
                run.reverse()
            cut = (n + 1) // 2
            for q in run[:cut]:
                lit[q] = hi
            for q in run[cut:]:
                dark[q] = lo
    return {**lit, **{q: c for q, c in dark.items() if q not in lit}}


# a spike: from a point, a way and its px; `base` wide at the foot, one at the tip
def spike(at, way, colours, base=2):
    (x, y), (dx, dy), out = at, way, {}
    flat = abs(dx) > abs(dy)
    for k, col in enumerate(colours):
        wide = max(1, math.ceil(base * (1 - k / len(colours)) - 0.2))
        for j in range(wide):
            o = j - (wide - 1) // 2
            p = x + dx * k + (0 if flat else o), y + dy * k + (o if flat else 0)
            out[math.floor(p[0] + 0.5), math.floor(p[1] + 0.5)] = col
    return out


def bent(points, dy, knee):
    h, *mid, f = points
    out = [(h[0], h[1] + dy)]
    for k, (x, y) in enumerate(mid):
        out.append((x, y + (knee if k == 0 else 0)))
    return out + [f]



def figure(s, facing, i):
    c, v = Cell(), s[facing]
    dy, late = HEAD[i], BELLY[i]
    if facing == "down":
        def pair(n):
            pts = bent(v["legs"][n], dy, s["give"][n] * late)
            for flip in (False, True):
                put_leg(c, s, n, pts, -1, flip=flip, barbs=() if n else v.get("barbs", ()))
        for n in s.get("under", (3, 2)):
            pair(n)
        belly(c, s, v, late, i, facing)
        for n in s.get("over", (1, 0)):
            pair(n)
        head(c, v, dy, i)
        feet(c, v, True)
        return c.grid()
    for n in (3, 2, 1, 0):
        put_leg(c, s, n, bent(v["far"][n], dy, s["give"][n] * late), 1, far=True)
    belly(c, s, v, late, i, facing)
    for n in (3, 2, 1, 0):
        put_leg(c, s, n, bent(v["near"][n], dy, s["give"][n] * late), 1,
                bare=n in s.get("bare", (2, 3)), barbs=() if n else v.get("barbs", ()))
    head(c, v, dy, i)
    feet(c, v, False)
    return c.grid()


# what grips the ground never moves
def feet(c, v, both):
    for x, y, text in v.get("claw", ()):
        px = rows(x, y, text)
        c.put(px, keep=True)
        if both:
            c.put({(63 - a, b): q for (a, b), q in px.items()}, keep=True)


# barbs: spikes that grow out of the leg, no ink between
def put_leg(c, s, n, pts, side, far=False, flip=False, bare=False, barbs=()):
    turned = (lambda px: {(63 - x, y): q for (x, y), q in px.items()}) if flip else dict
    for at, t, dx, dy, cols in () if bare else s.get("spikes", {}).get(n, ()):
        a, b = pts[at], pts[at + 1]
        spot = [a[k] + (b[k] - a[k]) * t for k in (0, 1)]
        out = 1 if pts[-1][0] > pts[0][0] else -1
        c.put(turned(spike(spot, (dx * out, dy), cols[1 if far else 0])))
    px = leg(pts, s["wide"][n], s["far" if far else "skin"][n], side,
             s.get("bands", {}).get(n, ()), s.get("tip", (2, None)), flip)
    if "knees" in s:
        px.update(knee(px, pts[1], side, s["knees"][far]))
    for x, y, text in barbs:
        px = {**rows(x, y, text), **px}
    c.put(turned(px))
    for dx, dy, text in s.get("claws", {}).get(n, ()):
        px = rows(pts[-1][0] + dx, pts[-1][1] + dy, text)
        if far:
            px = {q: s.get("dull", {}).get(k, k) for q, k in px.items()}
        c.put(turned(px), keep=True)


# the joint of a leg in its own two tones: what of the leg lies in a box of 4 x 3 round the knee
def knee(px, at, side, tones):
    box = {q: k for q, k in px.items()
           if abs(q[0] - at[0] - side * 0.5) <= 1.5 and abs(q[1] - at[1]) <= 1}
    lit = box.get(at)
    return {q: tones[k != lit] for q, k in box.items()}


def belly(c, s, v, dy, i, facing):
    x, y, rx, ry, *more = v["belly"]
    for sx, sy, text, *flip in v.get("thorns", ()):
        px = rows(sx, sy + dy, text, *flip)
        c.put(px)
        if facing == "down":
            c.put({(63 - a, b): q for (a, b), q in px.items()})
    hull = ball(x, y + dy, rx, ry, *s["coat"], *more)
    c.put(hull)
    for px, py, *top in v.get("plates", ()):
        c.put(ball(px, py + dy, *top), line=False)
    for px, py, *top in v.get("shields", ()):
        c.put(ball(px, py + dy, *top))
    for x, y, text in v.get("on_belly", ()):
        for n, beat in s.get("light", {}).items():
            text = text.replace(n, beat[i])
        c.put({q: k for q, k in rows(x, y + dy, text).items() if q in hull}, line=False)


def head(c, v, dy, i):
    for x, y, rx, ry, *more in v.get("ruff", ()):
        c.put(ball(x, y + dy, rx, ry, *more))
    x, y, text = v["head"]
    c.put(rows(x, y + dy, text), keep=True)
    for x, y, text in v.get("on_head", ()):
        c.put(rows(x, y + dy, text), line=False)


SETS = {}


def level(name, like=None, **more):
    s = dict(SETS[like]) if like else {}
    for k, v in more.items():
        s[k] = {**s[k], **v} if k in ("down", "right") and k in s else v
    SETS[name] = s


# a widow
NAVY = [("b", "n")] * 3
DIM = [("n", "n")] * 3
level("a1",
      give=(0, 1, 0, 1), wide=[(2, 2, 2)] * 4, skin=[NAVY] * 4, far=[DIM] * 4,
      coat=("knb", (-0.05, 0.62)),
      down=dict(
          legs=[[(34, 37), (38, 35), (39, 40), (37, 46)],
                [(35, 36), (41, 30), (44, 36), (43, 45)],
                [(35, 35), (43, 26), (46, 33), (47, 41)],
                [(35, 33), (42, 21), (48, 27), (50, 36)]],
          belly=(31.5, 27, 6.6, 6.2),
          on_belly=[(27, 23, "yy y."), (30, 26, "rrrr .rr. rrrr")],
          head=(27, 33, "..bbnnnn.. .bbnnnnnn. nbnnnnnnnn nnnrnnrnnn nnnnkknnnk .nnnkknnk. "
                "..ne..en..")),
      right=dict(
          far=[[(39, 32), (45, 24), (49, 31), (50, 41)],
               [(37, 31), (40, 22), (45, 29), (45, 42)],
               [(34, 31), (31, 22), (26, 28), (24, 42)],
               [(33, 32), (20, 21), (14, 28), (13, 40)]],
          belly=(22, 29, 7.6, 6.2),
          on_belly=[(17, 25, "yy y."), (19, 28, "rrrr .rr. rrrr")],
          head=(33, 30, "...bbnnn.. .bbnnnnnn. nbnnnnnnnn nnnnnnnrnn knnnnnnnnk .knnnnnnk. "
                "....kknen. .......e.."),
          near=[[(40, 36), (45, 34), (48, 39), (47, 46)],
                [(38, 36), (41, 38), (41, 41), (39, 46)],
                [(35, 36), (31, 32), (29, 38), (30, 46)],
                [(34, 35), (24, 30), (20, 36), (19, 46)]]))
BARB = "yy. yyy"


def swap(key, facing, legs, **at):
    return [at.get(f"n{k}", q) for k, q in enumerate(SETS[key][facing][legs])]


level("a2", like="a1",
      knees=("yy", "bb"),
      spikes={3: ((1, 0, 0.0, -1, ("bbn", "nnn")),)},
      down=dict(legs=swap("a1", "down", "legs", n0=[(35, 37), (39, 35), (39, 40), (37, 46)]),
                on_belly=[(28, 22, "yy y."), (29, 24, "rrrrrr .rrrr. ..rr.. .rrrr. rrrrrr")],
                head=(27, 33, "..bbnnnn.. .bbnnnnnn. nbnnnnnnnn nnnrnnrnnn nnnnkknnnk .nnnkknnk. "
                      "..ne..en.. ...e..e...")),
      right=dict(near=swap("a1", "right", "near", n2=[(35, 36), (30, 32), (29, 38), (30, 46)]),
                 on_belly=[(18, 23, "yy y."), (17, 26, "rrrrrr .rrrr. ..rr.. .rrrr. rrrrrr")],
                 head=(33, 30, "...bbnnn.. .bbnnnnnn. nbnnnnnnnn nnnnnnnrnn knnnnnnnnk "
                       ".knnnnnnk. ....kknen. .......ke. .......ke.")))
level("a3", like="a2",
      knees=("rr", "ww"), wide=[(3, 3, 3)] + [(2, 2, 2)] * 3,
      spikes={3: ((1, 0, 0, -1, ("bbyy", "nnbb")),)},
      coat=("knb", (0.2, 0.85)), light={"1": "rrrooorr"},
      down=dict(legs=swap("a1", "down", "legs", n0=[(35, 37), (39, 34), (39, 40), (37, 46)]),
                barbs=[(40, 37, BARB), (40, 41, BARB)],
                on_belly=[(28, 22, "yy yy"), (28, 24,
            "rrrrrrrr .r1111r. ...11... .r1111r. rrrrrrrr")],
                head=(27, 33, "..bbnnnn.. .bbnnnnnn. nbnnnnnnnn nnrrnnrrnn nnnnkknnnk .nnnkknnk. "
                      "..ne..en.. ..ke..ek.. ...e..e...")),
      right=dict(barbs=[(49, 35, BARB), (50, 39, BARB)],
                 far=swap("a1", "right", "far", n0=[(39, 32), (44, 24), (47, 30), (47, 37)],
                          n1=[(37, 31), (40, 22), (43, 29), (43, 38)]),
                 near=swap("a1", "right", "near", n0=[(40, 36), (45, 33), (47, 38), (46, 46)],
                           n2=[(35, 36), (30, 32), (29, 38), (30, 46)]),
                 on_belly=[(18, 23, "yy y."), (17, 25,
            "rrrrrrrr .r1111r. ...11... .r1111r. rrrrrrrr")],
                 head=(33, 30, "...bbnnn.. .bbnnnnnn. nbnnnnnnnn nnnnnnrrnn knnnnnnnnk "
                       ".knnnnnnk. ....kknen. .......ke. .......ke. ......ke..")))

# b hunter
FUR = [("u", "w")] * 3
SHY = [("w", "w")] * 3
level("b1",
      give=(0, 1, 0, 1), wide=[(3, 3, 2)] * 4, skin=[FUR] * 4, far=[SHY] * 4, tip=(2, "w"),
      coat=("kwuo", (-0.35, 0.25, 0.9)),
      down=dict(
          legs=[[(35, 37), (40, 36), (41, 41), (38, 46)],
                [(35, 36), (42, 32), (44, 38), (43, 45)],
                [(35, 35), (43, 28), (47, 34), (47, 42)],
                [(35, 33), (42, 23), (48, 29), (50, 37)]],
          belly=(31.5, 27, 7.6, 5.4, 2.0, 0, (9, 0.28)),
          head=(26, 31, """...uuuuuu...
                           .uuouuuuuuw.
                           uuoouuuuuuww
                           uouuuuuuuuww
                           uuusuuuusuww
                           wuuuskksuwww
                           .wuuwkkuuwk.
                           .kuuwkkuuwk.
                           ..eek..kee..""")),
      right=dict(
          far=[[(40, 34), (45, 27), (49, 33), (50, 41)],
               [(37, 32), (39, 25), (44, 31), (45, 41)],
               [(34, 32), (31, 24), (26, 30), (24, 42)],
               [(33, 32), (20, 24), (14, 31), (13, 40)]],
          belly=(21, 30, 8, 5.4, 2.0, 0, (9, 0.28)),
          head=(31, 29, """....uuuu....
                           ..uuouuuuw..
                           .uuoouuuuuw.
                           uuouuuuuusuw
                           wuuuuuuuuusw
                           wwuuuuuuuuuw
                           .wwwwwwuuuww
                           ......kuuuwk
                           .......kkeek"""),
          near=[[(40, 38), (45, 37), (48, 41), (47, 46)],
                [(37, 37), (40, 38), (40, 41), (38, 46)],
                [(35, 36), (29, 33), (28, 39), (29, 46)],
                [(34, 35), (24, 32), (19, 38), (19, 46)]]))
RUFF = ("wuo", (-0.6, 0.05), 2.0, 0, (7, 0.6))
level("b2", like="b1",
      down=dict(ruff=[(31.5, 33, 8.6, 5.6, *RUFF)],
                head=(26, 31, """...uuuuuu...
                           .uuouuuuuuw.
                           uuoouuuuuuww
                           uouuuuuuuuww
                           uuusuuuusuww
                           wuuuskksuwww
                           .wuuwkkuuwk.
                           .keewkkeewk.
                           ..eek..kee..
                           ...ek..ke...""")),
      right=dict(ruff=[(33.5, 31, 5.8, 5.8, *RUFF)],
                 head=(31, 29, """....uuuu....
                           ..uuouuuuw..
                           .uuoouuuuuw.
                           uuouuuuuusuw
                           wuuuuuuuuusw
                           wwuuuuuuuuuw
                           .wwwwwwuuuww
                           ......kkeekk
                           .......kkeek
                           ........kek.""")))
MANE = ("wuuo", (-0.1, 0.35, 0.8), 2.0, 0, (9, 0.5))
PELT = [("w", "w")] * 3
BURN = ("o", "u")
level("b3", like="b2", skin=[PELT] * 4, far=[[("n", "n")] * 3] * 4, coat=("kkwu", (-0.35, 0.35,
      0.9)),
      bands={n: ((1, 0, 0.45, BURN),) for n in range(4)}, tip=(1, "k"),
      claws={0: ((-3, -1, "WW.W W..W"),)}, dull={"W": "y"},
      down=dict(ruff=[(31.5, 32.5, 9.6, 6, *MANE)],
                belly=(31.5, 27, 7.8, 5.6, 2.0, 0, (11, 0.45)),
                head=(26, 30, """...wwwwww...
                           .wwuwwwwwwk.
                           wwuuwwwwwwkk
                           wuwwwwwwwwkk
                           wwwrwwwwrwkk
                           kwwwrkkrwkkk
                           .kwwkkkkwwk.
                           .keekkkkeek.
                           ..eeek.eee..
                           ...Wek.eW...
                           ....W..W....""")),
      right=dict(ruff=[(33, 31, 6.4, 6.6, *MANE)],
                 far=swap("b1", "right", "far", n0=[(41, 33), (46, 26), (50, 32), (53, 41)],
                          n1=[(37, 32), (38, 25), (40, 31), (40, 41)]),
                 near=swap("b1", "right", "near", n0=[(38, 39), (44, 38), (46, 42), (46, 46)]),
                 belly=(21, 30, 8, 5.6, 2.0, 0, (11, 0.45)),
                 head=(31, 28, """....wwww....
                           ..wwuwwwwk..
                           .wwuuwwwwwk.
                           wwuwwwwwwrwk
                           kwwwwwwwwwrk
                           kkwwwwwwwwwk
                           .kkkkkkwwwkk
                           ......kkeeek
                           .......kkeee
                           ........kkWe
                           ........kWW.""")))

# c thorn
VIOLET = [("p", "w")] * 3
SEAM = ".w .w .w w. w. w."
RIM = ("kwp", (-0.3, 0.35))
level("c1",
      give=(0, 1, 0, 1), wide=[(2, 2, 2)] * 4, skin=[VIOLET] * 4, far=[[("w", "w")] * 3] * 4,
      coat=RIM,
      down=dict(
          legs=[[(35, 38), (38, 37), (39, 41), (37, 46)],
                [(36, 37), (42, 34), (44, 39), (43, 45)],
                [(37, 35), (44, 30), (47, 35), (47, 42)],
                [(38, 33), (45, 24), (49, 30), (50, 38)]],
          belly=(31.5, 28.5, 10.4, 5.8, 2.6),
          plates=[(31.5, 27, 8.4, 3.7, "ppi", (0.3, 0.72), 2.6)],
          thorns=[(38, 21, "..i .ii pp."), (41, 25, "..ii pppi ppp.")],
          on_belly=[(28, 24, SEAM), (34, 24, SEAM)],
          head=(27, 34, "..pppppp.. .ppppppww. pipppppwww ppsppppsww wwpskkspwk .kwwkkwwk. "
                "..ek..ke..")),
      right=dict(
          far=[[(39, 33), (45, 26), (49, 32), (50, 41)],
               [(37, 32), (40, 25), (44, 31), (44, 41)],
               [(34, 32), (29, 24), (25, 30), (24, 42)],
               [(33, 32), (18, 25), (13, 31), (13, 40)]],
          belly=(24, 28.5, 10, 5.6, 2.6),
          plates=[(23.5, 27, 8, 3.5, "ppi", (0.3, 0.72), 2.6)],
          thorns=[(17, 21, "..i .ii pp.", True), (13, 25, "..ii pppi ppp.", True), (28, 21,
                "..i .ii pp.")],
          on_belly=[(20, 24, SEAM), (26, 24, SEAM)],
          head=(34, 31, "..ppppp... .ppppppww. pippppppsw ppppppppsw wwppppppww .kkkkkpwwk "
                "......kkek"),
          near=[[(40, 38), (45, 36), (48, 40), (47, 46)],
                [(38, 37), (40, 38), (40, 41), (38, 46)],
                [(35, 37), (30, 34), (28, 39), (29, 46)],
                [(33, 36), (23, 33), (19, 38), (19, 46)]]))
SMALL, SLANT, LOW = "..e .ee iii ppp", "....e ...ee ..eei .iii. iipp.", "...e ..ee .iie iip. pp.."
level("c2", like="c1",
      down=dict(thorns=[(33, 20, SMALL), (37, 19, SLANT), (41, 23, LOW)],
                head=(27, 34, "..pppppp.. .ppppppww. pipppppwww ppsppppsww wwpskkspwk .kwwkkwwk. "
                      "..ek..ke.. ..ek..ke..")),
      right=dict(thorns=[(20, 20, SMALL, True), (25, 20, SMALL), (14, 19, SLANT, True), (12, 23,
            LOW, True), (29, 19, SLANT)],
                 head=(34, 31, "..ppppp... .ppppppww. pippppppsw ppppppppsw wwppppppww "
                       ".kkkkkpwwk ......kkek .......kek")))
SMALL, SLANT, SIDE = (
    "..W ..W .WW WWW yyy", "....W ...WW ..WWW .WWWy WWWy. yyy..", "....W yWWWW yyWW. .yy.."
)
MAIL = [("p", "w"), ("p", "w"), ("n", "n")]
level("c3", like="c2", coat=("knw", (-0.3, 0.45)), wide=[(2, 3, 2)] * 4,
      skin=[MAIL] * 4, far=[[("w", "w"), ("w", "w"), ("n", "n")]] * 4,
      down=dict(thorns=[(33, 20, SMALL), (37, 19, SLANT), (40, 22, SLANT), (41, 28, SIDE)],
                head=(27, 34, "..wwwwww.. .wpwwwwnn. wpwwwwwnnn wwrwwwwrnn nnwrkkrwnk .kwwkkwwk. "
                      "..Wk..kW.. ..Wk..kW.. ...W..W..."),
                plates=[(31.5, 27, 8.4, 3.7, "wpp", (0.3, 0.72), 2.6)]),
      right=dict(thorns=[(20, 20, SMALL, True), (25, 20, SMALL), (15, 19, SLANT, True), (12, 22,
            SLANT, True),
                         (11, 28, SIDE, True), (29, 19, SLANT)],
                 head=(34, 31, "..wwwww... .wpwwwwnn. wpwwwwwwrn wwwwwwwwrn nnwwwwwwnn "
                       ".kkkkkwnnk ......kkWk .......kWk ......kWk."),
                 plates=[(23.5, 27, 8, 3.5, "wpp", (0.3, 0.72), 2.6)]))

# d digger
STRIPES = [(22, 25, "w" * 20), (22, 29, "w" * 20)]
SOIL = [("u", "w")] * 3
level("d1",
      give=(0, 0, 1, 1), wide=[(4, 4, 4), (2, 2, 2), (2, 2, 2), (2, 2, 2)], skin=[SOIL] * 4,
      far=[[("w", "w")] * 3] * 4, tip=(1, None), bare=(1, 2, 3),
      coat=("uuoo", (-0.2, 0.15, 0.86)),
      down=dict(
          legs=[[(37, 36), (41, 35), (42, 41), (41, 46)],
                [(36, 35), (43, 31), (46, 37), (45, 45)],
                [(36, 34), (43, 26), (47, 32), (48, 41)],
                [(35, 33), (41, 22), (48, 27), (50, 36)]],
          belly=(31.5, 27, 7, 5.8, 2.2),
          on_belly=STRIPES,
          head=(25, 31, """..uuuuuwwwww..
                           .uuuuuuwwwwwk.
                           uuuuuuuuwwwwwk
                           uuuuuuuuwwwwwk
                           uuusuuwuwswwwk
                           wuuwskkswwwwkk
                           .wuuwkkwuuwk.
                           .kwwwkkwwwkk.
                           ...eek.kee..""")),
      right=dict(
          far=[[(40, 34), (44, 28), (48, 33), (48, 42)],
               [(37, 32), (39, 25), (43, 31), (42, 42)],
               [(34, 32), (31, 23), (25, 29), (24, 42)],
               [(33, 32), (20, 23), (14, 29), (13, 40)]],
          belly=(21.5, 29.5, 7.6, 5.8, 2.2),
          on_belly=[(12, 28, "w" * 20), (12, 32, "w" * 20)],
          head=(30, 29, """...uuuuuw...
                           ..uuuuuuww..
                           .uuuuuuuuww.
                           uuuuuuuuuwsw
                           wuuuuuuuuwws
                           wwuuuuuwwwww
                           .kkkkkwuuuww
                           ......kkwwwk
                           .......kkeek"""),
          near=[[(38, 36), (44, 35), (45, 40), (44, 46)],
                [(36, 37), (37, 38), (37, 41), (36, 46)],
                [(34, 36), (29, 32), (27, 38), (28, 46)],
                [(33, 35), (24, 32), (19, 37), (19, 46)]]))
SPADE, FAR_SPADE = "WWWe WWWe .We. .W..", "eeee .ee. .e.."
CRUST = ("wuu", (-0.05, 0.3))
def cut(facing, key, fore):
    return [fore] + SETS["d1"][facing][key][1:]


level("d2", like="d1",
      down=dict(claw=[(38, 43, SPADE)], legs=cut("down", "legs", [(37, 36), (41, 35), (42, 40),
            (41, 42)]),
                shields=[(31.5, 29, 7.4, 3.2, *CRUST)], on_belly=[(22, 23, "w" * 20)],
                head=(25, 31, """..uuuuuwwwww..
                           .uuouuuwwwwwk.
                           uuouuuuuwwwwwk
                           uuuuuuuuwwwwwk
                           uuusuuwuwswwwk
                           wuuwskkswwwwkk
                           .wuuwkkwuuwk.
                           .keeekkeeekk.
                           ..keek.keek..
                           ...ek...ke...""")),
      right=dict(claw=[(48, 40, FAR_SPADE), (44, 43, SPADE)], near=cut("right", "near", [(38, 36),
            (44, 35), (45, 39), (44, 42)]),
                 far=cut("right", "far", [(40, 34), (44, 28), (48, 33), (48, 39)]),
                 on_belly=[(12, 28, "w" * 9), (12, 32, "w" * 10)],
                 shields=[(25.2, 28.4, 3.8, 6.6, "wuuo", (-0.05, 0.3, 0.9))],
                 head=(30, 29, """...uuuuuw...
                           ..uuouuuww..
                           .uuouuuuuww.
                           uuuuuuuuuwsw
                           wuuuuuuuuwws
                           wwuuuuuwwwww
                           .kkkkkwuuuww
                           ......kkeeek
                           .......kkeek
                           ........kke.""")))
IRON = ("nnby", (-0.15, 0.35, 0.78))
CUFF = [("u", "w"), ("b", "n"), ("b", "n")]
LONG = "WWWWe WWWWe .WWe. .WWe. ..W.. ..W.."
level("d3", like="d2",
      skin=[CUFF, SOIL, SOIL, SOIL], far=[[("w", "w"), ("b", "n"), ("n", "n")]] + [[("w",
            "w")] * 3] * 3,
      down=dict(claw=[(37, 41, LONG)], on_belly=[],
                shields=[(31.5, 27.4, 7.2, 2.8, *IRON), (31.5, 23.2, 6.2, 2.8, *IRON)],
                head=(24, 30, """....yyybbbbn....
                           ..yyybbbbnnnnn..
                           .yybbbbnnnnnnnn.
                           yybbbnnnnnnnnnnn
                           bbbbbbbbnnnnnnnn
                           .kkkknnnnnnkkkk.
                           .kwurrkkkkrrwwk.
                           ..wuuwkkkkwuwk..
                           ..keeekkkkeeek..
                           ...keek..keek...
                           ....ek....ke....""")),
      right=dict(claw=[(49, 38, "eeeee .eee. .eee. ..e.."), (43, 41, LONG)], on_belly=[],
                 far=swap("d1", "right", "far", n0=[(40, 33), (45, 27), (50, 32), (50, 38)],
                          n1=[(37, 32), (38, 25), (40, 31), (40, 41)]),
                 shields=[(25.4, 27.6, 4, 5.4, *IRON), (18.6, 26.8, 6, 4.4, *IRON, 2.4)],
                 head=(29, 28, """....yyybbn...
                           ..yyybbbnnnn.
                           .yybbbnnnnnnn
                           yybbbnnnnnnnn
                           bbbbbbbbbnnnn
                           nnnnnkkkkkkkk
                           kwwuuuuuwwrrw
                           .kkkkkwuuuuww
                           .......kkeeek
                           ........kkeek
                           .........kke.""")))

# e cave
PALE = [("y", "b")] * 3
level("e1",
      give=(0, 1, 0, 1), wide=[(2, 2, 1)] * 4, skin=[PALE] * 4, far=[[("b",
            "b")] * 3] * 4, tip=(1, None),
      coat=("nbyW", (-0.35, 0.1, 0.8)),
      down=dict(
          legs=[[(33, 36), (37, 33), (39, 39), (36, 46)],
                [(34, 35), (41, 28), (44, 35), (42, 45)],
                [(34, 34), (43, 23), (47, 31), (47, 41)],
                [(34, 33), (40, 19), (48, 25), (50, 35)]],
          belly=(31.5, 27, 4.7, 5),
          head=(28, 32, "..yyyy.. .yWyyyb. yWyyyybb ykyyyykb bykyykbb .bbkkbb. ..ek.ke.")),
      right=dict(
          far=[[(38, 33), (45, 22), (49, 30), (50, 41)],
               [(36, 32), (39, 20), (44, 27), (44, 42)],
               [(34, 32), (30, 20), (25, 26), (23, 42)],
               [(33, 32), (19, 20), (13, 27), (13, 40)]],
          belly=(23, 29, 5.8, 5),
          head=(33, 31, "..yyyy... .yWyyyb.. yWyyyyyb. yyyyyyykb byyyyyykb .bbbbyybb .....kkek"),
          near=[[(38, 36), (44, 33), (47, 38), (47, 46)],
                [(36, 36), (39, 35), (41, 39), (39, 46)],
                [(35, 36), (30, 31), (28, 38), (29, 46)],
                [(34, 35), (24, 32), (18, 38), (17, 46)]]))
GLOVE = [("y", "b"), ("y", "b"), ("n", "n")]
SPUR = ((1, 0, -0.5, -0.8, ("bbb", "bbb")),)
CORE = ("byW", (-0.35, 0.72))
level("e2", like="e1", wide=[(2, 2, 2)] * 4, skin=[GLOVE] * 4, far=[[("b", "b"), ("b", "b"), ("n",
      "n")]] * 4,
      spikes={3: SPUR, 2: SPUR}, coat=("nnnn", (-0.35, 0.1, 0.5)),
      down=dict(plates=[(31, 26.3, 3.4, 3.7, *CORE)],
                head=(28, 32, "..yyyy.. .yWyyyb. yWyyyybb ykyyyykb bykyykbb .bbkkbb. .eek.kee "
                      "..ek.ke. ..ek.ke. ...e.e..")),
      right=dict(plates=[(22.4, 28.6, 4.3, 3.4, *CORE)],
                 head=(33, 31, "..yyyy... .yWyyyb.. yWyyyyyb. yyyyyyykb byyyyyykb .bbbbyybb "
            ".....kkee .....kkee .......e.")))
RIBS = "..2222.. .2WWWW2. nnnnnnnn 12WWWW21 12222221 nnnnnnnn .122221."
DEEP = [("b", "n"), ("b", "n"), ("y", "y")]
level("e3", like="e2", skin=[DEEP] * 4, far=[[("n", "n"), ("n", "n"), ("b", "b")]] * 4,
      spikes={n: ((1, 0, -0.5, -0.8, ("bbbb", "nnnn")),) for n in (3, 2, 1)},
      coat=("nnnb", (-0.35, 0.1, 0.5)), light={"1": "b" * 8, "2": "yyyWWWWy"},
      down=dict(belly=(31.5, 26.5, 5.6, 6), plates=[],
                on_belly=[(28, 23, RIBS)],
                head=(28, 32, "..bbbb.. .bybbbn. bybbbbnn bWbbbbWn nbWbbWnn .nnkknn. .WWk.kWW "
                      "..Wk.kW. ...W.W..")),
      right=dict(belly=(22.5, 28.5, 6.6, 6), plates=[],
                 on_belly=[(18, 25, RIBS)],
                 head=(33, 31, "..bbbb... .bybbbn.. bybbbbbn. bbbbbbbWn nbbbbbbWn .nnnnbbnn "
                       ".....kkWW ......kkW .......W.")))

if __name__ == "__main__":
    for key in sys.argv[1:] or sorted(SETS):
        for facing in ("down", "right"):
            cells = [figure(SETS[key], facing, i) for i in range(8)]
            glyph.save(cells, "spider", f"{key[0]}_{facing}_{key[1]}")
