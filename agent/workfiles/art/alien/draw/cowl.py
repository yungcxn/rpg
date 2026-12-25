# cowl.py: the Colony as a white pitcher grown out of the grass, its lid hooks over a big dark face; 2: the lid is torn, long dark arms; 3: torn open down the front, a jaw, all of it awake
D = '/home/can/Documents/rpg/agent/workfiles/art/alien/parts'
BEATS = '''beat breath 0,0 0,0 0,0 0,0 0,1 0,1 0,1 0,1
beat lag 0,1 0,0 0,0 0,0 0,-1 0,0 0,0 0,0
beat look 0,0 0,0 0,0 1,0 1,0 1,0 0,0 0,0
light 1 WWWWWWnW
light 2 WnWWWWWW
light 3 WWWnWWWW
light 4 ybbbyWWy'''
def hand(name, at, tail, text): return f'part {name} at {at} {tail}\n' + text.strip('\n')
ROOT_R = hand('root', '22 32', 'move still z 2', '''
...WWWWyyyb.....
...WWWyWyyb.....
...WWWyWyyb.....
....WWyWyyb.....
....WWyWyb......
....WWyWyb......
....WWyWyb......
...WWWyWyyb.....
...WWyyWyyb.....
..WWWykWWyyb....
.WWWyk.kWWyyb...
WWWyk...kWyykbb.
Wyk.k....kWyykbb
.......... .....'''.replace(' ', '.'))
TRUNK_R = hand('trunk', '23 21', 'move breath z 3 cover 2', '''
WWWWWy......
WWWWWy......
WWWWWWy.....
WWWWWWyy....
WWWWWWWyyy..
.WWWWyWWyyyb
.WWWWyWWyyyb
.WWWWyWWyyyb
..WWWyWWyyb.
..WWWyWyyyb.
..WWWyWyyb..''')
LID_R = {1: '''
......WWWWWWW........
....WWWWWWWWWWW......
...WWWWWWyWWWWWWy....
..WWWWWyyWWWWWWWWy...
.WWWWWyWWWWyyyyWWWy..
.WWWWyWWWyybbbbbyWWy.
WWWWWyWWyb......bbyWy
WWWWyWWyb..........yW
WWWWyWWyb...........y
WWWWyWyb.............
WWWyWWyb.............
WWWyWWy..............
.WWyWWy..............''', 2: '''
...W.................
..WWW....WWW.........
..WWWW..WWWWWW.......
..WWWWkWWWyWWWWy.....
.WWWWWkWWyWWWWWWy....
.WWWWWWkWWWyyyWWWy...
WWWWyWWkWyybbbbyWWy..
WWWWyWWWkb......byWW.
WWWyWWWyb.........yWy
WWWyWWyb...........Wy
WWWyWWyb...........y.
WWWyWWy..............
.WWyWWy..............''', 3: '''
.W...................
.WWW.....WWW.....W...
..WWWk..WWWWWk..WWy..
..WWWWkWWWyWWWkWWWy..
.WWWWWkWWyWWWWkyWWy..
.WWWyWWkWWWyyWWkyWWy.
WWWWyWWkWyybbbyykWWy.
WWWyWWWWkb......b.WWy
WWWyWWWyb..........Wy
WWWyWWyb...........y.
WWWyWWyb.............
WWWyWWy..............
.WWyWWy..............'''}
FACE_R = {1: '''
.nnnnnn....
bnnnnnnnn..
bbnnnnnnnn.
bnnn1WnnnW.
bnnnW1WnWW.
nnnnnWWnnW.
nnnnnnnnnn.
.nnnnnnnn..
..nnnnnn...
...kkkk....''', 3: '''
.nnnnnnn...
bnnnnnnnn..
bbnnnnnnnn.
bnnW1nnnnW.
bnnnWW1nWW.
nnnnnWWnnW.
nnnnnnnnnn.
.nnWkWkWkW.
.nnkkkkkkk.
..nnWkWkWk.
...nnnnnn..'''}
ARM_R = {1: '''
nnn......
bnnn.....
.bnnnnn..
..bnnnnn.
.....knnn
......n.n''', 2: '''
bnn.........
bnnn........
.bnnn.......
..bnnnnnn...
...kbnnnnnn.
.......kbnnn
.........bnn
.........bnn
........nn.n
........n..n
........n..n'''}
import math
def petal(at, ang, n, w, curl, inside, seed):
    """a strip of the burst lid: from its root at out along ang, bent by curl degrees to its hooked end; inside: we look into it, dark with a white rim; its edges torn"""
    px = {}; x, y = at; bite = lambda i, e: (i * 7 + seed * 5 + e * 3) % 9 in (0, 1) and i > n * .5
    for i in range(n * 2):
        k = i / (n * 2); a = math.radians(ang + curl * k ** 1.6); u, v = math.cos(a), -math.sin(a); x += u / 2; y += v / 2; h = w * min(1, .6 + k * 2) * (1 - k) ** .55 + .3
        for j in range(-15, 16):
            q = j / 3; e = 1 if q > 0 else 0
            if abs(q) > h - (1.1 if bite(i // 2, e) else 0): continue
            low = q * (u if abs(u) > .35 else .35 * (1 if u >= 0 else -1)) + abs(v) * q * .3
            c = ('W' if h - abs(q) < 1.05 or k > .86 else 'b' if low < -h * .1 else 'n') if inside else ('y' if abs(q) < .5 and k < .75 else 'b' if low > h * .6 else 'y' if low > h * .3 else 'W')
            p = (math.floor(x - v * q + .5), math.floor(y + u * q + .5))
            if inside and c == 'W' and px.get(p) in ('b', 'n') and k < .8: continue
            px[p] = c
    return px
def part(name, px, tail):
    x0, y0, x1, y1 = min(x for x, _ in px), min(y for _, y in px), max(x for x, _ in px), max(y for _, y in px); return f'part {name} at {x0} {y0} {tail}\n' + '\n'.join(''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1))
# 3: the lid has burst: its strips stand off him to all sides, what lived in it looks out whole
BURST = dict(right=[('leaf0', (29, 28), 206, 14, 3.2, 62, 0), ('leaf3', (33, 17), 126, 15, 3.4, 58, 1), ('leaf1', (29, 24), 176, 20, 3.8, 50, 0), ('leaf2', (31, 19), 150, 21, 4, 44, 0)],
    down=[('leaf0', (27, 28), 214, 15, 3.4, 78, 1), ('leaf1', (27, 21), 146, 20, 4.2, 70, 1), ('leaf2', (32, 18), 96, 13, 3.8, -40, 1), ('leaf3', (37, 20), 48, 16, 4, -78, 1), ('leaf4', (37, 28), -20, 13, 3.4, -80, 1)])
def burst(f): return [part(n, petal(at, a, l, w, c, ins, i), f"move {('lag', 'breath', 'look')[i % 3]} z 4") for i, (n, at, a, l, w, c, ins) in enumerate(BURST[f])]
def right(l):
    P = [ROOT_R, TRUNK_R, hand('face', '30 17', 'move breath z 5', FACE_R[3 if l > 2 else 1]), *([hand('lid', '21 9', 'move breath z 6', LID_R[l])] if l < 3 else burst('right')), hand('arm', '30 29', 'on trunk move still z 8', ARM_R[min(l, 2)])]
    if l > 1: P.append(hand('armfar', '34 30', 'on trunk move look z 1', '''
kk........
nnnn......
.knnnnn...
....knnn..
......nnn.
......n.nn
......n..n'''))
    if l > 2: P.append(hand('tear', '30 32', 'move breath z 4', '''
.nnn
knnn
kW4W
knnn
.knn
.W4W
..nn
..kn
..k.'''))
    return P
# ---- from the front: the lid hooks to one side, the pitcher's wings stand round the face
ROOT_D = hand('root', '22 33', 'move still z 2', '''
.....WWWWyyb......
.....WWWyWyb......
.....WWWyWyb......
.....WWWyWyb......
.....WWWyWyb......
....WWWWyWyyb.....
....WWWyyWyyb.....
...WWWykWWkyyb....
..WWWyk.WWy.kyyb..
.WWWyk..WWy..kyybb
WWyk.k..WWy....kbb
.k.......k........'''.replace(' ', '.'))
TRUNK_D = hand('trunk', '25 24', 'move breath z 3 cover 2', '''
.WWWWWWyyyb.
WWWWWWWyyybb
WWWyWWWWyybb
WWWyWWWyyybb
WWWyWWWyyybb
.WWyWWWyyyb.
.WWyWWWyWyb.
..WWWWWyWyb.
..WWWWWyWyb.
..WWWWyyyb..''')
LID_D = {1: '''
........WWWWW.......
.....WWWWWWWWWW.....
....WWWWWyWWWWWWy...
...WWWWWyWWWWWWWWy..
..WWWWWyWWWWWyWWWWy.
..WWWWyWWWWWyyyyWWy.
.WWWWyWWWyybbbbbyWWy
.WWWWyWWyb......byWy
.WWWyWWyb........yWy
.WWWyWWy..........Wy
.WWWyWWy..........y.
.WWWyWWy..........y.
..WWyWWy.........yy.
..WWyWWWy.......yyb.
...WWyWWWy.....yyb..
....WWyWWWyyyyyyb...''', 2: '''
...W................
...WW.....WWWW......
...WWW..WWWWWWWW....
...WWWWkWWWyWWWWWy..
..WWWWWkWWyWWWWWWWy.
..WWWyWWkWWWyyyyWWy.
.WWWyWWWkyybbbbbyWWy
.WWWyWWWkb......byWy
.WWWyWWyb........yWy
.WWWyWWy..........Wy
.WWWyWWy..........y.
.WWWyWWy..........y.
..WWyWWy.........yy.
..WWyWWWy.......yyb.
...WWyWWWy.....yyb..
....WWyWWWyyyyyyb...''', 3: '''
.W..................
.WW......WW......W..
.WWWW...WWWWk...WWy.
..WWWWkWWWyWWkkWWWy.
..WWWWWkWyWWWWkWWyy.
..WWWyWWkWWyyWkyWWy.
.WWWyWWWkWybbybkyWWy
.WWWyWWkkb.....kyWWy
.WWWyWWyb.......yyWy
.WWWyWWy.........yWy
.WWWyWWy..........Wy
.WWWyWWy..........y.
..WWyWWy..........y.
..WWyWWy.........yy.
...WWyWWy.......yyb.
....WWyWWy.....yyb..'''}
FACE_D = {1: '''
..nnnnnnn..
.bnnnnnnnn.
bbnnnnnnnnn
bnW1nnnn1Wn
bnWWWnnWWWn
bnn1WnnW1nn
nnnnnnnnnnn
.nnnnnnnnn.
..nnnnnnn..
...kkkkk...''', 3: '''
..nnnnnnn..
.bnnnnnnnn.
bWnnnnnnnWn
bWWWnnnWWWn
bnW1WnW1Wnn
bnnWWnWWnnn
nnnnnnnnnnn
nWkWkWkWkWn
nkkkkkkkkkn
.nWkWkWkWn.
..nnnnnnn..'''}
ARML_D = {1: '''
....bn
...bnn
..bnn.
..bnn.
.bnn..
.bnn..
.nnn..
.n.n..''', 2: '''
.....bnn
...bnnnn
..bnnnk.
.bnnnk..
.bnnk...
bnnk....
bnnk....
bnn.....
bnnn....
n.nn....
n.n.n...
..n.n...'''}
ARMR_D = {1: '''
nn....
nnk...
.nnk..
.nnk..
..nnk.
..nnk.
..nnn.
..n.n.''', 2: '''
nnn.....
nnnnn...
.knnnn..
..knnnn.
...knnnk
....knnk
....knnk
....knnn
....nnnn
....nn.n
...n.n.n
...n.n..'''}
def down(l):
    a = min(l, 2); P = [ROOT_D, TRUNK_D, hand('face', '27 16', 'move breath z 5', FACE_D[3 if l > 2 else 1]), *([hand('lid', '21 9', 'move breath z 6', LID_D[l])] if l < 3 else burst('down'))]
    P += [hand('armL', '21 27' if l < 2 else '18 27', 'on trunk move still z 8', ARML_D[a]), hand('armR', '35 27' if l < 2 else '36 27', 'on trunk move still z 8', ARMR_D[a])]
    if l > 2: P.append(hand('tear', '29 27', 'move breath z 7', '''
nnnnn
Wnnn4
4WnW4
knnnk
Wnnn4
.WnW.
.nnn.
.WnW.
..n..
..n..'''))
    return P
if __name__ == '__main__':
    for l in (1, 2, 3):
        for f, fn in (('right', right), ('down', down)): open(f'{D}/cowl{l}_{f}.txt', 'w').write(BEATS + '\n' + '\n'.join(fn(l)) + '\n')
