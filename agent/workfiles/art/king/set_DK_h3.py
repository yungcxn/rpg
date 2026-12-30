# set_DK_h3.py: the king of shadow, once more: he does not walk, he pours; at 3 the smoke he sheds stands up behind him as the same king once more
from parts3_DK_h3 import *
from parts_g import turned
import set_DK_h as old
from set_DK_h2 import C2, C3, FACE
from parts2_h import trunk, arms, folds
NAME = 'the king of shadow'
LINE = 'A man of black smoke under a cold blue crown. The smoke he sheds stands up behind him, and it is the same king once more.'
LEVELS = ('A man of smoke who comes apart below the knees.', 'No feet any more: he pours over the grass, and a cape of smoke rolls off his shoulders and tears.', 'His smoke stands up as a second king with his crown and his eyes; when it has looked at you it sinks back behind him.')
FLOATS = True
OLDEYES = {'down': ((-5, -15), (-4, -14), (-3, -14), (-3, -13), (4, -15), (3, -14), (2, -14), (2, -13)), 'right': ((5, -15), (4, -14), (3, -14), (3, -13)), 'up': ()}
def first(fr, t):                                      # level 1 as he knew it, only the eyes are the player's
    q = old.dress(fr, 1, t); E = OLDEYES['right' if fr.dir == 'left' else fr.dir]
    for x, y in E: q.front[-1 - x if fr.dir == 'left' else x, y + fr.bob] = 'k'
    if t % N != 13: q.front.update(eyes(fr, 'W', 'b'))
    return q
def crowned(level, b, dx=0): g, y = ((C2, -28), (C3, -31))[level - 2]; return rows(-8 + dx, y + b, g)
DROP = ('.. y. b.', 'y. Wy yb', 'b. y. Wy Wy yb', '.. b. y. Wy yb', '.. .. b. y. Wy', '.. b. .. .y b.', '.. .. y. .b')
BODY = folds((0, 0, 'b'), (.12, .12, 'n'), (.36, .34, 'k'), (.76, .8, 'p'))
SLIM = folds((0, 0, 'n'), (.2, .2, 'k'), (.75, .75, 'p'))
def swing(t, walk, lag=0.): return math.sin(2 * math.pi * (t - lag) / 6) if walk else .5 * math.sin(2 * math.pi * (t - 2 * lag) / N)
def flow(d, level, t, walk, b, hot):                   # his cape: broad masses that leave the shoulders and tear off low, each at its own height
    f = level - 2; s1, s2 = swing(t, walk, 1), swing(t, walk, 2.6); y = -7.4 + b; ph = t / 6 if walk else t / N; W_ = 1. if walk else 0.
    ch = lambda pts, a, z, warm=False, sw=.12: smoke(chain(pts, a, z, 9, sw, ph + warm * .4), .32, warm, hot)
    if d == 'right':
        e = 3 * W_ + 2.4 * f + 1.5
        L = [ch([(-2.4, y), (-5 - .3 * e, -4.4), (-6.4 - .7 * e, -1 + s1 * .4), (-9 - 1.2 * e, 1 + .6 * s2)], 3.1, .9, True), ch([(-2.4, y - .4), (-5.4 - .3 * e, -5.6), (-7.6 - .7 * e, -3 + s1 * .5), (-10.4 - 1.1 * e, -1.6 + .7 * s2)], 2.8, .8),
             ch([(-1, -5), (-2.6, -2), (-4.4 - .5 * W_, 1), (-6 - e, 2 + .3 * s2)], 2.6, .8)]
    elif d == 'up':
        h = 3 if walk else 1; w = .7 if walk else 1
        L = [ch([(3.5, y), (6.5, -4), ((8 + f) * w + 1 + s1, -1), ((10 + f) * w + 1 + 1.4 * s2, h - 1)], 3.1, .8, True), ch([(-4.5, y), (-7.5, -4), (-(9 + f) * w - 1 + s1, 0), (-(11 + f) * w - 1 + 1.4 * s2, h + 1)], 3.1, .8),
             ch([(-.5, y - .6), (-.8, -4), (-.4 + s1 * .7, 0), (.8 + 1.4 * s2, h + 3 + f)], 3.1, .9)]
        if f: L += [ch([(2, y), (4, -3), (4.6 + s2 * .6, 0), (6 + s1, h + 1.6)], 2.4, .8, True)]
    else:
        w = 1.15 if walk else 1
        L = [ch([(4.5, y), (7, -5), ((8 + f) * w + .6 * s1, -2.4), ((10.5 + f) * w + s2, -1.6)], 2.7, .8, True), ch([(-5.5, y), (-8, -4.6), (-(9 + f) * w + .6 * s1, -.8), (-(11.5 + f) * w + s2, 1.)], 2.7, .8)]
    return over(*L)
def pour(d, t, walk, hot):                             # below the hips there is only smoke, in three tongues that push him on one after the other
    s = [swing(t, walk, k) for k in (0, 2, 4)]; ph = t / 6 if walk else t / N; back = {'down': -.6, 'up': 1.4, 'right': 0}[d] * (1 if walk else 0)
    if d == 'right': P = [([(1, -5), (1.4, -2), (2.6 + 1.6 * s[0], .4)], 2.3, 1.), ([(-1, -5), (-1.6, -2), (-3.4 + s[1], 1.)], 2.4, .8)]
    else: P = [([(2.6, -5), (3.4, -2), (5.4 + .8 * s[1], .2 + back + .7 * s[1])], 2.2, .8), ([(-3.4, -5), (-4, -2), (-5.6 + .8 * s[0], .4 + back + .7 * s[0])], 2.3, .9), ([(-.4, -5), (-.4, -2), (.6 * s[2], 1.6 + back + .7 * s[2])], 2.4, .9)]
    o = over(*(smoke(chain(p, a, z, 7, .1, ph), .34, i == 0 and d != 'right', hot) for i, (p, a, z) in enumerate(P)))
    return {p: 'k' if c == 'n' and p[1] < -1 and (p[0] + p[1]) % 5 else c for p, c in o.items()}
PUFF = ('...kk .kkbk kbnpk .kkk.', '..kk. .kbk. kbnk. knpk. .kpk. ..k..', '.kk.. kbnk. .kbnk ..kpk ..kpk .knk. ..k..', '.kk.. kbk.. .kbk. ..knk ..kpk ...k.', '.kk. knk. .kpk ..k.', 'kk. .pk ..k')
def puff(t, at_, life=11, way=(0, -1.1)):              # a piece of him that tears off, climbs, opens and is gone
    a = t % N - 3
    if not 0 <= a < life: return {}
    k = a / life; g = PUFF[min(5, int(k * 6))]; return rows(round(at_[0] + way[0] * a + 1.2 * math.sin(a * .8)) - 2, round(at_[1] + way[1] * a) - 2, g)
GHOST = {'W': 'y', 'y': 'b', 'b': 'n', 'n': 'k', 'i': 'p', 'p': 'n', 'k': 'k'}
def out(t, walk):                                      # how far the second one stands out of him: 0 behind his shoulder, 1 a step away
    if walk: return 1 + .05 * swing(t, True, 2)
    t %= N
    if t <= 3: return .06 * math.sin(math.pi * t / 3)
    if t <= 9: u = (t - 3) / 6; return u * u * (3 - 2 * u)
    if t <= 17: return 1 + .04 * math.sin(math.pi * (t - 9) / 4)
    return (1 - (t - 17) / 5) ** 1.6 if t < 22 else 0.
def second(fr, head, t, walk):                         # the smoke that stands up: his own crown, head, neck and shoulders in the tones of the night, and below them it runs back into him
    d = fr.dir; k = out(t, walk); s1, s2 = swing(t, walk, 1.5), swing(t, walk, 3); lag = _bob(fr, t) if walk else 0
    a, z = {'down': ((7, -1), (15, -4 if walk else -2)), 'up': ((7, 1), (14, 3)), 'right': ((-7, -1), (-16, -1))}[d]
    x, y = lerp(a[0], z[0], k), lerp(a[1], z[1], k) - 1.6 * math.sin(math.pi * min(1, k)) + lag; ix, iy = round(x), round(y); m = -1 if d == 'right' else 1
    hd = {p: 'k' for p in head}; hd = {p: 'b' if ((p[0] - 1, p[1]) not in hd) and p[1] > -16 + fr.bob else 'n' if (p[0] - 2, p[1]) not in hd or p[1] == -11 + fr.bob else 'p' if (p[0] + 1, p[1]) not in hd else 'k' for p in hd}
    cr = {p: GHOST[c] for p, c in crowned(3, fr.bob, -1 if d == 'right' else 0).items()}
    e = {p: c for p, c in eyes(fr, 'W', 'k').items()} if d != 'up' and (walk and t % 12 not in (5, 6) or not walk and t % N != 13) else {}
    top = move(over(inked(hd), cr, e), ix, iy - fr.bob)
    ph = t / 6 if walk else t / N; root = (2 * m, -3.5 if d != 'up' else -2); low = {'down': -.5, 'up': 3, 'right': .5}[d]
    sh = [(x, y - 10, 1.9)] + ([(x - 5.6, y - 7.6, 2.2), (x + 5.6, y - 7.6, 2.2), (x - 2, y - 7.4, 2.6), (x + 2, y - 7.4, 2.6), (x, y - 5, 2.7), (x - 6.6, y - 4.6 + .4 * s1, 1.5), (x + 6.8, y - 4.2 + .4 * s2, 1.6), (x + 7.4, y - 1.6 + .6 * s2, .9)] if d != 'right' else [(x - 2.4, y - 7.2, 2.4), (x + 1.6, y - 7.4, 2.3), (x - .4, y - 4.8, 2.5), (x - 3.6, y - 4 + .4 * s1, 1.6), (x - 4.6, y - 1.4 + .6 * s2, .9)])
    tail_ = chain([(x, y - 4), (x - .6 * m * k, lerp(-2, low, k) - 1 + .5 * s1), (lerp(x, root[0], .5), low + .4 + .6 * s2), root], 2.4, 1.3, 10, .16, ph)
    rag = chain([(x + 1 * m, y - 3), (x + 1.6 * m, y), (x + (2.6 + .8 * s2) * m, y + 2.4)], 1.7, .6, 6)
    return over(inked(smoke(sh + tail_ + rag, .32)), top)
def _bob(fr, t): return at('walk', fr.dir, t - 2).bob
def dress(fr, level, t, head):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; f = level - 2; side = d == 'right'; T = t % N; ground, front = {}, {}
    a = T % 12 if walk else T; run = (a - 7) * 2.2 if 7 <= a <= 12 else -9                      # the light: it falls, lands, runs out through the smoke on the ground
    hot = (lambda x, y: y > -2 and run - 2.5 < abs(x) - 1 < run + 1.5) if run > -9 else None
    cape = inked(flow(d, level, t, walk, b, hot)); low = inked(pour(d, t, walk, hot)); hd = {p: FACE.get(q, 'k') for p, q in head.items()}
    man = over(low, trunk(fr, SLIM if side else BODY, -4), arms(fr, 'b', 'n', 'b') if d != 'up' else {})
    if f: hd = {p: 'b' if head[p] == 'o' and p[1] == -14 + b and p[0] < 0 else c for p, c in hd.items()}
    cr = crowned(level, b, -1 if side else 0); cr = over(cr, {p: 'W' for p, q in cr.items() if q in 'yb' and 0 <= p[0] + 8 + (p[1] + 20) * .5 - (T * 1.6 - 6) < 1.8})
    twin = second(fr, head, t, walk) if f else {}
    if d == 'up': body = over(man, cape); front = over(inked(hd), cr); front = over(front, twin) if walk or out(t, walk) > .4 else front; behind = twin
    else: body = over(cape, man); front = over(inked(hd), cr); behind = twin
    if T != 3: front.update(eyes(fr, 'W', 'b'))
    if d != 'up' and a < 7:
        front.update({p: q for p, q in rows(0 if side else -1, -9 + b + a // 2, DROP[a]).items() if p in body})
    if not walk: front.update(puff(t, (-14 if d != 'right' else -13, -2), way=(-.2, -1.2)))
    if walk:                                           # what tears off him sinks together on the grass
        vx, vy = SPEED[d]
        for j in range(2):
            a = (t + j * 6) % 12
            if a < 6: r = 2.1 * (1 - a / 7) ** .6; ground.update(inked(smoke([(-4 + 7 * j - vx * a, 0 - vy * a, r), (-2 + 7 * j - vx * a, .8 - vy * a, r * .7), (-6 + 7 * j - vx * a, .4 - vy * a, r * .5)], warm=j)))
    return Look(*map(clip, (body, behind, front, {}, ground)))
new = turned(dress)
def dress(fr, level, t): return first(fr, t) if level == 1 else new(fr, level, t)
