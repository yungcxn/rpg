# w_beasts_born.py: the beasts of the look as they come out of his fist (the last FIX): each begins at a fist that is seen, chest high, grows from there and runs
# back into it. mantid: the whole mantis, small enough for one glance (raised neck, head with two eyes, both blades, bent legs); python3 w_beasts_born.py -> born.png
from w_beasts_two import *
import man
V_ = lambda *q: np.array(q, float)
#            head u v turn   near arm: elbow, knee, point          far arm
PRAY = V_(0, 0, 0, 47, -19, 59, -39, 50, -22, 40, -21, 50, -43, 43, -29)
COCK_ = V_(-7, 0, -10, 40, -17, 49, -37, 40, -21, 33, -20, 40, -42, 33, -29)
REACH = V_(5, 5, 12, 45, -19, 63, -24, 57, 0, 41, -25, 56, -32, 50, -5)
def mantid(I, q, g=1.0, sway_=0.0):                  # origin his fist; grass 9 under it. g: how far it has grown out of the fist: first the belly, then neck and head, last the arms
    q = np.array(q, float); e = lambda a, b: max(0.0, min(1.0, (g - a) / (b - a))); b_, n_, l_, a_ = e(0, .4), e(.25, .8), e(.3, .7), e(.6, 1); hu, hv, ht = q[:3]; hu += sway_
    P_ = lambda u, v: (u * (.25 + .75 * b_), v * b_)
    for K_, F_ in (((20, -16), (13, 10)), ((37, -15), (45, 9)), ((15, -13), (4, 11)), ((34, -11), (37, 12))) if l_ > 0 else ():      # thin legs, their knees above its back
        R = (27, -5); k = (R[0] + (K_[0] - R[0]) * l_, R[1] + (K_[1] - R[1]) * l_); f = (k[0] + (F_[0] - K_[0]) * l_, k[1] + (F_[1] - K_[1]) * l_); I.brush([(*R, 2), (*k, 1.7)], dry=1, split=0, seam=None); I.brush([(*k, 1.6), (f[0], f[1], 1.4), (f[0] + 3 * l_, f[1], 1.2)], dry=1, split=0, seam=None)
    I.brush([(*P_(0, 0), 2.4), (*P_(8, -1), 6), (*P_(17, -2), 8.6), (*P_(25, -5), 7), (*P_(30, -8), 4.6)], dry=1, split=0, seed=3); [I.line((*P_(u, -5.5 - u * .05), 1), (*P_(u + 2.4, -1 - u * .05), 1.2), dry=1, split=0) for u in (9, 14, 19) if b_ > .8]
    if n_ <= 0: return I
    N = [(29, -7, 4.6), (32, -15, 3.8), (34 + hu * .4, -26 + hv * .4, 4.4), (36 + hu * .9, -36 + hv, 3)]; N = [(29 + (u - 29) * n_, -7 + (v + 7) * n_, w) for u, v, w in N]
    def arm_(z, w, near):
        S = (N[2][0] + .5, N[2][1] + 1); z = [(S[0] + (u - S[0]) * a_, S[1] + (v - S[1]) * a_) for u, v in z.reshape(3, 2)]; B_, C, D = z; L = math.dist(B_, C) or 1; ux, uy = (C[0] - B_[0]) / L, (C[1] - B_[1]) / L; s_ = 1 if (D[0] - B_[0]) * -uy + (D[1] - B_[1]) * ux > 0 else -1; nx, ny = -uy * s_, ux * s_
        I.brush([(*S, 3.4), (*B_, 3)], dry=1, split=0)
        for t in (.3, .55, .8) if a_ > .7 else (): p = (B_[0] + ux * L * t, B_[1] + uy * L * t); _spike(I, p, (p[0] + nx * (w * .5 + 2.6), p[1] + ny * (w * .5 + 2.6)))
        I.brush([(*B_, 3), (B_[0] + ux * L * .35, B_[1] + uy * L * .35, w), (B_[0] + ux * L * .8, B_[1] + uy * L * .8, w * .8), (*C, 3.6)], dry=1, split=0, seed=2); near and I.line((B_[0] + ux * L * .15, B_[1] + uy * L * .15, 1), (B_[0] + ux * L * .8, B_[1] + uy * L * .8, 1.4), dry=1, split=0)
        m = ((C[0] + D[0]) / 2 - nx * 2.4, (C[1] + D[1]) / 2 - ny * 2.4); I.brush([(*C, 3.4), (*m, 3), (*D, 1)], dry=1, split=0, seed=4)
    if a_ > 0: arm_(q[9:15], 5.6, False)
    I.brush(N, dry=1, split=0, seed=4); n_ > .9 and I.line((31.5, -13, 1), (N[2][0] - .6, N[2][1] - 1, 1.2), dry=1, split=0)
    mantid_head(I.sub(N[3][0], N[3][1], .45 + .55 * n_, ht)); a_ > 0 and arm_(q[3:9], 7, True); return I
def _spike(I, p, t): I.brush([(*p, 2), (*t, 1)], dry=1, split=0, seam=None, least=1)
def mantid_head(I):                                  # a wide triangle on its point, two great pale eyes at its corners, two feelers. origin where the neck ends
    for P_ in ([(-1, -8), (0, -15), (6, -21), (13, -22)], [(4, -8), (9, -14), (17, -16), (23, -13)]): I.brush([(*p, 1.2) for p in P_], dry=1, split=0, seam=None, least=1)
    I.fill([(-6, -9), (2, -7.6), (11, -9.5), (13, -5), (9, -1), (6, 4.4), (4, 6), (1.6, 4.6), (-2, 0), (-7, -4)])
    for u, v, f in ((-3.4, -5.8, -1), (9.6, -6, 1)):      # they slant up and out, the pupil at the front of each
        X, Y = map(round, I.at(u, v)); [I.dot(X + a * f, Y + b, 'W') for a, b in ((-1, 0), (0, 0), (1, 0), (0, -1), (1, -1), (2, -1), (2, -2), (0, 1), (1, 1), (3, -2))]; I.dot(X + (f < 0), Y)
    I.dot(*I.at(3, 2.4), 'W'); I.dot(*I.at(5, 2.4), 'W')
HOLDS = V_(4, 1, 12, 46, -15, 66, -26, 55, -23, 42, -20, 64, -41, 53, -33)
EATS_ = V_(9, 5, 24, 46, -15, 65, -28, 55, -25, 42, -20, 63, -43, 53, -35)
GRIP = (59, -31)                                     # where what it holds hangs, seen from his fist
# the thin snake: nine (u, v, width) from his fist, the turn of its head, its gape
flat_ = lambda B_: np.array([z for p in B_[:9] for z in p] + B_[9:], float)
ON_ARM = flat_([(0, 0, 2.2), (3, 3, 2.6), (7, 4, 3), (11, 2, 3.2), (12, -3, 3.2), (9, -7, 3.2), (10, -12, 3.2), (14, -14, 3), (17, -13, 3), 6, .1])
S_UP = flat_([(0, 0, 2.6), (8, 3, 4.4), (16, 2, 5.4), (20, -5, 6.2), (14, -12, 6.6), (8, -19, 6.4), (11, -28, 6.2), (20, -32, 6), (29, -28, 5.6), 18, .2])
S_IN = flat_([(0, 0, 2.6), (9, 3, 4.4), (19, 4, 5.4), (28, 0, 6.2), (29, -9, 6.6), (30, -18, 6.4), (38, -23, 6.2), (47, -20, 6), (54, -12, 5.6), 30, 1])
S_AT = flat_([(0, 0, 2.6), (9, 4, 4.4), (19, 5, 5.4), (28, 1, 6.2), (28, -9, 6.6), (27, -19, 6.4), (34, -26, 6.2), (43, -24, 6), (51, -17, 5.6), 24, .5])
def fang_(q): t = -.3 * q[28]; a = math.radians(q[27]); u, v = 15 * math.cos(t) - 4 * math.sin(t), 15 * math.sin(t) + 4 * math.cos(t); return q[24] + 1.1 * (u * math.cos(a) - v * math.sin(a)), q[25] + 1.1 * (u * math.sin(a) + v * math.cos(a))
def reach_(q, du, dv):                               # its fangs on that place: the neck gives, the coil stays
    q = np.array(q, float); u, v = fang_(q)
    for i, k in ((5, .2), (6, .55), (7, .85), (8, 1)): q[i * 3] += (du - u) * k; q[i * 3 + 1] += (dv - v) * k
    return q
def out_snake(I, x, y, q, t, live=1.0): thin_snake(I.pen(0, 0), [(x + q[i * 3] + live * math.sin(t * .3 - i) * (i > 3), y + q[i * 3 + 1] + live * .8 * math.sin(t * .37 + i * 1.6) * (0 < i < 8), q[i * 3 + 2]) for i in range(9)], q[27], q[28], .72 + .38 * min(1, max(0, (q[14] - 3.2) / 3.4)))
class Wound(man.Gear):                               # its tail is wound round his forearm: two turns, pale where they shine
    def __init__(s, g, n=1): s.g, s.n = g, n; s.__dict__.update(g.__dict__)
    def on(s, him):
        q = dict(s.g.on(him)); x, y = him.handat[s.n]; x, y = round(x), round(y)
        for i, (a, b) in enumerate(((-2, 1), (-4, 1))): q[x + a, y + b - 2] = 'k'; q[x + a, y + b - 1] = 'W'; q[x + a + 1, y + b] = 'k'; q[x + a + 1, y + b + 1] = 'k'
        return q
# the tiger: shoulder u v from his fist, turn | near paw, far paw (u v angle) | gape, head u v turn, in the units of half()
T0 = V_(2, 2, 0, 30, 27, 4, 41, 23, 4, .1, -3, 12, 12); T_LOW = V_(17, -13, 2, 30, 27, 4, 41, 23, 4, .15, -3, 12, 10); T_ROAR = V_(14, -23, -4, 29, 20, 8, 46, 15, 6, 1, -3, 6, -4); T_UP = V_(31, -33, -17, 46, 6, -22, 58, -12, -30, 1, 0, -2, 4); T_LAND = V_(36, -30, 10, 36, 27, 20, 45, 8, 30, 1, 6, -4, 16); T_EAT = V_(36, -26, 10, 34, 25, 12, 41, 11, 34, .6, 10, 6, 28)
def paws_(q, u, v, size=.76, on=(38, 26)):           # its shoulder so that the near paw lies on (u, v) from his fist
    q = np.array(q, float); c, n = math.cos(math.radians(q[2])), math.sin(math.radians(q[2])); q[0], q[1] = u - (on[0] * c - on[1] * n) * size, v - (on[0] * n + on[1] * c) * size; return q
def out_tiger(I, half, x, y, q, g, size=.76):        # g 0 to 1: head first out of his fist, then neck and paws, then the breast; behind it hairs of one brush that begin in the fist
    z = size * (.34 + .66 * g)
    if g < .38: h = I.pen(x + 4 + 10 * g, y - 1, .3 + .5 * g); tiger_head(h, .1 + q[9] * .8, False); eye(I, 10, -10); [I.fill([(u, 0, C_), (u + 5, 0, C_), (u + 3, 9, C_)], 'W', None) for u in (19,)]; I.line((-6, -14, 3), (-10, -4, 4), (-8, 6, 3), dry=1, split=0); I.p[:, :max(0, round(x) + 2)] = 0; return None      # small: only what is seen at 1x
    half(I.pen(x + q[0], y + q[1], z, 1, q[2]), tuple(q[3:6]), tuple(q[6:9]), q[9], tuple(q[10:13])); s, j, m, r = I.at(-10, -3), I.at(-22, -5), I.at(-40, -6), I.at(-4, -5); far = j[0] > x + 7
    I.sweep(max(j[0], x + 8), max(m[0], x - 1), 3, 1.1, -8); I.p[:, :max(0, round(x) + 2)] = 0
    P_ = [(x + 1, y), (x + 5, y - 3), ((x + j[0]) / 2 + 1, (y + j[1]) / 2 + 1), j, r] if far else [(x + 1, y), (x + 4, y - 1), ((x + r[0]) / 2 + 2, (y + r[1]) / 2 + 2), r]
    hairs(I.pen(0, 0), P_, ((-8, .3, 1, 2), (-5, .1, 1, 2.6), (-2, 0, 1, 2.8), (1, .02, 1, 2.2), (4, .12, 1, 2.8), (8, .34, 1, 2)), 3, 1.0 if far else .7, cut=.12)
    return s
if __name__ == '__main__':
    g0 = nums(Air(3).sc.ground); T = [(PRAY, 1), (COCK_, 1), (REACH, 1), (PRAY, .3), (PRAY, .55), (PRAY, .8)]; o = Image.new('RGB', (3 * 100 * 4, 2 * 80 * 4 + 160)); r = Image.new('RGB', (600, 80))
    for i, (q, k) in enumerate(T): I = Ink(); mantid(I.pen(20, 62), q, k); I.rim(); a = g0.copy(); I.stamp(a); im = Image.fromarray(PAL[a]).crop((0, 0, 100, 80)); o.paste(im.resize((400, 320), 0), (i % 3 * 400, i // 3 * 320)); r.paste(im, (i * 100, 0))
    o.paste(r.resize((1200, 160), 0), (0, 640)); o.save(f'{OUT}/beasts/born.png')
