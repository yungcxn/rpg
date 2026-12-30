# set_DK_4b.py: played backwards: his death runs the wrong way: 1 blood climbs back into the wound, 2 his head sits the wrong way round, 3 he lies in pieces and is whole again
from parts5_DK_26b import *
NAME = 'played backwards'
LINE = 'He was killed. It runs backwards, again and again.'
LEVELS = ('Blood rises off the ground, back into the wound in his chest. His red footprints lie there before he steps and are gone after.',
          'His head sits the wrong way round. With a crack it turns to you, and back.',
          'He falls to pieces in his own blood, then all of it runs back together, the head last, and he looks at you as if nothing was. He walks with his body turned the wrong way.')
FLOATS = True
WHOLE = ('''
.......s.......
...s...so..o...
s..so..so..oo.o
so.so.sso..oo.o
so.so.ssoo.oo.o
sossoosooooorro
ssssoooooooorrr
rwrrrwrrrwrrrwr
oooooooooorrrrw''', '''
.......s.......
.......so......
...s...so..o...
s..so..so..oo.o
so.so.sso..oo.o
so.so.ssoo.oo.o
sossoosooooorro
ssssoooooooorrr
rwrrrwrrrwrrrwr
oooooooooorrrrw''', '''
.......s.......
.......so......
.......so......
...s...so..o...
s..so..so..oo.o
so.so.sso..oo.o
so.so.ssoo.oo.o
so.so.ssoo.oo.o
sossoosooooorro
ssssoooooooorrr
rwrrrwrrrwrrrwr
oooooooooorrrrw
wrrwrrrwrrrwwww''')
CRACK = ((5, 5, 4, 5, 5, 5), (10, 9, 10, 10, 10, 10))  # by the row from below: two crooked cracks through band and points
REST = (((0, 0), (0, 0), (0, 0)), ((0, 0), (0, -1), (0, 1)), ((-1, 0), (0, -1), (0, 1), (1, -2)))
MID = (2, 7, 12, 11)
def shard(lv, i):                                     # piece i of the one broken crown, still in its place; 3: the tip of a point, broken off
    g_ = WHOLE[lv - 1].split(); n = len(g_); o = {}
    for y, r in enumerate(g_):
        k = min(5, n - 1 - y); c1, c2 = CRACK[0][k], CRACK[1][k]
        for x, c in enumerate(r):
            if c == '.' or x in (c1, c2): continue
            j = 3 if lv == 3 and y < 6 and x in (10, 11, 12) else (x > c1) + (x > c2)
            if j == i: o[x - 8, y - n] = c
    return o
def crown4(lv, b, open_=0):                           # one crown, cracked: at 2 the pieces have slipped, at 3 they stand apart and a splinter hangs over its place
    return stack(*[move(shard(lv, i), dx + round(open_ * (i - 1) * (i < 3)), -16 + b + dy - round(open_ * 2)) for i, (dx, dy) in enumerate(REST[lv - 1])])
def wound(d, lv, b):                                  # where the blood goes in: a hole, wider every level
    g_ = ('r... rr.. rkr. .rkr .rkr ..rr ..r.', 'rr... rkr.. rkkr. .rkkr .rkkr ..rkr ..rr. ..r..', 'rr.... rkrr.. rkkkr. .rkkkr .rkkkr ..rkkr ..rrkr ...rr. ...r..')[lv - 1]; x = {'down': -4, 'up': -3, 'right': 0}[d]; return rows(x, -9 + b, g_)
def rising(t, spots, x1, y1, dur=9):                  # drops that fall upwards: quick off the ground, slower and slower, then the wound takes them; spots (x, y, birth)
    o = {}
    for x0, y0, b in spots:
        a = (t - b) % 12
        if a >= dur: continue
        def at_(q): u = 1 - (1 - max(0, min(1, q))) ** 1.9; return x0 + (x1 - x0) * u ** 2.6, y0 + (y1 - y0) * u
        ln = (.16, .24, .3, .34, .34, .34, .3, .26, .2)[a]          # one long thread: thick where it is fast, a wet head, a dark tail
        for i in range(25):
            q = a / (dur - 1) - ln * i / 24 + .06; x, y = at_(q); p = (round(x), round(y))
            if q > 0 and y >= y1: o.setdefault(p, 'W' if i in (2, 3) else 'r' if i < 18 else 'w')
            if q > 0 and 3 < i < 14 and a < 6: o.setdefault((p[0] + 1, p[1]), 'r')
    return o
def steps_ahead(fr, t, far=9):                        # prints that lie there before he steps; the one under his foot is gone
    o = {}; vx, vy = SPEED[fr.dir]
    for n in range(-1, 9):
        wait = 3 * n - t % 3; k = (t // 3 + n) % 2
        if not 0 < wait <= far: continue
        c = 'rw' if wait < far - 1 else 'ww'; x, y = round(vx * wait), round(vy * wait)
        g_ = '.r. rrw rrw ... rr. .r.' if fr.dir in ('down', 'up') else '.rr.rrw rrr.rr. .ww....'
        if fr.dir == 'up': g_ = ' '.join(reversed(g_.split()))
        q = rows(x + ((-5 if k else 2) if fr.dir in ('down', 'up') else -3), y + (0 if fr.dir in ('down', 'up') else (-1 if k else 2)), g_); o |= {p: (c[1] if wait >= far - 1 else e) for p, e in q.items()}
    return o
def rags(fr, t, lv, d, run):                          # his cape: black, torn far up in long tongues; walking it streams ahead of him
    W_ = (lambda p=0.: wave(t, 4, p)) if run else (lambda p=0.: .5 * wave(t, 1, p)); ln = (8, 12, 16)[lv - 1]; T = 1 + lv
    def tone(u, v, x, y):                             # u along the hem, v down to it
        e = 1 - (.18 + .1 * lv) * abs(math.sin(math.pi * T * u + .5)) ** .8 - .12 * hashed(lv, int(u * T * 2))
        return '' if v > e else 'w' if v > e - .1 else pick('nkkwkkknkkkwkknkk', u)
    if d == 'right':                                  # it hangs from his shoulders; as he walks the hem is swept forward, past him
        x0, x1, y1 = (1, ln + 2, 1) if run else (-ln * .8 - 1, -1, 2)
        return patch(lambda u, v: (lerp(-4 + 2 * run + 4 * u, lerp(x0, x1, u), v ** (1.3 if run else .9)) + W_(.3 * v) * v, lerp(-10, y1 - (4 * u * u if run else 2 * (1 - u) ** 2), v)), tone)
    w, y1 = ((8, 2 + 3 * run), (9, 3 + 4 * run), (11, 4 + 5 * run))[lv - 1] if d == 'down' else ((8, 2), (10, 5), (11, 8))[lv - 1]
    return patch(lambda u, v: (lerp(-6, 5, u) + (2 * u - 1) * (w - 6) * v ** .7 + W_(.3 * v + u * .4) * v, lerp(-10, y1 - 2 * abs(2 * u - 1), v)), tone)
def still4(d, i=0): return kingkit._frame('idle', d, i)
def headof(d, b=0):                                   # from behind the red locks are combed down, so it is seen that it is the back of his hair
    h = head5(still4(d), '4')
    if d == 'up': h |= {(x, y): 'r' for x, y0, y1 in ((-4, -17, -15), (-2, -17, -14), (1, -17, -15), (3, -17, -14)) for y in range(y0, y1 + 1) if h.get((x, y), 'k') != 'k'}
    else:                                             # an open face: skin u, its shade under the hair, dark hair beside it, the blood only under the eyes
        f = still4(d); e = eyes(f); low = {(x, y + 1) for (x, y), c in e.items() if c == 'W'}
        for p, c in list(h.items()):
            if p in e or c == 'k': continue
            h[p] = 'r' if p in low else ('u' if p[1] > -14 - (d != 'down') else 'w') if f.part.get(p) == 'face' else 'w' if p[1] >= -15 else c
    return move(h, 0, b)
def bodyof(fr): m = man5(fr, '4'); h = head5(fr, '4'); return {p: c for p, c in m.items() if p not in h}
WRUNG = 'rwrwwr wrwrkw'                                # the neck, wrung
def fallen(k, px, to, hop=0, piv=(0, -8)):            # a piece on its way between his body (k 0) and the ground (k 1)
    if k <= 0: return px
    dx, dy, deg = to; o, _ = turnhead(px, round(deg * min(1, k * 1.15) / 30) * 30 if k < 1 else deg, piv); return move(o, round(dx * k), round(dy * k - hop * 4 * k * (1 - k)))
def back(t, end):                                     # 1 on the ground .. 0 on him: falls in two steps, comes back slowly, then at once
    if t < 7: return 0.
    if t < 10: return (.08, .62, 1.)[t - 7]
    if t < 13: return 1.
    if t >= end: return 0.
    return 1 - ((t - 13) / (end - 13)) ** 2.4
def pieces(t, d):                                     # level 3, standing
    fr = still4(d, 0); m = bodyof(fr); s = 1 if d != 'up' else -1; q = dict(m); w3 = wound(d, 3, 0)
    side_ = d == 'right'; q.update({p: c for p, c in w3.items() if p in m or c == 'k'})
    low = {p: c for p, c in q.items() if p[1] >= -4}; armx = (lambda x: x <= -4) if not side_ else (lambda x: 0 <= x <= 1)
    arm_ = {p: c for p, c in q.items() if -10 <= p[1] < -4 and armx(p[0])} if not side_ else rows(-1, -8, 'nn nn nk nk uu'); top = {p: c for p, c in q.items() if p[1] < -4 and (side_ or p not in arm_)}
    kl, kt, kr, ka, kh = back(t, 17), back(t, 18), back(t, 18), back(t, 19), back(t, 22)
    ground = pool(-1 if d != 'right' else 0, 2 + 2 * kl, 6 + 10 * max(kl, .5 * ka), 2 + 4 * max(kl, .5 * ka), 1.3, ((-.5, -.3), (.4, .2)) if kl > .5 else ((-.5, -.2),))
    ls = [{p: c for p, c in rags(fr, t, 3, d, 0).items()} if kr < .3 else fallen(kr, rows(-9, -2, '....nnk..... ..nkkknkk... .nnkkwkknkkk nkkknkkkwkkk .rr.wkkr.rr.'), (6 * s, 1, 0))]
    if kr >= .3: ls[0] = move(ls[0], 4 * s, 0)
    ls.append({p: c for p, c in low.items() if p[1] >= -4 + 2 * (kl > .5)})
    ls.append(rim(fallen(kt, top, (9 * s, 6, 90 * s), 1, (0, -6)))); ls.append(rim(fallen(ka, arm_, (-7 * s, 6, -90 * s), 3, (-5 if not side_ else 0, -6))))
    if kt > .5: ls.append(rows(-4, -4, '..yW.... .rkWrkr. rrrrrkrr'))
    look_ = d if t < 13 and t > 1 or d != 'up' else 'down'
    if d == 'up' and t >= 13 or d == 'up' and 8 <= t: look_ = 'down'
    hd = headof(look_ if kh == 0 or d != 'right' else 'right'); body = stack(*ls); hh = fallen(kh, hd, (-15 * s, 13, -90 * s), 5, (0, -13))
    if kh > 0: body.update(rim(rows(-3, -12, '.rWkr. rrkkrr')) if kt <= 0 else {})
    body.update(rim(hh))
    for i, (dx, dy) in enumerate(REST[2]):
        kc = back(t, (19, 20, 20, 21)[i]); o = move(shard(3, i), dx, -16 + dy)
        if kc > 0: o = move(o, round(((21 if d != 'up' else -20) + 2 * (i == 3)) * kc), round((33 + 6 * (i == 3)) * kc - 24 * kc * (1 - kc))); o = {p: {'s': 'o', 'o': 'u', 'u': 'w'}.get(c, c) for p, c in o.items()} if kc > .9 else o     # it stands in the grass beside him, clear of head and feet
        body.update(rim(o))
    glow = {}
    if t == 7: glow |= {p: 'r' for p in ((-5, -11), (-4, -11), (-3, -11), (-2, -11), (-1, -11), (0, -11), (1, -11), (2, -11), (-5, -5), (-4, -4), (-3, -5), (-2, -4), (0, -5), (1, -4), (3, -5), (4, -4)) if p in body}
    if 14 <= t < 20:
        for i, (x, y) in enumerate(((-13, 5), (10, 6), (-7, 8), (5, 4), (15, 3))):
            u = max(0., min(1., (t - 14 - i * .4) / 5)) ** 2; glow |= {(round(x * (1 - u)), round(y * (1 - u) - 7 * u) + j): c for j, c in enumerate('Wrrw')} if 0 < u < 1 else {}
    return finish(body, glow, ground)
def dress(fr, level, t):
    lv, d, walk = level, fr.dir, fr.act == 'walk'
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), lv, t))
    if lv == 3 and not walk: return pieces(t, d)
    bd = d; f = kingkit._frame('walk', d, -t % 6) if walk else fr
    if lv == 3: bd = {'down': 'up', 'up': 'down', 'right': 'left'}[d]; f = kingkit._frame('walk', bd, -t % 6)
    b = f.bob; m = bodyof(f); wd = wound('right' if bd == 'left' else bd, lv, b)
    if bd == 'left': wd = mirror(wd)
    m = {**m, **{p: c for p, c in wd.items() if p in m or bd in ('down', 'up')}}
    turn = 0 if walk or lv < 2 else seq(t, (0, 0), (12, 1), (13, 2), (15, 1), (16, 0))
    if lv == 2: hdir = {0: {'down': 'up', 'up': 'down', 'right': 'left'}[d], 1: 'right' if d != 'right' else 'down', 2: d}[turn]
    else: hdir = d
    hd = headof(hdir, b - (lv > 1) - (turn == 2)); cape_ = rags(f, t, lv, d if lv < 3 else bd if bd != 'left' else 'right', walk)
    if lv == 3 and d == 'down': cape_ = rags(f, t, lv, 'up', 0)
    behind = bd != 'up'
    body = stack(cape_) if behind else rim(m)
    if behind: body.update(rim(m))
    else: body.update(cape_); body.update(rim({p: c for p, c in wd.items()}))
    if lv > 1: body.update(rim(rows(-4 if d != 'right' else -3, -12 + b, WRUNG)))
    body.update(hd); body.update(crown4(lv, b - (lv > 1) - (turn == 2), .6 if turn in (1, 2) else 0))
    x1, y1 = {'down': (-1, -7), 'up': (0, -7), 'right': (2, -7)}[bd if bd != 'left' else 'right']; x1 = -1 - x1 if bd == 'left' else x1
    vx, vy = SPEED[d] if walk else (0, 0); lead = 1.6 if walk else 0; sp = ((-11, 5, 0), (10, 5, 3), (-4, 8, 6), (6, 7, 9)) if d != 'right' else ((12, 4, 0), (6, 6, 3), (15, 6, 6), (9, 7, 9))
    if lv == 2: sp += ((15, 4, 1), (-15, 4, 7))
    if lv == 3: sp += ((16, 4, 1), (-16, 5, 7), (0, 10, 5))
    sp = [(x + vx * lead, y + vy * lead * (1 if d != 'up' else .3), q) for x, y, q in sp]
    glow = rising(t, sp, x1, y1 + b)
    if walk: ground = steps_ahead(fr, t)
    else: ground = pool(x1, 4, 7 + 2 * lv, 2.4 + .4 * lv, lv, ((-.5, -.2),))
    return finish(body, glow, ground)
