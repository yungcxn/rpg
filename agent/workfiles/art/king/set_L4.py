# set_L4.py: three crowns: gold on the head, silver on the shoulders, copper round the hips; each rides on its own, and they clap down one, two, three
from parts3_L10 import keys
from parts3_L4 import *
NAME = 'three crowns'
LINE = 'One crown on the head, one on the shoulders, one round the waist.'
LEVELS = ('A gold crown on his head, and a small silver one round his neck.', 'The silver crown has grown and lies on both his shoulders.', 'A third crown of copper hangs round his hips, and three flags hang out of it.')
def pair(*l): return [*l, *((-x - w, w, h) for x, w, h in l if x + w <= 0)]    # teeth of the left side, turned over to the right
def bounce(t, start, high, land):                      # up, held, down hard, one small hop
    if not start <= t < land + 3: return 0
    if t < land - 1: return round(high * quick((t - start + 1) / 3))
    return high // 2 if t == land - 1 else 0 if t == land else 1 if t == land + 1 and high > 1 else 0
def lifts(fr, lv, t):                                  # head, shoulders, hips: how high each hangs now
    if fr.act == 'idle': return bounce(t, 4, 1, 11), bounce(t, 5, 1 + (lv > 1), 14), bounce(t, 6, 2, 17)
    k = t % 6; return (0, 0, 0, 1, 0, 0)[k], (1, 0, 0, 1, 1, 0)[k - 1], (1, 1, 0, 0, 1, 1)[k - 2]
def rock(t, land, a): return keys(t, (land - 1, 0), (land, a), (land + 2, -.75 * a), (land + 4, .5 * a), (land + 6, 0))   # it lands on one side, rolls to the other, comes to rest
def tilts(fr, lv, t):
    if fr.act == 'idle' and lv == 3: return .6 + rock(t, 14, 1.4), rock(t, 17, 2.2)
    if fr.act == 'idle': return .6 * wave(t, 1, .1), .6 - .8 * wave(t, 1, -.1)
    return 1.1 * wave(t, 4, -.1), 1.4 * wave(t, 4, -.3)
def crowns(fr, lv, t, s):
    (a0, a1, a2), (g1, g2) = lifts(fr, lv, t), tilts(fr, lv, t); side_ = s == 'right'; nod = 1.6 if side_ else 0
    H = {1: pair((-7, 3, 4), (-2, 4, 4)), 2: pair((-7, 3, 5), (-3, 2, 3), (-2, 4, 6)), 3: pair((-8, 3, 7), (-4, 3, 5), (-1, 2, 7))}[lv]; H = [q for q in H if q[1] != 2] if lv == 1 else H
    head = ring(-.5, -18, 7 if lv < 3 else 8, 1, H, 'gold', 'r', rock(t, 11, 1.1) if lv == 3 and fr.act == 'idle' else 0, 2 if lv < 3 else 3, .5)[1]; F = s != 'up'
    if lv == 1: sh = ring(-.5, -8, 9, 2, pair((-9, 3, 3), (-5, 3, 2)), 'silver', 'r', g1 + nod)
    else: sh = ring(-.5, -9 - 2 * (lv == 3), 11, 3, pair((-11, 3, 6), (-7, 4, 4)) if F else pair((-11, 3, 5), (-7, 4, 4), (-2, 4, 3)), 'silver', 'r', g1 + nod * (.4 if lv == 3 else 1))
    if F: sh[1].update({(x, y + (7, 8, 5)[lv - 1]): c for (x, y), c in rows(-1, -14, 'sr oW').items()} if s == 'down' else {})
    hp = ring(-.5, -5, 14, 4, pair((-14, 3, 4), (-10, 4, 3), (-5, 4, 3)), 'copper2', 'y', g2 + (nod * .6 or 1 * (s == 'down'))) if lv == 3 else ({}, {})
    return move(head, 0, -a0), [move(q, 0, -a1) for q in sh], [move(q, 0, -a2) for q in hp]
def swing(fr, t, k, a): return a * k * wave(t, 4 if fr.act == 'walk' else 1, -.22 * k)
def bent(fr, t, k, a, lag=0): return (2.2 * k ** 1.3 * a + swing(fr, t - lag, k, a * .25)) if fr.act == 'walk' else swing(fr, t - lag, k, .5)
def cape(fr, lv, t, s):
    w = (8.5, 11, 8)[lv - 1]; y1 = (1, 3, -2)[lv - 1] + (s == 'up') - fr.bob; pat = 'rrrwrrrwrrww'
    edge = (lambda u: round(1.6 * (1 - u))) if s == 'right' else lambda u: round(2.4 * abs(2 * u - 1) ** 2)
    def tone(u, q, x, y):
        k = y1 - edge(u) - y
        if k < lv: return ('W' if u < .5 else 'y') if k == 0 and lv == 1 else 'WWWWyyb'[int(u * 6.9)] if k < 2 else 's'
        return pick(pat, u)
    if s == 'right': return sheet(-9, y1, lambda q: -5 - (w - 4) * q ** .8 - bent(fr, t, q, 1. if lv < 3 else 1.5), lambda q: 0 - 1.5 * q - .6 * bent(fr, t, q, 1.), tone, edge)
    f = lambda q: swing(fr, t, q, .9 if lv == 1 else 1.4); return sheet(-9, y1, lambda q: -6 - (w - 5) * q ** .7 + f(q), lambda q: 5 + (w - 5) * q ** .7 + f(q), tone, edge)
LANDS = ('WWWyWWyb', 'rrrwrrww', 'ybbbnbbn')
def flags(fr, t, s):                                   # three lands hang from the hips: white, wine, blue
    o = {}; put = dict(down=((-10.5, -13, 7, 7), (-.5, -.5, 12, 4), (9.5, 12, 7, 7)), up=((-9.5, -11, 7, 8), (-.5, -.5, 8, 11), (8.5, 10, 7, 8)), right=((-10, -13, 7, 4), (-4, -6, 7, 5)))[s]
    for i in (0, 2, 1) if s == 'up' else (1, 0, 2) if s == 'down' else (1, 0):         # from the side the third is behind his legs
        xa, xb, w, y1 = put[i]; y1 -= fr.bob; walk = fr.act == 'walk'; f = (lambda q, i=i: -bent(fr, t, q, 2., i)) if s == 'right' else (lambda q, i=i: swing(fr, t - i, q, 1.6))
        def tone(u, q, x, y, i=i, y1=y1): return 's' if y1 - round(2.2 * (1 - abs(2 * u - 1))) - y == 0 else pick(LANDS[i], u)
        o = {**o, **rim(sheet(-5, y1, lambda q: xa - w / 2 + (xb - xa) * q + f(q), lambda q: xa + w / 2 + (xb - xa) * q + f(q), tone, lambda u: round(2.2 * (1 - abs(2 * u - 1)))))}
    return o
def hands(fr, t, s, a):                                # he holds the third one up: cuff, fingers over its rim
    if s == 'up': return {}
    g = 'Wyy sso soo'; q = rows(1, -6, g) if s == 'right' else stack(rows(-8, -6, g), rows(5, -6, g)); return move(rim(q), 0, -a)
def sparks(fr, lv, t):                                 # one, two, three: a chip off each edge as it lands
    o = {}; idle = ((11, 9, -17, 'gold'), (14, 12, -10, 'silver'), (17, 15, -6, 'copper'))[:lv] if fr.act == 'idle' else ((3, 12, -10, 'silver'), (15, 15, -6, 'copper' if lv == 3 else 'silver'))[:lv]
    for i, (b, x, y, m) in enumerate(idle):
        a = (t - b) % N; side = (1, -1, 1)[i]
        if a < 6: dx, dy = drift(fr, a) if fr.act == 'walk' else (0, 0); o |= move(chips(x if side > 0 else -1 - x, y, a, m, side), round(dx * .6), round(dy * .6))
    return keep(o)
def dress(fr, lv, t):
    d, b = fr.dir, fr.bob; s = 'right' if d == 'left' else d; up = lambda p: move(p, 0, b); hd, (sb, sf), (hb, hf) = crowns(fr, lv, t, s); L3 = lv == 3; bt = move(boots(fr, s, *('uwn' if L3 else 'rwn')), 0, 1)
    man = up(front(fr, '.nnnnnnk. .bbbbbbnk. .bbbbbnnk. .bbsbbnnk. .bbbbbnnk. ' + ('.bbbbnnk. .bbbbnn. .bbbbnn.' if L3 else '.bbsbbnnk. .ssssoo. .bbbbnn.'), 'bn bn bn ss oo', 'nk nk nk oo ou')) if s != 'right' else up(side(fr, '.nnnn. nbbbbn nbbbbn nbbbbn nbbbbn nbbbbn ' + ('nbbbbn' if L3 else 'ssssoo') + ' nbbbbn', 'bn', cuff='s'))
    sf, hf = (gleam(sf, t, 18), gleam(hf, t, 19)) if lv > 1 else (sf, hf); cp = up(cape(fr, lv, t, s)); fl = up(flags(fr, t, s)) if lv == 3 else {}
    ls = [bt, man, up(hb), cp, up(hf), fl, up(hf), up(sf)] if s == 'up' else [up(hb), fl, cp, bt, man, up(hf), up(sf)]
    cr = up(gleam(hd, t, 17) if lv > 1 else hd)
    if L3 and s != 'up': ls.insert(-1, up(hands(fr, t, s, lifts(fr, lv, t)[2])))
    if d == 'left': ls = turned(ls)
    body = stack(*map(keep, ls)); body.update(headpx(fr)); body.update(rim(cr)); return Look(close(body), glow=sparks(fr, lv, t), ground={p: c if s != 'right' else 'l' for p, c in lit(fr, t).items()} if L3 else {})
