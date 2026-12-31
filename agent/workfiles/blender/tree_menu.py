# the skill tree menu's great old tree (crew tree-menu-2, mockup for the user's pick): one
# tree larger than the 320 x 180 view, every skill branch a bough themed by whose it is,
# rendered by export.py + px raster like the characters. The nodes are spots on the boughs;
# the buds that sit on them are tree_buds.py (one sprite per state, recolored per branch).
# run: blender -b --factory-startup -P agent/workfiles/blender/export.py -- agent/workfiles/blender/tree_menu.py
#      <out.tri>, then px raster <out.tri> tree (a copy of px with max_cell >= the cell and the
#      tree materials: bark, leaf, tuft, gouge, cable, scar, ...).
# python3 agent/workfiles/blender/tree_menu.py <nodes.txt> writes the node spots (id branch x y) in
# cell px, no blender needed.
#
# layout in screen px of the cell (x right, y down); model x = sx - GX, z = GY - sy, y depth
# (negative toward the viewer). TILT 0: the tree is seen from the front like a painting.

import math
import os
import sys

# the picture grew to the left for the zombie's bough: every x below still counts from where it began
LEFT = 400
CELL = (1200 + LEFT, 720)
GROUND = (480 + LEFT, 712)
TILT = 0.0
BONES = [("root", None, (0, 0, 0), (0, 0, 10))]
MARKS = {}  # sign_<weapon>: where px tree hangs its sign (its own from the hud) into the picture
ACTIONS = {"rest": [(0, {})]}
PARTS = []
NODES = []  # (id, branch, sx, sy)


def M(sx, sy, d=0.0):
    return (sx + LEFT - GROUND[0], d, GROUND[1] - sy)


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def mul(a, s):
    return tuple(x * s for x in a)


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def norm(a):
    n = math.sqrt(dot(a, a)) or 1.0
    return mul(a, 1 / n)


def lerp(a, b, t):
    return add(a, mul(sub(b, a), t))


def hash1(i, seed=0):
    h = (i * 374761393 + seed * 668265263) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def vnoise(x, seed=0):
    i = math.floor(x)
    f = x - i
    f = f * f * (3 - 2 * f)
    return hash1(i, seed) * (1 - f) + hash1(i + 1, seed) * f


def vnoise2(x, y, seed=0):
    j = math.floor(y)
    f = y - j
    f = f * f * (3 - 2 * f)
    return vnoise(x, seed + j * 31) * (1 - f) + vnoise(x, seed + (j + 1) * 31) * f


def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def spline(ctrl, step=2.0):
    pts = [ctrl[0]] + list(ctrl) + [ctrl[-1]]
    dense = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        seg = math.dist(p1, p2)
        n = max(2, int(seg / 0.5))
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            dense.append(tuple(0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 +
                                      (-a + 3 * b - 3 * c + d) * t3)
                               for a, b, c, d in zip(p0, p1, p2, p3)))
    dense.append(ctrl[-1])
    out = [dense[0]]
    acc = 0.0
    for a, b in zip(dense, dense[1:]):
        acc += math.dist(a, b)
        if acc >= step:
            out.append(b)
            acc = 0.0
    if out[-1] != dense[-1]:
        out.append(dense[-1])
    return out


def length(pts):
    return sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))


def at_s(pts, s):
    acc = 0.0
    for a, b in zip(pts, pts[1:]):
        d = math.dist(a, b)
        if acc + d >= s:
            return lerp(a, b, (s - acc) / d if d else 0), norm(sub(b, a))
        acc += d
    return pts[-1], norm(sub(pts[-1], pts[-2]))


WOOD = []  # (name, pts, radius at s) of the bark tubes, the hosts later tubes grow out of
SEAT = {}
KNOT_RADIUS = 14.0
BARK = ("bark", "bark_h", "bark_root", "bark_dark", "bark_fur")


def host_radius(r0, r1, power, flare, total):
    def at(s):
        t = s / total if total else 0
        return (r0 + (r1 - r0) * (t ** power)) * (1 + flare * math.exp(-s / max(4.0, r0 * 0.8)))
    return at


def inside(p, host):
    _, pts, radius = host
    best, best_s, acc = None, 0.0, 0.0
    for a, b in zip(pts, pts[1:]):
        ab = sub(b, a)
        ll = dot(ab, ab) or 1e-9
        t = max(0.0, min(1.0, dot(sub(p, a), ab) / ll))
        d = math.dist(p, add(a, mul(ab, t)))
        if best is None or d < best:
            best, best_s = d, acc + t * math.sqrt(ll)
        acc += math.sqrt(ll)
    return best is not None and best < radius(best_s) * 0.92


def surface_depth(host, p):
    _, pts, radius = host
    acc, best = 0.0, None
    for a, b in zip(pts, pts[1:]):
        d = math.hypot(b[0] - p[0], b[2] - p[2])
        if best is None or d < best[0]:
            best = (d, b, radius(acc))
        acc += math.dist(a, b)
    d, centre, r = best
    return centre[1] - math.sqrt(max(0.0, r * r - d * d))


def exit_s(pts):
    hosts = [h for h in WOOD if inside(pts[0], h)]
    if not hosts:
        return None
    acc = 0.0
    for a, b in zip(pts, pts[1:]):
        acc += math.dist(a, b)
        if not any(inside(b, h) for h in hosts):
            return acc
    return acc


def kink(ctrl, gnarl, seed):
    if gnarl <= 0 or len(ctrl) <= 2:
        return list(ctrl)
    kinked = [ctrl[0]]
    for i in range(1, len(ctrl) - 1):
        seg = math.dist(ctrl[i - 1], ctrl[i])
        kinked.append(add(ctrl[i], ((hash1(i, seed + 90) - 0.5) * seg * gnarl, 0,
                                    (hash1(i, seed + 91) - 0.5) * seg * gnarl)))
    kinked.append(ctrl[-1])
    return kinked


def tube(name, ctrl, r0, r1, mat, bark=1.0, seed=1, flare=0.0, power=1.0, bumps=(),
         flat=1.0, cap=True, step=2.0, segs=None, front_only=None, gnarl=0.0, collar=0.18,
         sink=None, grow=None, taper=None, fade=None):
    ctrl = kink(ctrl, gnarl, seed)
    at = spline(ctrl, step)
    if sink is not None:
        ctrl = [(ctrl[0][0], sink, ctrl[0][2])] + list(ctrl[1:])
    pts = spline(ctrl, step) if sink is not None else at
    total = length(pts)
    if mat == "bark":
        d = sub(pts[-1], pts[0])
        if abs(d[2]) < abs(d[0]):
            mat = "bark_h"
    grown = mat.startswith("bark") and WOOD
    s_exit = exit_s(pts) if grown else None
    if grown and s_exit is None:
        print("tree_menu: " + name + " starts in the air", file=sys.stderr)
    widen = collar if s_exit is not None else 0.0
    reach = max(3.0, r0 * 0.6)
    rmax = max(r0, r1) * (1 + flare) * (1 + widen)
    n = segs or max(8, min(420, int(2 * math.pi * rmax / 1.6)))
    ridges = max(3, round(2 * math.pi * rmax / 9.0))

    def radius(s, th, along=0.0):
        t = s / total if total else 0
        r = r0 + (r1 - r0) * (t ** power)
        r *= 1 + flare * math.exp(-s / max(4.0, r0 * 0.8))
        if widen:
            r *= 1 + widen * (1.0 if s < s_exit else math.exp(-((s - s_exit) / reach) ** 2))
        if taper is not None and along > total - taper[0]:
            r += (taper[1] - r) * smooth(total - taper[0], total, along)
        if grow is not None:
            jag = 16 * (vnoise(th * 2.2, seed + 40) - 0.5) + 6 * (vnoise(th * 7, seed + 41) - 0.5)
            r *= 0.8 + 0.26 * smooth(grow[0] + jag, grow[1] + jag, s)
        if fade is not None:
            jag = 90 * (vnoise(th * 1.7, seed + 42) - 0.5) + 60 * (vnoise(th * 8, seed + 43) - 0.5)
            r *= 1 - 0.3 * smooth(fade[0] + jag, fade[1] + jag, s)
        for bs, br, bw in bumps:
            r += br * math.exp(-((s - bs) / bw) ** 2) * max(0.0, math.cos(th - 4.2)) ** 0.5
        if bark > 0 and r > 2.2:
            u = (th / (2 * math.pi) * ridges + 1.1 * vnoise(s / 45.0, seed)
                 + 0.5 * vnoise(s / 13.0, seed + 7))
            tri = abs((u % 1.0) - 0.5) * 2
            gate = smooth(0.3, 0.62, vnoise2(math.floor(u) * 3.7, s / 22.0, seed + 3))
            groove = smooth(0.58, 0.94, tri) * gate
            depth = min(0.12 * r, 2.5) * bark
            r -= depth * groove
            r += 0.6 * bark * (vnoise2(th * 3, s / 6.0, seed + 11) - 0.5) * min(1.0, r / 8)
        return r

    def build(bm):
        rings = []
        normal = None
        along = 0.0
        for i, p in enumerate(pts):
            along += math.dist(p, pts[i - 1]) if i else 0.0
            a = pts[max(0, i - 1)]
            b = pts[min(len(pts) - 1, i + 1)]
            t = norm(sub(b, a))
            if normal is None:
                ref = (0, -1, 0) if abs(t[1]) < 0.9 else (1, 0, 0)
                normal = norm(cross(t, cross(ref, t)))
            else:
                normal = norm(sub(normal, mul(t, dot(normal, t))))
            binormal = cross(t, normal)
            s = i * step if i < len(pts) - 1 else total
            ring = []
            for k in range(n):
                th = 2 * math.pi * k / n
                if front_only is not None:
                    th = front_only[0] + (front_only[1] - front_only[0]) * k / (n - 1)
                r = radius(s, th, along)
                off = add(mul(normal, math.cos(th) * r), mul(binormal, math.sin(th) * r))
                off = (off[0], off[1], off[2] * flat) if flat != 1.0 else off
                ring.append(bm.verts.new(add(p, off)))
            rings.append(ring)
        closed = front_only is None
        for ra, rb in zip(rings, rings[1:]):
            for k in range(n if closed else n - 1):
                k2 = (k + 1) % n
                f = bm.faces.new((ra[k], ra[k2], rb[k2], rb[k]))
                f.smooth = True
        if cap and closed:
            for ring, end in ((rings[0], pts[0]), (rings[-1], pts[-1])):
                c = bm.verts.new(end)
                for k in range(n):
                    f = bm.faces.new((ring[k], ring[(k + 1) % n], c))
                    f.smooth = True
        bm.normal_update()

    PARTS.append((name, "root", build, (1, 1, 1), (0, 0, 0), (0, 0, 0), mat, None))
    if mat.startswith("bark") and front_only is None:
        WOOD.append((name, pts, host_radius(r0, r1, power, flare, total)))
        SEAT[id(at)] = (host_radius(r0, r1, power, flare, length(at)), WOOD[-1])
    return at


def blob(name, c, r, mat, shade=None, squash=(1.0, 0.75, 1.0), rot=(0, 0, 0)):
    PARTS.append((name, "root", "sphere", (r * squash[0], r * squash[1], r * squash[2]), c, rot,
                  mat, shade))


def euler_to(w):
    w = norm(w)
    u = norm(cross((0, 0, 1) if abs(w[2]) < 0.9 else (0, 1, 0), w))
    n = cross(w, u)
    b = math.asin(max(-1.0, min(1.0, -u[2])))
    a = math.atan2(n[2], w[2])
    c = math.atan2(u[1], u[0])
    return tuple(math.degrees(x) for x in (a, b, c))


def cone(name, base, tip, r, mat):
    w = sub(tip, base)
    h = math.sqrt(dot(w, w))
    PARTS.append((name, "root", "cone", (r, r, h / 2), mul(add(base, tip), 0.5), euler_to(w),
                  mat, None))


def rod(name, a, b, r, mat, shape="cylinder"):
    w = sub(b, a)
    h = math.sqrt(dot(w, w))
    PARTS.append((name, "root", shape, (r, r, h / 2), mul(add(a, b), 0.5), euler_to(w), mat,
                  None))


def box(name, c, size, mat, rot=(0, 0, 0)):
    PARTS.append((name, "root", "box", size, c, rot, mat, None))


LEADS = {}  # node id -> screen points from its parent (or its bough's start) to it


def node(nid, branch, pts, s, prev=None):
    p, t = at_s(pts, s)
    sx, sy = p[0] + GROUND[0], GROUND[1] - p[2]
    NODES.append((nid, branch, round(sx), round(sy)))
    lead = []
    acc = 0.0
    for a, b in zip(pts, pts[1:]):
        if acc > s:
            break
        lead.append((round(a[0] + GROUND[0]), round(GROUND[1] - a[2])))
        acc += math.dist(a, b)
    lead.append((round(sx), round(sy)))
    if prev is not None:
        px_, py_ = next((x, y) for n, _, x, y in NODES if n == prev)
        best = min(range(len(lead)),
                   key=lambda i: (lead[i][0] - px_) ** 2 + (lead[i][1] - py_) ** 2)
        lead = [(px_, py_)] + lead[best:]
    LEADS[nid] = lead
    seat = SEAT.get(id(pts))
    if seat is not None and seat[0](s) >= KNOT_RADIUS:
        knot(nid, p, seat[1])
    return p


def knot(nid, p, host, side=1):
    sx, sy = screen(p)
    path = []
    for dx, dy, out in ((22, -1, -10), (16, 0, 10), (8, 2, 14), (0, 2, 15)):
        at = M(sx + side * dx, sy + dy)
        path.append(M(sx + side * dx, sy + dy, surface_depth(host, at) - out))
    tube(f"{nid}_stub", path, 4.6, 2.6, "bark_root", seed=sum(map(ord, nid)) % 97, flare=0.4)


FOLIAGE = []  # (name, model center, r, mat, shade)


def hold(name, c, R, seed, start=None, wood="bark", front=0.45):
    c = add(c, (0, -R * front, 0))
    if start is not None:
        tube(f"{name}_stem", [start, lerp(start, c, 0.5), c], 2.4, 1.8, wood, seed=seed)
        return
    best = None
    for host, pts, radius in WOOD:
        acc = 0.0
        for a, b in zip(pts, pts[1:]):
            d = math.hypot(b[0] - c[0], b[2] - c[2]) + 0.25 * abs(b[1] - c[1])
            if radius(acc) >= 5.0 and b[2] < c[2] - R * 0.3 and (best is None or d < best[0]):
                best = (d, b, radius(acc))
            acc += math.dist(a, b)
    d, start, r_host = best
    back = (start[0], c[1] + R * 0.45, start[2])
    bend = add(lerp(back, c, 0.5), (0, 0, 0.12 * d))
    tube(f"{name}_stem", [start, back, bend, c], min(7.0, r_host * 0.5), 2.2, wood, seed=seed,
         gnarl=0.12, power=0.7)


def mass(name, sx, sy, R, depth, mat, seed, lobe=None, flat=0.55, held=True, start=None,
         clumps=0, wood="bark"):
    c = M(sx, sy, depth)
    if held:
        hold(name, c, R, seed, start, wood, -0.1 if clumps else 0.45)
    if clumps:
        hub = add(c, (0, R * 0.1, 0))
        turn = hash1(seed, 5) * 6.28
        for k in range(clumps):
            a = turn + 2 * math.pi * (k + 0.3 * (hash1(k, seed + 6) - 0.5)) / clumps
            reach = R * (0.5 + 0.14 * hash1(k, seed + 7))
            cr = R * (0.44 + 0.12 * hash1(k, seed + 8))
            cc = add(c, (math.cos(a) * reach, R * 0.1, math.sin(a) * reach * 0.8))
            mid = add(lerp(hub, cc, 0.5), (0, -R * 0.1, 0))
            tube(f"{name}_sprig{k}", [hub, mid, cc], 2.6, 1.1,
                 wood, seed=seed + k, gnarl=0.2)
            lobes(f"{name}_{k}", cc, cr, mat, seed + 11 * k, min(9.0, max(5.0, cr * 0.36)), flat)
        lobes(f"{name}_hub", hub, R * 0.32, mat, seed + 99, min(7.0, max(4.0, R * 0.12)), flat)
        return
    lobes(name, c, R, mat, seed, lobe or min(15.0, max(9.0, R * 0.24)), flat)


def lobes(name, c, R, mat, seed, lobe, flat):
    n = max(4, int((R / lobe) ** 2 * 2.4))
    golden = math.pi * (3 - math.sqrt(5))
    for i in range(n):
        t = (i + 0.5) / n
        rad = math.sqrt(t) * R * 0.92
        a = i * golden + hash1(seed, 3) * 6.28
        x = math.cos(a) * rad + (hash1(i, seed) - 0.5) * lobe * 0.5
        z = math.sin(a) * rad * 0.78 + (hash1(i, seed + 1) - 0.5) * lobe * 0.5
        bulge = math.sqrt(max(0.0, 1 - (rad / R) ** 2)) * R * flat
        r = lobe * (0.8 + 0.45 * hash1(i, seed + 2)) * (1.15 - 0.3 * t)
        at = add(c, (x, -bulge, z))
        FOLIAGE.append((f"{name}_{i}", at, r, mat, lerp(at, add(c, (0, R * 0.5, 0)), 0.5)))


def emit_foliage():
    for name, c, r, mat, shade in FOLIAGE:
        PARTS.append((name, "root", "sphere", (r, r * 0.7, r * 0.9), c, (0, 0, 0), mat, shade))


ENVELOPE = [
    (150, 210, 70), (95, 300, 46), (250, 150, 86), (390, 95, 84), (330, 230, 60), (560, 80, 92),
    (520, 200, 66), (690, 110, 80), (800, 190, 76), (870, 280, 50), (700, 240, 58),
    (410, 300, 44), (60, 190, 40), (900, 170, 44), (868, 350, 34),
]
HOSTS = (("bough_signal", 0.15, 1.0), ("bough_body", 0.45, 1.0), ("bough_blade", 0.5, 0.97),
         ("main_signal", 0.2, 0.9), ("arm_signal", 0.2, 0.9), ("main_body", 0.2, 0.9),
         ("arm_body", 0.2, 0.9))
SPACING = 46
TIP_RADIUS = 3.6
PIPE = 0.4


def screen(p):
    return (p[0] + GROUND[0] - LEFT, GROUND[1] - p[2])


def crown_sites():
    sites = []
    row = 0
    y = 20.0
    while y < 380:
        x = 20.0 + (SPACING / 2 if row % 2 else 0)
        while x < 950:
            k = len(sites) + row * 97
            jx = x + (hash1(k, 31) - 0.5) * SPACING * 0.4
            jy = y + (hash1(k, 32) - 0.5) * SPACING * 0.4
            room = max((R - math.dist((jx, jy), (cx, cy)) for cx, cy, R in ENVELOPE), default=0)
            near = any(math.dist((jx, jy), screen(c)) < 30 for _, c, _, _, _ in FOLIAGE)
            on_leader = abs(jx - 500) < 46 and jy > 175
            if room > 16 and not near and not on_leader:
                sites.append((jx, jy, room))
            x += SPACING
        y += SPACING * 0.87
        row += 1
    return sites


def paint_disc(occupied, x, y, r, owner):
    import numpy
    h, w = occupied.shape
    x0, x1 = max(0, int(x - r)), min(w, int(x + r) + 1)
    y0, y1 = max(0, int(y - r)), min(h, int(y + r) + 1)
    if x0 >= x1 or y0 >= y1:
        return
    yy, xx = numpy.mgrid[y0:y1, x0:x1]
    patch = occupied[y0:y1, x0:x1]
    patch[(xx - x) ** 2 + (yy - y) ** 2 <= r * r] = owner


def grow_crown(starts):
    import numpy
    w, h = CELL[0] - LEFT, CELL[1]
    occupied = numpy.full((h, w), -1, dtype=numpy.int32)
    for owner, (name, pts, radius) in enumerate(WOOD):
        acc = 0.0
        for a, b in zip(pts, pts[1:]):
            x, y = screen(b)
            paint_disc(occupied, x, y, radius(acc) + 2, owner)
            acc += math.dist(a, b)
    nodes = []
    for name, sx, sy, d, direction, r, back in starts:
        owner = next(i for i, wood in enumerate(WOOD) if wood[0] == name)
        nodes.append({"x": sx, "y": sy, "d": d, "dir": direction, "kind": "start", "r": r,
                      "owners": {owner}, "kids": [], "parent": None, "name": name,
                      "back": back})
    for host, s0, s1 in HOSTS:
        owner = next(i for i, wood in enumerate(WOOD) if wood[0] == host)
        _, pts, radius = WOOD[owner]
        total = length(pts)
        s = total * s0
        while s <= total * s1:
            p, t = at_s(pts, s)
            x, y = screen(p)
            nodes.append({"x": x, "y": y, "d": p[1], "dir": norm((t[0], -t[2])), "kind": "host",
                          "r": max(radius(s) * 0.5, min(radius(s) * 0.8, TIP_RADIUS)),
                          "host_r": radius(s), "owners": {owner},
                          "kids": [], "parent": None, "name": host})
            s += 8
    segments = len(WOOD)
    for i in [i for i, n in enumerate(nodes) if n["kind"] == "start" and n["back"] is None]:
        parent = i
        for k in range(3):
            a = nodes[parent]
            turn = (hash1(i * 5 + k, 44) - 0.5) * 0.3
            direction = norm((a["dir"][0] + turn, a["dir"][1]))
            x, y = a["x"] + direction[0] * 30, a["y"] + direction[1] * 30
            owner = segments
            segments += 1
            nodes.append({"x": x, "y": y, "d": a["d"], "dir": direction, "kind": "grow",
                          "r": 0.0, "owners": {owner}, "kids": [], "parent": parent,
                          "name": f"limb_b{i}"})
            a["kids"].append(len(nodes) - 1)
            a["owners"].add(owner)
            for j in range(9):
                paint_disc(occupied, a["x"] + (x - a["x"]) * j / 8,
                           a["y"] + (y - a["y"]) * j / 8, 4, owner)
            parent = len(nodes) - 1

    def clear(a, bx, by, owners, skip):
        ax, ay = a["x"], a["y"]
        n = max(2, int(math.dist((ax, ay), (bx, by)) / 1.5))
        for i in range(n + 1):
            t = i / n
            x, y = ax + (bx - ax) * t, ay + (by - ay) * t
            if math.dist((ax, ay), (x, y)) < skip:
                continue
            if not (0 <= x < w and 0 <= y < h):
                return False
            owner = occupied[int(y), int(x)]
            if owner != -1 and owner not in owners:
                return False
        return True

    def angle(u, v):
        return math.degrees(math.acos(max(-1.0, min(1.0, u[0] * v[0] + u[1] * v[1]))))

    sites = crown_sites()
    starts_xy = [(n["x"], n["y"]) for n in nodes]
    sites.sort(key=lambda q: min(math.dist(q[:2], p) for p in starts_xy))
    tips = []

    def attach(si, site):
        nonlocal segments
        sx, sy, room = site
        best = None
        for ni, n in enumerate(nodes):
            dist = math.dist((n["x"], n["y"]), (sx, sy))
            if dist < 10 or dist > 110:
                continue
            u = ((sx - n["x"]) / dist, (sy - n["y"]) / dist)
            if n["kind"] == "host":
                off = angle(u, n["dir"])
                if not 20 <= off <= 85 or u[1] > -0.15 or n["kids"]:
                    continue
                if any(m["kind"] == "host" and m["kids"] and m["name"] == n["name"] and
                       math.dist((m["x"], m["y"]), (n["x"], n["y"])) < 30 for m in nodes):
                    continue
            else:
                if angle(u, n["dir"]) > (45 if n["kind"] == "start" else 55):
                    continue
                if len(n["kids"]) >= 3:
                    continue
                if any(angle(u, nodes[k]["dir"]) < 20 for k in n["kids"]):
                    continue
            skip = (n.get("host_r", n["r"]) + 3) if n["kind"] != "grow" else 4
            if not clear(n, sx, sy, n["owners"], skip):
                continue
            cost = dist + 0.4 * angle(u, n["dir"]) + (30 if n["kind"] == "host" else 0)
            if best is None or cost < best[0]:
                best = (cost, ni, u, dist)
        if best is None:
            return False
        _, ni, u, dist = best
        parent = ni
        pieces = max(1, round(dist / 26))
        bend = (hash1(si, 41) - 0.5) * 6
        for k in range(1, pieces + 1):
            t = k / pieces
            a = nodes[parent]
            x = nodes[ni]["x"] + (sx - nodes[ni]["x"]) * t - u[1] * bend * math.sin(math.pi * t)
            y = nodes[ni]["y"] + (sy - nodes[ni]["y"]) * t + u[0] * bend * math.sin(math.pi * t)
            seg = math.dist((a["x"], a["y"]), (x, y)) or 1
            d = a["d"] + (hash1(si * 7 + k, 43) - 0.5) * 6
            owner = segments
            segments += 1
            nodes.append({"x": x, "y": y, "d": d, "dir": ((x - a["x"]) / seg, (y - a["y"]) / seg),
                          "kind": "grow", "r": 0.0, "owners": {owner}, "kids": [],
                          "parent": parent, "name": f"limb{si}"})
            a["kids"].append(len(nodes) - 1)
            a["owners"].add(owner)
            for i in range(9):
                paint_disc(occupied, a["x"] + (x - a["x"]) * i / 8, a["y"] + (y - a["y"]) * i / 8,
                           4, owner)
            parent = len(nodes) - 1
        tips.append((parent, room))
        return True

    left = list(enumerate(sites))
    grown = True
    while grown:
        grown = False
        waiting = []
        for si, site in left:
            if not attach(si, site):
                waiting.append((si, site))
            else:
                grown = True
        left = waiting
    return nodes, tips



def blade_limbs():
    host = next(wood for wood in WOOD if wood[0] == "bough_blade")
    _, pts, radius = host
    limbs = []
    for s, lean in ((154, 0.35), (222, -0.1), (312, -0.5)):
        p, t = at_s(pts, s)
        limbs.append(("bough_blade", *screen(p), p[1] - 2,
                      norm((lean, -1.0)), radius(s) * 0.42, None))
    return limbs


def crown(starts):
    nodes, tips = grow_crown(starts + blade_limbs())
    count = [0] * len(nodes)
    for leaf, _ in tips:
        at = leaf
        while at is not None and nodes[at]["kind"] == "grow":
            count[at] += 1
            at = nodes[at]["parent"]
    for i, n in enumerate(nodes):
        if n["kind"] != "grow":
            continue
        own = TIP_RADIUS * count[i] ** PIPE
        parent = nodes[n["parent"]]
        n["r"] = min(own, parent["r"])
    chains = []
    for i, n in enumerate(nodes):
        if n["kind"] != "grow":
            continue
        parent = nodes[n["parent"]]
        heir = max(parent["kids"], key=lambda k: count[k]) if parent["kind"] == "grow" else None
        if heir == i:
            continue
        chain = [n["parent"], i]
        while nodes[chain[-1]]["kids"]:
            chain.append(max(nodes[chain[-1]]["kids"], key=lambda k: count[k]))
        chains.append(chain)
    for c, chain in enumerate(chains):
        base = nodes[chain[0]]
        ctrl = [M(nodes[k]["x"], nodes[k]["y"], nodes[k]["d"]) for k in chain]
        if base.get("back") is not None:
            ctrl = [base["back"]] + ctrl
        r0 = nodes[chain[1]]["r"] if base["kind"] != "start" else base["r"]
        r1 = nodes[chain[-1]]["r"]
        tube(f"crown_limb{c}", ctrl, max(r0, r1), r1, "bark", seed=300 + c, gnarl=0.06,
             collar=0.0 if base.get("back") is not None else 0.18)
    for k, (leaf, room) in enumerate(tips):
        n = nodes[leaf]
        R = min(56.0, max(34.0, room * 0.9)) * (0.9 + 0.2 * hash1(k, 47))
        mat = "leaf_deep" if n["y"] > 250 or hash1(k, 48) < 0.2 else "leaf"
        lobe = min(15.0, max(9.0, R * 0.24))
        lobes(f"crown{k}", M(n["x"], n["y"], n["d"] + 0.1 * R), R, mat, 500 + k * 7, lobe, 0.55)
        FOLIAGE.append((f"crown{k}_core", M(n["x"], n["y"], n["d"]), lobe * 0.8, mat,
                        M(n["x"], n["y"], n["d"] + R * 0.5)))


def trunk_and_roots():
    pts = tube("trunk", [M(486, 744), M(474, 650), M(462, 560), M(470, 470), M(486, 380),
                         M(494, 300)], 84, 26, "bark", seed=2, flare=0.45,
               power=0.9, step=2.0, bumps=((120, 14, 22), (250, 9, 16), (330, 8, 12)),
               taper=(60, 16))
    face = surface_depth(WOOD[0], M(504, 520))
    blob("hollow_rim", M(504, 520, face + 4), 15, "bark", squash=(0.8, 0.5, 1.1))
    blob("hollow", M(505, 521, face - 5.5), 10, "vampire_ink", squash=(0.62, 0.3, 0.95))
    roots = [
        ([M(430, 668, -12), M(370, 692, -20), M(300, 708, -16), M(210, 724, -8)], 30, 5),
        ([M(530, 668, -12), M(600, 690, -18), M(680, 706, -14), M(770, 724, -6)], 30, 5),
        ([M(452, 684, -40), M(420, 704, -58), M(386, 728, -60)], 24, 7),
        ([M(510, 684, -40), M(550, 702, -56), M(578, 728, -58)], 22, 7),
        ([M(420, 660, 30), M(330, 684, 40), M(230, 704, 42), M(140, 722, 40)], 22, 4),
        ([M(540, 660, 30), M(650, 682, 40), M(760, 700, 42), M(850, 720, 40)], 22, 4),
    ]
    for i, (ctrl, r0, r1) in enumerate(roots):
        tube(f"root{i}", ctrl, r0, r1, "bark_root", seed=20 + i, power=0.7, flat=0.75, gnarl=0.12,
             taper=(30, 1.0))
    PARTS.append(("ground", "root", "sphere", (520, 160, 80), M(480, 790, 60), (0, 0, 0),
                  "moss_ground", None))
    for i, (sx, sy) in enumerate(((454, 640), (496, 600))):
        side = (-1, 1)[i]
        sp = spline([M(sx + side * 22, sy, -60), M(sx + side * 8, sy + 2, -60), M(sx, sy, -60)])
        knot(("change_fast", "change_kept")[i], M(sx, sy + 1), WOOD[0], side)
        node(("change_fast", "change_kept")[i], "forms", sp, length(sp))
    return pts


def blade():
    pts = tube("bough_blade", [M(470, 446, -8), M(420, 404, -14), M(350, 368, -18),
                               M(270, 346, -20), M(200, 340, -20), M(146, 348, -20),
                               M(96, 360, -20)],
               34, 8, "bark", seed=3, flare=0.3, sink=4,
               power=0.8, bumps=((150, 4, 10),), gnarl=0.1)
    node("blade_root", "blade", pts, 46)
    twigs = [("hedgecutter", 74, 1), ("bridgebreaker", 106, -1), ("glowy", 138, 1),
             ("reach", 170, -1), ("shears", 204, 1), ("boulderhead", 236, -1), ("chain", 270, 1),
             ("fallow", 316, 1), ("moon", 352, -1), ("dreck", 172, 1), ("kittygun", 40, 1),
             ("ebur", 378, -1)]
    for i, (cls, s0, up) in enumerate(twigs):
        base, t = at_s(pts, s0)
        bx, by = screen(base)
        spread = {"moon": 40, "dreck": 62, "kittygun": 45, "ebur": 15}.get(
            cls, 50 + 10 * hash1(i, 9))
        ang = math.atan2(t[2], t[0]) - up * math.radians(spread)
        dx, dy = math.cos(ang), -math.sin(ang)
        L = {"kittygun": 92, "ebur": 74}.get(
            cls, 72 if up > 0 else 66 if cls == "moon" else 56)
        px, py = -dy, dx
        bend = 7 * (1 if hash1(i, 4) > 0.5 else -1)

        def P(tt, off=0.0, d=-24.0):
            o = bend * math.sin(math.pi * tt) + off
            lift = 3 * tt * tt if up > 0 else -5 * tt * tt
            return M(bx + dx * L * tt + px * o, by + dy * L * tt + py * o - lift, d)

        name = f"twig_{cls}"
        r0 = 6.5
        if cls == "shears":
            main = tube(name, [P(tt) for tt in (0, 0.5, 1.0)], 4.8, 2.4, "bark", seed=70)
            tube(f"{name}_blade", [P(0.4), P(0.62, 7), P(0.85, 15)], 3.2, 1.2, "bark", seed=71,
                 taper=(6, 0.9))
        elif cls == "reach":
            ctrl = [P(tt, 0, -24) for tt in (0, 0.5, 1.0)]
            end = P(1.0)
            curl = []
            for k in range(1, 6):
                a0 = ang + math.pi / 2
                cx, cz = end[0] - math.cos(a0) * 6, end[2] - math.sin(a0) * 6
                aa = a0 + k * 0.62
                curl.append((cx + math.cos(aa) * 6, -24, cz + math.sin(aa) * 6))
            main = tube(name, ctrl + curl, 5.5, 2.2, "bark", seed=71, power=0.6, taper=(6, 1.0))
            main = spline(ctrl)
        elif cls == "boulderhead":
            main = tube(name, [P(tt) for tt in (0, 0.33, 0.66, 1.0)], 9, 4, "bark", seed=72,
                        bumps=((22, 4, 6), (48, 3, 5)))
            fork_end = P(0.6, -16 * up)
            tube(f"{name}_fork", [P(0.25), P(0.42, -12 * up), fork_end], 4, 2, "bark", seed=73)
            blob(f"{name}_stone", P(0.47, -7 * up, -20), 8, "stone", squash=(1.0, 0.8, 0.85))
        elif cls == "glowy":
            main = tube(name, [P(tt, 0, -24) for tt in (0, 0.33, 0.66, 1.0)], 4.6, 2.4, "bark",
                        seed=74)
        else:
            r1 = {"moon": 2.6, "dreck": 1.6, "kittygun": 0.9, "ebur": 1.6}.get(cls, 3.0)
            main = tube(name, [P(tt) for tt in (0, 0.33, 0.66, 1.0)], r0, r1, "bark", seed=75 + i)
        Lm = length(main)
        if cls == "moon":
            moon_twig(name, main, Lm)
        elif cls == "fallow":
            fallow_twig(name, main, Lm)
        elif cls == "dreck":
            dreck_twig(name, main, Lm)
        elif cls == "kittygun":
            kittygun_twig(name, main, Lm)
        elif cls == "ebur":
            ebur_twig(name, main, Lm)
        if cls == "hedgecutter":
            for k in range(10):
                p, tt = at_s(main, 8 + k * 6.4)
                side = 1 if k % 2 else -1
                n = norm(cross(tt, (0, 1, 0)))
                rr = 6.5 - 4 * (8 + k * 6.4) / Lm
                cone(f"{name}_thorn{k}", add(p, mul(n, side * rr * 0.6)),
                     add(add(p, mul(n, side * (rr + 5))), mul(tt, 3)), 1.7, "thorn")
            coil = []
            for k in range(54):
                s = 4 + k * 0.85
                p, tt = at_s(main, s)
                n = norm(cross(tt, (0, 1, 0)))
                b = cross(tt, n)
                a = k * 0.8
                coil.append(add(p, add(mul(n, math.cos(a) * 7), mul(b, math.sin(a) * 7))))
            tube(f"{name}_wire", coil, 0.9, 0.9, "wire", bark=0, segs=6, step=1.0)
        elif cls == "bridgebreaker":
            p, tt = at_s(main, 20)
            rot = (0, -math.degrees(math.atan2(tt[2], tt[0])), 0)
            box(f"{name}_girder", add(p, (0, -6, 0)), (13, 3, 6), "sheet_rust", rot)
            box(f"{name}_web", add(p, (0, -9.5, 0)), (13, 1.5, 2), "sheet_rust", rot)
            n = norm(cross(tt, (0, 1, 0)))
            for k in range(3):
                q, _ = at_s(main, 12 + k * 8)
                for sg in (1, -1):
                    blob(f"{name}_rivet{k}{sg}", add(add(q, mul(n, 4.3 * sg)), (0, -10, 0)), 1.2,
                         "iron", squash=(1, 1, 1))
        elif cls == "glowy":
            p, tt = at_s(main, Lm * 0.6)
            for k, (dx_, dz_) in enumerate(((-3.5, -9), (4.5, -7))):
                c = add(p, (dx_ * 0.6, -7, dz_ * 0.6 - 1))
                PARTS.append((f"{name}_tail{k}", "root", "sphere", (2.2, 0.6, 5.0), c,
                              euler_to((dx_, 0, dz_)), "kite_ribbon", None))
            rod(f"{name}_band", add(p, (0, -6, 3)), add(p, (0, -6, -3)), 4.0, "kite_ribbon")
            blob(f"{name}_knot", add(p, (0, -9, 0)), 2.4, "kite_ribbon", squash=(1.2, 1, 1))
        elif cls == "chain":
            p, tt = at_s(main, Lm * 0.74)
            r = 6.5 - 3.5 * 0.74
            start = add(p, (-1.0, -r - 1, -r + 0.6))
            links = 4
            for k in range(links):
                size = (1.25, 0.5, 1.7) if k % 2 == 0 else (0.45, 0.6, 1.7)
                PARTS.append((f"{name}_link{k}", "root", "sphere", size,
                              add(start, (0, 0, -1.4 - k * 2.7)), (0, 0, 0), "brass", None))
            apex = add(start, (0, 0, -links * 2.7 - 0.4))
            top = add(apex, (0, 0, -3.2))
            bail = [add(top, (4.4 * math.cos(a), -0.4, 3.2 * math.sin(a)))
                    for a in [math.radians(d) for d in range(180, -1, -30)]]
            tube(f"{name}_bail", bail, 0.45, 0.45, "iron", bark=0, seed=76)
            tube(f"{name}_bucket", [add(top, (0, 0, -7)), add(top, (0, 0, 0.3))], 3.4, 4.3,
                 "plank", bark=0, seed=77)
            for k, (dz, rr) in enumerate(((-6, 3.75), (-1.4, 4.35))):
                rod(f"{name}_hoop{k}", add(top, (0, -0.3, dz - 0.5)), add(top, (0, -0.3, dz + 0.5)),
                    rr, "iron")
        rule_at = {"moon": 0.56, "fallow": 0.4, "dreck": 0.4, "kittygun": 0.55, "ebur": 0.42}.get(
            cls, 0.47)
        # the node ids are the weapon's tag (fight/combat.zig Weapon), the twig keeps its seeds
        nid = {"chain": "wellchain"}.get(cls, cls)
        node(f"{nid}_rule", "blade", main, Lm * rule_at, prev="blade_root")
        tipx, tipy = bx + dx * (L + 8), by + dy * (L + 8)
        mat = "leaf" if up > 0 else "leaf_deep"
        if cls not in ("moon", "dreck", "kittygun", "ebur"):
            mass(f"{name}_leaves", tipx, tipy, 18, -10, mat, 700 + i, start=main[-1], clumps=3)
        sprays = {"shears": (), "fallow": (), "dreck": (), "kittygun": ((0.6, 1),),
                  "ebur": ((0.5, 1),),
                  "moon": ((0.3, 1), (0.64, -1)),
                  "chain": ((0.88, -up),)}.get(
            cls, ((0.64, up), (0.84, -up)))
        for k, (f, side) in enumerate(sprays):
            p, tt = at_s(main, Lm * f)
            n = norm(cross(tt, (0, 1, 0)))
            cc = add(p, add(mul(n, side * 6), (0, -2, 0)))
            lobes(f"{name}_spray{k}_leaf", cc, 8.5, mat, 770 + 7 * i + k, 5.0, 0.55)
        node(f"{nid}_art", "blade", main, Lm - 3, prev=f"{nid}_rule")
    mass("blade_end", 84, 342, 34, -14, "leaf", 600, start=pts[-1], clumps=3)
    low = (screen(fork_end)[0] - 6, screen(fork_end)[1] + 16)
    mass("blade_low", low[0], low[1], 26, -16, "leaf_deep", 601, start=fork_end, clumps=3)
    return pts


# the moon sword's twig: a crescent of the dark basalt, its snow limb lit, hung by its upper horn
# on a cord lashed twice round the twig, down into the open sky under the bough's tip
def moon_twig(name, main, Lm):
    q, tt = at_s(main, Lm - 5)
    r = 2.9
    n = norm(cross(tt, (0, 1, 0)))
    if n[2] > 0:
        n = mul(n, -1)
    for k in (-1, 1):
        c = add(q, mul(tt, k * 0.9))
        rod(f"{name}_lash{k}", add(c, add(mul(n, r + 0.6), (0, -r, 0))),
            add(c, add(mul(n, -r - 0.6), (0, -r, 0))), 0.55, "rope")
    knot = add(q, add(mul(n, r + 0.4), (0, -r - 0.5, 0)))
    blob(f"{name}_knot", knot, 1.0, "rope", squash=(1, 1, 1))
    R = 7.0
    back = math.radians(188)
    horn = back - math.radians(128)
    hook = add(knot, (0, 0, -6))
    centre = sub(hook, ((R - 1.4) * math.cos(horn), 0, (R - 1.4) * math.sin(horn)))
    rod(f"{name}_cord", knot, add(hook, (0, 0, -0.8)), 0.5, "rope")
    tube(f"{name}_tail", [knot, add(knot, (-1.2, -0.3, -1.6)), add(knot, (-0.8, -0.3, -3.4))],
         0.45, 0.4, "rope", bark=0, seed=80)

    def arc(radius, a0, a1, d):
        k = max(3, int(abs(a1 - a0) / math.radians(10)))
        return [add(centre, (radius * math.cos(a0 + (a1 - a0) * i / k), d,
                             radius * math.sin(a0 + (a1 - a0) * i / k))) for i in range(k + 1)]

    for k, end in enumerate((horn, back + math.radians(128))):
        tube(f"{name}_stone{k}", arc(R - 1.4, back, end, -1), 2.0, 0.4, "slate", bark=0,
             seed=81 + k, power=0.7)
    tube(f"{name}_limb", arc(R + 0.1, back - math.radians(80), back + math.radians(80), -2),
         0.8, 0.8, "paint_snow", bark=0, seed=83)
    fleck_at = back + 0.55
    fleck = add(centre, ((R - 1.6) * math.cos(fleck_at), -3.6, (R - 1.6) * math.sin(fleck_at)))
    blob(f"{name}_fleck", fleck, 0.7, "glint", squash=(1, 1, 1))


# Fallow's twig: an old iron sickle hung over the twig by its point (the point hidden behind
# the wood), the blade curving down into the sky, its worn handle hanging; the honed inner edge
# sweats the green sap that beads and drips off the belly
def fallow_twig(name, main, Lm):
    q, tt = at_s(main, Lm * 0.76)
    r = 6.5 - 3.5 * 0.76
    low = norm(cross(tt, (0, 1, 0)))
    if low[2] > 0:
        low = mul(low, -1)
    over = add(q, add(mul(low, r + 2.0), (0, -r * 0.4, 0)))
    tip = add(q, (0.5, r * 0.6, r * 0.8))
    R = 7.2
    centre = add(over, (0, 0, -R))
    rad = [math.radians(a) for a in range(90, 271, 18)]
    blade = [tip, over] + [add(centre, (R * math.cos(a), 0, R * math.sin(a))) for a in rad[1:]]
    blade.reverse()
    tube(f"{name}_sickle", blade, 2.3, 0.45, "iron", bark=0, seed=91, power=1.1)
    inner = R - 1.8
    rad = [math.radians(a) for a in range(115, 250, 15)]
    edge = [add(centre, (inner * math.cos(a), -1.2, inner * math.sin(a))) for a in rad]
    tube(f"{name}_edge", edge, 0.45, 0.45, "paint_snow", bark=0, seed=92)
    heel = blade[0]
    rod(f"{name}_ferrule", heel, add(heel, (0.2, 0, -2.0)), 1.25, "sheet_rust")
    grip = add(heel, (0.2, 0, -2.0))
    tube(f"{name}_handle", [grip, add(grip, (0.4, 0, -4.5)), add(grip, (0.5, 0, -9))], 1.3, 1.1,
         "timber", bark=0, seed=93)
    blob(f"{name}_butt", add(grip, (0.5, 0, -9.6)), 1.45, "timber", squash=(1, 1, 0.8))
    for k, at_ in enumerate((3, 7)):
        blob(f"{name}_bead{k}", add(edge[at_], (0.4, -0.4, -0.6)), 0.85, "ball",
             squash=(1, 1, 1.2))
    belly = add(centre, (R * math.cos(math.radians(215)), -1, R * math.sin(math.radians(215))))
    drop = add(belly, (-0.3, 0, -4.2))
    tube(f"{name}_thread", [belly, add(belly, (-0.2, 0, -2.2)), drop], 0.5, 0.45, "ball", bark=0,
         seed=94)
    blob(f"{name}_drop", add(drop, (0, 0, -0.6)), 1.0, "ball", squash=(1, 1, 1.35))


# Dreck's twig: a bare twig (no leaf mass: a dry spray read as a stray blob) with the never
# washed knife stabbed into its side and left there (the twist, stuck): the point hidden in the
# wood, the rust spotted iron blade sticking out over the sky, a dark bolster, a rag wound round
# the grip with a loose end, grime running off the bolster into a drop
def dreck_twig(name, main, Lm):
    q, tt = at_s(main, Lm * 0.8)
    r = 6.5 - 4.9 * 0.8
    low = norm(cross(tt, (0, 1, 0)))
    if low[2] > 0:
        low = mul(low, -1)
    axis = norm(add(low, (0, 0, -0.55)))
    side = norm(cross(axis, (0, 1, 0)))
    root = add(q, mul(low, r - 1.5))
    guard = add(root, mul(axis, 13))
    tube(f"{name}_blade", [add(guard, mul(axis, -0.2)), add(root, mul(axis, 3)), root],
         2.0, 0.6, "iron", bark=0, seed=101)
    edge = [add(add(p, mul(side, 1.1)), (0, -1.0, 0))
            for p in (add(guard, mul(axis, -0.8)), add(root, mul(axis, 3)))]
    tube(f"{name}_edge", edge, 0.4, 0.4, "paint_snow", bark=0, seed=102)
    for k, at_ in enumerate((4.6, 8.6)):
        blob(f"{name}_rust{k}", add(add(root, mul(axis, at_)), (0, -1.2, 0)), 0.8, "sheet_rust",
             squash=(1, 0.6, 1))
    rod(f"{name}_bolster", add(guard, mul(side, -2.6)), add(guard, mul(side, 2.6)), 1.2, "iron")
    grip = add(guard, mul(axis, 1.1))
    end = add(grip, mul(axis, 7))
    tube(f"{name}_grip", [grip, end], 1.5, 1.4, "iron", bark=0, seed=103)
    for k in range(2):
        c = add(grip, mul(axis, 2 + 3 * k))
        rod(f"{name}_wrap{k}", add(c, mul(axis, -0.4)), add(c, mul(axis, 0.4)), 1.75, "paint_red")
    blob(f"{name}_pommel", add(end, mul(axis, 1.0)), 1.5, "iron", squash=(1, 1, 1))
    flap = add(grip, mul(axis, 2.0))
    tube(f"{name}_rag", [add(flap, mul(side, 1.2)), add(flap, add(mul(side, 2.8), (0, 0, -2.4))),
                         add(flap, add(mul(side, 2.4), (0, 0, -5.2)))], 0.7, 0.45, "paint_red",
         bark=0, seed=104)
    lip = add(guard, mul(side, -1.8))
    drop = add(lip, (-0.2, 0, -4.6))
    tube(f"{name}_grime", [lip, add(lip, (-0.1, 0, -2.4)), drop], 0.5, 0.45, "rust", bark=0,
         seed=105)
    blob(f"{name}_drop", add(drop, (0, 0, -0.6)), 1.0, "rust", squash=(1, 1, 1.35))


# Kittygun's twig: a ball of red yarn on its thread hung on the trunk side in the open sky, its
# loose end trailing (picked 2026-12-16, kb/design/weapons.txt)
def kittygun_twig(name, main, Lm):
    hang = 0.88
    q, _ = at_s(main, Lm * hang)
    r = 6.5 - 5.6 * hang
    side = (1.0, 0.0, 0.0)
    top = add(q, mul(side, r - 0.5))
    ball = add(top, (4.2, 0, -9.0))
    tube(f"{name}_thread", [top, add(top, (2.2, -0.3, -2.4)), add(ball, (0.2, 0, 3.8))],
         0.5, 0.45, "paint_red", bark=0, seed=111)
    blob(f"{name}_ball", ball, 4.2, "paint_red", squash=(1, 1, 1))
    for k, (tilt, d) in enumerate(((25, -4.0), (-35, -3.9), (80, -3.6))):
        a = math.radians(tilt)
        way = (math.cos(a), 0, math.sin(a))
        arc = [add(ball, add(mul(way, 4.1 * math.sin(t)), (0, d * math.cos(t) - 0.4,
                                                             0.6 * math.cos(t))))
               for t in [math.radians(x) for x in range(-70, 71, 20)]]
        tube(f"{name}_wrap{k}", arc, 0.45, 0.45, "kite_ribbon", bark=0, seed=112 + k)
    low = add(ball, (1.0, 0, -4.0))
    tube(f"{name}_end", [low, add(low, (1.2, -0.4, -1.6)), add(low, (0.5, -0.4, -3.0)),
                         add(low, (1.6, -0.4, -4.0))], 0.5, 0.45, "paint_red", bark=0, seed=115)


# Ebur's twig: an arrow hung head down by a cord at its nock (the user 2026-12-19); a cream
# shaft, not the bark's brown, so the whole arrow reads on the sky
def ebur_arrow(name, tip, way, span):
    back = mul(way, -1.0)
    neck = add(tip, mul(back, 6.0))
    nock = add(tip, mul(back, span))
    cone(f"{name}_head", neck, tip, 2.8, "arrow_head")
    rod(f"{name}_shaft", neck, nock, 0.6, "ivory")
    side = norm(cross(way, (0, 1, 0)))
    for k, sg in enumerate((1, -1)):
        for j, at in enumerate((2.5, 5.5)):
            root = add(nock, mul(way, at))
            barb = add(add(root, mul(back, 2.4)), mul(side, 2.4 * sg))
            rod(f"{name}_barb{k}{j}", root, barb, 0.55, "paint_red")


def ebur_twig(name, main, Lm):
    hang = 0.7
    q, _ = at_s(main, Lm * hang)
    r = 6.5 - 4.9 * hang
    peg = add(q, (0, -0.4, -r + 0.4))
    span = 30.0
    top = add(peg, (0, -0.6, -7.0))
    rod(f"{name}_cord", peg, top, 0.4, "bow_string")
    ebur_arrow(name, add(top, (0, 0, -span)), (0, 0, -1.0), span)


def cut_tube(name, path, s_cut, r0, r1, seed):
    total = length(path)
    kept, acc = [path[0]], 0.0
    for a, b in zip(path, path[1:]):
        acc += math.dist(a, b)
        if acc >= s_cut:
            break
        if math.dist(kept[-1], b) >= 6:
            kept.append(b)
    end, t = at_s(path, s_cut)
    kept = kept[:-1] if math.dist(kept[-1], end) < 3 else kept
    r_cut = r0 + (r1 - r0) * s_cut / total
    tube(name, kept + [end], r0, r_cut, "bark", seed=seed)
    return end, t, r_cut


def start_from(name, end, t, r, grow_t=None):
    sx, sy = screen(end)
    toward = grow_t or t
    return (name, sx, sy, end[1], norm((toward[0], -toward[2])), r, sub(end, mul(t, 6)))


def loop(branch, base_ctrl, root, tip, width, seed=0, r_bough=22, lead=False, power=0.75):
    pts = tube(f"bough_{branch}", base_ctrl + [M(*root, -20)], r_bough, 9, "bark", seed=seed,
               flare=0.0 if lead else 0.3, power=power, gnarl=0.08, collar=0.0 if lead else 0.18,
               sink=None if lead else 4)
    node(f"{branch}_root", branch, pts, length(pts) - 3)
    dx, dy = tip[0] - root[0], tip[1] - root[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    px, py = -uy, ux

    def at(t, o, d=-20):
        return M(root[0] + ux * L * t + px * o, root[1] + uy * L * t + py * o, d)

    main = spline(kink([at(0, 0), at(0.3, -6), at(0.62, -2), at(0.86, 3), at(1.0, 0),
                        at(1.12, -4)], 0.1, seed + 1))
    Lm = length(main)
    node(f"{branch}_a1", branch, main, Lm * 0.27, prev=f"{branch}_root")
    node(f"{branch}_a2", branch, main, Lm * 0.56, prev=f"{branch}_a1")
    arm = spline(kink([at(0.04, 2, -22), at(0.22, width * 0.8, -22), at(0.5, width, -22),
                       at(0.74, width * 0.7, -22), at(0.88, 4, -21)], 0.12, seed + 2))
    La = length(arm)
    node(f"{branch}_b1", branch, arm, La * 0.33, prev=f"{branch}_root")
    node(f"{branch}_b2", branch, arm, La * 0.66, prev=f"{branch}_b1")
    node(f"{branch}_tip", branch, main, Lm * 0.9, prev=f"{branch}_a2")
    main_end = cut_tube(f"main_{branch}", main, Lm * 0.9 + 6, 8.5, 4.0, seed + 1)
    arm_end = cut_tube(f"arm_{branch}", arm, La * 0.66 + 6, 6.5, 4.2, seed + 2)
    side = (px * math.copysign(1, width), py * math.copysign(1, width))
    a_end, a_t, a_r = arm_end
    turned = norm((a_t[0] + side[0], 0, a_t[2] - side[1]))
    return {"main": main, "arm": arm, "ends": [main_end, arm_end], "turned": turned,
            "starts": [start_from(f"main_{branch}", *main_end),
                       start_from(f"arm_{branch}", a_end, a_t, a_r, turned)]}


def body_signal_hands():
    signal = loop("signal", [M(476, 440, 10), M(486, 380, 2), M(494, 316, -8), M(500, 270, -14),
                             M(504, 232, -16)], (506, 214), (488, 84), 30, seed=80, r_bough=40,
                  lead=True, power=1.6)
    scar = [M(498 + 3 * math.sin(k * 1.3), 300 - k * 14, -14) for k in range(7)]
    tube("signal_scar", scar, 15, 8, "scar", bark=0, segs=10, cap=False,
         front_only=(-0.32, 0.28))
    body = loop("body", [M(492, 400, -8), M(552, 356, -12), M(604, 316, -16)], (620, 300),
                (750, 182), -30, seed=90)
    hands = loop("hands", [M(500, 450, -8), M(578, 428, -12), M(650, 410, -16)], (666, 404),
                 (846, 384), 26, seed=100)
    arms = [hands["main"], hands["arm"]]
    p, _ = at_s(arms[1], length(arms[1]) * 0.5)
    lantern = add(p, (0, -14, -24))
    rod("hands_hook", add(p, (0, -2, -2)), add(lantern, (0, 0, 7)), 0.8, "iron")
    box("hands_lamp_cap", add(lantern, (0, 0, 6)), (4, 4, 1.5), "iron")
    blob("hands_lamp_glass", lantern, 4.5, "lamp", squash=(0.9, 0.9, 1.2))
    box("hands_lamp_base", add(lantern, (0, 0, -6)), (4, 4, 1.2), "iron")
    for k, (a, s) in enumerate(((0, 0.84), (0, 0.16))):
        q, _ = at_s(arms[a], length(arms[a]) * s)
        blob(f"hands_apple{k}", add(q, (0, -6, -9)), 4.4, "apple", squash=(1, 1, 0.95))
        rod(f"hands_stalk{k}", add(q, (0, -3, -1)), add(q, (0, -6, -5)), 0.6, "timber")
    (main_end, _, _), (arm_end, arm_t, arm_r) = hands["ends"]
    mass("hands_end", 865, 369, 32, -14, "leaf", 610, start=main_end, clumps=3)
    twig_end = add(arm_end, mul(hands["turned"], 16))
    tube("arm_hands_twig", [sub(arm_end, mul(arm_t, 6)), arm_end, twig_end], arm_r, 2.6, "bark",
         seed=104, collar=0.0)
    low = add(twig_end, mul(hands["turned"], 8))
    mass("hands_low", *screen(low), 22, -16, "leaf_deep", 612,
         start=twig_end, clumps=3)
    return signal["starts"] + body["starts"]


# an iron band with three bolts round the front of a limb
def band(name, pts, s0, s1, r):
    seg = [at_s(pts, s0 + (s1 - s0) * k / 6)[0] for k in range(7)]
    tube(name, seg, r, r - 1.0, "band_metal", bark=0, segs=24, cap=False,
         front_only=(-math.pi * 0.55, math.pi * 0.55))
    for j in range(3):
        q, _ = at_s(pts, s0 + (s1 - s0) * (0.2 + 0.3 * j))
        blob(f"{name}_bolt{j}", add(q, (0, -r - 0.2, 0)), 1.5, "iron", squash=(1, 1, 1))


# a cable wound round a twig's foot
def coil(name, p, r0, r1, mat, upto):
    reach = length(p) * upto
    out = []
    for k in range(int(reach / 1.2)):
        q, t = at_s(p, k * 1.2)
        n = norm(cross(t, (0, 1, 0)))
        b = cross(t, n)
        a, r = k * 0.2, r0 + (r1 - r0) * k * 1.2 / reach + 1.2
        out.append(add(q, add(mul(n, math.cos(a) * r), mul(b, math.sin(a) * r))))
    tube(name, out, 1.4, 1.1, mat, bark=0, segs=6, step=1.2)


# a short spur between a twig's two buds with the weapon's sign on a cord under it
def spur(name, p, s, side, drop=5):
    mid, _ = at_s(p, s)
    x, y = screen(mid)
    end = (x + side * 17, y - 5)
    tube(f"spur_{name}", [mid, M(x + side * 8, y - 1, mid[1] - 1), M(*end, mid[1] - 2)],
         2.6, 1.2, "bark", seed=9, collar=0.3)
    top = M(end[0] - side, end[1], mid[1] - 3)
    foot = sub(top, (0, 0, drop))
    rod(f"cord_{name}", top, foot, 0.9, "rope")
    BONES.append((f"sign_{name}", None, foot, sub(foot, (0, 0, 4))))
    MARKS[f"sign_{name}"] = f"sign_{name}"


# one long bough: a twig for his body, then one an arm (art/form/cyborg/arm_band.zig), two buds
# each; the fork's is the bough's own end
def cyborg():
    r0, r1, power = 27, 4, 0.75
    pts = tube("bough_cyborg",
               [M(498, 540, -12), M(590, 556, -16), M(690, 552, -20), M(800, 556, -22),
                M(910, 544, -22), M(1010, 552, -22), M(1096, 534, -22), M(1156, 542, -22)],
               r0, r1, "bark", seed=110, flare=0.3, sink=4, power=power, gnarl=0.06,
               taper=(20, 2.0))
    L0 = length(pts)
    for k, (s0, s1) in enumerate(((44, 58), (168, 180), (306, 316), (440, 449))):
        band(f"cyb_plate{k}", pts, s0, s1, r0 + (r1 - r0) * (s0 / L0) ** power + 2.4)
    for k in range(2):
        tube(f"cyb_main_cable{k}",
             [M(474 + k * 6, 606 - k * 8, -64), M(570, 580 + k * 4, -34), M(690, 572 + k * 4, -34),
              M(810, 572 + k * 3, -32), M(930, 556 + k * 2, -28)],
             1.9, 1.4, "cable", bark=0, segs=8)
    # way from the bough on, radius, the side its sign hangs on
    twigs = {
        "chassis": ([(566, 550), (590, 512), (584, 486), (592, 458)], 9, 0),
        "saber": ([(596, 550), (612, 602), (640, 626), (644, 672)], 7.6, -1),
        "buster": ([(650, 550), (664, 506), (690, 486), (694, 450)], 7.4, 1),
        "punch": ([(706, 550), (716, 596), (708, 632), (726, 676)], 7.2, 1),
        "staff": ([(770, 550), (784, 514), (782, 490), (800, 464)], 7, -1),
        "fangs": ([(806, 550), (822, 594), (850, 618), (854, 666)], 6.6, -1),
        "iron": ([(868, 550), (884, 504), (908, 482), (908, 446)], 6.4, 1),
        "wheel": ([(900, 550), (908, 584), (900, 620), (916, 666)], 6, 1),
        "umbrella": ([(960, 550), (970, 506), (964, 476), (976, 440)], 5.8, 1),
        "thrower": ([(984, 550), (998, 586), (1024, 610), (1028, 658)], 5.4, -1),
        "pipe": ([(1052, 550), (1064, 508), (1090, 486), (1094, 452)], 5, 1),
        "drill": ([(1074, 550), (1084, 566), (1108, 596), (1106, 642)], 4.8, -1),
    }
    for k, (name, (way, r, side)) in enumerate(twigs.items()):
        q, _ = at_s(pts, nearest_s(pts, way[0][0], 550))
        p = tube(f"cyb_{name}", [q] + [M(x, y, q[1] - 4) for x, y in way[1:]], r, 2.0, "bark",
                 seed=140 + sum(map(ord, name)) % 60, power=0.8, flare=0.5, taper=(10, 1.0))
        L = length(p)
        hangs = way[-1][1] > way[0][1]
        first, last = (0.34 if hangs else 0.42), 0.97
        node(f"{name}_2", "cyborg", p, L * first)
        node(f"{name}_3", "cyborg", p, L * last, prev=f"{name}_2")
        if side == 0:
            continue
        spur(name, p, L * (first + (last - first) * (0.3 if hangs else 0.5)), side)
        coil(f"cyb_cable_{name}", p, r, r * 0.6, "cable_pink" if k % 2 else "cable", 0.36)
    node("fork_2", "cyborg", pts, L0 - 44)
    node("fork_3", "cyborg", pts, L0 - 2, prev="fork_2")
    spur("fork", pts, L0 - 22, 1, 9)


def nearest_s(pts, sx, sy):
    best, acc = (1e9, 0.0), 0.0
    for a, b in zip(pts, pts[1:]):
        acc += math.dist(a, b)
        x, y = screen(b)
        best = min(best, (math.hypot(x - sx, y - sy), acc))
    return best[1]


# turns of rope side by side round a limb, from s0 on
def lashing(name, pts, s0, turns, r):
    out = []
    for k in range(turns * 24 + 1):
        q, t = at_s(pts, s0 + k / 24 * 3.7)
        n = norm(cross(t, (0, 1, 0)))
        b = cross(t, n)
        a = k / 24 * 2 * math.pi
        out.append(add(q, add(mul(n, math.cos(a) * r), mul(b, math.sin(a) * r))))
    tube(name, out, 1.35, 1.35, "rope", bark=0, segs=6, step=1.5)


# a rope between two points, it hangs through by `sag`
def slack(name, a, b, sag, r=0.7):
    mid = add(lerp(a, b, 0.5), (0, -1, -sag))
    tube(name, [a, add(lerp(a, b, 0.24), (0, -0.7, -sag * 0.73)), mid,
                add(lerp(a, b, 0.76), (0, -0.7, -sag * 0.73)), b], r, r, "rope", bark=0, segs=6)


# a black sail left to rot: hung from the limb between s0 and s1, its foot torn to strips
def rag(name, pts, s0, s1, drop, seed):
    wide = 66
    high = 30

    def build(bm):
        rows = []
        for j in range(high + 1):
            row = []
            for i in range(wide + 1):
                u, v = i / wide, j / high
                q, _ = at_s(pts, s0 + (s1 - s0) * u)
                strip = vnoise(u * 7, seed) * 0.6 + vnoise(u * 19, seed + 1) * 0.4
                long = drop * (0.45 + 0.75 * strip) * (1 - 0.35 * abs(2 * u - 1))
                fold = 15 * (vnoise(0.7 + (u - 0.45) * (7.5 - 2.5 * v), seed + 2) - 0.5) * (0.3 + v)
                row.append(bm.verts.new(add(q, (-6 * v * u, -7 + fold, -2 - long * v))))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for i in range(wide):
                f = bm.faces.new((b[i], b[i + 1], a[i + 1], a[i]))
                f.smooth = True
        bm.normal_update()

    PARTS.append((name, "root", build, (1, 1, 1), (0, 0, 0), (0, 0, 0), "vampire_ink", None))


# one long bough, a spar in its rigging: a twig a hat (art/form/pirate/pack.zig), two buds each, none
# for his body, that has no levels; the captain's is the bough's own end
def pirate():
    r0, r1, power = 20, 3.4, 0.8
    pts = tube("bough_pirate",
               [M(500, 424, 4), M(580, 378, -8), M(660, 352, -18), M(750, 342, -26),
                M(850, 344, -34), M(950, 330, -34), M(1040, 314, -34), M(1110, 304, -34),
                M(1168, 286, -34)],
               r0, r1, "bark", seed=180, flare=0.3, sink=8, power=power, gnarl=0.05,
               taper=(20, 1.8))
    L0 = length(pts)

    def bough_r(s):
        return r0 + (r1 - r0) * (s / L0) ** power

    for k, (x, y, turns) in enumerate(((632, 360, 5), (838, 344, 4), (1010, 320, 3))):
        s = nearest_s(pts, x, y)
        lashing(f"pir_lash{k}", pts, s, turns, bough_r(s) + 0.9)
    twigs = {
        "flag": ([(694, 346), (700, 312), (724, 292), (726, 262)], 6.6, 1),
        "gun": ([(776, 342), (786, 312), (780, 290), (796, 258)], 6.2, 1),
        "anchor": ([(966, 328), (980, 358), (1008, 376), (1008, 414)], 5.4, 1),
        "cutlass": ([(1046, 313), (1058, 274), (1048, 246), (1066, 208)], 5.0, -1),
    }
    ends = {}
    for name, (way, r, side) in twigs.items():
        q, _ = at_s(pts, nearest_s(pts, *way[0]))
        p = tube(f"pir_{name}", [q] + [M(x, y, q[1] - 4) for x, y in way[1:]], r, 2.0, "bark",
                 seed=190 + sum(map(ord, name)) % 60, power=0.8, flare=0.5, taper=(10, 1.0))
        L = length(p)
        hangs = way[-1][1] > way[0][1]
        first, last = (0.34 if name == "gun" else 0.42), 0.97
        node(f"{name}_2", "pirate", p, L * first)
        node(f"{name}_3", "pirate", p, L * last, prev=f"{name}_2")
        spur(name, p, L * (first + (last - first) * (0.3 if hangs else 0.58)), side)
        lashing(f"pir_wound_{name}", p, r + bough_r(nearest_s(pts, *way[0])), 3, r * 0.8 + 0.8)
        ends[name] = p
    node("captain_2", "pirate", pts, L0 - 48)
    node("captain_3", "pirate", pts, L0 - 2, prev="captain_2")
    spur("captain", pts, L0 - 24, 1, 9)
    mast = ends["cutlass"]
    top, _ = at_s(mast, length(mast) * 0.72)
    fast, _ = at_s(pts, L0 - 62)
    slack("pir_stay", add(top, (0, -2, 0)), add(fast, (0, -3, 3)), 9)
    rag("pir_sail", pts, L0 - 124, L0 - 58, 48, 7)


WOLF_TO, WOLF_POWER = 1.6, 0.7
# over the join, so the dark under the bough runs out into the trunk in strokes
WOLF_KNIT = (((384, 489), (410, 496), (428, 501), (446, 504)),
             ((384, 494), (409, 503), (425, 510), (438, 521)),
             ((388, 499), (408, 509), (417, 520), (423, 538)))


# a strand of bark over both woods at a join, seen as far as it stands out of them
def knit(name, way, r0, seed):
    trunk, bough = WOOD[0], WOOD[-1]
    at = []
    for k, (x, y) in enumerate(way):
        # the bough is wider here than its host radius says: its collar
        out_of = r0 * (-1.6, 1.1, 0.4, -0.2)[k]
        at.append(M(x, y, min(surface_depth(h, M(x, y)) for h in (trunk, bough)) - out_of + 1))
    kept = len(WOOD)
    tube(name, at, r0, 0.8, "bark", seed=seed, power=0.8, collar=0.0)
    del WOOD[kept:]


def wolf():
    # one leader from the trunk to its tip: no fork where all twigs start in one point
    ctrl = [M(452, 494, -12), M(392, 476, -16), M(330, 462, -20), M(272, 452, -22),
            M(222, 455, -22), M(170, 466, -22), M(122, 466, -22), M(86, 480, -22),
            M(62, 502, -22), M(40, 514, -22), M(16, 509, -22)]
    out = exit_s(spline(ctrl[:4]))
    shape = {"seed": 130, "flare": 0.3, "sink": 4, "power": WOLF_POWER, "gnarl": 0.1}
    pts = tube("bough_wolf", ctrl, 26, WOLF_TO, "bark", taper=(14, 0.9), **shape)
    # the dark of the fur sinks back into the wood toward the tip, in tongues as it came out of it
    tube("bough_wolf_fur", ctrl, 26, WOLF_TO, "bark_fur", collar=0.0, grow=(out + 26, out + 60),
         fade=(255, 325), taper=(100, 0.5), **shape)
    for k, way in enumerate(WOLF_KNIT):
        knit(f"wolf_knit{k}", way, 4.6 - 0.5 * k, 170 + k)
    L0 = length(pts)

    def bough_r(s):
        return 26 + (WOLF_TO - 26) * (s / L0) ** WOLF_POWER

    for k in range(int((L0 - out - 110) / 11) + 1):
        s = out + 30 + k * 11
        q, t = at_s(pts, s)
        r = bough_r(s)
        grown = (0.4 + 0.6 * smooth(out + 26, out + 64, s)) * smooth(0, 14, r)
        for j in range(3 if s < 186 else 1):
            lift = (0.95, 0.6, 0.2)[j]
            up = (0, -r * (0.3 + 0.35 * j), r * lift)
            base = add(q, up)
            ln = (14 + 6 * hash1(k * 3 + j, 8)) * grown * (1 - 0.6 * smooth(140, 186, s) * (j > 0))
            tipp = add(base, add(mul(t, -ln), (0, -2, 4 - 3 * j)))
            cone(f"wolf_tuft{k}_{j}", base, tipp, (4.2 - 0.6 * j) * (0.5 + 0.5 * grown), "tuft")
    for g, s in enumerate((52, 128)):
        q, t = at_s(pts, s)
        r = bough_r(s)
        for k in range(3):
            a = add(q, (-8 + k * 6, -r - 1, r * 0.55))
            b = add(q, (4 + k * 6, -r - 1, -r * 0.55))
            rod(f"wolf_claw{g}_{k}", a, b, 1.4, "gouge")
    # his body first, then a twig a weapon in the order he changes them (fight/form/wolf.zig Set),
    # the ring's is the leader's own end: way from the bough on, radius, its two spots
    twigs = {
        "scariness": ([(274, 452), (240, 420), (208, 396), (182, 380)], 8.5, 0.42, 0.97),
        "claws": ([(388, 476), (386, 506), (375, 528), (354, 546)], 8.0, 0.52, 0.96),
        "night": ([(300, 456), (303, 480), (318, 498), (344, 503)], 6.0, 0.45, 0.96),
        "jaw": ([(256, 454), (236, 481), (211, 504), (179, 509)], 6.5, 0.38, 0.97),
        "tree": ([(214, 457), (190, 438), (170, 430), (147, 428)], 5.6, 0.44, 0.96),
        "bone": ([(166, 466), (146, 482), (139, 506), (158, 533)], 5.2, 0.38, 0.96),
        "howl": ([(114, 466), (90, 454), (64, 450), (38, 434)], 4.6, 0.40, 0.96),
    }
    for name, (way, r0, first, last) in twigs.items():
        q, _ = at_s(pts, nearest_s(pts, *way[0]))
        r1 = 3.0 if name == "scariness" else 1.8
        shape = {"seed": 140 + len(name), "power": 0.8, "flare": 0.5, "taper": (10, 1.0)}
        way = [q] + [M(x, y, -23) for x, y in way[1:]]
        p = tube(f"wolf_{name}", way, r0, r1, "bark", **shape)
        if name == "night":
            tube("wolf_night_dark", way, r0, r1, "bark_dark", collar=0.0, grow=(14, 34), **shape)
        L = length(p)
        node(f"{name}_2", "wolf", p, L * first)
        node(f"{name}_3", "wolf", p, L * last, prev=f"{name}_2")
        mid = L * (first + last) / 2
        wolf_thing(name, p, mid, r0 + (r1 - r0) * (mid / L) ** 0.8)
    tip = nearest_s(pts, 68, 497)
    node("ring_2", "wolf", pts, tip)
    node("ring_3", "wolf", pts, L0 - 2, prev="ring_2")
    mid = (tip + L0) / 2
    wolf_thing("ring", pts, mid, bough_r(mid))


# what tells the twigs apart, between the two buds: fur (his body), claws on a cord, night that drips
# off dark wood, an iron jaw, the only leaves, a bone on a cord, three hollow reeds the wind howls in,
# a wreath of grass with seven tufts
def wolf_thing(name, p, mid, r):
    L = length(p)
    q, t = at_s(p, mid)
    low = norm(cross(t, (0, 1, 0)))
    if low[2] > 0:
        low = mul(low, -1)

    def ring_at(c, radius, a, d=0.0):
        return add(c, (radius * math.cos(a), d, radius * math.sin(a)))

    if name == "scariness":
        for k in range(int((L - 10) / 7)):
            sk = 8 + k * 7
            c, tt = at_s(p, sk)
            rr = 8.5 - 5.5 * sk / L
            j = k % 2
            base = add(c, (0, -rr * (0.3 + 0.35 * j), rr * (0.95 - 0.3 * j)))
            ln = (10 + 4 * hash1(k, 9)) * (1 - 0.45 * sk / L)
            cone(f"wolf_body_tuft{k}", base, add(base, add(mul(tt, -ln), (0, -2, 5 - 2.5 * j))),
                 3.4 - 1.4 * sk / L, "tuft")
    elif name == "claws":
        c, _ = at_s(p, mid - 8)
        peg = add(c, (1.0, -r * 0.5, -r + 0.8))
        bow = [add(peg, (dx, -0.4, dz)) for dx, dz in ((0, 0), (0.6, -3.6), (5.4, -5.0),
                                                       (10.0, -3.0), (8.0, 2.4), (3.0, 4.0))]
        tube("wolf_claws_cord", bow, 0.5, 0.5, "rope", bark=0, seed=143)
        for k, (dx, dz, ln) in enumerate(((0.2, -3.4, 8.0), (5.2, -5.0, 9.5), (10.4, -3.2, 7.5))):
            top = add(peg, (dx, -1.0, dz + 0.8))
            tube(f"wolf_claws_claw{k}", [top, add(top, (0.8, -0.2, -ln * 0.5)),
                                         add(top, (-1.6, -0.2, -ln))], 1.6, 0.4, "thorn",
                 bark=0, seed=144 + k)
    elif name == "night":
        for k, (at, ln) in enumerate(((-8, 6.0), (-2, 11.0), (4, 7.5))):
            c, _ = at_s(p, mid + at)
            base = add(c, (0, -0.5, -r * 0.6))
            cone(f"wolf_night_drip{k}", base, add(base, (0, 0, -ln - r * 0.4)), 1.7,
                 "vampire_ink")
        for k, (at, up) in enumerate(((-11, 0.3), (5, 0.2))):
            c, _ = at_s(p, mid + at)
            blob(f"wolf_night_star{k}", add(c, (0, -r - 0.8, r * up)), 1.1, "paint_snow")
    elif name == "jaw":
        peg = add(q, (4.0, -0.5, -r + 0.4))
        hinge = add(peg, (1.0, -0.6, -9.5))
        rod("wolf_jaw_chain", peg, hinge, 0.55, "iron")
        for side, way in ((1, 154), (-1, 216)):
            bar = [add(hinge, (d * math.cos(math.radians(way + side * b)), 0,
                               d * math.sin(math.radians(way + side * b))))
                   for d, b in ((0, 0), (5, -12), (10, -4), (15, 6))]
            path = tube(f"wolf_jaw_bar{side}", bar, 1.9, 1.3, "sheet_rust", bark=0, seed=141,
                        segs=8)
            for k in range(3):
                c, tt = at_s(path, 5.2 + 4.2 * k)
                inward = mul(norm(cross(tt, (0, 1, 0))), side)
                cone(f"wolf_jaw_tooth{side}{k}", add(c, mul(inward, 0.6)),
                     add(c, mul(inward, 4.6)), 1.25, "paint_snow")
        blob("wolf_jaw_hinge", hinge, 2.4, "iron", squash=(1, 1, 1))
    elif name == "tree":
        mass("wolf_tree_leaves", 146, 425, 31, 8, "leaf", 623, start=p[-1], clumps=5)
    elif name == "bone":
        peg = add(q, (-r * 0.6, -r * 0.5, 0))
        top = add(peg, (-1.6, -0.4, -6))
        rod("wolf_bone_cord", peg, top, 0.45, "rope")
        foot = add(top, (-1.6, 0, -12))
        rod("wolf_bone_shaft", top, foot, 1.3, "ivory")
        for k, (c, way) in enumerate(((top, 1), (foot, -1))):
            for side in (1, -1):
                blob(f"wolf_bone_knob{k}{side}", add(c, (1.5 * side, -0.2, 0.7 * way)), 1.7,
                     "ivory", squash=(1, 1, 1))
    elif name == "howl":
        howl_sign(q, r)
    elif name == "ring":
        c = add(q, (0, 0, -9.0))
        loop = [ring_at(c, 7.0, math.radians(a), -r - 1.6 * math.sin(math.radians(a)))
                for a in range(0, 361, 15)]
        tube("wolf_ring_wreath", loop, 1.9, 1.9, "rope", bark=0, seed=142, segs=8)
        for k in range(7):
            a = 2 * math.pi * (k + 0.75) / 7
            cone(f"wolf_ring_tuft{k}", ring_at(c, 6.8, a, -r - 1.2),
                 ring_at(c, 12.0, a - 0.4, -r - 1.4), 1.9, "tuft")


def howl_sign(q, r):
    def on(x, z):
        return add(q, (x, -1, r + z - 2.5))
    for k, x in enumerate((1.5, 6.5)):
        rod(f"wolf_howl_peg{k}", add(q, (x, -1, -1)), on(x, 3), 1.0, "wood_end")
    blob("wolf_howl_skull", on(5.0, 4.6), 4.6, "ivory", squash=(1.1, 0.8, 0.9))
    tube("wolf_howl_snout", [on(3.4, 6.6), on(0, 11.0), on(-2.6, 17.0)], 3.0, 1.5, "ivory",
         bark=0, seed=1)
    tube("wolf_howl_chin", [on(2.0, 3.0), on(-3.4, 5.6), on(-8.6, 11.0)], 1.7, 0.8, "ivory",
         bark=0, seed=1)
    blob("wolf_howl_eye", on(3.0, 7.4), 1.5, "vampire_ink", squash=(1, 3.0, 1))
    blob("wolf_howl_nose", on(-2.0, 16.2), 0.9, "vampire_ink", squash=(1, 3.0, 1))
    cone("wolf_howl_fang", on(-3.6, 14.6), on(-6.0, 13.4), 0.9, "paint_snow")


def vampire():
    ctrl = [M(444, 600, -10), M(380, 616, -14), M(310, 612, -18), M(240, 624, -20),
            M(180, 640, -20), M(138, 664, -20)]
    out = exit_s(spline(ctrl))
    pts = tube("bough_vamp", ctrl, 24, 7, "bark", seed=150, flare=0.35, sink=4, power=0.6,
               gnarl=0.1, taper=(26, 1.2))
    tube("bough_vamp_dark", ctrl, 24, 7, "bark_dark", seed=150, flare=0.35, sink=4, power=0.6,
         gnarl=0.1, collar=0.0, grow=(out + 20, out + 50), taper=(26, 1.2))
    # a briar cane a weapon set, its level 2 on the way up, its level 3 at the tip
    canes = [(("red_eyes",), 72, (-1, -34), -3), (("vampire_drain", "drain_3"), 106, (-17, -82), 3),
             (("swarm_2", "swarm_3"), 143, (-19, -69), 2),
             (("vein_2", "vein_3"), 177, (-18, -80), 3),
             (("shadow_2", "shadow_3"), 214, (-20, -71), 2),
             (("forge_2", "forge_3"), 249, (-19, -75), 3),
             (("coat_2", "coat_3"), 286, (-13, -34), 1)]
    # the last cane grew on past its old tip: its level 2 stands where the tip was
    onward = {"coat_2": ((-20, -50), (-30, -65))}
    L0 = length(pts)
    for ids, s, (ox, oy), bow in canes:
        q, t = at_s(pts, s)
        end = add(q, (ox, -6, -oy))
        r0 = min(8.0, 0.6 * (24 + (7 - 24) * (s / L0) ** 0.6))
        way = [q, add(q, (ox * 0.1 + bow, -3, -oy * 0.38)),
               add(q, (ox * 0.45 + bow * 0.7, -5, -oy * 0.74)), end]
        old = spline(way)
        way += [add(q, (x, -6, -y)) for x, y in onward.get(ids[0], ())]
        light = (26, 50) if ids[0] in onward else (18, 40)
        shape = {"seed": 160 + s, "flare": 0.8, "power": 0.6, "taper": (12, 0.8)}
        pair = len(ids) == 2
        # red_eyes stands where the bough is still trunk bark, the rest grow out of its dark
        dark = ids[0] != "red_eyes"
        sp = tube(f"vamp_{ids[0]}", way, r0, 2.2, "bark_dark" if dark else "bark", **shape)
        if dark:
            tube(f"vamp_{ids[0]}_light", way, r0, 2.2, "bark", collar=0.0, grow=light, **shape)
        Ls = length(sp)
        thorns = 7 if pair else 3
        for k in range(thorns):
            f = 0.28 + (0.52 if pair else 0.4) * (k + 0.6 * hash1(k, s) - 0.3) / (thorns - 1)
            side = 1 if (k + s) % 2 else -1
            c, tt = at_s(sp, Ls * f)
            rr = r0 + (2.2 - r0) * f ** 0.6
            n = norm(cross(tt, (0, 1, 0)))
            cone(f"vamp_{ids[0]}_thorn{k}", add(c, mul(n, side * rr * 0.5)),
                 add(add(c, mul(n, side * (rr + 7))), add(mul(tt, 5), (0, -3, 0))), 2.2, "thorn")
        if pair:
            if ids[0] in onward:
                node(ids[0], "vampire", old, length(old) - 1)
            else:
                node(ids[0], "vampire", sp, Ls * 0.5)
        node(ids[-1], "vampire", sp, Ls - 1, prev=ids[0] if pair else None)
    for k in range(int((L0 - out - 34) / 14) + 1):
        s = out + 30 + k * 14
        q, t = at_s(pts, s)
        nrm = norm(cross(t, (0, 1, 0)))
        side = 1 if k % 2 else -1
        r = 24 + (7 - 24) * ((s / L0) ** 0.6)
        cone(f"vamp_thorn{k}", add(q, mul(nrm, side * r * 0.75)), add(q, mul(nrm, side * (r + 6))),
             1.9, "thorn")
    mass("vamp_a", 114, 636, 36, 36, "leaf_red", 630, clumps=4, wood="bark_dark")
    mass("vamp_b", 134, 670, 22, -12, "leaf_red", 632, start=pts[-1], clumps=3, wood="bark_dark")


# a flat piece seen from the front: its outline in px round `c` (x right, z up), `deep` px thick
def slab(name, c, outline, deep, mat, lean=0.0):
    a = math.radians(lean)
    turned = [(x * math.cos(a) - z * math.sin(a), x * math.sin(a) + z * math.cos(a))
              for x, z in outline]

    def build(bm):
        rings = [[bm.verts.new(add(c, (x, y, z))) for x, z in turned]
                 for y in (-deep / 2, deep / 2)]
        bm.faces.new(rings[0])
        bm.faces.new(rings[1][::-1])
        for k in range(len(turned)):
            j = (k + 1) % len(turned)
            bm.faces.new((rings[0][j], rings[0][k], rings[1][k], rings[1][j]))
        bm.normal_update()

    PARTS.append((name, "root", build, (1, 1, 1), (0, 0, 0), (0, 0, 0), mat, None))


# links along a way, one flat, the next on its edge
def links(name, way, mat, long=6.0, r=0.75):
    pts = spline(way, 0.5)
    for k in range(int(length(pts) / long)):
        c, t = at_s(pts, (k + 0.5) * long)
        side = (0, -1, 0) if k % 2 else norm(cross(t, (0, 1, 0)))
        wide = 1.9 if k % 2 == 0 else 1.2
        loop = [add(c, add(mul(t, math.cos(a) * long * 0.62), mul(side, math.sin(a) * wide)))
                for a in (2 * math.pi * j / 12 for j in range(13))]
        tube(f"{name}{k}", loop, r, r, mat, bark=0, segs=6, step=1.0, cap=False)


# a sawn branch, its cut face bright: he has two on his back
def stump(name, pts, s, way, r, long, seed):
    q, _ = at_s(pts, s)
    end = add(q, mul(norm(way), long))
    tube(name, [q, lerp(q, end, 0.5), end], r * 1.15, r, "bark", seed=seed)
    d = norm(way)
    rod(f"{name}_cut", sub(end, mul(d, 0.6)), add(end, mul(d, 0.9)), r * 0.86, "wood_end")


# a dead side shoot, crooked, sharp and bare
def sprig(name, p, s, side, long, seed):
    q, t = at_s(p, s)
    n = mul(norm(cross(t, (0, 1, 0))), side)
    bend = 0.35 + 0.5 * hash1(seed, 3)
    tube(name, [q, add(q, add(mul(n, long * 0.55), mul(t, long * 0.1))),
                add(q, add(mul(n, long * 0.85), mul(t, long * bend))),
                add(q, add(mul(n, long * 1.25), mul(t, long * bend * 1.1)))],
         2.3, 0.5, "bark", seed=seed)


# blackthorn: dead spines and white blossom on the bare wood, `most` flowers from s0 to s1
def blackthorn(name, p, s0, s1, r_at, most, seed):
    for k in range(most):
        s = s0 + (s1 - s0) * (k + 0.5 * hash1(k, seed)) / most
        c, t = at_s(p, s)
        n = norm(cross(t, (0, 1, 0)))
        side = 1 if k % 2 else -1
        r = r_at(s)
        base = add(c, mul(n, side * r * 0.6))
        tip = add(add(c, mul(n, side * (r + 6.5))), mul(t, 3.5))
        cone(f"{name}_spine{k}", base, add(tip, (0, -2, 0)), 1.5, "thorn")
        if k % 3 == 2:
            continue
        at = add(add(c, mul(n, side * (r + 2.6))), (0, -3.5, 0))
        for j in range(5):
            a = 2 * math.pi * (j + hash1(k, seed + 4)) / 5
            blob(f"{name}_petal{k}_{j}", add(at, (math.cos(a) * 1.9, 0, math.sin(a) * 1.9)), 1.35,
                 "paint_snow", squash=(1, 0.6, 1))
        blob(f"{name}_heart{k}", add(at, (0, -1.0, 0)), 0.85, "pistil", squash=(1, 1, 1))


# one long dead bough: it creeps off under the vampire's, lies on its elbow in the grass and rises
# again where nothing else grows: a twig for his body, then one a weapon in the order he changes
# them (fight/form/zombie.zig Set), the box hangs from the bough's own end
def zombie():
    r0, r1, power = 25, 3.2, 0.72
    pts = tube("bough_zombie",
               [M(440, 646, -20), M(372, 656, -34), M(296, 668, -44), M(212, 688, -46),
                M(126, 700, -44), M(44, 702, -44), M(-24, 690, -44), M(-92, 654, -44),
                M(-150, 598, -44), M(-190, 528, -44), M(-208, 452, -44), M(-196, 378, -44),
                M(-172, 306, -44), M(-170, 234, -44), M(-190, 162, -44), M(-226, 104, -44),
                M(-268, 66, -44)],
               r0, r1, "bark", seed=230, flare=0.25, sink=4, power=power, gnarl=0.05,
               taper=(26, 0.8))
    L0 = length(pts)

    def bough_r(s):
        return r0 + (r1 - r0) * (s / L0) ** power

    # the bark came off here in tongues, the raw wood under it
    tube("bough_zombie_raw", spline(pts[::12]), r0, r1, "wood_end", seed=230, power=power,
         collar=0.0, step=2.0, grow=(360, 372), fade=(395, 440), taper=(16, 1.0))
    q, _ = at_s(pts, nearest_s(pts, -200, 420))
    face = surface_depth(WOOD[-1] if WOOD[-1][0] == "bough_zombie" else
                         next(w for w in WOOD if w[0] == "bough_zombie"), q)
    blob("zom_hollow_rim", (q[0], face + 2.5, q[2]), 7.5, "bark", squash=(0.75, 0.5, 1.3))
    blob("zom_hollow", (q[0] + 0.5, face - 2.6, q[2] - 0.6), 5.2, "vampire_ink",
         squash=(0.62, 0.3, 1.25))
    PARTS.append(("zom_mound", "root", "sphere", (150, 60, 42), M(20, 746, -40), (0, 0, 0),
                  "moss_ground", None))
    # way from the bough on, its radius, its two spots
    twigs = {
        "thorn": ([(12, 698), (22, 662), (0, 630), (14, 584)], 8.6, 0.46, 0.97),
        "sword": ([(-116, 632), (-96, 592), (-58, 578), (-48, 528)], 7.8, 0.42, 0.97),
        "door": ([(-90, 656), (-142, 674), (-196, 656), (-246, 676)], 7.4, 0.36, 0.97),
        "shovel": ([(-178, 552), (-212, 526), (-264, 536), (-300, 498)], 7.0, 0.40, 0.97),
        "telly": ([(-204, 474), (-160, 470), (-116, 444), (-70, 450)], 6.6, 0.38, 0.97),
        "arm": ([(-206, 432), (-250, 430), (-300, 402), (-354, 410)], 6.2, 0.40, 0.97),
        "irons": ([(-190, 360), (-152, 326), (-102, 336), (-74, 298)], 5.8, 0.40, 0.97),
        "gallows": ([(-180, 326), (-236, 304), (-290, 310), (-342, 288)], 5.4, 0.36, 0.97),
        "candelabra": ([(-169, 246), (-138, 210), (-86, 212), (-58, 176)], 5.0, 0.38, 0.97),
        "plough": ([(-174, 208), (-204, 172), (-262, 176), (-292, 136)], 4.6, 0.38, 0.97),
    }
    for name, (way, r, first, last) in twigs.items():
        q, _ = at_s(pts, nearest_s(pts, *way[0]))
        p = tube(f"zom_{name}", [q] + [M(x, y, q[1] - 4) for x, y in way[1:]], r, 1.9, "bark",
                 seed=236 + sum(map(ord, name)) % 60, power=0.8, flare=0.5, taper=(10, 1.0), gnarl=0.16)
        L = length(p)
        node(f"{name}_2", "zombie", p, L * first)
        node(f"{name}_3", "zombie", p, L * last, prev=f"{name}_2")
        mid = L * (first + last) / 2
        at = (r + (1.9 - r) * (mid / L) ** 0.8)
        if name == "thorn":
            blackthorn("zom_body", p, 20, L - 14, lambda s: r + (1.9 - r) * (s / L) ** 0.8, 9, 241)
        else:
            zombie_thing(name, at_s(p, mid)[0], at)
            up = -1 if name == "candelabra" else 1
            for k, f in enumerate((first * 0.5, last - 0.16)):
                sprig(f"zom_{name}_sprig{k}", p, L * f, up if k else -up, 15 - 4 * k, 260 + k)
    node("casket_2", "zombie", pts, L0 - 74)
    node("casket_3", "zombie", pts, L0 - 2, prev="casket_2")
    zombie_thing("casket", at_s(pts, L0 - 36)[0], bough_r(L0 - 36))
    for k, (x, y, way, r, long) in enumerate(((262, 676, (-0.35, -0.5, 1), 9.5, 27),
                                              (-150, 598, (1, -1.1, 0.15), 8.5, 27),
                                              (-206, 500, (-1, -0.5, 0.35), 7.5, 22),
                                              (-168, 282, (1, -0.5, 0.45), 5.6, 17))):
        stump(f"zom_stump{k}", pts, nearest_s(pts, x, y), way, r, long, 250 + k)
    for k, (x, y, side) in enumerate(((-128, 622, -1), (-206, 470, -1), (-188, 352, -1),
                                      (-168, 262, -1), (-180, 190, 1), (-206, 134, 1),
                                      (-240, 90, 1))):
        sprig(f"zom_sprig{k}", pts, nearest_s(pts, x, y), side, 17 - k, 270 + k)
    blackthorn("zom_end", pts, L0 - 24, L0 - 9, bough_r, 2, 243)
    blackthorn("zom_neck", pts, L0 - 150, L0 - 92, bough_r, 4, 244)
    s = nearest_s(pts, -60, 672)
    lashed = []
    for k in range(40):
        q, t = at_s(pts, s + k * 0.45)
        n = norm(cross(t, (0, 1, 0)))
        b = cross(t, n)
        a = 2 * math.pi * k / 20
        r = bough_r(s) + 2.4
        lashed.append(add(q, add(mul(n, math.cos(a) * r), mul(b, math.sin(a) * r))))
    links("zom_wound", lashed, "band_metal")
    hung = max(lashed[20:], key=lambda q: -q[2])
    links("zom_drag", [hung, M(-66, 700, -76), M(-28, 709, -84), M(30, 712, -88), M(70, 710, -88)],
          "band_metal")


# what tells his twigs apart, between the two buds, each as he carries it at the first level
def zombie_thing(name, q, r):
    peg = add(q, (0, -r - 0.6, -r * 0.4))

    def cord(long, mat="rope", thick=0.6):
        foot = add(peg, (0, -0.4, -long))
        rod(f"zom_{name}_cord", peg, foot, thick, mat)
        return foot

    if name == "sword":
        # driven through the wood
        way = norm((-0.78, 0, -0.62))
        tip, grip = add(peg, mul(way, 19)), add(peg, mul(way, -11))
        side = norm(cross(way, (0, 1, 0)))
        slab("zom_sword_blade", add(peg, (0, 0.6, 0)),
             [(-11, -1.9), (15, -1.7), (20, 0), (15, 1.7), (-11, 1.9)], 1.6, "paint_snow",
             math.degrees(math.atan2(way[2], way[0])))
        rod("zom_sword_guard", add(grip, mul(side, -4.6)), add(grip, mul(side, 4.6)), 1.3, "brass")
        rod("zom_sword_grip", grip, add(grip, mul(way, -7)), 1.2, "bottle")
        blob("zom_sword_knob", add(grip, mul(way, -8)), 1.7, "brass", squash=(1, 1, 1))
    elif name == "door":
        c = add(peg, (0, -3, -15))
        for k, (x, top, foot) in enumerate(((-6.4, 14, -12), (0, 16, -15), (6.4, 13, -10))):
            slab(f"zom_door_plank{k}", add(c, (0, 0.3 * k, 0)),
                 [(x - 3, foot), (x - 0.6, foot + 2.4), (x + 3, foot + 1), (x + 3, top),
                  (x - 3, top - 1.2 * k)], 2.6, "wood_end" if k != 1 else "rust", 6)
        for k, z in enumerate((8, -6)):
            slab(f"zom_door_iron{k}", add(c, (0, -2.2, 0)),
                 [(-9, z - 1.1), (6 - 4 * k, z - 1.1), (6 - 4 * k, z + 1.1), (-9, z + 1.1)], 1.2,
                 "iron", 6)
        blob("zom_door_ring", add(c, (6.2, -3, 0)), 1.6, "brass", squash=(1, 0.6, 1))
        blob("zom_door_moss", add(c, (-6, -2, -12)), 3.6, "moss", squash=(1.3, 0.5, 0.8))
    elif name == "shovel":
        top = cord(5)
        foot = add(top, (3.5, 0, -17))
        rod("zom_shovel_bar", add(top, (-3.2, 0, -0.6)), add(top, (3.2, 0, 0.6)), 1.1, "bottle")
        rod("zom_shovel_shaft", top, foot, 1.1, "bottle")
        slab("zom_shovel_blade", add(foot, (1.4, -0.6, -6)),
             [(-4.2, 6), (-4.6, -1), (-2, -6.5), (0.5, -8), (3, -5.5), (4.6, 0), (4.2, 6)], 1.8,
             "iron", 12)
    elif name == "telly":
        c = add(peg, (0, -3, -17))
        tube("zom_telly_cable", [peg, add(peg, (4, -1, -4)), add(peg, (1.5, -2, -9))], 0.8, 0.8,
             "vampire_ink", bark=0, segs=6)
        box("zom_telly_case", c, (9.5, 6, 8), "sorter_wood")
        box("zom_telly_glass", add(c, (-1.6, -6, 0.4)), (5.6, 1.0, 5.2), "glass")
        blob("zom_telly_face", add(c, (-1.8, -7.2, 0.8)), 2.4, "paint_snow", squash=(1, 0.4, 1.2))
        for k, z in enumerate((3, -1)):
            blob(f"zom_telly_knob{k}", add(c, (6.6, -6.4, z)), 1.1, "brass", squash=(1, 0.6, 1))
        for side in (-1, 1):
            rod(f"zom_telly_wire{side}", add(c, (2, 0, 7)), add(c, (2 + side * 7, 0, 14)), 0.7,
                "vampire_ink")
        for k, x in enumerate((-6, 5)):
            rod(f"zom_telly_foot{k}", add(c, (x, -2, -7.6)), add(c, (x * 1.2, -2, -11)), 0.9,
                "iron")
    elif name == "arm":
        # it holds on: the fist closed round the twig, the forearm hangs
        wrist = add(q, (1.5, -r - 1.2, -r - 4.5))
        elbow = add(wrist, (3.5, 0, -15))
        tube("zom_arm_fore", [wrist, lerp(wrist, elbow, 0.5), elbow], 2.4, 3.2, "claw", bark=0,
             segs=10)
        rod("zom_arm_bone", elbow, add(elbow, (0.8, 0, -4.5)), 1.4, "ivory")
        blob("zom_arm_palm", add(wrist, (0, 0, 2.2)), 3.6, "claw", squash=(1.2, 0.8, 1))
        for k in range(4):
            x = -4.6 + 2.9 * k
            tube(f"zom_arm_finger{k}",
                 [add(q, (x, -r - 1.0, -r - 1)), add(q, (x - 0.4, -r - 1.8, r * 0.5)),
                  add(q, (x - 0.4, -r * 0.4, r + 1.8))], 1.4, 1.0, "claw", bark=0, segs=8)
    elif name == "irons":
        foot = add(peg, (1, -1, -17))
        links("zom_irons_link", [peg, lerp(peg, foot, 0.5), sub(foot, (0, 0, 2.5))], "cable")
        slab("zom_irons_block", add(foot, (0, 0, -5.5)),
             [(-5.8, -5), (5.8, -5), (4.4, 5), (-4.4, 5)], 7, "plate", 6)
        rod("zom_irons_rim", add(foot, (-5.6, -3.8, -9.4)), add(foot, (6.2, -3.8, -8.2)), 0.8,
            "iron")
    elif name == "gallows":
        top = add(peg, (0, -0.4, -9))
        rod("zom_gallows_rope", peg, top, 0.95, "rope")
        for k in range(3):
            blob(f"zom_gallows_turn{k}", add(top, (0, 0, -1.7 * k)), 1.9, "rope",
                 squash=(1, 1, 0.55))
        loop = [add(top, (5.4 * math.sin(a), 0, -11.5 + 6.6 * math.cos(a)))
                for a in (2 * math.pi * k / 20 for k in range(21))]
        tube("zom_gallows_noose", loop, 0.95, 0.95, "rope", bark=0, segs=8, step=1.0)
    elif name == "candelabra":
        base = add(q, (0, -r * 0.6, r - 0.6))
        rod("zom_candelabra_post", base, add(base, (0, 0, 13)), 1.4, "bottle")
        for side in (-1, 1):
            tube(f"zom_candelabra_arm{side}",
                 [add(base, (0, 0, 4)), add(base, (side * 5, 0, 4.5)), add(base, (side * 7, 0, 10))],
                 1.2, 1.1, "bottle", bark=0, segs=8)
        for k, (x, z, high) in enumerate(((-7, 10, 7), (0, 13, 8), (7, 10, 5))):
            foot, tip = add(base, (x, 0, z)), add(base, (x, 0, z + high))
            blob(f"zom_candelabra_pan{k}", foot, 2.3, "bottle", squash=(1, 1, 0.45))
            rod(f"zom_candelabra_wax{k}", foot, tip, 1.5, "ivory")
            cone(f"zom_candelabra_flame{k}", tip, add(tip, (0.6, 0, 6)), 1.6, "ember")
    elif name == "plough":
        top = cord(6)
        tube("zom_plough_beam", [add(top, (-13, 0, 5)), add(top, (-4, 0, 1.5)), top,
                                 add(top, (6, 0, -5)), add(top, (8, 0, -12))], 1.5, 1.5, "bottle",
             bark=0, segs=8)
        slab("zom_plough_share", add(top, (4, -1, -13)),
             [(5.5, 6), (6, -2), (-11, -6.5), (-4, 0), (0, 4.5)], 2.6, "metal")
        tube("zom_plough_grip", [add(top, (6, 0, -5)), add(top, (12, 0, 1)), add(top, (15, 0, 7))],
             1.2, 1.0, "bottle", bark=0, segs=8)
    elif name == "casket":
        for side in (-1, 1):
            links(f"zom_casket_link{side}", [peg, add(peg, (side * 1.6, -0.6, -5.5)),
                                             add(peg, (side * 3.4, -0.8, -11))], "band_metal",
                  5.0, 0.7)
        c = add(peg, (0, -1, -25))
        outline = [(-7, 6), (-4.4, -14), (4.4, -14), (7, 6), (4, 14), (-4, 14)]
        slab("zom_casket_box", c, outline, 7, "sorter_wood", 5)
        slab("zom_casket_lid", add(c, (-1.8, -4.6, 0.6)), [(x * 0.94, z * 0.95) for x, z in outline],
             2, "wood_end", 9)
        for k, (x, z) in enumerate(((-4.4, 6), (3.2, 7), (-3.6, -10), (1.8, -10))):
            blob(f"zom_casket_nail{k}", add(c, (x - 1.8, -6, z)), 0.8, "metal", squash=(1, 1, 1))


def build():
    trunk_and_roots()
    blade()
    starts = body_signal_hands()
    cyborg()
    wolf()
    vampire()
    crown(starts)
    pirate()
    zombie()
    emit_foliage()


build()
SHOTS = [("tree", "rest", "down", [0], [])]
WELD = {part[0]: "tree" for part in PARTS if part[6] in BARK}

SCALE = float(os.environ.get("TREE_SCALE", "1"))
if SCALE != 1:
    def scaled(fn, k):
        def build_scaled(bm):
            fn(bm)
            for v in bm.verts:
                v.co = v.co * k
        return build_scaled

    PARTS = [(n, b, scaled(sh, SCALE) if callable(sh) else sh,
              size if callable(sh) else tuple(x * SCALE for x in size),
              tuple(x * SCALE for x in at), rot, mat,
              None if shade is None else tuple(x * SCALE for x in shade))
             for n, b, sh, size, at, rot, mat, shade in PARTS]
    CELL = (round(CELL[0] * SCALE), round(CELL[1] * SCALE))
    GROUND = (GROUND[0] * SCALE, GROUND[1] * SCALE)
    NODES = [(i, br, round(x * SCALE), round(y * SCALE)) for i, br, x, y in NODES]
    LEADS = {k: [(round(x * SCALE), round(y * SCALE)) for x, y in v] for k, v in LEADS.items()}


def dump(path):
    with open(path, "w") as f:
        for nid, branch, x, y in NODES:
            lead = " ".join(f"{a},{b}" for a, b in LEADS[nid])
            f.write(f"{nid} {branch} {x} {y} {lead}\n")


if __name__ == "__main__" and "bpy" not in sys.modules:
    dump(sys.argv[1])
