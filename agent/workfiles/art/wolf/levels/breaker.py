# breaker.py: THE BREAKER. the fur of his back is a swell: level 2 one roll curled over his nape, level 3 two that never lie still and rear up as a far bigger wolf's head, bite and break
import math
import beast
from scene import *
from beast import Form, V, N4, Q, screen, turn2
FORM = {2: Form(1, m=.1, coat=1, claw=2), 3: Form(2, m=.9, coat=1, claw=3)}
PHASES = 16
CALM = (0, 3, 0, 0)                                 # me.st: where the swell is, how high it stands 0 to 3, the bite 0 to 7, the lip snapping 0 to 2
# the bite, frame by frame: the big skull from his nape (fwd, up), nose down in degrees, jaw open in degrees, size, ears up 0 to 1
MAW = {1: (-1, 5, -8, 6, .62, .2), 2: (-3, 9, -26, 22, .85, .7), 3: (-2, 13, -30, 46, 1, 1), 4: (0, 13.5, -18, 58, 1.04, 1), 5: (4, 12, 4, 62, 1.04, 1), 6: (8, 6, 30, 4, 1.02, .5), 7: (9, 3, 36, 0, .9, 0)}
RIDGE = ((-10.5, 14.2), (-7.0, 17.0), (-3.0, 20.4), (.6, 23.2), (3.2, 25.2))
def ridge(u):                                       # his back line from the rump 0 to the nape 1
    u = max(-.3, min(1.15, u)) * 4; i = max(0, min(3, int(u))); (a, b), (c, d) = RIDGE[i:i + 2]; return a + (c - a) * (u - i), b + (d - b) * (u - i)
def crest(W, F, u, h, curl, wide, mat):             # one wave: a slope up from behind, a round top across his back, a lip that hangs over forward
    y, z = ridge(u); T = F.T; b, a = ridge(u - .30); h0 = h * .92
    for s in (-1, 0, 1):
        x = s * wide * .62; d = h0 * (1 if not s else .72); r = 2.3 if not s else 2.0; k = 0 if not s else -.9
        top = T((x, y - d * .30 + k, z + d)); W.cap(T((x * .9, b, a - 1.6)), top, 2.2, r, mat, 'swell', 2.2)
        if curl > .1:
            m = T((x, y + 2.6 * curl + k, z + d + .7 * curl)); e = T((x * .92, y + (4.9 if not s else 3.8) * curl + k, z + d - 2.6 * curl)); W.cap(top, m, r, 1.55, mat, 'swell', 1.4); W.cap(m, e, 1.5, .35, mat, 'swell', .8)
def swell(W, F, lv, st):
    ph, amp, _, snap = st; a = amp / 3; f = ph / PHASES
    if lv == 2:
        run = math.sin(math.pi * f) if f else 0; W.cap(F.T((0, -7, 14.5)), F.T((0, .5, 20.5)), 3.0, 3.6, 'roll', 'swell', 2)
        crest(W, F, .80 + snap * .10, 5.8 * a - snap * .6, 1 - .22 * run + .25 * snap, 4.6, 'roll')
        if f: crest(W, F, -.05 + .62 * f, 2.6 * run, .5 * run, 3.4, 'roll')
        return
    W.cap(F.T((0, -8.5, 13.4)), F.T((0, .5, 20.5)), 3.2, 4.0, 'swell', 'swell', 2)
    for j in range(3):
        u = (j + f) / 2 - .12; rise = min(1, (u + .15) / .55); fall = max(0, min(1, (1.16 - u) / .2)); h = (2.2 + 4.6 * rise) * rise ** .5 * fall * a if u > -.13 else 0
        if h > .6: crest(W, F, u + snap * .08, h, min(1, .35 + rise * .75) * (.6 + .4 * fall), 3.6 + 1.8 * rise, 'swell')
def maw(W, F, k):                                   # the big wolf: neck out of his back, skull, jaws; his own face stays free in the open mouth
    fy, up, pitch, jaw, s, ear = MAW[k]; n = F.T((0, .5, 22)); c = V(0, n[1] + fy, n[2] + up); dir_ = lambda y, z, a: V(0, *turn2(y, z, a)); f, u = dir_(1, 0, pitch), dir_(0, 1, pitch); X = V(1, 0, 0); at = lambda x, a, b: c + (X * x + f * a + u * b) * s
    W.cap(F.T((0, -7.5, 14)), F.T((0, -2.5, 19.5)), 3.4, 4.8, 'swell', 'neck', 2); W.cap(F.T((0, -2.5, 19.5)), at(0, -2, -1), 5.2, 5.0 * s, 'swell', 'neck', 2.4)
    W.cap(at(0, -2, 0), at(0, 2, .4), 5.8 * s, 5.2 * s, 'swell', 'maw', 1.6); W.cap(at(0, 4, -.8), at(0, 13.5, -1.6), 3.7 * s, 2.3 * s, 'swell', 'maw', 1.8); W.cap(at(0, 14.6, -.6), at(0, 15.4, -1), 1.5 * s, 1.2 * s, 'snout', 'maw', .4)
    g, v = dir_(1, 0, pitch + jaw), dir_(0, 1, pitch + jaw); j = at(0, .5, -4.2); low = lambda x, a, b: j + (X * x + g * a + v * b) * s
    W.cap(low(0, 0, 0), low(0, 11.5, -.6), 3.0 * s, 1.6 * s, 'swell', 'jaw', 1); W.cap(at(0, -1, -3), at(0, 4.5, -3.4), 3.2 * s, 2.0 * s, 'gorge', 'gorge', 1)
    for q in (-1, 1):
        W.cap(at(q * 1.4, 5.4, 2.6), at(q * 4.8, 1.8, 4.2), 1.3 * s, 1.5 * s, 'swell', 'maw', .8)
        if ear: W.tuft(at(q * 3.6, -1.5, 4), X * q * .35 + u * (.35 + .75 * ear) - f * (1.1 - .55 * ear), (4 + 5 * ear) * s, 2.3 * s, 'swell', 'maw', 1)
        for a, b, l in ((-1, -2.5, 6.5), (-3.5, .5, 7), (-4.5, 3.5, 6)): W.tuft(at(q * 4.2, a, b), X * q * .7 - f - u * .35, l * s, 2.0 * s, 'swell', 'maw', 1)
    F.maw = dict(eyes=[at(q * 3.5, 5.6, 1.5) for q in (-1, 1)], up=[(at(q * w, a, -3.6), -u, n_) for q in (-1, 1) for a, w, n_ in ((5.5, 3, 3), (9, 2.6, 3), (12.6, 2, 4))], low=[(low(q * w, a, 1.4), v, n_) for q in (-1, 1) for a, w, n_ in ((4.5, 2.4, 2), (7.5, 2, 3), (10.4, 1.5, 4))])
HI = dict(swell=('kpb', .24, .80), roll=('kwp', .2, .74), snout=('kkp', .3, .9), gorge=('kwr', .1, .55))
def tone(m, v, q):                                  # strands run along the back
    r, a, b = HI[m]; v += .12 if math.floor(q[0] * .9 + 40) % 3 == 0 else -.05; return r[(v > a) + (v > b)]
def paint(px, F, S, dep, lv, i, P, view):
    st = P.st or CALM; c, s = S((1, 0, 0))[0] - S((0, 0, 0))[0], S((0, 1, 0))[0]; yaw = round(math.degrees(math.atan2(s, c))) % 360; W = beast.Body()
    maw(W, F, st[2]) if st[2] else swell(W, F, lv, st)
    for p in W.p:
        p[1][1] *= Q
        if p[0] == 'c': p[2][1] *= Q
    hx, hy, hz = S(F.head.c); ox, oy = math.floor(hx + .5), math.floor(hy - .5); left = yaw > 180 and view == 'side'; H = beast.headpx(view, 2 if P.jaw > .4 else 1 if P.jaw > .15 else 0, round(P.pitch / 15) * 15, lv, P.st); own = {(ox + (-x if left else x), oy + y) for x, y in H}
    cells = {(x - beast.FX, y - beast.FY): q for (x, y), q in beast.render(W, yaw).items()}; name = list(W.g); face = own if view != 'back' else set()
    seen = {q: v for q, v in cells.items() if q[1] <= 0 and q not in face and not (q in px and q in dep and dep[q] > v[3])}
    out = {q: tone(W.p[v[1]][5], v[0], v[4]) for q, v in seen.items()}
    for q, v in seen.items():
        for a, b in N4:
            e = (q[0] + a, q[1] + b)
            if e in seen:
                if seen[e][3] - v[3] > (1.6 if seen[e][2] != v[2] else 2.6): out[q] = 'k'
            elif e in face or e in px and e in dep and dep[e] > v[3] + 1.2: out[q] = 'k'
            elif e not in px: out.setdefault(e, 'k')
            elif e not in cells: px[e] = 'k' if e in dep and v[3] - dep[e] > 2.2 else px[e]
    px.update(out)
    if st[2]: fangs(px, F, S, seen, st[2])
def fangs(px, F, S, seen, k):
    fl = lambda p: S(p * V(1, Q, 1)); near = lambda q: seen[q][3] if q in seen else -99
    for p in F.maw['eyes']:
        x, y, n = fl(p)
        if near((round(x), round(y))) < n + 2.5:
            for a, b in ((-1, 0), (0, 0), (1, 0), (0, 1), (1, 1)): px[round(x) + a, round(y) + b] = 'k'
    if MAW[k][3] < 5: return
    for row in ('up', 'low'):
        for p, d, l in F.maw[row]:
            x, y, n = fl(p); x1, y1, _ = fl(p + d * l * MAW[k][4]); m = max(2, round(math.hypot(x1 - x, y1 - y)))
            if near((round(x), round(y))) > n + 2.5: continue
            for j in range(m + 1):
                q = (round(x + (x1 - x) * j / m), round(y + (y1 - y) * j / m)); px[q] = 'W'
                if j < m / 2: px[q[0] + 1, q[1]] = 'W'
def colour(lv, st, i, facing, own, name, v, p, x, y):
    c = own()
    if lv == 3 and name in ('leg', 'haunch', 'tail', 'tailtip', 'body', 'mane'): return dict(u='p', w='n').get(c, c) if p[2] < 17 or name == 'mane' else c
    return c
def mass(B, F, lv, i, P):                           # the picked coat's own ridge makes room for the swell
    B.p = [p for p in B.p if not (p[5] == 'mane' and p[0] == 'c' and p[4] == .12 and p[6] == B.g.get('body'))]
def PEAK(level):
    c = Stage(176, 100); me = Wolf(c, 88, 64, level); return c.film(me.stand(119), n=120)
