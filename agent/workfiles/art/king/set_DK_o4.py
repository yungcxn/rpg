# set_DK_o4.py: DK_o with only the bad side of it (the user 2026-12-30: "the bad side of it fully ... with some additional mysterious shadow at the ground"): its dark half px for px, and the same turned over
from parts5_DK_l5 import *
from parts2_o import *
base = again('DK_o')
NAME = base.NAME
LINE = 'A king who has paid with all of himself: black, with pink eyes under a crown of black glass. The shadow at his feet is not his: it belongs to the one he made the bargain with.'
LEVELS = ('His shadow falls the wrong way, and it wears no crown.', 'It is far too long, and thin. When he stands still, it turns its head and lifts an arm.', 'It lays an open hand beside his foot for what he owes, waits, and pulls it back.')
GLASS = {1: dict(s='p', o='n', u='n', W='i', r='p', i='p'), 2: dict(s='i', o='p', u='n', W='e', r='p')}       # DK_o's dark crown is still half gold at 1 and 2
def dark(fr, level, t):                               # DK_o's dark half as it is, the seam taken off: from the front the right side of the picture, from behind the left
    q = base.dress(fr, level, t); b = fr.bob; px = over(q.behind, q.body); s = fr.dir == 'down'; g = GLASS.get(level, {})
    px = {p: c for p, c in px.items() if (p[0] >= 0) == s}
    return {p: g.get(c, c) if p[1] <= -16 + b else {'w': 'n', 'o': 'n', 'u': 'n'}.get(c, c) if p[1] <= fr.head[3] else c if c in 'kn' else 'k' for p, c in px.items()}
def front(fr, level, t):
    a = dark(fr, level, t); o = mirror(a); z = t + (3 if fr.act == 'walk' else 12); cut = -11 + fr.bob     # the other half of the cape hangs half a swing later, so it sways instead of blowing up, and his feet take turns
    low = mirror(dark(at(fr.act, fr.dir, z % N), min(level, 2), z % N)); o = {**{p: c for p, c in o.items() if p[1] <= cut}, **{p: c for p, c in low.items() if p[1] > cut}}     # at 3 one slow tail, not two: two would be wings
    neck = {(x, y): 'k' for x in range(-4, 4) for y in range(-13 + fr.bob, -9 + fr.bob)} if fr.dir == 'up' else {}         # from behind DK_o shows grass between hair and cape
    px = over(neck, o, a); return over({(x, y): 'k' for x in range(-3, 3) for y in range(-9, 1) if any((i, y) in px for i in range(x - 5, x)) and any((i, y) in px for i in range(x + 1, x + 6))} if fr.dir == 'up' else {}, px)
def lights(px, b, t): return {p: 'e' for p, c in px.items() if c == 'i' and p[1] < -16 + b and 0 <= p[0] - p[1] * .5 - 1.1 * (t % N - 6) < 2}     # at 3 a pale light goes through the glass once
def side(fr, level, t):                               # DK_o's left side is all debt already: the same without the line of wine and gold down its front
    late = at(fr.act, 'left', (t - 1) % N if fr.act == 'walk' else (t - 2) % N); f, b, walk = level - 1, fr.bob, fr.act == 'walk'; wv = base.tail(t, fr.act, level)[0]; sl = hang(late, t - 1.5, 1.8); pull = 2.5 if walk else 0
    s2 = lambda v: -abs(sl(v)) - pull * v * 1.2
    cape = cloth([(-10, -4, -1), (-8, -5, -1), (-4, -6 - f, -1), ((-1, 1, 3)[f], (-8, -14, -18)[f] - round(wv * f * 1.2), (-3, -3, -7)[f])], lambda u, v, x, y: 'n' if abs(u - .35 - .1 * v) < .07 and v > .2 else 'k', s2, b)
    chest = cloth([(-10, -1, 1), (-9, -1, 2), (-5, -1, 1), (-2, -2, 2)], lambda u, v, x, y: 'k', bob=b); swing = round(STRIDE[(t - 1) % 6] * .7) if walk else 0
    arm = {(-3 + round(swing * j / 5) + i, -9 + j + b): c for j in range(6) for i, c in enumerate('knkk')}
    hd = {p: 'i' if c == 'W' else 'k' if level > 1 else {'w': 'k', 'o': 'n', 'u': 'n'}.get(c, 'k') for p, c in head(fr).items()}
    if level > 1: hd.update({(-4, -13 + b): 'e', (-3, -13 + b): 'i', (-4, -14 + b): 'p'})
    g = GLASS.get(level, {}); cr = {p: g.get(c, c) for p, c in base.crown(level, b, 'left').items()}
    return over(turn(over(turn({p: 'k' for p in feet(late)}), chest, cape, arm)), hd, cr)
def lies(d, level, t, walk):                          # the shadow on the grass: it begins at his feet as every shadow does, but it is a thin man's, and it keeps its own time
    tall = (24, 32, 37)[level - 1]; U = (.866, -.5) if d == 'up' else (-.866, .5); V = (-.5, -.866)
    kw = dict(stride=.8 * math.sin(2 * math.pi * t / 6) if walk else 0); hand = {}
    if level == 1: kw['nod'] = 1.6 * hold(t, 9, 13, 18, 22)
    if level == 2: kw['lift'] = (.5 if d == 'up' else .5) * hold(t, 6, 13, 17, 20); kw['nod'] = -1.6 * hold(t, 4, 7, 18, 22)
    if level == 3:
        k = hold(t, 2, 12, 19, 22); wide = hold(t, 10, 14, 18, 21); E, H, way = ((28, -1), (22, 3), -1) if d == 'up' else ((-15, 18), (-7, 14), 1)
        if k > 0: kw['out'] = (E, H, k)
    L, w = thinman(U, V, tall, **kw); o = flatshade(mask(L), U, tall)
    if level == 3 and k > .5: o.update(laidhand(w[0], w[1], wide, way))
    return o
def dress(fr, level, t):
    if fr.dir == 'right':
        q = dress(at(fr.act, 'left', t), level, t); return Look(*(mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)))
    d, walk = fr.dir, fr.act == 'walk'; px = side(fr, level, t) if d == 'left' else front(fr, level, t); q = done(Look(px))
    if level == 3: q.body.update(lights(q.body, fr.bob, t))
    g = lies(d, level, t, walk)
    if level > 1: g.update((p, c) for p, c in prints(fr, t, lambda a: '.kkk kkkk .kk.' if a < .35 else '.kpk kkkp .pk.' if a < .7 else '.p.. ..ki .i..', 5, ((0, 3), (3, -3))).items() if d != 'down' or p[1] > -20)
    q.ground = clip(g); return q
