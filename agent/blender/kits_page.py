# builds the strips of review 2026-12-04-forms-kits (kb/forms-plan.txt) from the rendered kit
# shots of kits_cyborg.py and kits_vampire.py: the body frames (px raster grids) are placed
# in a 112x56 cell on grass, travel and the 2d overlays (flames, beam, bolt, mist, wisps) and
# a target dummy are drawn on in the game's 16 glyph colors. mockups, not final art.
# run (plain python 3, stdlib only):
#   python3 -I agent/blender/kits_page.py <dir with r_<action>.txt grids> <out dir for s_*.txt>
# then `px view s_<name>.txt s_<name>.png 1` makes each strip's png (1x, a row of frames).
import math
import os
import sys

W, H = 112, 56
GY = 50  # the ground row of the figures
SPEC = None


# ---- grids ----
def parse(path):
    """-> (frames: list of rows (list of strings), marks {(name, i): (x, y, ang)})"""
    rows, marks = [], {}
    for line in open(path):
        line = line.rstrip("\n")
        if line.startswith("# mark"):
            _, _, name, i, x, y, ang = line.split()
            marks[(name, int(i))] = (float(x), float(y), float(ang))
        elif line and not line.startswith("#"):
            rows.append(line.replace(" ", ""))
    h = len(rows)
    fw = h  # frames are square only for the cyborg; the caller passes the width
    return rows, marks


def split(rows, fw):
    n = len(rows[0]) // fw
    return [[r[i * fw:(i + 1) * fw] for r in rows] for i in range(n)]


class Canvas:
    def __init__(self, w=W, h=H, seed=1):
        self.w, self.h = w, h
        self.p = [["g"] * w for _ in range(h)]
        # sparse lime flecks, fixed per page
        for y in range(h):
            for x in range(w):
                if (x * 7 + y * 13 + seed * 5) % 29 == 0 and (x + 2 * y) % 3 == 0:
                    self.p[y][x] = "l"

    def put(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h and c != ".":
            self.p[y][x] = c

    def get(self, x, y):
        return self.p[y][x] if 0 <= x < self.w and 0 <= y < self.h else "."

    def sprite(self, rows, x0, y0, keep=1.0, only=None, recolor=None):
        for j, r in enumerate(rows):
            for i, c in enumerate(r):
                if c == ".":
                    continue
                if keep < 1.0 and not bayer_keep(i + x0, j + y0, keep):
                    continue
                self.put(x0 + i, y0 + j, recolor if recolor and c != "k" else c)

    def rows(self):
        return ["".join(r) for r in self.p]


BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def bayer_keep(x, y, frac):
    return BAYER[int(y) % 4][int(x) % 4] < frac * 16


# ---- drawing ----
def disc(c, cx, cy, r, col, keep=1.0):
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r and (keep >= 1.0 or bayer_keep(x, y, keep)):
                c.put(x, y, col)


def line(c, x0, y0, x1, y1, cols, width=1):
    """cols: glyphs from the edge to the core, e.g. 'iWi' for width 3"""
    n = max(1, int(max(abs(x1 - x0), abs(y1 - y0)) * 2))
    ang = math.atan2(y1 - y0, x1 - x0)
    nx, ny = -math.sin(ang), math.cos(ang)
    k = len(cols)
    for s in range(n + 1):
        t = s / n
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        for j, col in enumerate(cols):
            o = j - (k - 1) / 2
            c.put(x + nx * o, y + ny * o, col)


def jet(c, x, y, dx, dy, length, th, cols="WsoR"):
    """a flame from (x, y) away along (dx, dy): snow core, sand, orange, red tail"""
    d = math.hypot(dx, dy)
    dx, dy = dx / d, dy / d
    cols = cols.replace("R", "r")
    for s in range(int(length * 2)):
        t = s / (length * 2)
        r = th * (1 - t * 0.85)
        col = cols[min(len(cols) - 1, int(t * len(cols)))]
        disc(c, x + dx * t * length, y + dy * t * length, r, col)


def ring(c, cx, cy, r, col, keep=1.0):
    for a in range(0, 360, 4):
        x = cx + math.cos(math.radians(a)) * r
        y = cy + math.sin(math.radians(a)) * r * 0.62
        if keep >= 1.0 or bayer_keep(int(x), int(y), keep):
            c.put(x, y, col)


def mist(c, cx, cy, w, h, keep=1.0, seed=0):
    """a low cloud: snow core, sky body, blue rim, dithered edge"""
    for y in range(int(cy - h), int(cy + h) + 1):
        for x in range(int(cx - w), int(cx + w) + 1):
            e = ((x - cx) / w) ** 2 + ((y - cy) / h) ** 2
            e += 0.18 * math.sin(x * 0.9 + seed) * math.cos(y * 1.3 + seed * 2)
            if e > 1:
                continue
            col = "W" if e < 0.25 else "y" if e < 0.62 else "b" if e < 0.88 else "n"
            if e > 0.62 and not bayer_keep(x, y, 0.8 - 0.3 * e):
                continue
            if keep < 1.0 and not bayer_keep(x + 1, y + 2, keep):
                continue
            c.put(x, y, col)


DUMMY = [
    "..kkkkkkkk..",
    ".kbbbbbbbbk.",
    "kbyybbbbbbbk",
    "kbWybbbbbbnk",
    "kbyybbbbbbnk",
    "kbbbbbbbbbnk",
    "kbbbbbbbbnnk",
    ".kbbbbbbnnk.",
    ".kkkkkkkkkk.",
    ".kn.kkkk.nk.",
    ".kn......nk.",
    ".kk......kk.",
]


def dummy(c, x, y, flash=False, pale=0.0, lamp_right=False):
    """a target robot (12x12), its lamp on the left (it faces the hero)"""
    rows = DUMMY
    if lamp_right:
        rows = [r[::-1] for r in rows]
    if flash:
        rows = ["".join("W" if ch not in ".k" else ch for ch in r) for r in rows]
    c.sprite(rows, x, y)
    if pale:
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch in "by" and not bayer_keep(i + x, j + y, 1 - pale):
                    c.put(x + i, y + j, "n")


def spark(c, x, y, big=1):
    c.put(x, y, "W")
    for d in range(1, big + 1):
        for ox, oy in ((d, 0), (-d, 0), (0, d), (0, -d)):
            c.put(x + ox, y + oy, "W" if d == 1 else "s")


def shadow(c, cx, gy, w=7):
    for x in range(-w, w + 1):
        if bayer_keep(cx + x, gy, 0.5):
            c.put(cx + x, gy, "n")
            c.put(cx + x, gy + 1, "n") if abs(x) < w - 2 and bayer_keep(cx + x, gy + 1, 0.3) else None


# ---- figures ----
class Rig:
    """the rendered frames of one action: rows, center column, ground row, mark offset"""

    def __init__(self, path, fw, center, ground, mark_dx, mark_dy):
        rows, self.marks = parse(path)
        self.frames = split(rows, fw)
        self.center, self.ground = center, ground
        self.mdx, self.mdy = mark_dx, mark_dy

    def put(self, c, i, cx, gy, keep=1.0, flip=False, recolor=None):
        fr = self.frames[i]
        if flip:
            fr = [r[::-1] for r in fr]
        c.sprite(fr, int(round(cx - self.center)), int(round(gy - self.ground)), keep,
                 recolor=recolor)

    def mark(self, name, i, cx, gy, flip=False):
        """the mark's place in the canvas"""
        x, y, ang = self.marks[(name, i)]
        x = x - self.mdx - self.center
        y = y - self.mdy - self.ground
        if flip:
            x, ang = -x, 180 - ang
        return cx + x, gy + y, ang


def shot_path(d, name):
    return os.path.join(d, name)


# ---- strips ----
def write_strip(outdir, name, canvases):
    rows = [""] * canvases[0].h
    for c in canvases:
        for j, r in enumerate(c.rows()):
            rows[j] += r
    with open(os.path.join(outdir, f"s_{name}.txt"), "w") as f:
        f.write("\n".join(rows) + "\n")


def tip(x, y, ang, length):
    a = math.radians(ang)
    return x + math.cos(a) * length, y + math.sin(a) * length


# ---- the cyborg's options ----
def cyborg_rig(d, name):
    return Rig(os.path.join(d, f"r_{name}.txt"), 48, 24, 46, 8, 8)


def ram(d):
    rig = cyborg_rig(d, "ram")
    dx = [0, 3, 12, 24, 27, 30, 38, 48, 58, 62]
    dy = [0, 0, 0, 0, 0, -2, -5, -9, -11, -11]
    out = []
    for i in range(10):
        c = Canvas(seed=1)
        cx, gy = 22 + dx[i], GY + dy[i]
        hit = i in (3, 4)
        ddx = 0 if i < 3 else 3
        behind = dy[i] < 0
        if behind:
            rig.put(c, i, cx, gy)
        dummy(c, 55 + ddx, GY - 11, flash=hit)
        if not behind:
            shadow(c, cx, gy + 1)
            rig.put(c, i, cx, gy)
        if i in (1, 2, 3):
            jet(c, cx - 6, gy - 16, -1, 0.1, (5, 9, 10)[i - 1], 2.4)
        if i in (5, 6, 7):
            jet(c, cx - 6, gy - 15, -1, 0.55, (5, 9, 10)[i - 5], 2.4)
        if i == 1:
            for k in range(3):
                disc(c, cx - 8 - k * 3, gy - 1, 1.2, "e", 0.7)
        if i == 3:
            spark(c, 54, GY - 8, 2)
        if i in (4,):
            spark(c, 55, GY - 7, 1)
        out.append(c)
    return out


def hover(d):
    rig = cyborg_rig(d, "hover")
    out = []
    for i in range(8):
        c = Canvas(seed=2)
        # a shallow pond across the bottom, ripples scrolling back as the cyborg glides
        for y in range(GY - 6, H):
            for x in range(W):
                c.p[y][x] = "b" if (y + x // 9) % 7 else "y"
        for y in range(GY - 6, H, 3):
            for x in range(W):
                if (x + i * 6 + y * 5) % 24 < 5:
                    c.p[y][x] = "y" if y % 2 else "W"
        for x in range(W):
            c.p[GY - 6][x] = "y"
        cx, gy = 54, GY - 4 + (0, -1)[i % 2]
        rig.put(c, i, cx, gy)
        for ox in (-4, 3):
            disc(c, cx + ox, GY - 1, 1.3, "s")
            c.put(cx + ox, GY, "o")
        ring(c, cx - 1, GY + 3, 8 + (i % 4) * 2, "W", 0.6)
        out.append(c)
    return out


def rail(d):
    rig = cyborg_rig(d, "rail")
    out = []
    x0, x1 = 20, 68
    for i in range(8):
        c = Canvas(seed=3)
        if 1 <= i <= 3:
            ring(c, x1, GY - 1, 7, "s")
            ring(c, x1, GY - 1, 4, "W", 0.6)
        if i == 4:
            ring(c, x1, GY - 1, 9, "W", 0.5)
        if i in (0, 1):
            shadow(c, x0, GY + 1)
            rig.put(c, i, x0, GY)
            if i == 1:
                x, y, _ = rig.mark("neck", i, x0, GY)
                spark(c, x + 3, y - 3, 2)
        elif i == 2:
            # the blink: the body a ghost at the start, a thin line to the target
            rig.put(c, i, x0 + 3, GY, keep=0.45)
            for x in range(x0 + 6, x1 - 4):
                if x % 3:
                    c.put(x, GY - 14, "W")
                    c.put(x, GY - 15, "i") if x % 2 else None
        else:
            shadow(c, x1, GY + 1)
            rig.put(c, i, x1, GY, recolor="W" if i == 3 else None)
            if i == 3:
                spark(c, x1 + 4, GY - 14, 3)
                for k in range(4):
                    c.put(x1 - 6 - k, GY - 14, "W")
        out.append(c)
    return out


def beam(c, x, y, ang, length, hot=True, back=0):
    x0, y0 = tip(x, y, ang, 2)
    x1, y1 = tip(x, y, ang, length)
    line(c, x0, y0, x1, y1, "iWi" if hot else "pip")
    disc(c, x1, y1, 0.8, "W" if hot else "i")


def saber(d):
    rig = cyborg_rig(d, "saber")
    dx = [0, 0, 2, 2, 3, 6, 6, 10, 10, 10]
    flash = {2: 1, 3: 1, 5: 1, 7: 1, 8: 1}
    push = {7: 2, 8: 3, 9: 3}
    # the beam's angle per frame (deg, clockwise from the right; the arm's own bone angle
    # is steep) and the sweep it cut since the last frame (from, to) drawn as a smear
    angle = {1: -78, 2: 4, 3: 18, 4: 196, 5: -28, 6: 188, 7: 8, 8: 8}
    sweep = {2: (-78, 4), 3: (4, 18), 5: (196, 332)}
    out = []
    for i in range(10):
        c = Canvas(seed=4)
        cx, gy = 36 + dx[i], GY
        dummy(c, 62 + push.get(i, 0) + (1 if i in (2, 5) else 0), GY - 11, flash=i in flash)
        shadow(c, cx, gy + 1)
        rig.put(c, i, cx, gy)
        x, y, _ = rig.mark("fist", i, cx, gy)
        if 1 <= i <= 8:
            hot = i in (2, 3, 5, 7, 8)
            length = 19 if i in (7, 8) else 14
            if i in sweep:
                a0, a1 = sweep[i]
                n = 14
                for k in range(n + 1):
                    ang = a0 + (a1 - a0) * k / n
                    for r, col in ((length - 1, "i"), (length - 3, "p")):
                        ex, ey = tip(x, y, ang, r)
                        if k % 2 == 0 or r == length - 1:
                            c.put(ex, ey, col)
            if i in (7, 8):
                for k in range(4):
                    c.put(x - 6 - k * 3, y, "i")
            beam(c, x, y, angle[i], length, hot)
        if i in (2, 5):
            spark(c, 60, GY - 8, 1)
        if i == 7:
            spark(c, 61, GY - 8, 3)
        out.append(c)
    return out


def cannon(d):
    rig = cyborg_rig(d, "cannon")
    out = []
    boltx = {4: 46, 5: 74, 6: 104}
    for i in range(8):
        c = Canvas(seed=5)
        cx, gy = 24, GY
        hit = i in (5, 6)
        dummy(c, 66, GY - 11, flash=hit)
        dummy(c, 92, GY - 11, flash=i == 6)
        shadow(c, cx, gy + 1)
        rig.put(c, i, cx, gy)
        x, y, a = rig.mark("fist", i, cx, gy)
        mx, my = tip(x, y, a, 4)
        if i == 2:
            disc(c, mx, my, 1.0, "s")
        if i == 3:
            disc(c, mx + 1, my, 2.4, "s")
            disc(c, mx + 1, my, 1.2, "W")
            spark(c, mx + 5, my, 2)
            for k in range(3):
                disc(c, x - 2 + k * 2, y - 6 - k * 2, 1.3 + k * 0.3, "W", 0.8)
        if i in boltx:
            hx = boltx[i]
            line(c, hx - 18, my, hx, my, "oWo")
            for k in range(6):
                c.put(hx - 18 - k * 2, my, "s") if k % 2 == 0 else None
            disc(c, hx + 1, my, 1.6, "W")
            c.put(hx + 3, my, "s")
        if i in (4, 5):
            for k in range(3):
                disc(c, x + 1 + k, y - 8 - k * 3 - (i - 4) * 2, 1.4 + 0.3 * k, "W", 0.7)
        if i == 7:
            for k in range(3):
                disc(c, x - k, y - 8 - k * 2, 1.2, "y", 0.6)
        out.append(c)
    return out


def punch(d):
    rig = cyborg_rig(d, "punch")
    dx = [0, 0, 1, 0, 14, 20, 21, 21, 21, 20]
    dxs = [0, 0, 0, 0, 0, 4, 12, 20, 24, 26]
    out = []
    for i in range(10):
        c = Canvas(seed=6)
        shake = (0, 0, 1, -1)[i] if i < 4 else 0
        cx, gy = 34 + dx[i] + shake, GY
        dummy(c, 64 + dxs[i], GY - 11, flash=i in (5, 6))
        shadow(c, cx, gy + 1)
        rig.put(c, i, cx, gy)
        x, y, a = rig.mark("fist", i, cx, gy)
        if 1 <= i <= 3:
            r = (2, 4, 6)[i - 1]
            ring(c, x, y + 1, r, "o")
            if i >= 2:
                ring(c, x, y + 1, r - 2, "s", 0.7)
            for k in range(i * 3):
                ang = k * 2.3 + i
                c.put(x + math.cos(ang) * (r + 2), y + 1 + math.sin(ang) * (r + 2) * 0.7, "W" if k % 2 else "r")
            disc(c, x, y + 1, 1.2 + 0.6 * i, "s" if i < 3 else "W", 1.0)
        if i == 4:
            line(c, x - 10, y, x + 1, y, "rsr")
            disc(c, x + 1, y, 2.2, "W")
        if i in (5, 6, 7):
            rx = 62 + dxs[i] // 2
            r = (5, 11, 16)[i - 5]
            ring(c, rx, GY - 6, r, "W")
            ring(c, rx, GY - 6, r - 2, "i", 0.8)
            ring(c, rx, GY - 6, r - 4, "o", 0.6)
            if i == 5:
                spark(c, rx, GY - 6, 4)
        if i in (8, 9):
            for k in range(3):
                disc(c, x - 2 + k * 2, y - 7 - k * 2 - (i - 8) * 2, 1.4, "W", 0.7)
        out.append(c)
    return out


CYBORG = {"ram": ram, "hover": hover, "rail": rail, "saber": saber, "cannon": cannon,
          "punch": punch}


# ---- the vampire's options ----
def vamp_rig(d, name):
    return Rig(os.path.join(d, f"r_{name}.txt"), 64, 32, 46, 16, 8)


def bez(a, b, c, t):
    u = 1 - t
    return (u * u * a[0] + 2 * u * t * b[0] + t * t * c[0],
            u * u * a[1] + 2 * u * t * b[1] + t * t * c[1])


def wisp(c, a, b, t, trail=4, lift=11, spread=0.07):
    """a red wisp along a bent path from a to b, head at t, a fading tail behind it"""
    ctl = ((a[0] + b[0]) / 2, min(a[1], b[1]) - lift)
    for k in range(trail + 1):
        tt = t - k * spread
        if tt < 0:
            continue
        x, y = bez(a, ctl, b, tt)
        if k == 0:
            disc(c, x, y, 2.3, "r")
            disc(c, x, y, 1.2, "i")
            c.put(x, y, "W")
        else:
            disc(c, x, y, 1.9 if k < 3 else 1.2, "r" if k < 4 else "i")


def mist_step(d):
    rig = vamp_rig(d, "mist")
    out = []
    # (body x, keep, cloud (x, w, h, keep) or None)
    plan = [
        (20, 1.0, None),
        (20, 0.65, (20, 7, 3, 0.7)),
        (21, 0.25, (22, 10, 6, 0.9)),
        (None, 0, (38, 13, 8, 1.0)),
        (None, 0, (58, 13, 8, 1.0)),
        (80, 0.35, (78, 11, 7, 0.9)),
        (82, 0.8, (82, 8, 3, 0.7)),
        (82, 1.0, None),
    ]
    for i, (bx, keep, cloud) in enumerate(plan):
        c = Canvas(seed=7)
        dummy(c, 50, GY - 11, lamp_right=False)
        if bx is not None:
            shadow(c, bx, GY + 1) if keep > 0.7 else None
            rig.put(c, i, bx, GY, keep=keep)
        if cloud:
            x, w, h, k = cloud
            mist(c, x, GY - 8 if w > 9 else GY - 3, w, h, k, seed=i)
            if i in (3, 4, 5):
                # the dummy shows through the middle of the cloud: it passes through
                dummy(c, 50, GY - 11)
                mist(c, x, GY - 8, w, h, 0.5, seed=i + 3)
        if i in (3, 4):
            for k in range(5):
                mist(c, cloud[0] - 8 + k * 4, GY - 1, 3, 1.6, 0.9, seed=i + k)
        out.append(c)
    return out


def shadow_step(d):
    rr = vamp_rig(d, "shadow_r")
    rl = vamp_rig(d, "shadow_l")
    out = []
    ax, bx = 20, 88
    for i in range(8):
        c = Canvas(seed=8)
        dummy(c, 58, GY - 11)
        if i == 0:
            shadow(c, ax, GY + 1)
            rr.put(c, 0, ax, GY)
        elif i == 1:
            rr.put(c, 1, ax, GY, keep=0.55)
            mist(c, ax, GY - 4, 8, 4, 0.8, seed=1)
        elif i == 2:
            mist(c, ax, GY - 3, 7, 3, 0.55, seed=2)
        elif i == 3:
            mist(c, bx, GY - 3, 6, 3, 0.7, seed=3)
            for k in range(7):
                c.put(ax + 12 + k * 6, GY - 1, "n")
        elif i == 4:
            rl.put(c, 4, bx, GY, keep=0.5)
            mist(c, bx, GY - 5, 8, 5, 0.7, seed=4)
        elif i == 5:
            shadow(c, bx, GY + 1)
            rl.put(c, 5, bx, GY, keep=0.85)
            mist(c, bx, GY - 1, 7, 2, 0.6, seed=5)
        else:
            shadow(c, bx, GY + 1)
            rl.put(c, i, bx, GY)
        out.append(c)
    return out


def latch(d):
    rig = vamp_rig(d, "latch")
    out = []
    cxs = [22, 22, 32, 32, 32, 32, 32, 32, 32, 30]
    for i in range(10):
        c = Canvas(seed=9)
        cx = cxs[i]
        hx, hy, _ = rig.mark("hand", i, cx, GY)
        nx, ny, _ = rig.mark("neck", i, cx, GY)
        held = 3 <= i <= 8
        if held:
            dx0, dy0 = hx - 1, hy - 9
            pale = (0, 0, 0, 0.1, 0.3, 0.5, 0.65, 0.8, 0.9)[i]
            flash = i == 6
        else:
            dx0, dy0 = (56 if i < 3 else 62), GY - 11
            pale, flash = (0.9 if i == 9 else 0), False
        shadow(c, cx, GY + 1)
        rig.put(c, i, cx, GY)
        dummy(c, dx0, dy0, flash=flash, pale=pale)
        if i == 2:
            spark(c, hx + 3, hy - 2, 1)
        if i in (4, 5, 6, 7, 8):
            a = (dx0 + 5, dy0 + 6)
            b = (nx + 2, ny + 6)
            for k in range(3):
                wisp(c, a, b, ((i - 4) * 0.22 + k * 0.33) % 1.0 + 0.05, trail=3, lift=9)
        if i == 5:
            # a robot's bolt from the right: the held one is the shield
            line(c, 96, dy0 + 5, 112, dy0 + 5, "oWo")
            line(c, 104, dy0 + 5, 112, dy0 + 5, "sWs")
        if i == 6:
            line(c, dx0 + 12, dy0 + 5, dx0 + 22, dy0 + 5, "oWo")
            spark(c, dx0 + 13, dy0 + 5, 3)
        if i in (7, 8):
            spark(c, nx + 2, ny + 4, 1 + (i == 8))
        out.append(c)
    return out


def heal(d):
    rig = vamp_rig(d, "heal")
    out = []
    cxs = [22, 22, 32, 35, 33, 30, 28, 28]
    for i in range(8):
        c = Canvas(seed=10)
        cx = cxs[i]
        hx, hy, _ = rig.mark("hand", i, cx, GY)
        nx, ny, _ = rig.mark("neck", i, cx, GY)
        shadow(c, cx, GY + 1)
        rig.put(c, i, cx, GY)
        dummy(c, 50 + (1 if i == 3 else 0), GY - 11, flash=i == 3)
        ctr = (56, GY - 6)
        chest = (nx + 2, ny + 6)
        if i == 3:
            for k in range(3):
                line(c, 52 + k * 3, GY - 13 + k, 59 + k * 3, GY - 2 + k, "rr")
            spark(c, 52, GY - 7, 3)
            for k in range(6):
                c.put(48 + k * 2 % 7, GY - 15 + (k * 5) % 9, "r")
        if i in (4, 5, 6):
            wisp(c, ctr, chest, (0.12, 0.5, 0.92)[i - 4], trail=5, lift=14)
        if i == 6:
            spark(c, chest[0], chest[1], 2)
            ring(c, chest[0], chest[1], 6, "i", 0.7)
        if i == 7:
            c.put(chest[0], chest[1], "i")
            c.put(chest[0] + 3, chest[1] - 4, "W")
        out.append(c)
    return out


VAMPIRE = {"mist": mist_step, "shadow": shadow_step, "latch": latch, "heal": heal}


# frames a strip plays: the longest of the steps it sits in (a shorter move holds its last
# frame; the hover run is a loop and keeps cycling)
COUNT = {"ram": 10, "hover": 10, "rail": 10, "saber": 10, "cannon": 10, "punch": 10,
         "mist": 8, "shadow": 8, "latch": 10, "heal": 10}


def pad(name, canvases):
    n = COUNT[name]
    k = len(canvases)
    while len(canvases) < n:
        canvases.append(canvases[len(canvases) % k] if name == "hover" else canvases[-1])
    return canvases


def main():
    d, outdir = sys.argv[1], sys.argv[2]
    only = sys.argv[3:] or None
    for name, fn in {**CYBORG, **globals().get("VAMPIRE", {})}.items():
        if only and name not in only:
            continue
        write_strip(outdir, name, pad(name, fn(d)))


if __name__ == "__main__":
    main()
