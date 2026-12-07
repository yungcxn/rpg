# the leopard form (take a, swagger: the body every accepted leopard frame since round 7 came
# from; rounds 12-18 styled its rasters and drew the heads). Copied from round 7's scratch
# leo7.py with round 4's surface helpers inlined. The roll (2026-12-07): two bounds on all
# fours, posed here so the front and back views get real foreshortening.
import math
import os


def on_surface(c, r, az, el, lift=0.15):
    # a point on an ellipsoid (centre c, radii r) at azimuth az (deg, 0 = front -y, 90 = +x)
    # and elevation el, and the euler that turns local z onto its normal
    a, e = math.radians(az), math.radians(el)
    d = (math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))
    p = [c[i] + r[i] * d[i] for i in range(3)]
    n = [d[i] / r[i] for i in range(3)]
    ln = math.sqrt(sum(v * v for v in n))
    n = [v / ln for v in n]
    p = [p[i] + n[i] * lift for i in range(3)]
    rx = math.degrees(math.asin(max(-1, min(1, -n[1]))))
    ry = math.degrees(math.atan2(n[0], n[2]))
    return tuple(p), (rx, ry, 0)


def draped(c, r, az, el, inner=0.8, outer=1.6, lift=0.04, seg=16):
    # a flat band round a point of an ellipsoid, every vertex laid back onto the surface
    # (lift above it): it never stands off the body, so the renderer draws no contour round it
    p0, _ = on_surface(c, r, az, el, 0.0)
    a_, e_ = math.radians(az), math.radians(el)
    n = [math.sin(a_) * math.cos(e_) / r[0], -math.cos(a_) * math.cos(e_) / r[1], math.sin(e_) / r[2]]
    ln = math.sqrt(sum(v * v for v in n)); n = [v / ln for v in n]
    up = (0, 0, 1) if abs(n[2]) < 0.9 else (1, 0, 0)
    t1 = [up[1] * n[2] - up[2] * n[1], up[2] * n[0] - up[0] * n[2], up[0] * n[1] - up[1] * n[0]]
    l1 = math.sqrt(sum(v * v for v in t1)); t1 = [v / l1 for v in t1]
    t2 = [n[1] * t1[2] - n[2] * t1[1], n[2] * t1[0] - n[0] * t1[2], n[0] * t1[1] - n[1] * t1[0]]

    def lay(q):
        d = [(q[i] - c[i]) / r[i] for i in range(3)]
        dl = math.sqrt(sum(v * v for v in d))
        s_ = [c[i] + r[i] * d[i] / dl for i in range(3)]
        m = [d[i] / dl / r[i] for i in range(3)]
        ml = math.sqrt(sum(v * v for v in m))
        return [s_[i] + m[i] / ml * lift - p0[i] for i in range(3)]

    def fill(bm):
        rows = []
        for k in range(seg):
            ang = 2 * math.pi * k / seg
            row = []
            for rad in (inner, outer):
                q = [p0[i] + rad * (math.cos(ang) * t1[i] + math.sin(ang) * t2[i]) for i in range(3)]
                row.append(bm.verts.new(lay(q)))
            rows.append(row)
        for k in range(seg):
            i0, i1 = rows[k], rows[(k + 1) % seg]
            f = bm.faces.new((i0[0], i1[0], i1[1], i0[1]))
            f.smooth = False
    return p0, fill


TAKE = "a"
CELL = (64, 56)
GROUND = (32.0, 55.0)
TILT = 0.25

COAT, BELLY = "brass", "pet_snow"
RING = "tripod_shoe"
LOW = "iron"
CHIN = "fang"
NOSE, CLAW, DOT = "pupil", "claw", "pupil"
EYE_W, PUPIL = "eye_white", "pupil"
TEETH = "fang"
WHISK = "tripod_string"

D = dict(HIP=15.5, TORSO=10.5, SH=5.6, CH=(5.4, 3.7, 4.2), WA=(3.2, 2.5, 3.0),
         UA=(2.0, 1.9, 2.7), FA=(1.95, 1.8, 2.6), HAND=1.15, TH=(2.4, 2.4, 3.4),
         SN=(1.45, 1.45, 3.0), FOOT=1.0, HS=1.22, NECKL=2.9, NECKR=1.1, EAR=1.25, ARM=1.0,
         LEGX=2.3, EYES=1.15, EYE="big", PUP=0.55, GRIN=0.9, TAILN=5, TL=3.7, TAILR=1.0, BELLYPOT=0.0,
         RUFF=0.0, WHISKERS=0.0, ROS=1.0, SHORTS=0, TRAPS=0.95, JOWL=1.2,
         MZMAT="brass", MZWELD=1, MZF=1.05, HFWD=0.8, HDEEP=3.3, HTALL=2.0, EARY=0.9,
         EYEAZ=30, MUZ=1.3)
T = dict(D)
T.update({
    "a": dict(SEED=7, TAILF0=0, SH=5.7, CH=(5.5, 3.8, 4.3), WA=(2.9, 2.3, 2.9), SKEW=0.35, TRAPS=1.05),
}.get(TAKE, {}))
if os.environ.get("LEO_G"):
    import ast
    T.update(ast.literal_eval(os.environ["LEO_G"]))
G = T
HIP, SH, HS = G["HIP"], G["SH"], G["HS"]
TOP = HIP + G["TORSO"]
NK = G["NECKL"]
HZ = TOP + NK + 0.9 * HS + (HS - 1) * 0.9

BONES = [
    ("size", None, (0, 0, 0), (0, 0, 1)),
    ("root", "size", (0, 0, 0), (0, 0, 1)),
    ("pivot", "root", (0, 0, HIP - 0.5), (0, 0, HIP + 0.5)),
    ("hips", "pivot", (0, 0.2, HIP), (0, 0.2, HIP + 1.5)),
    ("spine", "hips", (0, 0.2, HIP + 1.5), (0, -0.2, TOP)),
    ("neck", "spine", (0, -0.2, TOP), (0, -0.6, TOP + NK)),
    ("head", "neck", (0, -0.6, TOP + NK), (0, -0.8, TOP + NK + 3.8 * HS)),
]
TL, TN = G["TL"], G["TAILN"]
tail_pts = [(0, 2.0 + (G["WA"][1] - 2.7), HIP - 0.2)]
for i in range(TN):
    p = tail_pts[-1]
    tail_pts.append((0, p[1] + TL, p[2] - 0.15 * TL))
for i in range(TN):
    BONES.append((f"tail{i}", "hips" if i == 0 else f"tail{i - 1}", tail_pts[i], tail_pts[i + 1]))
AR = G["ARM"]
UA_Z = TOP - 1.4
FA_Z = UA_Z - 5.0 * AR
HA_Z = FA_Z - 5.0 * AR
LX = G["LEGX"]
KNEE = HIP * 0.55
for side, sx in (("L", 1), ("R", -1)):
    BONES += [
        (f"upperarm.{side}", "spine", (SH * sx, 0, UA_Z), (SH * 1.04 * sx, 0, FA_Z)),
        (f"forearm.{side}", f"upperarm.{side}", (SH * 1.04 * sx, 0, FA_Z),
         (SH * 1.06 * sx, -0.3, HA_Z)),
        (f"hand.{side}", f"forearm.{side}", (SH * 1.06 * sx, -0.3, HA_Z),
         (SH * 1.06 * sx, -0.6, HA_Z - 1.8)),
        (f"thigh.{side}", "hips", (LX * sx, 0.2, HIP - 0.6), (LX * 1.05 * sx, -0.8, KNEE)),
        (f"shin.{side}", f"thigh.{side}", (LX * 1.05 * sx, -0.8, KNEE), (LX * 1.05 * sx, 0.6, 2.4)),
        (f"foot.{side}", f"shin.{side}", (LX * 1.05 * sx, 0.6, 2.4), (LX * 1.05 * sx, -1.8, 0.6)),
    ]

PARTS = []
WELD = {}


MASS = {}


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None, weld=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))
    if shape == "sphere" and tuple(rot) == (0, 0, 0) and mat in (COAT, BELLY, LOW):
        MASS[name] = (at, size)
    if weld:
        WELD[name] = weld


def mirror(p):
    return (-p[0], p[1], p[2])


def pair(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None, weld=None):
    sided = any(b[0] == f"{bone}.L" for b in BONES)
    left, right = (f"{bone}.L", f"{bone}.R") if sided else (bone, bone)
    flipped = None if shade is None else mirror(shade)
    part(f"{name}.L", left, shape, size, at, mat, rot, shade, weld)
    part(f"{name}.R", right, shape, size, mirror(at), mat, (rot[0], -rot[1], -rot[2]), flipped,
         weld)


def rosette(name, bone, c, r, az, el, size=1.0):
    size *= G["ROS"]
    p0, fill = draped(c, r, az, el, 0.95 * size, 2.0 * size)
    part(name, bone, fill, None, p0, RING, (0, 0, 0))


def spot(name, bone, c, r, az, el, size=0.5):
    at, rot = on_surface(c, r, az, el, 0.05)
    s = size * min(1.25, G["ROS"])
    part(name, bone, "sphere", (s, s, 0.25), at, DOT, rot)


BODY = (0, 0.5, HIP + 5.5)

# torso
cz = HIP + G["TORSO"] * 0.62
CH_C, CH_R = (0, -0.2, cz), G["CH"]
part("chest", "spine", "sphere", CH_R, CH_C, COAT, shade=BODY, weld=1)
tr = G["TRAPS"]
part("traps", "spine", "sphere", (4.3 * tr * SH / 5.2, 2.4, 1.6 * tr), (0, 0.5, TOP - 0.6), COAT,
     shade=BODY, weld=1)
WA_C, WA_R = (0, 0.4, HIP + 2.8 * G["TORSO"] / 10.5), G["WA"]
part("waist", "hips", "sphere", WA_R, WA_C, COAT, shade=BODY, weld=1)
blz_z = cz - 0.1
part("blaze", "spine", "sphere", (1.8 * CH_R[0] / 4.95, 0.7, 1.4 * CH_R[2] / 4.0),
     (0, CH_C[1] - CH_R[1] + 0.3, blz_z + 0.6), BELLY, shade=BODY, weld=1)
if G.get("PECS"):
    for side, sx in (("L", 1), ("R", -1)):
        part(f"pec.{side}", "spine", "sphere", (2.9, 1.9, 2.3), (2.3 * sx, CH_C[1] - CH_R[1] + 1.1,
             cz + 1.0), COAT, shade=BODY, weld=1)
if G["BELLYPOT"]:
    BP_C, BP_R = (0, -2.8, HIP + 3.4), (6.8, 5.6, 5.0)
    part("pot", "hips", "sphere", BP_R, BP_C, COAT, shade=BODY, weld=1)
    POTPALE = True
pair("delt", "upperarm", "sphere", (G["UA"][0] * 1.25, G["UA"][1] * 1.25, 2.2),
     (SH, 0.1, TOP - 1.7), COAT, shade=BODY, weld=1)
nr = G["NECKR"]
part("nape", "neck", "sphere", (2.4 * nr, 1.8 * nr, NK * 0.9), (0, 0.8, TOP + NK * 0.6), COAT,
     shade=BODY, weld=1)
part("neck", "neck", "sphere", (2.5 * nr, 2.3 * nr, NK * 0.92), (0, -0.3, TOP + NK * 0.45),
     COAT, shade=BODY, weld=1)
part("throat", "neck", "sphere", (1.35 * nr, 0.9, NK * 0.75), (0, -0.3 - 2.3 * nr + 0.5,
     TOP + NK * 0.3), COAT, shade=BODY, weld=1)

# head: a round comic head (one ball, wide jowls, a pale jutting muzzle); the face is flush
# decals laid on the surfaces (no contour lines inside the head): white eyes (fang, detail)
# with ink pupils (pupil beats fang where they overlap), an ink nose, a grin (white teeth
# over an ink crescent, disjoint), ink spots on the crown and cheeks
def h(x, y, z):
    return (x * HS, y * HS - G.get("HFWD", 0.0), HZ + z * HS)


def hr(*r):
    return tuple(v * HS for v in r)


def frame_at(c, r, az, el):
    a_, e_ = math.radians(az), math.radians(el)
    d = (math.sin(a_) * math.cos(e_), -math.cos(a_) * math.cos(e_), math.sin(e_))
    p0 = [c[i] + r[i] * d[i] for i in range(3)]
    n = [d[i] / r[i] for i in range(3)]
    ln = math.sqrt(sum(v * v for v in n)); n = [v / ln for v in n]
    up = (0, 0, 1) if abs(n[2]) < 0.9 else (1, 0, 0)
    t1 = [up[1] * n[2] - up[2] * n[1], up[2] * n[0] - up[0] * n[2], up[0] * n[1] - up[1] * n[0]]
    l1 = math.sqrt(sum(v * v for v in t1)); t1 = [v / l1 for v in t1]
    t2 = [n[1] * t1[2] - n[2] * t1[1], n[2] * t1[0] - n[0] * t1[2], n[0] * t1[1] - n[1] * t1[0]]
    return p0, t1, t2


def decal(name, bone, c, r, az, el, poly, mat, lift=0.05):
    # a flat polygon (u right, v up in the surface's tangent plane at az, el) laid onto the
    # ellipsoid (c, r) at lift above it, filled as a fan
    p0, t1, t2 = frame_at(c, r, az, el)

    def lay(u, v):
        q = [p0[i] + u * t1[i] + v * t2[i] for i in range(3)]
        d = [(q[i] - c[i]) / r[i] for i in range(3)]
        dl = math.sqrt(sum(x * x for x in d))
        s_ = [c[i] + r[i] * d[i] / dl for i in range(3)]
        m = [d[i] / dl / r[i] for i in range(3)]
        ml = math.sqrt(sum(x * x for x in m))
        return [s_[i] + m[i] / ml * lift - p0[i] for i in range(3)]

    cu = sum(p[0] for p in poly) / len(poly); cv = sum(p[1] for p in poly) / len(poly)

    def fill(bm):
        mid = bm.verts.new(lay(cu, cv))
        vs = [bm.verts.new(lay(u, v)) for u, v in poly]
        for k in range(len(vs)):
            f = bm.faces.new((mid, vs[k], vs[(k + 1) % len(vs)]))
            f.smooth = False
    part(name, bone, fill, None, tuple(p0), mat, (0, 0, 0))


def ellipse(a, b, du=0.0, dv=0.0, n=14, cut=None):
    pts = [(du + a * math.cos(2 * math.pi * k / n), dv + b * math.sin(2 * math.pi * k / n))
           for k in range(n)]
    if cut is not None:
        pts = [(u, min(v, dv + cut)) for u, v in pts]
    return pts


HC, HR = h(0, -0.4, 0), hr(3.25, G.get("HDEEP", 2.9), G.get("HTALL", 2.3))
HEAD = HC
part("skull", "head", "sphere", HR, HC, COAT, shade=HEAD, weld=1)
JW_R = hr(2.0 * G.get("JOWL", 1.12), 1.9, 1.6 * G.get("JOWL", 1.12))
for side, sx in (("L", 1), ("R", -1)):
    part(f"jowl.{side}", "head", "sphere", JW_R, h(1.55 * sx, -1.1, -1.05), COAT, shade=HEAD,
         weld=1)
    for i, (ang, z) in enumerate([(105, -0.9), (130, -1.6)]):
        part(f"tuft{i}.{side}", "head", "cone", hr(0.75, 0.7, 0.9 * G.get("TUFT", 1.0)), h((3.35 + 0.4 * (G.get("TUFT", 1.0) - 1)) * sx, -1.0, z), COAT,
             (0, ang * sx, 0), HEAD, weld=1)
mz = G["MUZ"]
HX, HZR = HR[0], HR[2]
# the muzzle: a pale ball on the lower face, not welded (its own contour sets it off)
MZ_R = (0.40 * HX * mz, 0.34 * HX * mz, 0.27 * HZR * mz)
MZ_C = (0, HC[1] - HR[1] * 0.93 + MZ_R[1] * 0.35 - 0.55 * HS - 0.4 * (mz - 1) * HS - G.get("MZF", 0) * HS,
        HZ - 0.50 * HZR)
part("muzzle", "head", "sphere", MZ_R, MZ_C, G.get("MZMAT", CHIN), shade=HEAD,
     weld=G.get("MZWELD"))
part("chin", "head", "sphere", (0.26 * HX, 0.26 * HX, 0.16 * HZR),
     (0, MZ_C[1] + 0.25 * MZ_R[1], HZ - 0.72 * HZR), CHIN, shade=HEAD, weld=1)
# face decals: anchored on the skull or the muzzle front (az 0, el 0), u = x, v = z offsets
FAC = (HC, HR)
MZF = (MZ_C, MZ_R)
nw = 0.42 * HX
decal("nose", "head", *MZF, 0, 0, [(-nw, 0.62 * MZ_R[2]), (nw, 0.62 * MZ_R[2]),
                                  (0, 0.05 * MZ_R[2])], NOSE, 0.07)
g = G["GRIN"]
if g:
    w = 0.52 * HX * g
    up = 0.30 * HZR * G.get("CURL", 1.0)
    sk = G.get("SKEW", 0.0) * HZR * 0.25
    th = 0.22 * HZR * g
    v0 = -0.18 * MZ_R[2]

    def top(u):
        x = u / w
        return v0 + up * x * x + sk * x

    us = [-w + 2 * w * k / 12 for k in range(13)]
    lips = [(u, top(u) + 0.05) for u in us] + \
           [(u, top(u) - th * (1 - (u / w) ** 2) - 0.1) for u in reversed(us)]
    teeth = [(u * 0.82, top(u * 0.82) - 0.02) for u in us] + \
            [(u * 0.82, top(u * 0.82) - 0.6 * th * (1 - (u / w) ** 2) - 0.05) for u in reversed(us)]
    decal("mouth", "head", *FAC, 0, 0, [(u, v + MZ_C[2] - HZ) for u, v in lips], PUPIL, 0.12)
    decal("teeth", "head", *FAC, 0, 0, [(u, v + MZ_C[2] - HZ) for u, v in teeth], EYE_W, 0.14)
e = G["EYES"]
EK = G.get("EYE", "dot")
look = G.get("LOOK", 0.0) * HX * 0.15
for side, sx in (("L", 1), ("R", -1)):
    eu, ev = 0.5 * HX * sx, 0.40 * HZR
    if EK == "big":
        a, b = 0.27 * HX * e, 0.36 * HZR * e
        ea = G.get("EYEAZ", 0)
        if ea:
            eu, ev = 0.0, 0.0
        decal(f"eye.{side}", "head", *FAC, ea * sx, ea and 12, ellipse(a, b, eu, ev), TEETH, 0.06)
        pa = G.get("PUP", 0.5)
        decal(f"pupil.{side}", "head", *FAC, ea * sx, ea and 12,
              ellipse(pa * a, (pa + 0.12) * b, eu - 0.2 * a * sx + look * a, ev - 0.12 * b), PUPIL,
              0.07)
    elif EK == "arc":
        a, b = 0.26 * HX * e, 0.22 * HZR * e
        pts = [(eu + a * math.cos(math.pi * k / 8), ev + b * math.sin(math.pi * k / 8)) for k in range(9)]
        pts += [(eu + 0.55 * a * math.cos(math.pi * k / 8), ev - 0.05 + 0.4 * b * math.sin(math.pi * k / 8)) for k in range(8, -1, -1)]
        decal(f"eye.{side}", "head", *FAC, 0, 0, pts, PUPIL, 0.06)
    elif EK == "half":
        a, b = 0.26 * HX * e, 0.22 * HZR * e
        decal(f"rim.{side}", "head", *FAC, 0, 0, ellipse(a + 0.3, b + 0.3, eu, ev), "lamp_off",
              0.05)
        decal(f"eye.{side}", "head", *FAC, 0, 0, ellipse(a, b, eu, ev, cut=0.0), TEETH, 0.06)
        decal(f"lid.{side}", "head", *FAC, 0, 0,
              [(eu - a - 0.35, ev - 0.05 + 0.15 * sx), (eu + a + 0.35, ev - 0.05 - 0.15 * sx),
               (eu + a + 0.35, ev + b + 0.4), (eu - a - 0.35, ev + b + 0.4)], PUPIL, 0.07)
        decal(f"pupil.{side}", "head", *FAC, 0, 0,
              ellipse(0.42 * a, 0.6 * b, eu + look, ev - 0.45 * b), PUPIL, 0.08)
    else:
        a, b = 0.24 * HX * e, 0.34 * HZR * e
        decal(f"eye.{side}", "head", *FAC, 0, 0, ellipse(a, b, eu, ev), PUPIL, 0.06)
        if HS >= 1.8: decal(f"glint.{side}", "head", *FAC, 0, 0,
              ellipse(0.3 * a, 0.24 * b, eu - 0.35 * a * sx, ev + 0.5 * b), EYE_W, 0.08)
es = G["EAR"]
for side, sx in (("L", 1), ("R", -1)):
    p = h(2.35 * sx, G.get("EARY", 0.35), 2.3)
    part(f"ear.{side}", "head", "sphere", (1.0 * es * HS, 0.55 * es * HS, 1.0 * es * HS), p, COAT,
         (0, 32 * sx, 0), HEAD, weld=1)
    part(f"ear_back.{side}", "head", "sphere", (0.6 * es * HS, 0.15, 0.6 * es * HS),
         (p[0], p[1] + 0.42 * es * HS, p[2] + 0.1 * HS), RING)
for i, (az, el) in enumerate([(135, 20), (110, 45), (95, 15), (-135, 20), (-110, 45)]):
    at, rot = on_surface(HC, HR, az, el, 0.05)
    part(f"hspot{i}", "head", "sphere", (0.42 * HS, 0.42 * HS, 0.2), at, DOT, rot)
if G.get("BROWSPOTS"):
    for i, (u, v) in enumerate([(0, 0.62), (-0.32, 0.55), (0.32, 0.55), (-0.16, 0.78), (0.16, 0.78),
                                (-0.5, 0.72), (0.5, 0.72)]):
        decal(f"brow{i}", "head", HC, HR, 0, 0, ellipse(0.4 * HS * 0.6, 0.4 * HS * 0.6, u * HX, v * HZR, n=8),
              DOT, 0.06)
for side, sx in (("L", 1), ("R", -1)):
    c = h(1.55 * sx, -1.1, -1.05)
    for i, (az, el) in enumerate([(80, -10)]):
        at, rot = on_surface(c, JW_R, az * sx, el, 0.05)
        part(f"cheek{i}.{side}", "head", "sphere", (0.28 * HS, 0.28 * HS, 0.2), at, DOT, rot)

if G["RUFF"]:
    # a big cheek ruff: coat and pale flames fanned out from the jowls, past the skull
    for side, sx in (("L", 1), ("R", -1)):
        for i, (ang, ln, z, mat) in enumerate([(100, 2.2 * G["RUFF"], -0.7, BELLY), (125, 2.6 * G["RUFF"], -1.4, BELLY),
                                               (150, 2.2 * G["RUFF"], -2.1, BELLY)]):
            part(f"ruff{i}.{side}", "head", "cone", hr(0.95, 0.75, ln / 2),
                 h((3.0 + ln * 0.3) * sx, -1.0, z - 0.1), mat, (0, ang * sx, 0), HEAD, weld=1)
if G["WHISKERS"]:
    for side, sx in (("L", 1), ("R", -1)):
        for i, (dz, tilt) in enumerate([(-0.15, -26)]):
            ln = G.get("WLEN", 3.2)
            part(f"whisk{i}.{side}", "head", "cylinder", (0.14, 0.14, ln),
                 ((MZ_R[0] * 0.8 + ln * 0.95) * sx, MZ_C[1] - 0.2 * HS, MZ_C[2] + dz * HS),
                 WHISK, (0, (90 - tilt) * sx, 0))

# arms
ua_c = (SH * 1.03, 0, (UA_Z + FA_Z) / 2 - 0.4)
pair("upperarm", "upperarm", "sphere", G["UA"], ua_c, COAT, shade=BODY, weld=1)
fa_c = (SH * 1.05, -0.15, (FA_Z + HA_Z) / 2 - 0.4)
pair("elbow", "forearm", "sphere", (G["FA"][0] * 0.9, G["FA"][1] * 0.9, G["FA"][0] * 0.9),
     (SH * 1.04, 0, FA_Z), COAT, shade=BODY, weld=1)
pair("forearm", "forearm", "sphere", G["FA"], fa_c, COAT, shade=BODY, weld=1)
hs = G["HAND"]
HA = HA_Z - 0.8 * hs
pair("hand", "hand", "sphere", (1.2 * hs, 1.1 * hs, 1.05 * hs), (SH * 1.06, -0.5, HA), COAT,
     weld=1)
for i, dx in enumerate((-0.55, 0.0, 0.55)):
    pair(f"claw{i}", "hand", "cone", (0.22, 0.22, 0.5),
         (SH * 1.06 + dx * hs, -0.5 - 0.85 * hs, HA - 0.8 * hs), CLAW, (200, 0, 0))

# legs
LEGS = (0, 0.4, HIP * 0.9)
th_c = (LX, -0.3, (HIP + KNEE) / 2 + 0.3)
pair("thigh", "thigh", "sphere", G["TH"], th_c, COAT, shade=LEGS, weld=1)
pair("knee", "shin", "sphere", (G["SN"][0] * 1.0, G["SN"][1] * 1.05, 1.5),
     (LX * 1.05, -0.8, KNEE), COAT, shade=LEGS, weld=1)
SN_C, SN_R = (LX * 1.05, 0.0, (KNEE + 2.4) / 2), G["SN"]
pair("shin", "shin", "sphere", SN_R, SN_C, COAT, shade=LEGS, weld=1)
fs = G["FOOT"]
pair("heel", "foot", "sphere", (1.05 * fs, 1.1 * fs, 1.1), (LX * 1.05, 0.5, 2.1), COAT,
     shade=LEGS, weld=1)
pair("foot", "foot", "sphere", (1.25 * fs, 2.0 * fs, 0.95 * min(fs, 1.3)),
     (LX * 1.05, -0.6 * fs, 0.95 * min(fs, 1.3)), COAT, weld=1)

# the tail: long, dark rings toward the end, a dark tip
tr0 = G["TAILR"]
for i in range(TN):
    a, b = tail_pts[i], tail_pts[i + 1]
    mid = tuple((a[k] + b[k]) / 2 for k in range(3))
    ang = math.degrees(math.atan2(b[2] - a[2], b[1] - a[1]))
    r = tr0 * (1.45 - 0.65 * i / max(1, TN - 1)) * (1.25 if i == 0 else 1.0)
    part(f"tail{i}", f"tail{i}", "sphere", (r, TL * 0.62, r), mid, COAT, (ang, 0, 0), BODY, weld=1)
    if i == TN - 1:
        tip = tuple(a[k] + (b[k] - a[k]) * 0.92 for k in range(3))
        part("tail_tip", f"tail{i}", "sphere", (r * 0.98, TL * 0.36, r * 0.98), tip, RING, (ang, 0, 0))
    elif i >= TN - 3 or (TN > 6 and i % 2 == 1 and i > 1):
        end = tuple(a[k] + (b[k] - a[k]) * 0.8 for k in range(3))
        part(f"tailring{i}", f"tail{i}", "cylinder", (r * 0.98, r * 0.98, 0.45), end, RING,
             (ang - 90, 0, 0))
    elif i >= 1:
        for j, az in enumerate((90, -90, 180)):
            c = mid
            spot(f"tsp{i}{j}", f"tail{i}", c, (r, TL * 0.62, r), az, 0, 0.42)

# rosettes: a greedy even scatter, rings (ink, the coat centre) on the big masses, solid
# spots filling between them and on the limbs, never overlapping (rest pose distances)
import random
RND = random.Random(G.get("SEED", 5))
PLACED = []


def free(p, rad, gap):
    return all(math.dist(p, q) >= rad + r2 + gap for q, r2 in PLACED)


def buried(p, own):
    for n, (c, r) in MASS.items():
        if n == own:
            continue
        if sum(((p[i] - c[i]) / (r[i] + 0.1)) ** 2 for i in range(3)) < 1.0:
            return True
    return False


def scatter(prefix, bone, c, r, kind, rad, skip=None, gap=1.0, els=(-60, 60), step=18, own=None):
    own = own or next((n for n, v in MASS.items() if v[0] == c and v[1] == r), None)
    cands = [(az + RND.uniform(-7, 7), el + RND.uniform(-7, 7))
             for az in range(-180, 180, step) for el in range(els[0], els[1] + 1, step)]
    RND.shuffle(cands)
    k = 0
    for az, el in cands:
        if skip and skip(az, el):
            continue
        p, _ = on_surface(c, r, az, el, 0.0)
        if not free(p, rad, gap) or buried(p, own):
            continue
        PLACED.append((p, rad))
        if kind == "ring":
            p0, fill = draped(c, r, az, el, rad - G.get("BAND", 0.62), rad)
            part(f"{prefix}{k}", bone, fill, None, p0, DOT, (0, 0, 0))
        else:
            at, rot = on_surface(c, r, az, el, 0.05)
            part(f"{prefix}{k}", bone, "sphere", (rad, rad, 0.25), at, DOT, rot)
        k += 1


RR = 1.4 * G["ROS"]
blaze = lambda az, el: abs(((az + 180) % 360) - 180) < 30 and -70 < el < 40
scatter("ros_ch", "spine", CH_C, CH_R, "ring", RR, blaze)
if G["BELLYPOT"]:
    scatter("ros_pot", "hips", BP_C, BP_R, "ring", RR,
            lambda az, el: abs(((az + 180) % 360) - 180) < 24 and -40 < el < 30)
scatter("ros_wa", "hips", WA_C, WA_R, "ring", RR * 0.85, blaze, els=(-20, 40))
for side, sx in (("L", 1), ("R", -1)):
    th = (th_c[0] * sx, th_c[1], th_c[2])
    scatter(f"ros_th.{side}", f"thigh.{side}", th, G["TH"], "ring",
            min(RR * 0.85, G["TH"][0] * 0.62), els=(-70, 10))
    ua = (ua_c[0] * sx, ua_c[1], ua_c[2])
    if G["UA"][0] >= 1.8:
        scatter(f"ros_ua.{side}", f"upperarm.{side}", ua, G["UA"], "ring",
                min(RR * 0.8, G["UA"][0] * 0.7))
for side, sx in (("L", 1), ("R", -1)):
    ua = (ua_c[0] * sx, ua_c[1], ua_c[2])
    scatter(f"sp_ua.{side}", f"upperarm.{side}", ua, G["UA"], "spot", 0.45, gap=G.get("SPOTGAP", 0.85))
    fa = (fa_c[0] * sx, fa_c[1], fa_c[2])
    scatter(f"sp_fa.{side}", f"forearm.{side}", fa, G["FA"], "spot", 0.45, gap=G.get("SPOTGAP", 0.85))
    sn = (SN_C[0] * sx, SN_C[1], SN_C[2])
    scatter(f"sp_sn.{side}", f"shin.{side}", sn, SN_R, "spot", 0.45, gap=G.get("SPOTGAP", 0.85))
    th = (th_c[0] * sx, th_c[1], th_c[2])
    scatter(f"sp_th.{side}", f"thigh.{side}", th, G["TH"], "spot", 0.45, gap=G.get("SPOTGAP", 0.85), els=(-70, 10))
scatter("sp_ch", "spine", CH_C, CH_R, "spot", 0.5, blaze, gap=G.get("SPOTGAP", 0.85))
for side, sx in (("L", 1), ("R", -1)):
    c, r = MASS[f"delt.{side}"]
    scatter(f"ros_dl.{side}", f"upperarm.{side}", c, r, "ring", min(RR, r[0] * 0.6), els=(-30, 70))
    scatter(f"sp_dl.{side}", f"upperarm.{side}", c, r, "spot", 0.45, gap=G.get("SPOTGAP", 0.85), els=(-30, 70))
c, r = MASS["traps"]
scatter("sp_tr", "spine", c, r, "spot", 0.45, gap=G.get("SPOTGAP", 0.85), els=(0, 80))
c, r = MASS["nape"]
if False:
  scatter("sp_na", "neck", c, r, "spot", 0.42, gap=G.get("SPOTGAP", 0.85))
scatter("sp_wa", "hips", WA_C, WA_R, "spot", 0.45, blaze, gap=G.get("SPOTGAP", 0.85), els=(-20, 40))
if False:
  scatter("sp_nk", "neck", (0, -0.3, TOP + NK * 0.45), (2.5 * nr, 2.3 * nr, NK * 0.92), "spot",
        0.42, lambda az, el: abs(((az + 180) % 360) - 180) < 40, gap=0.8)

if G["BELLYPOT"]:
    decal("potpale", "hips", BP_C, BP_R, 0, 5, ellipse(3.0, 3.3, n=16), BELLY, 0.06)
# whisker dots: the big cat's dotted muzzle
for side, sx in (("L", 1), ("R", -1)):
    for i, (u, v) in enumerate([(0.42, 0.05), (0.62, -0.25)]):
        decal(f"wdot{i}.{side}", "head", MZ_C, MZ_R, 0, 0,
              ellipse(0.32 * HS * 0.7, 0.3 * HS * 0.7, u * MZ_R[0] * sx, v * MZ_R[2], n=8), DOT, 0.08)
# torn navy shorts, short (above mid thigh)
if G["SHORTS"]:
    part("belt", "hips", "sphere", (WA_R[0] * 1.04, WA_R[1] * 1.04, 1.0), (0, 0.3, HIP + 0.6), LOW,
         shade=BODY, weld=2)
    pair("trouser", "thigh", "sphere", (G["TH"][0] * 0.98, G["TH"][1] * 1.02, 1.4),
         (LX, -0.3, HIP - 0.9), LOW, shade=BODY, weld=2)
    hem = HIP - 2.1
    for i, (dx, dy, ln) in enumerate([(-1.0, -1.5, 1.0), (0.6, -1.8, 1.3), (1.4, 0.0, 0.9),
                                      (-0.4, 1.6, 1.1)]):
        pair(f"tatter{i}", "thigh", "cone", (0.6, 0.5, ln / 2),
             (LX + dx * G["TH"][0] / 2.5, -0.3 + dy * 0.8, hem - ln / 2 + 0.3), LOW, (180, 0, 0),
             weld=2)

MARKS = {"head": "head"}

REST = {b: (0, 0, 0) for b, *_ in BONES}
REST["root"] = ("loc", 0, 0, 0)
K = float(os.environ.get("LEO_K") or 0.88)
REST["size"] = ("scale", K)


def pose(_base=None, **bones):
    p = dict(REST)
    for src in (_base or {}), bones:
        for k, v in src.items():
            p[k.replace("_L", ".L").replace("_R", ".R")] = v
    return p


def add(a, b):
    out = dict(a)
    for k, v in b.items():
        if k in out and out[k][0] != "loc" and v[0] != "loc":
            out[k] = tuple(out[k][i] + v[i] for i in range(3))
        else:
            out[k] = v
    return out


# no shorts: a pale belly runs from the chest blaze down the waist to the groin

# tails per take: (rx, rz) per segment for the side view (rx > 0 lifts); front and back views
# swing the root sideways (rz) so the tail shows beside the body
TAILS = {
    "a": [(-30, 0), (-4, 0), (28, 0), (36, 0), (30, 0)],
}[TAKE]


def tail(f, ph=0.0):
    out = {}
    side = (1 if f == "down" else -1) * G.get("TSIDE", 1)
    for i, (rx, rz) in enumerate(TAILS):
        wig = G.get("WIG", 8) * ph * (i / max(1, TN - 1))
        if f == "right":
            out[f"tail{i}"] = (rx + wig, 0, 0)
        elif i == 0:
            up = max(-20, min(rx, 60)) * 0.6
            fr = G.get("TAILF0")
            out[f"tail{i}"] = (up - 10 if f == "up" or (fr is None and not G.get("FRONTSWING"))
                               else (fr if fr is not None else rx), 0,
                               side * (G.get("UPSWING", 60) if f == "up"
                                       else G.get("FRONTSWING", 60)))
        else:
            k = G.get("UPCURL", 0.5) if f == "up" else 0.5
            out[f"tail{i}"] = (rx * k + wig, 0, side * (8 if i < 3 else 0))
    return out


# stances (rx on an up bone leans it forward, on a down bone swings it back; rz on an arm
# or a leg: negative on .L, positive on .R moves it out; the root's loc z drops the body)
STANCES = {
    # chin up, chest out, weight back, legs apart, arms loose and a little out
    "a": dict(root=("loc", 0, 0, -0.2), pivot=(-4, 0, 0), spine=(-5, 0, 0), neck=(5, 0, 0),
              head=(-8, 0, 8), upperarm_L=(2, 0, -12), forearm_L=(-14, 0, 0),
              upperarm_R=(4, 0, 12), forearm_R=(-14, 0, 0), thigh_L=(-2, 0, -5),
              shin_L=(2, 0, 0), thigh_R=(-10, 0, 12), shin_R=(16, 0, 0)),
}
STANCE = dict(STANCES[TAKE])
# a probe: LEO_POSE={"upperarm_L": (rx, ry, rz)} merged into the stance
if os.environ.get("LEO_POSE"):
    import ast
    STANCE.update(ast.literal_eval(os.environ["LEO_POSE"]))


def breathe(f, k):
    c = (0, 1, 2, 1)[k]
    s = (0, 1, 0, -1)[k]
    b = (0, 1, 0, 1)[k]
    x = {
        # a slow chest rise and a chin lift
        "a": dict(spine=(-1.5 * c, 0, 0), head=(-2 * c, 0, 0), root=("loc", 0, 0, -0.2 + 0.2 * c)),
    }[TAKE]
    return pose(add(STANCE, x), **tail(f, s))


# the gait per take: leg swing (A), knee bend in the swing (K) and always (K0), bob at
# passing (B), a lift after the push (HOP), arm swing against the legs (S), arm out (O),
# shoulder roll (R), twist (W), head counter (HC), forearm bend (F) and the more on the
# forward swing (FS), thigh lift in the swing (HK), toe point (TIP), head glance (HY);
# keep: how much of the stance's arms and legs the walk keeps (0 hangs them free); ARMS:
# which arms swing (the others hold the stance)
GAIT = {
    "a": dict(A=26, K=42, K0=8, B=0.8, HOP=0.6, S=28, O=3, R=7, W=10, HC=-1, F=-12, FS=-22,
              keep=(0.5, 0.4)),
}[TAKE]


def walk(f, i):
    q = GAIT
    p = 2 * math.pi * i / NW
    c, s = math.cos(p), math.sin(p)
    x = {}
    for side, sg in (("L", 1), ("R", -1)):
        th = -q["A"] * c * sg
        swing = max(0.0, -s * sg)
        hk = q.get("HK", 0) * swing
        x[f"thigh_{side}"] = (th + hk, 0, 0)
        x[f"shin_{side}"] = (q["K0"] + q["K"] * swing, 0, 0)
        x[f"foot_{side}"] = (-th * 0.3 + q.get("TIP", 0) * (0.4 + 0.6 * swing) - hk * 0.4, 0, 0)
        if side in q.get("ARMS", ("L", "R")):
            fwd = max(0.0, -c * sg)
            # facing down or up the swing is foreshortened: the hand also moves out and
            # rises on the forward swing, so the swing reads
            fo, fk = (q.get("FO", 8), 1.6) if f != "right" else (0, 1.0)
            x[f"upperarm_{side}"] = (q["S"] * c * sg, 0, -(q["O"] + fo * fwd) * sg)
            x[f"forearm_{side}"] = (q["F"] + fk * q["FS"] * fwd, 0, 0)
    bob = -q["B"] * math.cos(2 * p) + q["HOP"] * max(0.0, math.sin(2 * p - 0.6)) ** 1.5
    x["pivot"] = (0, q["W"] * c * 0.5, q.get("RH", 1) * s)
    x["spine"] = (0, -q["W"] * c, -q["R"] * s)
    x["head"] = (q.get("NB", 0) * abs(math.sin(2 * p)) * 0.6, q["W"] * c * 0.5 + q.get("HY", 0) * s,
                 q["HC"] * q["R"] * s * 0.8)
    ka, kl = q["keep"]
    st = dict(STANCE)
    for k in list(st):
        if k.startswith(("upperarm", "forearm", "hand")):
            side = k[-1]
            if side in q.get("ARMS", ("L", "R")):
                st[k] = (st[k][0] * ka, st[k][1], st[k][2] * ka)
        elif k.startswith(("thigh", "shin", "foot")):
            st[k] = (st[k][0] * kl, st[k][1], st[k][2] * kl)
    out = add(st, x)
    out["root"] = ("loc", 0, 0, STANCE["root"][3] * (0.6 if "drop" not in q else 0) +
                   q.get("drop", 0) + bob)
    # round 7: the tail holds its pose through the walk (pixel still, in the locked body)
    return pose(out, **tail(f, 0.0))

FACES = ("down", "up", "right")
NW, NI = 4, 2
LIMB = ("upperarm", "forearm", "hand", "thigh", "shin", "foot", "tail")
MOVING = [p[0] for p in PARTS if p[1].startswith(LIMB)]
LIMBS = [p[0] for p in PARTS if p[1].startswith(LIMB[:-1])]
HEADP = [p[0] for p in PARTS if p[1] == "head"]
ACTIONS = {}
BASE = {}


def act(name, keys):
    base = 1000 * (len(ACTIONS) + 1)
    BASE[name] = base
    ACTIONS[name] = [(base + t, p) for t, p in keys]


for f in FACES:
    act(f"idle_{f}", [(30 * k, breathe(f, k)) for k in range(NI)] + [(60, breathe(f, 0))])
    act(f"walk_{f}", [(8 * i, walk(f, i)) for i in range(NW)] + [(32, walk(f, 0))])


# the roll: two bounds on all fours (agent/workfiles/art/leopard/sheet.txt: gather, first, paws,
# second, paws_again; the strip ends on the idle stance). A big cat's bound: the gather
# bunches all four paws under an arched back, the flight stretches the forelegs ahead and
# the hind legs back with the back long and the paws off the ground, the landing puts the
# forepaws down first while the hind legs swing in under the belly. The pivot pitches the
# body forward (P); each limb's angle is given from straight down in the world (forward
# negative), so the bone's own rx is that minus P; the neck and head undo the pitch so the
# face stays to the front (the drawn head stamps go on the head mark).
# keys: pitch, spine arch, lift (root z), neck and head (from upright), fore upper and lower
# arm and hand (near, far), hind thigh, shin and foot (near, far), tail lift
BOUNDS = {
    "gather": dict(P=68, S=14, z=-3.0, neck=-20, head=-10, ua=(-22, -12), fa=(-20, -20),
                   th=(-62, -52), sh=(110, 100), ft=(-40, -40), tl=10, ao=10, lo=8),
    "first": dict(P=74, S=-6, z=0.0, neck=-20, head=-5, ua=(-82, -72), fa=(-10, -15),
                  th=(35, 25), sh=(40, 45), ft=(30, 30), tl=-10, ao=32, lo=22),
    "paws": dict(P=78, S=14, z=-1.0, neck=-30, head=-10, ua=(-10, 5), fa=(0, -5),
                 th=(-50, -40), sh=(100, 95), ft=(-30, -30), tl=15, ao=18, lo=18),
    "second": dict(P=98, S=-4, z=0.5, neck=-45, head=-20, ua=(-55, -45), fa=(-10, -10),
                   th=(92, 62), sh=(5, 35), ft=(30, 30), tl=-15, ao=34, lo=30),
    "paws_again": dict(P=64, S=8, z=-1.6, neck=-15, head=-8, ua=(-15, 0), fa=(-25, -20),
                       th=(-45, -30), sh=(80, 70), ft=(-20, -20), tl=5, ao=10, lo=8),
}
if os.environ.get("LEO_ROLL"):
    import ast
    for k, v in ast.literal_eval(os.environ["LEO_ROLL"]).items():
        BOUNDS[k].update(v)
ROLL = tuple(BOUNDS)


def out_then_swing(rx, rz):
    # spread first, then swing: export.py's XYZ eulers swing first, which turns a limb
    # reaching forward about its own length (no spread left)
    from mathutils import Matrix
    e = (Matrix.Rotation(math.radians(rx), 3, "X") @ Matrix.Rotation(math.radians(rz), 3, "Z")
         ).to_euler("XYZ")
    return tuple(math.degrees(v) for v in e)


def bound(f, name):
    b = BOUNDS[name]
    body = b["P"] + b["S"]
    x = dict(STANCE)
    x["root"] = ("loc", 0, 0, b["z"])
    x["pivot"] = (b["P"], 0, 0)
    x["spine"] = (b["S"], 0, 0)
    x["neck"] = (b["neck"] - body * 0.55, 0, 0)
    x["head"] = (b["head"] - body * 0.45 - b["neck"], 0, 0)
    for side, i, out in (("L", 0, -1), ("R", 1, 1)):
        x[f"upperarm_{side}"] = out_then_swing(b["ua"][i] - body, b["ao"] * out)
        x[f"forearm_{side}"] = (b["fa"][i], 0, 0)
        x[f"hand_{side}"] = (-60 - b["ua"][i] - b["fa"][i], 0, 0)
        x[f"thigh_{side}"] = out_then_swing(b["th"][i] - b["P"], b["lo"] * out)
        x[f"shin_{side}"] = (b["sh"][i], 0, 0)
        x[f"foot_{side}"] = (b["ft"][i], 0, 0)
    t = tail(f, 0.0)
    rx, ry, rz = t["tail0"]
    t["tail0"] = (rx - b["P"] * 0.8 + b["tl"], ry, rz)
    return pose(x, **t)


for f in FACES:
    act(f"roll_{f}", [(6 * i, bound(f, n)) for i, n in enumerate(ROLL)])

SHOTS = []
# the far whisker hides behind the head in the side view (it pokes over the skull as a speck)
# from behind the whisker tips poke past the skull as specks: hidden in the back view
FAR = [p[0] for p in PARTS if p[0].startswith("whisk") and p[0].endswith(".L")]
ALLW = [p[0] for p in PARTS if p[0].startswith("whisk")]
for f in FACES:
    hid = FAR if f == "right" else ALLW if f == "up" else []
    for a, n, dt in (("idle", NI, 30), ("walk", NW, 8)):
        tk = [BASE[f"{a}_{f}"] + dt * k for k in range(n)]
        SHOTS.append((f"{a}_{f}", f"{a}_{f}", f, tk, hid))
        # the body only shot: the moving parts hidden (the sneak's idle glance keeps its head moving)
        mv = (MOVING if a == "idle" else LIMBS)
        SHOTS.append((f"{a}_{f}_body", f"{a}_{f}", f, tk, hid + mv))
    SHOTS.append((f"roll_{f}", f"roll_{f}", f, [BASE[f"roll_{f}"] + 6 * i for i in range(len(ROLL))],
                  hid))
if os.environ.get("LEO_MARKS"):
    MARKS.update({b: b.replace("_", ".") for b in ("hand_L", "hand_R", "foot_L", "foot_R", "hips",
                                                   "shin_L", "upperarm_L")})
ONLY = os.environ.get("LEO_SHOTS")
if ONLY:
    SHOTS = [s for s in SHOTS if s[0] in ONLY.split(",")]

