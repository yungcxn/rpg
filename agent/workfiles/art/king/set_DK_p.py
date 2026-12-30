# set_DK_p.py: the king who never sleeps: a closed cape that is the palace at night; strict rows of windows, a light goes from room to room
from parts2_m import *
NAME = 'the king who never sleeps'
LINE = 'His cloak is the palace at night, and behind one of its windows there is always a light.'
LEVELS = ('a closed black cloak with one lit window over his heart', 'two rows of windows; the light goes from room to room', 'the hem is a row of roofs, the crown is the highest tower and lit from inside, the windows shine on the grass')
CROWN = {1: '''
......kk......
.....kbnk.....
.kk.kbbnnk.kk.
kbnkkksukkkbnk
kbnnkssukkbnnk
kksukksukkksuk
ksssoksukosouk
ksoosssooooouk
.kuoooouuuuwk.
..kkkkkkkkkk..''', 2: '''
......kk......
......kk......
.....kbnk.....
.kk.kybnnk.kk.
kbnkkbbnnkkbnk
ybnnkksskkbnnk
kksukkWskkksuk
ksWukosskuoWuk
ksssosssoossuk
ksoooooooouuuk
.kuuouuuuuwwk.
..kkkkkkkkkk..''', 3: '''
......kk......
......sk......
.....kybk.....
.....ybnk.....
....kybnnk....
.kk.ybbnnk.kk.
kbnkkkkkkkkbnk
ybnkksWoukybnk
kbnnkWWoukbbnn
kksukWsoukksuk
ksWukosskusWuk
ksssosWsoossuk
ksoWoooooWouuk
.kuuouuuuuwwk.
..kkkkkkkkkk..'''}
def crown(fr, level, t):
    c = grid(-7, fr.head[2] + 5, CROWN[level], 14)
    if level > 1: c = {q: 's' if v == 'W' and (t // 3 + q[0]) % 5 == 0 else v for q, v in c.items()}; c.update(glint({q: v for q, v in c.items() if q[1] > fr.head[2] + 1}, t, 'so', .5, 1))
    return c
def wall(d, level, sw, bob):                                      # the cloak: its rows (y, l, r)
    side = d in ('right', 'left')
    K = {1: [(-10, -5, 4), (-7, -6, 5), (-3, -7, 6)], 2: [(-10, -6, 5), (-8, -7, 6), (0, -8, 7)], 3: [(-10, -6, 5), (-8, -7, 6), (0, -8, 7)]}[level]
    if side: K = {1: [(-10, -4, 1), (-7, -5, 2), (-3, -6, 2)], 2: [(-10, -5, 1), (-8, -5, 2), (0, -8, 3)], 3: [(-10, -5, 1), (-8, -5, 2), (0, -7, 3)]}[level]
    if d == 'up': K = [(K[0][0] - 1, K[0][1] + 1, K[0][2] - 1), *K[1:]]
    return span([(K[0][0] + bob, *K[0][1:]), *K[1:]], 0, sw)
def lit(i, row, t, level, n):                                     # which rooms have a light: always one, it goes on to the next door while the last dies down
    if level == 1: return 2 if t % 24 not in (9, 10) else 1
    k = t / N * (4 if level == 2 else 6); tour = {2: [(0, 0), (1, 0), (2, 1), (0, 1)], 3: [(0, 0), (1, 0), (2, 0), (1, 0), (0, 0), (2, 0)]}[level]
    j = int(k) % len(tour); f = k - int(k); a = tour[j]; b = tour[(j + 1) % len(tour)]
    if (i % n, row) == (a[0] % n, a[1]): return 2
    if (i % n, row) == (b[0] % n, b[1]) and f > .6: return 1
    return 0
def window(x, y, on):                                             # 2 wide, 3 high, a sill below
    if on == 2: return {(x, y): 's', (x + 1, y): 'o', (x, y + 1): 's', (x + 1, y + 1): 'o', (x, y + 2): 'o', (x + 1, y + 2): 'u', (x - 1, y + 3): 'w', (x, y + 3): 's', (x + 1, y + 3): 'o', (x + 2, y + 3): 'w'}
    if on == 1: return {(x, y): 'u', (x + 1, y): 'w', (x, y + 1): 'o', (x + 1, y + 1): 'u', (x, y + 2): 'u', (x + 1, y + 2): 'w', (x, y + 3): 'w', (x + 1, y + 3): 'w'}
    return {(x, y): 'b', (x + 1, y): 'n', (x, y + 1): 'n', (x + 1, y + 1): 'n', (x, y + 2): 'n', (x + 1, y + 2): 'n'}
ROOF = ('.k.', 'kbk', 'bbn')
def dress(fr, level, t):
    if fr.dir == 'left': q = _dress(at(fr.act, 'right', t), level, t); q = Look(*(mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)))
    else: q = _dress(fr, level, t)
    return finish(q)
HAIR, FACE = {'u': 'w', 'w': 'k'}, {'o': 'u', 'u': 'w', 'w': 'w'}
def _dress(fr, level, t):
    d = fr.dir; walk = fr.act == 'walk'; side = d == 'right'; bob = fr.bob; stiff = (lambda v: round(.8 * v * wave(t, 4))) if walk and level > 1 else None
    sp = wall(d, level, stiff, bob); W_ = {}; low = sp[-1][0]
    for y, l, r, v in sp:
        for x in range(l, r + 1): W_[x, y] = 'b' if x == l and y > -10 else 'n' if x == l + 1 and not side or x == r and (y + 20) % 4 else 'k'
    if level == 3:                                               # the wall takes the light of its own windows: navy stone, black in the shade
        for y, l, r, v in sp:
            for x in range(l + 1, r): W_[x, y] = 'n' if (x - l) / (r - l) < .62 and y > -10 else 'k'
    if level == 1:                                               # two long folds, the cloak's seam in front
        for y, l, r, v in sp:
            for u in ((.3, .24), (.8, .84)) if not side else ((.45, .35),):
                if y > -8 or u[0] < .4: W_[round(l + (r - l) * (u[0] + (u[1] - u[0]) * v)), y] = 'n'
            if d == 'down' and y > -8: W_[0, y] = 'n'
    body = ink4(W_); front, glow, ground = {}, {}, {}
    xs = {1: {'down': [2], 'right': [-1], 'up': [-1]}, 2: {'down': [-5, -1, 3], 'right': [-4, 0], 'up': [-5, -1, 3]}, 3: {'down': [-5, -1, 3], 'right': [-4, 0], 'up': [-5, -1, 3]}}[level][d]
    ys = {1: [-8], 2: [-8, -3], 3: [-8]}[level]; go = {y: (stiff(v) if stiff else 0) for y, l, r, v in sp}
    for row, y in enumerate(ys):
        for i, x in enumerate(xs):
            on = lit(i, row, t, level, len(xs)); w = window(x + go.get(y + 1, 0), y, on); w = w if on or level < 3 else {q: 'k' if c == 'n' else c for q, c in w.items()}; body.update({q: c for q, c in w.items() if q in W_ and body.get(q) is not None})
    lift = {q: c for q, c in fr.px.items() if fr.part[q] == 'leg' or q[1] > -2 and fr.part[q] == 'ink'}
    feet = {q: {'u': 'u', 'w': 'w', 'r': 'k'}.get(c, c) for q, c in lift.items() if q[1] > low}
    col = collar(d, level, bob)
    hd = {q: 'w' if q[1] < fr.head[2] + 7 and fr.part[q] == 'hair' and fr.px[q] == 'w' else c for q, c in dim(fr, HAIR, FACE).items()}
    if d == 'up' and level == 1: feet.update({(x, -2): 'k' for x in range(-4, 4)})
    if level == 3:
        rf = roofs(d, t, stiff(1) if stiff else 0); body = put(body, rf)
    if level == 3:                                               # the lowest windows shine out on the grass
        for i, x in enumerate((-8, -1, 7) if not side else (-8, -2, 3)):
            for j, (a, b) in enumerate(((0, 3), (3 * (x > 2) - 2 * (x < -2), 5))):
                if (t // 3 + i * 3 + j * 5) % 8: ground.update(rows(x + a - 1, b - 1, '..l .l.' if (i + j) % 2 else 'l.l .l.'))
    return Look(put(feet, body, col, hd, crown(fr, level, t)), {}, front, glow, ground)
def collar(d, level, bob):                                        # a stiff low collar, gold edge
    if d == 'right': g = grid(-6, -9 + bob, '.kk....... ksuk....k. kbsouuuok. .kbnnnnnk.' if level > 1 else '.kkk...... kbbnk...k. .kbnnnnk.. ..kkkkkk..')
    elif d == 'up': g = grid(-7, -9 + bob, '..kssoooouuk.. .kbbnnnnnnnnk.' if level > 1 else '...kbbnnnnk... ..kbnnnnnnnk..')
    else: g = grid(-7, -9 + bob, '.ksokkkkkkouk. kbnsokkkkounnk .kbnsokkounnk.' if level > 1 else '..kbbbnknnnk.. .kbbnnnkknnnk.')
    return g
def roofs(d, t, dx):                                              # the lowest storey: gables in a row, the outer ones stand out of the cloak
    if d == 'right': g = grid(-10, 1, '''
.k............
kbk....k......
kbbk..kbk..kk.
bbnnkkbbnkkbnk
ksokkbbnnkbnnk
ksukksokkksuk.
ksukksukkksuk.
kkkkkkkkkkkkk.''')
    else: g = grid(-10, 1, '''
.kk..............kk.
kbnk....kk......kbnk
kbnk...kbnk.....kbnk
bbnnk.kbbnnk...kbbnn
bbnnkkbbbnnnkkkkbbnn
ksukkkkksoukkkkkksuk
ksokkkkksoukkkkkksok
.kkkkkkkkkkkkkkkkkk.''')
    return move(g, dx, 0)
