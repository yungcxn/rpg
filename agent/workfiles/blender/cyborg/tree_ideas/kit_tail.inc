def sign(name, sx, sy):
    SIGNS.append((name, sx, sy))


SIGNS = []
ARMS = ["saber", "buster", "punch", "staff", "fangs", "iron", "wheel", "umbrella", "thrower",
        "pipe", "drill", "fork"]


def twig(name, host, way, r0, first=0.42, last=0.97, mat="bark", r1=2.0, side=1, drop=5, **kw):
    down = way[-1][1] > way[0][1] + 40
    if down:
        first = 0.34
    q, _ = at_s(host, nearest_s(host, *way[0]))
    pts = [q] + [M(x, y, q[1] - 4) for x, y in way[1:]]
    shape = {"seed": 140 + sum(map(ord, name)) % 60, "power": 0.8, "flare": 0.5, "taper": (10, 1.0)}
    shape.update(kw)
    p = tube(f"tw_{name}", pts, r0, r1, mat, **shape)
    L = length(p)
    node(f"{name}_2", "cyborg", p, L * first)
    node(f"{name}_3", "cyborg", p, L * last, prev=f"{name}_2")
    if side:
        spur(name, p, L * (first + (last - first) * (0.3 if down else 0.5)), side, drop, mat)
    return p


# a short spur off the twig, between its two buds, and the arm's sign on a cord under it
def spur(name, p, s, side, drop=7, mat="bark"):
    mid, _ = at_s(p, s)
    x, y = mid[0] + GROUND[0], GROUND[1] - mid[2]
    tip = (x + side * 17, y - 5)
    tube(f"sp_{name}", [mid, M(x + side * 8, y - 1, mid[1] - 1), M(*tip, mid[1] - 2)], 2.6, 1.2, mat, seed=9, collar=0.3)
    rod(f"cord_{name}", M(tip[0] - side, tip[1], mid[1] - 3), M(tip[0] - side, tip[1] + drop, mid[1] - 3), 0.9, "rope")
    sign(name, tip[0] - side, tip[1] + drop)


def finish(ns):
    import json
    ns["SHOTS"] = [("tree", "rest", "down", [0], [])]
    ns["WELD"] = {part[0]: "tree" for part in PARTS if part[6] in BARK}
    out = os.environ.get("SPOTS")
    if out:
        json.dump({"nodes": NODES, "signs": SIGNS}, open(out, "w"))
