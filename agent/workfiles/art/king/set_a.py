# set_a.py: a father's crown: crimson robe, ermine, a train that drags, the old king's crown sunk onto his brow
from parts_a import *
NAME = "father's crown"
LINE = "A boy in the old king's things: crimson robe, white ermine and a train that drags after him, the great crown sunk so low that he looks out from under it."
LEVELS = ('An open crown with rubies, a short ermine cape, the robe just touches the ground.',
    'A taller crown with pearls and a red cap in it, the train drags with an ermine hem, a glint runs round the gold.',
    "The closed crown of the whole realm with four gold arches, a train as long as he is tall, gold woven in; the crown's light lies on hair and fur and gold dust falls from the cloth.")
CROWN = {1: ('''
.......kk.......
.k....kWsk....k.
kWk...ksuk...kuk
ksk..kssouk..kuk
kssk.ksrrok.ksuk
kWsskorWwroksouk
kkssssoosssouukk
.kkuuoooooouukk.
...kkkkkkkkkk...'''), 2: ('''
.......kk.......
......kWyk......
.kk...kyyk...kk.
kWykkkkskkkkkWyk
kyykrrssurrwkyyk
.kskrrksukrwksk.
kssukrsskurkssuk
ksssksbbskkssouk
kWsssobWbnosouuk
kssrsssbbssorouk
kkssssoosssouukk
.kkuuoooooouukk.
...kkkkkkkkkk...'''), 3: ('''
.......kk.......
......kWsk......
......kouk......
....kkkkkkkk....
..kkssrksrsskk..
.kWskrrksrrksuk.
.kskrrrksrrwkuk.
kksskrrksrwksukk
kWskskrssrksksuk
kssssskssksssouk
kWsrrssbbssrrouk
kssrwsbWbnsrwuuk
kkssssobnosouukk
.kkuuoooooouukk.
...kkkkkkkkkk...''')}
def crown(fr, lv, t, b):
    g = CROWN[lv].split(); px = rows(-8, -15 - len(g), '\n'.join(g)); d = fr.dir
    if d != 'down': px = {p: ({'r': 'n', 'w': 'n', 'W': 'y'}.get(c, c) if lv == 1 and p[1] > -20 and abs(p[0] + .5) < 2.5 else c) for p, c in px.items()}
    if lv > 1: px = glint(px, t, 2, 2 if lv == 2 else 1.6, 2 if lv == 2 else 3)
    return move(px, {'down': 0, 'up': 0, 'right': -1, 'left': 1}[d], b + (0 if d == 'down' else -1))
RED = 'rrrrrwwrrrrrwwwrrrwwww'
FRONT = {1: '''
....kkkkkkkk....
...kWWWWWWWWyk..
..kWWkWWWWkWWyk.
..kWWWWssWWWWyk.
.kyWkyWuuWykWyyk
.krkkkyuuykkkkwk
.krrrwkuskrrrwwk
.krrwkwwuwkrrwwk
.krrwkwuuwkrrwwk
.krrwkwwuwkrrwwk
.ksssksssouksuuk
..kkkkkkkkkkkkk.''', 2: '''
....kkkkkkkk....
..kkWWWWWWWWkk..
.kWWWkWWWWkWWyk.
.kWWWWWssWWWWyk.
kWWkWWsbbuWWkWyk
kWWWWWWuuWWWWWyk
kyykyyyuuyyyykyk
.krkkkyuuykkkkk.
.krrskwuswkrruk.
.krrskwuuwkrruk.
.kWWWksssoukWyyk
..kkkkkkkkkkkkk.''', 3: '''
...kkkkkkkkkk...
.kkWWWWWWWWWWkk.
kWWWkWWWWWWkWWyk
kWWWWWWssWWWWWyk
kWkWWWsbbuWWWkyk
kWWWWWsnbuWWWWyk
kWWWkWWuuWWkWyyk
kyWWWWykkyWWWyyk
.kyykyssuukyyyk.
.krskssuuukkruk.
.krsksWsuuokruk.
.kWWkssssssukyyk
..kkkkkkkkkkkkk.'''}
SIDE = {1: '''
...kkkkkk..
..kWWWWWk..
.kWWkWWWyk.
.kWWWWWkyk.
.kWkWWWWyk.
.kyWWkWyyk.
.krkyyykuk.
.krrrrwkuk.
.krrrWwkuk.
.krrkookuk.
.krrrkkwuk.
.kkkkkkkkk.''', 2: '''
...kkkkkk..
..kWWWWWk..
.kWWkWWWyk.
kWWWWWWkyk.
kWkWWkWWWyk
kWWWWWWWyyk
kyWWkWWkyyk
.kyyyyyyyk.
.krskkkkuk.
.krsWykwuk.
.krrkokwuk.
.krrrkkssk.
.kkkkkkkkk.''', 3: '''
..kkkkkkk..
.kWWWWWWWk.
kWWWkWWWWyk
kWWWWWWWkyk
kWkWWkWWWyk
kWWWWWWWWyk
kWWWkWWWkyk
kyWWWWWWyyk
.kyykyyyyk.
.krsWWykuuk
.krrkookusk
.krrrkkssuk
.kkkkkkkkk.'''}
def train_front(lv, t, walk):
    if lv == 3:                                                                                   # it comes round his left and lies before him; walking it trails wide on both sides
        a, z, top, bot = (-16, 15, ((-16, 0), (-13, -3), (-7, -8), (6, -8), (12, -3), (15, 0)), ((-16, 1), (-13, 2), (-4, 2), (5, 2), (11, 3), (15, 1))) if walk else (-11, 18, ((-11, 0), (-9, -3), (-7, -7), (6, -7), (10, -4), (15, -1), (18, 1)), ((-11, 1), (-9, 2), (-3, 2), (3, 3), (9, 5), (14, 5), (18, 3)))
        px = flow(a, z, top, bot, 'rrrrrwwrrw'); out = lambda x, y: y > curve(bot, x) - 3 or x < a + 5 or x > z - 5
        for x, y in px:
            f = (x - (x > 0) * (y + 4) * .8 + (x < 0) * (y + 4) * .8) % 7
            px[x, y] = 'w' if f < 2 or abs(x) < 8 and y < 1 else 'r'
        r = rim(px, 2, out); px.update({p: 's' if p[0] < 4 else 'u' for p in rim(px, 3, out) - r}); fur(px, r, [p for p in r if (p[0] * 2 + p[1] * 3) % 9 == 0])
        return inked(colshift(px, lambda x: (.8 if walk else .5) * math.sin(2 * math.pi * t / N * (4 if walk else 1) - abs(x) * .35) * min(1, max(0, (abs(x) - 8) / 5))))
    if lv == 1: L, R, top, end = ((-7, -7), (-3, -10), (1, -11)), ((-7, 6), (-3, 8), (1, 10)), -7, 1
    elif lv == 2: L, R, top, end = ((-8, -6), (-3, -10), (1, -12)), ((-8, 5), (-3, 9), (1, 11)), -8, 1
    px = drape(top, end, L, R, 'rrrrwwrrrrwwww' + 'wwwrrrrwwrrwww')
    if lv > 1:
        r = rim(px, 1 if lv == 2 else 2, lambda x, y: y > -5)
        if lv == 3: px.update({p: 's' if p[0] < 0 else 'u' for p in rim(px, 3, lambda x, y: y > -4) - r})
        fur(px, r, [p for p in r if (p[0] * 3 + p[1]) % 9 == 0])
    k = 2 * math.pi
    return inked(rowshift(px, lambda y: (.9 if walk else .5) * lv / 2 * math.sin(k * t / N * (4 if walk else 1) - y * .5) * (y > -5)))
def train_back(lv, t, walk):
    end = {1: 5, 2: 8, 3: 12}[lv]; hw = {1: 9, 2: 11, 3: 13}[lv]
    px = drape(-9, end, ((-9, -6), (-3, -8), (1, -hw + 1), (end - 1, -hw), (end, -hw + 2)), ((-9, 5), (-3, 6), (1, hw - 2), (end - 1, hw - 1), (end, hw - 3)), 'orrrrwwrrrrrrwwrrrrwwwww')
    r = rim(px, 1 if lv < 3 else 2, lambda x, y: y > (-1 if lv > 1 else end - 1))
    if lv == 3:
        px.update({p: 's' if p[0] < 2 else 'u' for p in rim(px, 4, lambda x, y: y > 1) - rim(px, 3, lambda x, y: y > 1)})
        for x, y in ((-6, 4), (0, 5), (5, 4), (-1, -2)): px.update(rows(x, y, '.s.\nsWu\n.u.'))
    if lv == 2: px.update({p: 's' if p[0] < 2 else 'u' for p in rim(px, 3, lambda x, y: y > 0) - rim(px, 2, lambda x, y: y > 0)})
    fur(px, r, [p for p in r if (p[0] * 3 + p[1] * 2) % 10 == 0])
    for (x, y), c in list(px.items()):
        if y == 1 and lv > 1 and c == 'r': px[x, y] = 'w'                                         # where it breaks onto the ground
    k = 2 * math.pi; a = (1.3 if walk else .6)
    return inked(rowshift(px, lambda y: a * math.sin(k * t / N * (4 if walk else 1) - y * .42) * min(1, max(0, (y + 5) / 6))))
CAPE = {1: '''
....kkkkkkkk....
...kWWWWWWWyk...
..kWWWkWWWWWyk..
..kWkWWWWkWWyk..
.kWWWWWkWWWWWyk.
.kyWWkWWWWkWyyk.
..kyyyyyyyyyyk..
...kkkkkkkkkk...''', 2: '''
....kkkkkkkk....
...kWWWWWWWyk...
..kWWWkWWWWWyk..
.kWWWWWWWkWWWyk.
.kWWkWWWWWWWWyk.
.kWWWWWkWWWkWyyk
kWWkWWWWWWWWWWyk
kyWWWWkWWWkWWyyk
.kyyyyyyyyyyyyk.
..kkkkkkkkkkkk..''', 3: '''
....kkkkkkkk....
..kkWWWWWWWykk..
.kWWWWkWWWWWWyk.
.kWkWWWWWWkWWyk.
kWWWWWWWkWWWWWyk
kWWWkWWWWWWWkWyk
kWWWWWWkWWWWWWyk
kyWkWWWWWWkWWyyk
kyyWWWkWWWWWyyyk
.kkyyyyyyyyyykk.
...kkkkkkkkkk...'''}
def train_side(lv, t, walk):
    n = {1: -11, 2: -16, 3: -23}[lv]
    top = ((n, 0), (n + 2, -2), (-9, -3), (-6, -6), (-4, -9), (0, -9)) if lv > 1 else ((n, -1), (-6, -4), (-4, -9), (0, -9))
    px = flow(n, 0, top, ((n, 1), (n + 3, 2), (-6, 2), (-3, 1), (0, 0)), 'rrwrrwrrwww')
    r = rim(px, 1 if lv < 3 else 2, lambda x, y: x < n + (3 if lv < 3 else 4) or (y > 0 and x < -4))
    if lv > 1: px.update({p: 'u' if p[1] > -1 else 's' for p in rim(px, 2 if lv == 2 else 3, lambda x, y: x < -6 and y > -2) - r - rim(px, 1 if lv == 2 else 2, lambda x, y: x < -6)})
    fur(px, r, [p for p in r if (p[0] + p[1] * 2) % 5 == 0])
    k = 2 * math.pi
    return inked(colshift(px, lambda x: (-.2 if walk else 0) + (.95 if walk else .55) * math.sin(k * t / N * (4 if walk else 1) + x * .33) * min(1, max(0, (-x - 5) / 8))))
def light(px, fr):                                                                                # level 3: the crown's light on his hair, never on the face
    return {p: 'o' if c == 'u' and fr.part.get(p) == 'hair' and p[0] < 1 else c for p, c in px.items()}
def dust(t, d, walk):                                                                             # level 3: flakes of gold off the train: born, turning, gone
    px = {}; vx, vy = SPEED[d] if walk else (0, 0)
    for i in range(4):
        a = (t + i * 6) % N
        if a > (5 if walk else 8): continue
        x0, y0 = dict(down=((-14, -2), (13, -1), (-11, 1), (11, 2)), up=((-9, 8), (8, 11), (-4, 12), (6, 5)), right=((-15, -3), (-20, -1), (-12, -4), (-18, -2)))[d][i]
        x, y = round(x0 - vx * a * .5), round(y0 - (vy * .5 * a) - a * .7)
        px.update(rows(x, y, ('sW\nus', '.s\nsu\nk.', 'su\nk.')[a // (2 if walk else 3)]))
    return px
def dress(fr, lv, t):
    if fr.dir == 'left':
        q = dress(at(fr.act, 'right', t), lv, t); hd = move(headpx(fr), 0, 0 if fr.act == 'walk' or t % 12 not in (7, 8, 9, 10) else 1); q2 = Look(mirror(q.trunk), mirror(q.behind), {**(light(hd, fr) if lv == 3 else hd), **mirror(q.crown), **mirror(q.over)}, mirror(q.glow), mirror(q.ground)); return seal(q2)
    d, walk = fr.dir, fr.act == 'walk'; br = 0 if walk or t % 12 not in (7, 8, 9, 10) else 1; b = fr.bob + br; hd = headpx(fr); hd = light(hd, fr) if lv == 3 else hd; hd = move(hd, 0, br); cr = crown(fr, lv, t, b); over = {}
    feet = {}
    if walk:
        if d == 'down': feet = rows(-5 if fr.i < 3 else 1, 0, 'kwwk\n.kk.')
        elif d == 'right': feet = {**rows(-3 + STRIDE[fr.i], -LIFT[fr.i], 'kwwwk\n.kkk.'), **rows(-3 - STRIDE[fr.i], -LIFT[(fr.i + 3) % 6], 'kkkkk')}
    elif d == 'down': feet = rows(-5, 0, 'kwwk..kwwk\n.kk....kk.')
    elif d == 'right': feet = rows(-1, 0, 'kwwwk\n.kkk.')
    if d == 'down':
        g = FRONT[lv].split(); body = {**feet, **rows(-8, 1 - len(g) + 0, '\n'.join(g))}; top = {p: c for p, c in body.items() if p[1] <= -5}; body = {**{p: c for p, c in body.items() if p[1] > -5}, **move(top, 0, b)}; behind = train_front(lv, t, walk)
    elif d == 'up': body = train_back(lv, t, walk); behind = {}; g = CAPE[lv].split(); over = move(rows(-8, -13, '\n'.join(g)), 0, b)
    else:
        g = SIDE[lv].split(); body = rows(-6, 1 - len(g), '\n'.join(g)); body = {**feet, **{p: c for p, c in body.items() if p[1] > -4}, **move({p: c for p, c in body.items() if p[1] <= -4}, 0, b)}; behind = train_side(lv, t, walk)
    q = Look(body, behind, {**(over if d == 'up' else {}), **hd, **cr}, dust(t, d, walk) if lv == 3 else {})
    q.trunk, q.crown, q.over = body, cr, {}
    if d != 'right': seal(q)
    elif fr.dir == 'right': seal(q)
    q.glow = clip(q.glow)
    return q
