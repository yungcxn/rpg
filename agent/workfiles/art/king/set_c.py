# set_c.py: the shepherd king: a fleece mantle, plain clothes, a hammered crown. level 1 short curls, 2 long locks in two tiers with horn clasps, 3 the golden fleece down to the ground
from parts_c import *
NAME = 'the shepherd king'
LINE = 'A mountain king in a huge warm fleece over plain clothes, with a heavy hammered crown of few broad teeth. At the top the fleece itself is gold.'
LEVELS = ('a short curly fleece round the shoulders, three broad teeth', 'long shaggy locks in two tiers, gold ram horns as clasps, four teeth and an amber stone', 'the golden fleece down to the ground, it shines and loses glowing tufts, a tall crown')
C1 = '''kkk...kkk...kkk
kWsk.kWsok.ksok
kssk.kWsok.kouk
kssskkssokksouk
kWssssssooooouk
kWsossssooououk
.kksssssoooukk.
...kkkkkkkkk...'''
C2 = '''.kkk...kkk...kkk.
kWssk.kWssk.kssok
kWsok.kWsok.ksouk
.kWk...kWk...kok.
.kWskkkWsokkksok.
.kWssssWrssooouk.
.kssssorroooouuk.
..kksssoooooukk..
....kkkkkkkkk....'''
C3 = '''........k........
kk.....kWk.....kk
kWk...kWssk...kok
kWsk.kWssook.kouk
kWssk.kWsok.ksouk
kWssskksWokksoouk
kWsssssWrrosooouk
kWWssssrrwooooouk
kssossssoooouoouk
.kksssssoooouukk.
...kkkkkkkkkkk...'''
CB = {1: C1, 2: C2.replace('Wrs', 'sss').replace('orro', 'ssso'), 3: C3.replace('Wrro', 'ssso').replace('rrw', 'sso')}
TUNIC = 'uuuuuwww uuuuuwww uuuuuwww sosoouuw uuuukwww kuuukwwk'
CURL1 = '.WWW. WWWsW WsuWs WsWss .uuu.'
LOCK = 'WWs. WWsu WWsu .Wsu .Wsu ..su ..u.'
GCURL = '.sWs. sWWso ssosW sosoo .ouu.'
WARM = {'W': 's', 's': 'u', 'u': 'w'}
COPPER = {'W': 's', 's': 'o', 'o': 'u', 'u': 'w'}
PIN = {1: '.kkk. kWsok ksouk .kkk.', 2: '.kkkkkkkk. kWsooooouk ksosssouuk .kkkkkkkk.', 3: '..kkkk.. .kWssok. kWsWrsok ksorwouk .ksoouk. ..kkkk..'}
def curls(edge, top, bot, t, fr, level, amp):
    if level == 1: return {p: c for p, c in wool(edge, top, bot, t, fr, BALL, PLANES, sy=4, amp=amp).items() if p[1] < -1 - (p[0] * 3 % 5 > 3)}
    if level == 2:
        o = wool(edge, top + 2, bot - 3, t, fr, LOCK4, sx=4, sy=4, amp=amp, jag=1, cut=(.42, 1.05)); y1 = max(y for _, y in o)
        o = {(x, y): {'W': 's', 's': 'o'}.get(c, c) if y > y1 - 3 else c for (x, y), c in o.items()}      # the tips have turned to gold
        o.update(wool(lambda y: (edge(y)[0] + 1, edge(y)[1] - 1), top, top, t, fr, BALL, amp=0)); return o
    o = wool(edge, top + 3, bot - 6, t, fr, RING, GOLDS, sx=4, sy=3, amp=amp, jag=1, cut=(.25, .8)); o.update(wool(lambda y: (edge(top)[0], edge(top)[1]), top, top, t, fr, BALL, amp=0)); return o
FLOCK = ('.W. WWs .u.', 'WW. sWs .u.', '.W. su.', 's.. .u.')
EMBER = ('.W. sWs oso .o.', '.W. ss. .o.', 's. so', 'o. .u')
def crown(level, d, b):
    g = (C1, C2, C3)[level - 1] if d == 'down' else CB[level]; r = g.split(); w = len(r[0]); return rows(-(w // 2) - 1 + (d == 'right') * 0, -16 - len(r) + b, g)
def dress(fr, level, t):
    if fr.dir == 'left':
        q = dress(kingkit.at(fr.act, 'right', t), level, t); m = Look(*[mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)]); h = headpx(fr); k = {p for p in m.body if p[1] <= fr.head[3]}
        m.body = {**{p: c for p, c in m.body.items() if p not in k}, **h}; return seal(m, fr)
    b = fr.bob; d = fr.dir; walk = fr.act == 'walk'; br = 0 if walk else (1 if (t // 4) % 2 else 0)
    body = swap({p: c for p, c in fr.px.items()}, 'r', 'w'); behind, front, glow, ground = {}, {}, {}, {}
    G = level == 3; dk = WARM; pal = None
    T = 'Wsuw' if level < 3 else 'Wsou'; face = {p for p in headpx(fr) if fr.part[p] != 'ink'}; dr = walk * (1 + (t % 6 in (1, 2, 3)))
    if d == 'down':
        if level == 1: fl = curls(lambda y: (-8 - (y > -8), 7 + (y > -8)), -11, -4, t, fr, level, .6)
        elif level == 2: fl = curls(lambda y: (-9 - (y > -7), 8 + (y > -7)), -11, -2, t, fr, 2, 1.)
        else: fl = curls(lambda y: (-9 - max(0, y + 7) * .25, 8 + max(0, y + 7) * .25), -12, 1, t, fr, level, 1.)
        for p, c in rows(-4, -8 + b, TUNIC).items(): body[p] = c
        w0 = {1: 0, 2: 1, 3: 1}[level]
        for p in [p for p in fl if p[1] > -5 - w0 + b and -4 - (p[1] > -3) <= p[0] <= 3 + (p[1] > -3)]: del fl[p]     # open below the clasp
        for p in [p for p in fl if p[1] > {1: -2, 2: -1, 3: 0}[level] - (p[0] * 5 % 3 > 1)]: del fl[p]
        front = rim(fl)
        for p in [p for p in front if p in face or p[1] < -11 + b and -7 <= p[0] <= 6]: del front[p]
        g = rows(0, 0, PIN[level]); w = max(x for x, _ in g) + 1; stamp(g, front, -(w // 2) - (w % 2), -9 + b + (level == 1))
    elif d == 'up':
        if level == 1: fl = curls(lambda y: (-8 - (y > -9), 7 + (y > -9)), -12, -3, t, fr, level, .8)
        elif level == 2: fl = curls(lambda y: (-9 - (y > -7), 8 + (y > -7)), -12, -1, t, fr, 2, 1.)
        else: fl = curls(lambda y: (-8 - max(0, y + 9) * .02 + (y > 0), 7 + max(0, y + 9) * .02), -12, 1, t, fr, level, 1.4)
        front = rim(fl)
        for p in [p for p in front if p[1] < -12 + b]: del front[p]
        body = {p: c for p, c in body.items() if p[1] <= fr.head[3] + 1 or p[1] > -4}
    else:
        if level == 1: fl = curls(lambda y: (-7 - (y > -8) * (1 + (dr > 1)), 2), -12, -3, t, fr, level, .6)
        elif level == 2: fl = curls(lambda y: (-9 - (y > -7) * dr, 2), -12, -1, t, fr, 2, 1.)
        else: fl = curls(lambda y: (-8 - max(0, y + 8) * .3 - (y > -7) * (2 + dr), 1 - (y > -7)), -12, 1, t, fr, level, 1.)
        for p in [p for p in fl if p[0] > -3 + (level < 3) and p[1] > -4 + (p[0] < -1) or p[1] > 1]: del fl[p]
        front = rim(fl)
        for p in [p for p in front if p in face or p[1] < -12 + b]: del front[p]
    c = crown(level, d, b); front.update(c)
    for p in [(x, y) for x in range(-9, 8) for y in range(-24, -12) if (x, y) not in front and (x, y) not in body and sum((x + i, y + j) in c for i, j in N4) > 3]: front[p] = 'k'
    if level > 1: glow.update(glint(c, t, 0, 'so', 'W', 1.3 if level == 3 else .8, speed=2.6))
    bk = {'down': 0, 'up': 0, 'right': -1}[d] * (1 + walk)
    if level == 2: glow.update(motes(t, FLOCK, [(-13, -4, 0), (11, -5, 9), (-10 if bk else 10, -8, 17)] if not bk else [(-12, -4, 0), (-12, -7, 9), (-11, -1, 17)], 10, .5, .3 * bk))
    if level == 3:
        glow.update(motes(t, EMBER, [(-14, -3, 0), (12, -5, 5), (-13, -9, 11), (13, -1, 16), (-15, 0, 20)] if not bk else [(-15, 0, 0), (-12, -8, 5), (-16, -3, 10), (-11, -11, 15), (-17, 1, 20)], 11, .9, .5 * bk))
        glow.update(glint({p: q for p, q in front.items() if p not in c}, t, 4, 's', 'W', .8, 1.1, speed=2.2))
        ground = litgrass(t, [(-15, 1), (12, 0), (-12, 5), (9, 5), (-2, 7), (14, -4)] if not bk else [(-17, 4), (6, 1), (-9, 7), (1, 5), (9, -2), (-18, -1)])
    return seal(Look(body, behind, front, glow, ground), fr)
