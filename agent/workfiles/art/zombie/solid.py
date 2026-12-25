# solid.py: boxes in space, seen from above and in front as the houses and the coffin are: a door, a clock case, a screen, a mirror standing, leaning, falling, open. box(size, a, n, tex)
# -> px round its middle, y down. size (length, width, thick); a the way its length points, n the way its face looks, both (x right, y toward us, z up); upright and facing us: UP
import math
D = .6                                               # a px of depth on the ground is .6 px of the view, a px of height is one
def dot(a, b): return sum(p * q for p, q in zip(a, b))
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def unit(a): m = math.sqrt(dot(a, a)) or 1; return tuple(q / m for q in a)
def spin(p, axis, deg): a = math.radians(deg); c, s = math.cos(a), math.sin(a); d = dot(p, axis); q = cross(axis, p); return tuple(p[i] * c + q[i] * s + axis[i] * d * (1 - c) for i in range(3))
CAM, SUN = unit((0, 1, D)), unit((-.5, .28, .85))
UP = ((0, 0, 1), (0, 1, 0))
def stand(yaw=0, fall=0):                            # upright, its face turned yaw degrees from us toward the right, fallen over by fall degrees the way its face looks (90 lies on it)
    n = (math.sin(math.radians(yaw)), math.cos(math.radians(yaw)), 0); side = cross(n, (0, 0, 1)); return spin((0, 0, 1), side, -fall), spin(n, side, -fall)
def see(x, y, z): return x, y * D - z                # a place in space -> the view, off the same middle
def box(size, a, n, tex):
    """tex(face, u, v, tone, l, w) -> letter or None for a hole. face: 'front' (the side n looks to), 'back', 'end' (top and foot), 'side'; u along the length from the foot (-l/2) to the top, v across, tone 0
    lit, 1, 2 dark by how the face lies to the sun: MAT[tone] gives a material that is lit right at any angle. no ink: ink() it after, over all that belongs to it"""
    l, w, h = size; b = cross(n, a); buf = {}
    P = lambda u, v, t: tuple(a[i] * u + b[i] * v + n[i] * t for i in range(3)); L, W, H = l / 2, w / 2, h / 2
    F = [('front', n, lambda u, v: P(u, v, H), L, W), ('back', tuple(-q for q in n), lambda u, v: P(u, v, -H), L, W), ('end', a, lambda u, v: P(L, v, u), H, W), ('end', tuple(-q for q in a), lambda u, v: P(-L, v, u), H, W),
         ('side', b, lambda u, v: P(u, W, v), L, H), ('side', tuple(-q for q in b), lambda u, v: P(u, -W, v), L, H)]
    for face, N, at, U, V in F:
        if dot(N, CAM) <= .02: continue
        k = dot(N, SUN); tone = 0 if k > .55 else 1 if k > .1 else 2; o = at(0, 0); e, f = (tuple(p - q for p, q in zip(at(*k_), o)) for k_ in ((1, 0), (0, 1)))
        ox, oy = see(*o); ex, ey = see(*e); fx, fy = see(*f); det = ex * fy - fx * ey
        if abs(det) < .06: continue
        X, Y = abs(ex) * U + abs(fx) * V, abs(ey) * U + abs(fy) * V; z0, ze, zf = dot(o, CAM), dot(e, CAM), dot(f, CAM)
        for x in range(math.floor(ox - X), math.ceil(ox + X) + 1):
            for y in range(math.floor(oy - Y), math.ceil(oy + Y) + 1):
                u, v = ((x - ox) * fy - fx * (y - oy)) / det, (ex * (y - oy) - (x - ox) * ey) / det
                if abs(u) > U + .01 or abs(v) > V + .01: continue
                z = z0 + ze * u + zf * v
                if (x, y) in buf and buf[x, y][0] >= z: continue
                c = tex(face, u, v, tone, l, w)
                if c: buf[x, y] = (z, c)
    return {q: c for q, (_, c) in buf.items()}
if __name__ == '__main__':                          # a door by its hinge, falling, and a set, to look at
    from PIL import Image; RGB = dict(s=(251, 185, 84), u=(158, 69, 57), w=(110, 39, 39), k=(10, 10, 14), o=(205, 104, 61), b=(72, 74, 119), W=(255, 255, 255))
    t = lambda face, u, v, tone, l, w: 'k' if face == 'front' and (abs(v) > w / 2 - 1 or int(v + 20) % 4 == 0) else 'sou'[tone] if face == 'front' else 'wwk'[tone] if face == 'back' else 'ouw'[tone]
    o = Image.new('RGB', (520, 60), (138, 197, 75))
    for i in range(13):
        a, n = stand(i * 30) if i < 9 else stand(60, (i - 8) * 22); [o.putpixel((20 + i * 40 + x, 34 + y), RGB[c]) for (x, y), c in box((28, 16, 3), a, n, t).items()]
    o.resize((2080, 240), 0).save('/home/can/Documents/rpg/agent/scratch/zombie/solid.png')
