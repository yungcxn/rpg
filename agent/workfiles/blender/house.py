# houses (m6, kb/world-plan.txt section 2): a kit of parts (walls, timber frames, stones,
# roofs, doors, windows, chimneys, old world tech) assembled per house and rendered whole in
# the world's view, then cut into 16 px tiles. HOUSE=a|b|c|barn picks one:
#   a: thatch over a timber frame with white plaster, a stone chimney
#   b: slate over fieldstone, two dormers, gable chimneys, a gabled door hood
#   c: a farmhouse of reused old world parts: corrugated sheets, a solar panel, a stovepipe
#   barn: board walls on a stone plinth, a red double door, a hay loft door, slates
# real meters beside the player (the player's 22 px are 1.76 m: M px a meter): a door 2 m,
# walls about 3 m to the eaves. units are art px, x right, y away from the viewer (0 is the
# front wall), z up. TILT 1: the world's view (ground depth and height 1:1 on screen).
# built and exported by agent/workfiles/blender/export.py (kit parts are bmesh functions), `px raster`.
# D (the user's pixels as texture): px raster <tri> house tex <material> <grid>..., grids in
# agent/workfiles/art/house: a: thatch tex_hatch, timber tex_bark, stone and stone_dark cliff;
# b: stone, stone_dark cliff, timber tex_bark; c: timber and wood_end tex_bark.
# into the sheet: agent/workfiles/art/house/sheet_<house>.txt (px rasterize, relief: elevation and
# normals from the render; CELL is the stamp, its last row the front wall's ground line)

import math
import os
import random

import bmesh
from mathutils import Matrix

M = 12.5
TILT = 1.0
HOUSE = os.environ.get("HOUSE", "a")
# a's straw: material and flute depth (plain: thatch 0.6; the rework, the user: calmer and
# darker, the plain one read as an orange mass with rays; the judge's pick: dark)
THATCH = {"plain": ("thatch", 0.6), "rust": ("thatch_rust", 0.6),
          "old": ("thatch_old", 0.35), "dark": ("thatch_dark", 0.35)}[
    os.environ.get("THATCH", "dark")]
# LIT=1: the night glass only: glass and its glint in glass_lit, every other part a hole
# (it hides what is behind it and renders clear, so the raster's outline inks the frame and
# bars around the panes); one 16 px shot per tile of each kind of window; WINDOWS: every
# window's kind, its overlay's top left in the stamp, its light (ground point and height),
# printed for art.houses
LIT = os.environ.get("LIT") == "1"
WINDOWS = []

PARTS = []


def part(name, build, mat, shade=None):
    if LIT:
        mat = "glass_lit" if mat in ("glass", "glint") and name != "latch" else "hole"
    PARTS.append((f"{name}.{len(PARTS)}", "root", build, (1, 1, 1), (0, 0, 0), (0, 0, 0),
                  mat, shade))


def box(x0, y0, z0, x1, y1, z1):
    def build(bm):
        r = bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=(x1 - x0, y1 - y0, z1 - z0), verts=r["verts"])
        bmesh.ops.translate(bm, vec=((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
                            verts=r["verts"])
    return build


def hull(points, smooth=False):
    def build(bm):
        vs = [bm.verts.new(p) for p in points]
        bmesh.ops.convex_hull(bm, input=vs)
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for f in bm.faces:
            f.smooth = smooth
    return build


# a cylinder along z (axis "z") or toward the viewer (axis "y": its end a disc facing us)
def cyl(x, y, z, length, r, r_end=None, axis="z", seg=12):
    def build(bm):
        end = r if r_end is None else r_end
        res = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=end,
                                    depth=length)
        if axis == "y":
            bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(90), 3, "X"),
                             verts=res["verts"])
        if axis == "x":
            bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(90), 3, "Y"),
                             verts=res["verts"])
        bmesh.ops.translate(bm, vec=(x, y, z), verts=res["verts"])
        for f in bm.faces:
            f.smooth = axis == "z"
    return build


def ball(x, y, z, r):
    def build(bm):
        res = bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=6, radius=r)
        bmesh.ops.translate(bm, vec=(x, y, z), verts=res["verts"])
        for f in bm.faces:
            f.smooth = True
    return build


# quads between rings (lists of (x, y, z), same length), outward when the lower ring comes
# first and the rings run counter clockwise seen from above
def band(rings, closed=True):
    def build(bm):
        vs = [[bm.verts.new(p) for p in r] for r in rings]
        for lo, hi in zip(vs, vs[1:]):
            n = len(lo)
            for j in range(n if closed else n - 1):
                k = (j + 1) % n
                bm.faces.new((lo[j], lo[k], hi[k], hi[j]))
    return build


# ---------- walls ----------

# a stone or block on a wall's front: its face inset at the edges so each reads as a
# rounded block (lit top edge, dark bottom), set out a little at random
def stone(x0, z0, x1, z1, y, rng, mat="stone", inset=0.8):
    out = y - rng.uniform(0.0, 0.6)
    i = min(inset, (x1 - x0) / 3, (z1 - z0) / 3)
    back = [(x, y + 1.5, z) for x in (x0, x1) for z in (z0, z1)]
    front = [(x, out, z) for x in (x0 + i, x1 - i) for z in (z0 + i, z1 - i)]
    part("stone", hull(back + front), mat)


# field stones in rough courses from x0 to x1, z0 to z1 on the plane y: sizes vary, a share
# of darker stones (the user's cliff mixes rust and wine blocks)
def stone_wall(x0, x1, z0, z1, y, rng, course=(4, 7), length=(4, 11), mats=("stone",),
               dark=0.3, holes=()):
    z = z0
    while z < z1 - 0.5:
        h = min(rng.uniform(*course), z1 - z)
        if z1 - z - h < 3:
            h = z1 - z
        x = x0 - rng.uniform(0, length[0])
        while x < x1:
            w = rng.uniform(*length)
            m = mats[-1] if len(mats) > 1 and rng.random() < dark else mats[0]
            top = z + h - (rng.uniform(0, 1.0) if z + h < z1 else 0)
            for (a, b) in outside(max(x, x0), min(x + w, x1), z, top, holes):
                stone(a, z, b, top, y, rng, m)
            x += w
        z += h


# the parts of the run a..b (at heights z0..z1) that no opening (x0, x1, z0, z1) covers
def outside(a, b, z0, z1, holes):
    runs = [(a, b)]
    for (hx0, hx1, hz0, hz1) in holes:
        if z1 <= hz0 or z0 >= hz1:
            continue
        runs = [r for (p, q) in runs for r in ((p, min(q, hx0)), (max(p, hx1), q))]
    return [(p, q) for (p, q) in runs if q - p > 1.5]


def beam(x0, z0, x1, z1, y=-1.0, mat="timber"):
    part("beam", box(x0, y, z0, x1, 0, z1), mat)


# a diagonal brace in a bay from (x0, z0) to (x1, z1), w px wide across
def brace(x0, z0, x1, z1, w=2.0, y=-1.0, mat="timber"):
    dx, dz = x1 - x0, z1 - z0
    n = math.hypot(dx, dz)
    ox, oz = -dz / n * w / 2, dx / n * w / 2
    pts = []
    for (px, pz) in ((x0 + ox, z0 + oz), (x0 - ox, z0 - oz), (x1 + ox, z1 + oz),
                     (x1 - ox, z1 - oz)):
        pts += [(px, y, pz), (px, 0, pz)]
    part("brace", hull(pts), mat)


# a casement window on the wall plane y: glass behind a frame, a cross bar, a sill
def window(cx, z0, w, h, frame="timber", sill=True, bars=True, y=0.0):
    x0, x1 = cx - w / 2, cx + w / 2
    WINDOWS.append((cx, y, z0, w, h, bars))
    part("glass", box(x0, y - 0.4, z0, x1, y + 1, z0 + h), "glass")
    f = 1.0
    part("frame", box(x0 - f, y - 1.2, z0 + h, x1 + f, y, z0 + h + f), frame)
    part("frame", box(x0 - f, y - 1.2, z0 - f, x0, y, z0 + h), frame)
    part("frame", box(x1, y - 1.2, z0 - f, x1 + f, y, z0 + h), frame)
    if bars:
        part("bar", box(cx - 0.5, y - 0.9, z0, cx + 0.5, y, z0 + h), frame)
        zb = z0 + h * 0.55
        part("bar", box(x0, y - 0.9, zb - 0.5, x1, y, zb + 0.5), frame)
    part("glint", box(x0 + 1, y - 0.6, z0 + h - 3, x0 + 2, y - 0.5, z0 + h - 1.5), "glint")
    if sill:
        part("sill", box(x0 - 2, y - 2.5, z0 - 2, x1 + 2, y, z0), frame)


# a plank door: boards side by side, a latch; recessed behind its frame
def door(cx, w, h, mat, rng, boards=3):
    x0 = cx - w / 2
    bw = w / boards
    for i in range(boards):
        dy = rng.uniform(0, 0.4)
        part("board", box(x0 + i * bw, -0.4 + dy, 0, x0 + (i + 1) * bw, 1, h), mat)
    part("latch", box(cx + w / 2 - 3, -0.9, h * 0.45, cx + w / 2 - 2, -0.6, h * 0.45 + 1),
         "glass")


def window_box(cx, z, w, rng):
    part("planter", box(cx - w / 2, -4, z - 3, cx + w / 2, 0, z), "timber")
    for i in range(int(w // 2)):
        x = cx - w / 2 + 1 + i * 2 + rng.uniform(-0.3, 0.3)
        part("leaf", ball(x, -2.5, z + 0.8, 1.3), "moss")
        if i % 2 == 0:
            part("bloom", ball(x + rng.uniform(-0.5, 0.5), -3.2, z + 1.8, 0.9), "flower")


# ---------- roofs ----------

# a rounded rectangle in plan (half extents ax, ay about (0, cy), corner radius r): its
# points counter clockwise from the front right corner, the same count at every size (so
# rings at two insets pair up point by point)
def ring(ax, ay, cy, r, arc=8, long=34, short=18):
    ax, ay = max(ax, 0.05), max(ay, 0.05)
    r = max(0.04, min(r, ax - 0.01, ay - 0.01))
    corners = ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180))
    pts = []
    for c, (sx, sy, a0) in enumerate(corners):
        cx, cyy = sx * (ax - r), cy + sy * (ay - r)
        for i in range(arc + 1):
            a = math.radians(a0 + 90 * i / arc)
            pts.append((cx + r * math.cos(a), cyy + r * math.sin(a)))
        nx, ny, n0 = corners[(c + 1) % 4]
        end = pts[-1]
        start = (nx * (ax - r) + r * math.cos(math.radians(n0)),
                 cy + ny * (ay - r) + r * math.sin(math.radians(n0)))
        n = short if c % 2 == 0 else long
        for i in range(1, n):
            k = i / n
            pts.append((end[0] + (start[0] - end[0]) * k, end[1] + (start[1] - end[1]) * k))
    return pts


# a thatch over a rounded hip: an eave roll, the straw in bundles running down the slope
# (each ring point set out or in, the same on every ring: flutes), two course steps, a
# ridge band with a pointed lower edge. ax, ay: the eave's half extents about (0, cy) in
# plan, r its corner radius; ze the eave's underside, T its thickness; pitch in degrees
def thatch(ax, ay, cy, r, ze, T, pitch, rng, flute=0.6, mat="thatch"):
    t = math.tan(math.radians(pitch))
    n = len(ring(ax, ay, cy, r))
    sign = [1 if (j + (j // 5) % 2) % 2 else -1 for j in range(n)]
    bulge = [sign[j] * flute * rng.uniform(0.2, 1.0) for j in range(n)]

    def lvl(s, lift=0.0, zig=0.0, fl=1.0):
        a = ring(ax - s - zig, ay - s - zig, cy, r - s - zig)
        b = ring(ax - s + zig, ay - s + zig, cy, r - s + zig)
        out = []
        for j in range(n):
            p, q = a[j - 1], a[(j + 1) % n]
            dx, dy = q[0] - p[0], q[1] - p[1]
            k = math.hypot(dx, dy) or 1.0
            x, y = a[j] if j % 2 else b[j]
            si = s + (zig if j % 2 else -zig)
            f = bulge[j] * fl
            out.append((x + dy / k * f, y - dx / k * f, ze + T + si * t + lift))
        return out

    def flat(s, z, fl):
        return [(x, y, z) for (x, y, _) in lvl(s, fl=fl)]

    part("eave", band([flat(0, ze, 1), flat(-1.4, ze + T * 0.5, 1), flat(0, ze + T, 1)]),
         mat)
    rb = ay - 6.5
    top = ay - 0.06
    steps = (0.0, rb * 0.5, rb + 2.5)
    for s0, s1 in zip(steps, steps[1:]):
        part("course", band([lvl(s0 - 0.6, 0), lvl(s0 - 0.6, 0.9), lvl(s1, 0)]), mat)
    part("ridge", band([lvl(rb, 0, zig=1.8, fl=0.3), lvl(rb, 1.8, zig=1.8, fl=0.3),
                        lvl(top, 1.8, fl=0.3)]), mat)
    return ze + T + ay * t + 1.8


# a slope between two eave-parallel lines (y0, z0) to (y1, z1) from x0 to x1 in rows of
# pieces (slates): each piece's lower edge stands proud of the row under it, so the raster
# lines rows and the joints between pieces that sit at another height; swap: x and y trade
# places (a ridge along y: rows run along y from x0 to x1, the slope rises across x)
def slate_slope(x0, x1, y0, z0, y1, z1, rng, row=4.0, piece=(5, 12), thick=1.0,
                mat="slate", deck=True, swap=False):
    dy, dz = y1 - y0, z1 - z0
    k = math.hypot(dy, dz)
    sg = 1 if dy > 0 else -1
    ny, nz = -dz / k * sg, dy / k * sg

    def at(u, x, lift):
        y, z = y0 + dy * u + ny * lift, z0 + dz * u + nz * lift
        return (y, x, z) if swap else (x, y, z)

    if deck:
        part("deck", hull([at(u, x, lift) for u in (0, 1) for x in (x0, x1)
                           for lift in (-0.6, 0.0)]), mat)
    rows = max(1, round((abs(dz) + abs(dy)) / row))
    for i in range(rows):
        u0, u1 = i / rows - (0.25 / rows if i else 0), (i + 1) / rows
        x = x0 - (rng.uniform(0, piece[0]) if i % 2 else 0)
        while x < x1:
            w = rng.uniform(*piece)
            a, b = max(x, x0), min(x + w, x1)
            up = thick + rng.uniform(-0.3, 0.3)
            pts = [at(u0, a, 0.2), at(u0, b, 0.2), at(u0, a, up), at(u0, b, up),
                   at(u1, a, 0.2), at(u1, b, 0.2)]
            part("slate", hull(pts), mat)
            x += w


# corrugated sheets on a slope: panels of ridges running down the slope (each ridge a
# prism, its two faces lit and shaded), rust or zinc per panel
def sheet_slope(x0, x1, y0, z0, y1, z1, rng, rusty=0.55, panel=12, pitch=3.0, lift=1.0,
                rise=0.9):
    x = x0
    while x < x1 - 0.5:
        w = min(panel, x1 - x)
        m = "sheet_rust" if rng.random() < rusty else "sheet"
        up = lift + rng.uniform(0, 0.3)
        k = x
        while k < x + w - 0.5:
            a, b = k, min(k + pitch, x + w)
            mid = (a + b) / 2
            pts = []
            for (y, z) in ((y0, z0), (y1, z1)):
                pts += [(a, y, z + up), (b, y, z + up), (mid, y, z + up + rise)]
                pts += [(a, y, z), (b, y, z)]
            part("ridge", hull(pts), m)
            k += pitch
        x += w


# a gabled dormer on a roof: its front wall on the plane y with a window, a slate roof
# running back to y_back; z0 where it sits on the roof
def dormer(cx, y, z0, w, wall, y_back, rng, face="stone"):
    ze = z0 + wall
    zr = ze + w / 2
    part("dormer", box(cx - w / 2, y, z0 - 3, cx + w / 2, y_back, ze), face)
    part("gable", hull([(cx - w / 2, y, ze), (cx + w / 2, y, ze), (cx, y, zr - 0.5),
                        (cx - w / 2, y_back, ze), (cx + w / 2, y_back, ze),
                        (cx, y_back, zr - 0.5)]), face)
    window(cx, z0 + 1.5, w - 7, wall - 4, frame="paint_snow", sill=False, y=y)
    for s in (-1, 1):
        ex = cx + s * (w / 2 + 2)
        part("dormer_roof", hull([(cx, y - 2, zr), (cx, y_back, zr), (ex, y - 2, ze - 2),
                                  (ex, y_back, ze - 2), (cx, y - 2, zr + 1.4),
                                  (cx, y_back, zr + 1.4), (ex, y - 2, ze - 0.6),
                                  (ex, y_back, ze - 0.6)]), "slate")


def chimney(x0, x1, y0, y1, z0, z1, rng, pots=2):
    stone_wall(x0, x1, z0, z1, y0, rng, course=(4, 5), length=(4, 7),
               mats=("stone", "stone_dark"))
    part("stack", box(x0, y0 + 0.5, z0, x1, y1, z1), "stone")
    part("cap", box(x0 - 1, y0 - 1, z1, x1 + 1, y1 + 1, z1 + 2), "stone")
    for i in range(pots):
        px = x0 + (x1 - x0) * (i + 1) / (pots + 1)
        part("pot", cyl(px, (y0 + y1) / 2, z1 + 2 + (4 - i) / 2, 4 - i, 1.8), "rust")


# ---------- concept a: thatch over a timber frame and white plaster ----------

def cottage_a():
    rng = random.Random(7)
    W, D, HW = 100, 70, 38
    hx = W / 2
    # plinth and walls; a shade under the eaves (the strip's normals face down)
    door_x, door_w, door_h = 8, 14, 25
    dl, dr = door_x - door_w / 2, door_x + door_w / 2
    stone_wall(-hx - 1, hx + 1, 0, 5, -0.2, rng, course=(5, 5), length=(6, 11),
               mats=("stone", "stone_dark"), holes=[(dl - 3, dr + 3, 0, 99)])
    part("wall", box(-hx, 0, 5, hx, D, HW), "plaster")
    part("shade", box(-hx, -0.04, 25, hx, 0, HW), "plaster", shade=(0, 40, 230))
    # the frame flush with the plaster (no lines): sole plate, posts, jambs, rails, braces
    fy = -0.08
    beam(-hx, 5, dl - 3, 7, fy)
    beam(dr + 3, 5, hx, 7, fy)
    for x0 in (-hx, hx - 3):
        beam(x0, 5, x0 + 3, HW, fy)
    part("step", box(dl - 3, -3, 0, dr + 3, 1, 1.5), "stone")
    beam(dl - 3, 1.5, dl, HW, -0.6)
    beam(dr, 1.5, dr + 3, HW, -0.6)
    win = [(-29, 14), (31, 14)]
    for (cx, w) in win:
        beam(cx - w / 2 - 3, 7, cx - w / 2, HW, fy)
        beam(cx + w / 2, 7, cx + w / 2 + 3, HW, fy)
    for (cx, w) in win:
        beam(cx - w / 2 - 3, 26, cx + w / 2 + 3, 27.5, fy)
    brace(-hx + 3, 7, win[0][0] - win[0][1] / 2 - 3, 28, y=fy)
    brace(hx - 3, 7, win[1][0] + win[1][1] / 2 + 3, 28, y=fy)
    brace(door_x - door_w / 2 - 3, 28, win[0][0] + win[0][1] / 2 + 3, 7, y=fy)
    brace(door_x + door_w / 2 + 3, 28, win[1][0] - win[1][1] / 2 - 3, 7, y=fy)
    # door, windows, window boxes
    door(door_x, door_w, door_h + 3, "paint_blue", rng)
    for (cx, w) in win:
        window(cx, 14, w - 2, 10)
        window_box(cx, 12, w + 2, rng)
    # the thatch: a rounded hip at 42 degrees, 5 px over the walls
    o, T, pitch = 5.0, 6.0, 42
    ze = HW - o * math.tan(math.radians(pitch))
    zr = thatch(hx + o, D / 2 + o, D / 2, 18, ze, T, pitch, rng, flute=THATCH[1],
                mat=THATCH[0])
    # a stone chimney through the ridge, right of the middle; its cap under max_lift 80
    chimney(6, 15, 31, 39, zr - 10, 77, rng, pots=0)
    return (128, 128), (64.0, 127.0)


# ---------- concept b: slate over fieldstone, dormers, gable chimneys, a door hood ----------

def cottage_b():
    rng = random.Random(11)
    W, D, HW = 104, 68, 36
    hx = W / 2
    stones = ("stone", "stone_dark")
    # the front wall of field stones, big quoins at the corners
    for (x0, x1) in ((-hx, -hx + 7), (hx - 7, hx)):
        z, k = 0, 0
        while z < HW:
            h = 7 if z + 7 <= HW else HW - z
            a, b = (x0, x1 + 3 * (k % 2)) if x0 < 0 else (x0 - 3 * (k % 2), x1)
            stone(a, z, b, z + h, 0, rng, inset=1.0)
            z += h
            k += 1
    door_x, door_w, door_h = 0, 14, 25
    holes = [(door_x - door_w / 2, door_x + door_w / 2, 0, door_h)]
    holes += [(cx - 8, cx + 8, 6.5, 29) for cx in (-30, 30)]
    stone_wall(-hx + 7, hx - 7, 0, HW, 0, rng, mats=stones, holes=holes)
    part("wall", box(-hx, 1, 0, hx, D, HW), "stone_dark")
    # a red door under a gabled hood on brackets
    door(door_x, door_w, door_h, "paint_red", rng, boards=4)
    part("lintel", box(door_x - 9, -1.4, door_h, door_x + 9, 0, door_h + 4), "stone")
    hood_o, hood_z, hood_w = 8.0, door_h + 4, 12.0
    for s in (-1, 1):
        part("bracket", box(door_x + s * hood_w - 1, -hood_o, hood_z - 5, door_x + s * hood_w,
                            0, hood_z), "timber")
    hr = hood_z + hood_w
    part("hood_gable", hull([(door_x - hood_w, y, hood_z) for y in (-hood_o + 1, 0)] +
                            [(door_x + hood_w, y, hood_z) for y in (-hood_o + 1, 0)] +
                            [(door_x, y, hr - 1) for y in (-hood_o + 1, 0)]), "paint_snow")
    for s in (-1, 1):
        ex = door_x + s * (hood_w + 2)
        part("hood_roof", hull([(door_x, -hood_o, hr), (door_x, 0, hr), (ex, -hood_o, hood_z - 2),
                                (ex, 0, hood_z - 2), (door_x, -hood_o, hr + 1.5),
                                (door_x, 0, hr + 1.5), (ex, -hood_o, hood_z - 0.5),
                                (ex, 0, hood_z - 0.5)]), "slate")
    # sash windows: white frames, stone lintels and sills
    for cx in (-30, 30):
        window(cx, 9, 11, 15, frame="paint_snow", sill=False)
        part("lintel", box(cx - 8, -1.4, 25, cx + 8, 0, 29), "stone")
        part("sill", box(cx - 8, -2.6, 6.5, cx + 8, 0, 9), "stone")
    # the slate roof at 40 degrees over 3 px eaves and verges, the back slope as a band
    pitch, o = 40, 3.0
    t = math.tan(math.radians(pitch))
    ze, zr = HW - o * t, HW + D / 2 * t
    slate_slope(-hx - 3, hx + 3, -o, ze, D / 2, zr, rng, row=3.4, piece=(8, 15))
    slate_slope(-hx - 3, hx + 3, D + o, ze, D / 2, zr, rng, row=3.0)
    part("ridge", hull([(x, D / 2 + dy, zr + dz) for x in (-hx - 3, hx + 3)
                        for (dy, dz) in ((-2, 0.4), (2, 0.4), (0, 2.2))]), "slate")
    for cx in (-28, 28):
        yd = 12
        dormer(cx, yd, HW + yd * t + 1, 18, 12, yd + 9, rng)
    for s in (-1, 1):
        x0, x1 = (-hx - 1, -hx + 11) if s < 0 else (hx - 11, hx + 1)
        chimney(x0, x1, D / 2 - 6, D / 2 + 6, zr - 8, zr + 11, rng, pots=0)
    return (112, 128), (56.0, 127.0)


# ---------- concept c: a farmhouse from old world parts ----------

def farmhouse_c():
    rng = random.Random(5)
    W, D, HW = 112, 64, 36
    hx = W / 2
    # a plinth of old concrete blocks, board and batten walls
    # a door of painted planks in a timber frame, windows, a road sign as a patch
    door_x, door_w, door_h = -8, 14, 26
    dx0, dx1 = door_x - door_w / 2 - 2, door_x + door_w / 2 + 2
    for (p, q) in ((-hx, dx0), (dx1, hx)):
        stone_wall(p, q, 0, 6, 0, rng, course=(6, 6), length=(8, 8), mats=("sheet",))
    part("wall", box(-hx, 1, 0, hx, D, HW), "timber")
    x = -hx
    while x < hx - 0.5:
        w = min(rng.uniform(5, 7), hx - x)
        y = -0.3 + rng.uniform(0, 0.3)
        a, b = max(x, dx0), min(x + w, dx1)
        if a < b:
            part("board", box(x, y, door_h + 2, x + w, 1, HW), "timber")
            for (p, q) in ((x, a), (b, x + w)):
                if q - p > 0.3:
                    part("board", box(p, y, 6, q, 1, door_h + 2), "timber")
        else:
            part("board", box(x, y, 6, x + w, 1, HW), "timber")
        x += w
        if x < hx - 1 and not dx0 - 1 < x < dx1 + 1:
            part("batten", box(x - 0.6, -1.2, 6, x + 0.6, 0, HW), "timber")
    for (p, q) in ((dx0, dx0 + 2), (dx1 - 2, dx1)):
        part("jamb", box(p, -1.6, 0, q, 0, door_h + 2), "timber")
    part("lintel", box(dx0 - 1, -2.0, door_h, dx1 + 1, 0, door_h + 3), "timber")
    door(door_x, door_w, door_h, "paint_blue", rng, boards=3)
    for cx in (-38, 22):
        window(cx, 12, 14, 12, frame="sheet", sill=True)
    part("sign", cyl(42, -1.4, 19, 1.2, 5.2, axis="y", seg=16), "paint_red")
    part("bar", box(38.5, -2.4, 18, 45.5, -1.6, 20), "paint_snow")
    # the roof: corrugated sheets at 22 degrees, a solar panel, a stovepipe
    pitch, o = 22, 4
    t = math.tan(math.radians(pitch))
    ze, zr = HW - o * t, HW + D / 2 * t
    sheet_slope(-hx - o, hx + o, -o, ze, D / 2, zr, rng)
    sheet_slope(-hx - o, hx + o, D + o, ze, D / 2, zr, rng)
    part("cap", hull([(x, D / 2 + dy, zr + dz) for x in (-hx - o, hx + o)
                      for (dy, dz) in ((-3, 0.6), (3, 0.6), (0, 2.6))]), "sheet")
    for (px0, px1) in ((2, 18), (19, 35)):
        y0, y1, lift = 6, 26, 3.0
        pts = []
        for y in (y0, y1):
            z = HW + y * t + lift
            pts += [(px0, y, z), (px1, y, z), (px0, y, z - 1.5), (px1, y, z - 1.5)]
        part("solar", hull(pts), "solar")
        for k in (1, 2, 3):
            y = y0 + (y1 - y0) * k / 4
            z = HW + y * t + lift + 0.1
            part("cell_line", box(px0 + 0.5, y - 0.25, z - 0.2, px1 - 0.5, y + 0.25, z), "glint")
        part("leg", box(px0 + 1, y1 - 1, HW + y1 * t, px0 + 2, y1, HW + y1 * t + lift), "metal")
    part("flue", cyl(-34, 30, zr + 11, 30, 1.6), "metal")
    part("band", cyl(-34, 30, zr + 10, 1.5, 2.2), "metal")
    part("hat", cyl(-34, 30, zr + 28, 2.0, 3.8, r_end=1.0, seg=16), "metal")
    # a lean-to woodshed on the right under rusted sheets, logs stacked with their ends out
    lx0, lx1 = hx, hx + 30
    part("post", box(lx1 - 3, 2, 0, lx1, 5, 28), "timber")
    part("back", box(lx0, 30, 0, lx1, 34, 32), "timber")
    r = 3.4
    for row in range(3):
        for k in range(4):
            cx = lx0 + 4 + k * 6.6 + (3.3 if row % 2 else 0)
            if cx + r > lx1 - 3:
                continue
            cz = r + row * 6.2
            part("log", cyl(cx, 16, cz, 24, r, axis="y", seg=12), "timber")
            part("end", cyl(cx, 3.6, cz, 0.4, r - 1.0, axis="y", seg=12), "wood_end")
    sheet_slope(lx0 - 2, lx1 + 3, -3, 26, 32, 33, rng, rusty=1.0, panel=10)
    return (160, 112), (64.0, 111.0)


# ---------- the barn: its gable end to the viewer (kb/world-plan.txt 2b) ----------

# upright boards from x0 to x1 standing on z0 up to top(x) (a gable's slope: a run never
# crosses its apex), each a little proud or sunk, a batten on every joint
def boards(x0, x1, z0, top, rng, mat="timber"):
    x = x0
    while x < x1 - 0.5:
        w = rng.uniform(5, 7)
        b = x1 if x1 - (x + w) < 3 else x + w
        y = -0.3 + rng.uniform(0, 0.3)
        part("board", hull([(p, q, z) for q in (y, 1) for p in (x, b) for z in (z0, top(p))]),
             mat)
        x = b
        if x < x1 - 0.5:
            part("batten", hull([(p, q, z) for q in (-1.2, 0) for p in (x - 0.6, x + 0.6)
                                 for z in (z0, top(p))]), mat)


def barn():
    rng = random.Random(13)
    W, D, HW, rise, o = 118, 80, 40, 32, 3.0
    hx = W / 2
    t = rise / hx
    zr = HW + rise
    ze = HW - o * t

    def gable(x):
        return zr - abs(x) * t

    # the double door (3x3 tiles with its frame) and the hay loft door over it
    door_w, door_h = 42, 44
    dl, dr = -door_w / 2, door_w / 2
    fl, fr = dl - 3, dr + 3
    lw, l0, l1 = 16, 50, 62
    # a stone plinth with the user's cliff px, broken by the door
    stone_wall(-hx - 1, hx + 1, 0, 7, -0.2, rng, course=(7, 7), length=(6, 12),
               mats=("stone", "stone_dark"), holes=[(fl, fr, 0, 99)])
    part("body", hull([(x, y, z) for y in (1, D) for (x, z) in
                       ((-hx, 0), (hx, 0), (-hx, HW), (hx, HW), (0, zr))]), "timber")
    # boards: the sides on the plinth, over the door, around the loft door (runs split at
    # the apex so each board's top is one slope)
    boards(-hx, fl, 7, gable, rng)
    boards(fr, hx, 7, gable, rng)
    boards(fl, -lw / 2 - 2, door_h + 3, gable, rng)
    boards(lw / 2 + 2, fr, door_h + 3, gable, rng)
    boards(-lw / 2 - 2, 0, l1 + 2, gable, rng)
    boards(0, lw / 2 + 2, l1 + 2, gable, rng)
    boards(-lw / 2 - 2, lw / 2 + 2, door_h + 3, lambda x: l0 - 1, rng)
    # the door: two leaves of red planks in a timber frame, a z brace on each
    for (p, q) in ((fl, dl), (dr, fr)):
        part("jamb", box(p, -1.6, 0, q, 0, door_h + 3), "timber")
    part("lintel", box(fl - 1, -2.0, door_h, fr + 1, 0, door_h + 3), "timber")
    for s in (-1, 1):
        a, b = (dl, 0) if s < 0 else (0, dr)
        for i in range(4):
            dy = rng.uniform(0, 0.4)
            w = (b - a) / 4
            part("board", box(a + i * w, 0.4 + dy, 0, a + (i + 1) * w, 1.5, door_h),
                 "paint_red")
        for z in (3, door_h - 6):
            part("rail", box(a + 1, -0.6, z, b - 1, 0.4, z + 3), "paint_red")
        brace(a + 2, 6, b - 2, door_h - 6, w=3.0, y=-0.6, mat="paint_red")
        brace(b - 2, 6, a + 2, door_h - 6, w=3.0, y=-1.0, mat="paint_red")
    part("bolt", box(-3, -1.8, door_h * 0.45, 3, -0.6, door_h * 0.45 + 1), "timber")
    # the hay loft: an open door, the dark inside, hay heaped on its floor
    part("loft", box(-lw / 2, 0.2, l0, lw / 2, 1, l1), "sorter_hole")
    for i in range(7):
        x = -lw / 2 + 1.5 + i * (lw - 3) / 6
        part("hay", ball(x, -0.5 + rng.uniform(0, 1), l0 + rng.uniform(0.5, 2.5),
                         rng.uniform(2.2, 3.2)), "thatch")
    for (p, q) in ((-lw / 2 - 2, -lw / 2), (lw / 2, lw / 2 + 2)):
        part("jamb", box(p, -2.6, l0 - 1, q, 0, l1 + 2), "timber")
    part("lintel", box(-lw / 2 - 2, -2.6, l1, lw / 2 + 2, 0, l1 + 2), "timber")
    part("sill", box(-lw / 2 - 3, -3.4, l0 - 2, lw / 2 + 3, 0, l0), "timber")
    # slates on two slopes, the ridge along y; verges over the gables, barge boards on the
    # front one
    for s in (-1, 1):
        slate_slope(-o, D + 2, s * (hx + o), ze, 0, zr, rng, row=4.6, piece=(10, 18),
                    mat="slate_side", swap=True)
        pts = []
        for (x, z) in ((s * (hx + o), ze), (0, zr)):
            pts += [(x, y, z + dz) for y in (-o - 0.6, -o + 1.4) for dz in (-2.6, 1.4)]
        part("barge", hull(pts), "timber")
    part("ridge", hull([(x, y, zr + dz) for y in (-o, D + 2)
                        for (x, dz) in ((-2, 0.4), (2, 0.4), (0, 2.2))]), "slate_side")
    return (128, 160), (64.0, 159.0)


CELL, GROUND = {"a": cottage_a, "b": cottage_b, "c": farmhouse_c, "barn": barn}[HOUSE]()

BONES = [("root", None, (0, 0, 0), (0, 0, 1))]
ACTIONS = {"still": [(0, {"root": (0, 0, 0)})]}
SHOTS = [("house", "still", "down", [0], [])]


# the windows on screen: a kind per size, the overlay (1 or 2 tiles high, around the glass
# and its outline) at whole px in the stamp, the light at the wall's ground line as high
# as the glass's middle
def window_shots():
    gx, gy = GROUND
    kinds, shots, actions = [], [], {}
    for (cx, y, z0, w, h, bars) in WINDOWS:
        key = (w, h, bars, (gx + cx - w / 2) % 1, (gy - z0 - y * TILT) % 1)
        tiles = 1 if h + 2 <= 16 else 2
        sx, sy = gx + cx, gy - y * TILT - z0 - h / 2
        ox, oy = math.floor(sx - 8), math.floor(sy - 8 * tiles)
        if key not in kinds:
            kinds.append(key)
            for k in range(tiles):
                # every action keys the one timeline: a tick of its own
                name, tick = f"w{len(kinds) - 1}_{k}", 10 * len(shots)
                actions[name] = [(tick, {"root": ("loc", -ox, 0, oy + 16 * k)})]
                shots.append((name, name, "down", [tick], []))
        print(f"window kind {kinds.index(key)} tiles {tiles} at {ox} {oy} light "
              f"{gx + cx:.1f} {gy - y * TILT:.1f} {z0 + h / 2:.1f}")
    return shots, actions


if LIT:
    SHOTS, ACTIONS = window_shots()
    CELL = (16, 16)
