import os, sys
_d = os.path.dirname(os.path.abspath(__file__))
# tree_menu.py without its build, in a cell of its own, then the kit's own parts
_s = open(_d + "/../../tree_menu.py").read()
_s = _s[:_s.index("\nbuild()\nSHOTS")]
_s = _s.replace("CELL = (960, 720)", "CELL = tuple(int(v) for v in os.environ.get('CELLS', '640,440').split(','))")
_s = _s.replace("GROUND = (480, 712)", "GROUND = tuple(int(v) for v in os.environ.get('GROUNDS', '320,432').split(','))")
exec(compile(_s + open(_d + "/kit_tail.inc").read(), "kit", "exec"))


def band(name, pts, s0, s1, r, mat="band_metal"):
    seg = [at_s(pts, s0 + (s1 - s0) * k / 6)[0] for k in range(7)]
    tube(name, seg, r, r - 1.0, mat, bark=0, segs=24, cap=False,
         front_only=(-math.pi * 0.55, math.pi * 0.55))
    for j in range(3):
        q, _ = at_s(pts, s0 + (s1 - s0) * (0.2 + 0.3 * j))
        blob(f"{name}_bolt{j}", add(q, (0, -r - 0.2, 0)), 1.5, "iron", squash=(1, 1, 1))


def coil(name, p, r0, r1, mat="cable", turn=0.2, upto=1.0):
    L = length(p) * upto
    out = []
    for k in range(int(L / 1.2)):
        q, t = at_s(p, k * 1.2)
        nn = norm(cross(t, (0, 1, 0)))
        b = cross(t, nn)
        a, rr = k * turn, r0 + (r1 - r0) * k * 1.2 / L + 1.2
        out.append(add(q, add(mul(nn, math.cos(a) * rr), mul(b, math.sin(a) * rr))))
    tube(name, out, 1.4, 1.1, mat, bark=0, segs=6, step=1.2)


def pipe(name, way, r, mouth=True):
    p = tube(name, way, r, r, "plate_furnace", bark=0, segs=20, cap=True)
    if mouth:
        end, t = at_s(p, length(p))
        tube(f"{name}_lip", [sub(end, mul(t, 5)), end], r + 1.6, r + 1.6, "furnace_iron", bark=0, segs=20)
        blob(f"{name}_glow", add(end, (0, -r * .7, 0)), r * .7, "furnace_fire", squash=(1, .4, .5))
    return p
