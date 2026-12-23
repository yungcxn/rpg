# rig.py: a warrior turtle of any size and stance, drawn with kit.py's round shapes; roles as in body.py, thorns T U V (light, mid, dark), seams L
from kit import *
import body
SK, FAR = '01223', '22333'
HEAD = dict(S='''
..001122..
.00111222.
0kk112kk2.
01kE12Ek22
0111112222
1k111122k2
.44444555.
4444455555
4kk4455kk5
.6kkkkkk6.
..666666..''', M=body.HF, L='''
.....001222.....
...0011112222...
..001111122222..
.0kkk111122kkk2.
001kkk1112kkk222
0111Ekk12kkE2222
0111111112222222
1111111112222222
111k1111222k2222
111kk44455kk2222
.14444445555522
.44444444555555.
.44kkk4445kkk55.
.4k666k44k666k5.
..6666kkkk6666..
..666666666666..
...6666666666...''')
SIDE = dict(S='''
...00011...
.00111111..
0011112kk..
0111122Ek1.
11122222211
1122224444.
.1224444445
.22kkkkk455
..2666kkk5.
...66666...''', M=body.HS, L='''
....000001111.....
..0001111111111...
.001111111112kk...
00111111112kkkkk1.
0111111122222Ek11.
01111112222222k111
111112222222222112
1112222222222k2112
112222222224444444
122222k24444444444
.2222k444444444555
.222kkkkkkkk444555
..226666666kkk4555
..22666666666k.55.
...26666666666k5..
....66666666......''')
HEAD['N'] = '''
....001222....
..0001112222..
.000111112222.
.0kk111122kk2.
00kkk1112kkk22
011Ekk12kkE222
01111111222222
11k1111122k222
11444444555522
.444444455555.
.444444455555.
.4kk444455kk5.
.66kk4445kk66.
..666k45k666..
...66666666...'''
SIDE['N'] = '''
...000011111....
..00111111112...
.0011111112kkk..
001111111222Ek1.
0111111222222k11
1111122222222112
111222222222k112
1122222244444444
122222k444444444
.2222k4444444555
.222kkkkkkk44555
..22666666kk4455
..2666666666k55.
...66666666.k5..'''
HL = {'S': 11, 'M': 12, 'N': 14}
def scaled(P, k, head, **more):  # the whole man about his feet
    X, Y = 31.5, 46; o = {}
    xy = lambda x, y: (X + (x - X) * k, Y + (y - Y) * k)
    for n, v in P.items():
        if n in ('leg', 'trunk', 'arm', 'neck', 'tail', 'farm'): o[n] = [(*xy(x, y), r * k) for x, y, r in v]
        elif n == 'belly': o[n] = [xy(*q) for q in v]
        elif n == 'rows': o[n] = [round(Y + (y - Y) * k) for y in v]
        elif n in ('body', 'horn', 'neckth', 'tailth'): o[n] = [(*xy(b[0], b[1]), b[2] * (k + 1) / 2, *xy(b[3], b[4]), *b[5:]) for b in v]
        elif n == 'shell': o[n] = (*xy(*v[:2]), v[2] * k, v[3] * k, *v[4:])
        elif n == 'th': o[n] = [(a, w * (k + 1) / 2, l * k, b) for a, w, l, b in v]
        else: o[n] = v
    return o | {'head': head} | more
def thorn(f, x, y, w, tx, ty, bend=0, under=False, dy=0): f.put(spike(x, y, w, tx, ty, 'TUV', bend), under=under, dy=dy, keep=True)
def claws(x, y, n, step=2, flip=False): return {(x + i * step, y + j): 'C' for i in range(n) for j in (0, 1)}
def hand(f, x, y, n, dy=0, w=None):  # n claws, ink between
    w = w or 2 * n - 1; x0 = round(x - (2 * n - 1) / 2); p = {(x0 + i, y + j): 'C' if i % 2 == 0 else 'k' for i in range(2 * n - 1) for j in (0, 1)}; f.put(p, dy=dy, keep=True)
def dome(f, cx, cy, rx, ry, seams=0, dy=0, low=99):  # the shell behind him: wine plates, ink seams, lit ones from level 3
    p = {q: c for q, c in ell(cx, cy, rx, ry, 'aabbc', bias=.05).items() if q[1] <= low}; f.put(p, dy=dy)
    s = {}
    for k in (-1, 0, 1):
        for q in line([(cx + k * rx * .34, cy - ry), (cx + k * rx * .62, cy + ry)], p): s[q] = 'k'
    for h in (-.35, .3):
        for q in line([(cx - rx, cy + ry * h + 1), (cx, cy + ry * h - 1), (cx + rx, cy + ry * h + 1)], p): s[q] = 'k'
    low_ = set(line([(cx - rx, cy + ry * -.35 + 1), (cx, cy + ry * -.35 - 1), (cx + rx, cy + ry * -.35 + 1)], p))
    if seams: s = {q: 'L' if q in low_ and abs(q[0] - cx) < rx * .86 else 'k' for q in s}
    f.put(s, ink=False, dy=dy, keep=True)
def plates(f, pts, rows, dy=0, cut=None):
    p = poly(pts, '789', .42, .75); f.put(p, dy=dy); f.put({q: 'k' for q in p if q[1] in rows or cut and cut(*q)}, ink=False, dy=dy)
def horn_pair(f, x, y, w, tx, ty, bend=0, dy=0):
    thorn(f, x, y, w, tx, ty, bend, dy=dy); thorn(f, 63 - x, y, w, 63 - tx, ty, -bend, dy=dy)
