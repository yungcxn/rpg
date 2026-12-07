# part builders shared by kite.py and pigeonhole.py: vector helpers and primitives placed
# between points (rods, plates, triangles, discs), appended to PARTS in export.py's format.
# a character imports it with its own folder on sys.path; one character per blender run.

import math

PARTS = []


def add(*vs):
    return tuple(sum(v[i] for v in vs) for i in range(3))


def sub(a, b):
    return tuple(a[i] - b[i] for i in range(3))


def mul(v, s):
    return tuple(c * s for c in v)


def dot(a, b):
    return sum(a[i] * b[i] for i in range(3))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(v):
    return mul(v, 1 / math.sqrt(dot(v, v)))


def mid(a, b):
    return mul(add(a, b), 0.5)


# euler degrees (export.py: Rz Ry Rx) turning a part's x, y, z axes onto u, n, w
def euler(u, n, w):
    b = math.asin(max(-1.0, min(1.0, -u[2])))
    a = math.atan2(n[2], w[2])
    c = math.atan2(u[1], u[0])
    return tuple(math.degrees(x) for x in (a, b, c))


def across(w):
    return unit(cross((0, 0, 1) if abs(w[2]) < 0.9 else (0, 1, 0), w))


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


# a cylinder or cone from a to b (a cone's point at b)
def rod(name, bone, a, b, r, mat, shape="cylinder"):
    w = unit(sub(b, a))
    u = across(w)
    part(name, bone, shape, (r, r, math.dist(a, b) / 2), mid(a, b), mat, euler(u, cross(w, u), w))


# a thin plate at c spanning u (half hu) and w (half hw)
def plate(name, bone, c, u, w, hu, hw, mat, thick=0.15, shade=None):
    u, w = unit(u), unit(w)
    part(name, bone, "box", (hu, thick, hw), c, mat, euler(u, cross(w, u), w), shade)


# a flat triangle: apex a over the edge b c (a flattened cone)
def tri(name, bone, a, b, c, mat, shade=None):
    m = mid(b, c)
    u = unit(sub(c, b))
    h = sub(a, m)
    w = unit(sub(h, mul(u, dot(h, u))))
    size = (math.dist(b, c) / 2, 0.12, math.sqrt(dot(h, h)) / 2)
    part(name, bone, "cone", size, mid(m, a), mat, euler(u, cross(w, u), w), shade)


# a disc on an axis along x (wheels, flanges)
def disc(name, bone, c, r, half, mat, shade=None):
    part(name, bone, "cylinder", (r, r, half), c, mat, (0, 90, 0), shade)
