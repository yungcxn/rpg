# bodysets.py: the drawn bodies of bodylevels.py: a grid a view and level (23 wide, x -11 .., last row y 1), back and front: living parts behind and before him, air: what falls off him, ground: his mark
import math
SETS = {}
def bit(c, me, dx, up, vx, vu, ramp, life, g=0, shape='flake', sway=.3, rest=0, y=1, **k): c.bit(me.x + dx, me.y + y, up, vx, 0, vu, g, life, ramp, shape=shape, sway=sway, rest=rest, glow=False, **k)
A = {}
A['down', 2] = '''
.........k.kk
........kukwukkk
.....k.kwuuuwWekk
....kukuuuwuWeeyk
....kwuuwuwwwWepwk
.....kwwwwwwwwwwk
.....kwwwwewewepk
.....kpweeeeeeyk
.....kpewweewkkk
......kpWWeekWkWk
......kkweeekWkk
.....kurrrrrrrkkk
....kuukrrrkWWkyk
....kuukuurkkkkyk
....kkkkuurkWWkWk
...kyWybkuukkkkyk
...kybbnkuukWykkyk
....kkkkuuwkkkkWk
....kepkkkkkwkWyWk
....kepknnkknnkWkW
.....kkknnkknnkkk
......kuuukkuwwk
.......kkk..kkk
'''
A['down', 3] = '''
.........k.k
........kukwkkkk
.....k.kwuukWWWyk
....kukuuuwukWWWyk
....kwuuwuwkWWWWyk
.....kwwwwkWWyWWyk
.....kwwwwwkWkkWyk
.....kpweeekkkkkyk
.....kpewweekkkyk
......kpWWkWWkWk
......kkwekWkWyk
.....kurrkrkkkkkk
....kWykkrrrrkkWyk
....kykWWWkWWykkyk
....kykkkkkkkkkkWk
...kyWykWWkWWykwyk
...kybbkkkkkkkkkWk
....kkkkWykWWkwkWk
....kWykkkkkkkkWyWk
....kWkkWykkWykWkW
.....kkkWykkWykkk
......kWWykkWWyk
.......kkk..kkk
'''
A['right', 2] = '''
..........k.kkk
.......kkkukwuuk
......kwuuwwpuwwk
.....kuuwuwpeepuwk
.....kuwwwuwpepwk
.....kwuwwwwwewwk
....kwwweewweeeek
.....kwweeppewwek
......kwwekkeWWek
......kkwkWkWkeeek
......kkkkkWkWkk
......krrrrrrrk
......kkwuukkWk
......kkkuukWkk
......kwkkkkkWk
......kkyWybkkk
......kkybbnkWk
......kwkkkkwkk
.......kkkepkkk
.......knkepknk
.......knnkknnk
.......kuuuukwwk
........kkkk.kk
'''
A['right', 3] = '''
..........k.k
.......kkkukwkkk
......kwuuwwukWWk
.....kuuwuwwuwkWWk
.....kuwwwuwwkWWWyk
.....kwuwwwwkWWWWyk
....kwwweewwkWWkkk
.....kwweeppekWkkk
......kwwepeekWWWWk
......kkwkWkekWkWk
......kkkkkkkWkWkk
......krrrrrrrkk
......kkWykWWykk
......kkykkkkkkk
......kwWkyWWyk
......kkyWybkkk
......kkybbnkWyk
......kwkkkkkkk
.......kkkWykkk
.......kWkWkkWyk
.......kWykkWyk
.......kWWWykWWyk
........kkkk.kkk
'''
def a_front(f, l, t, i, g):                           # a cold light where the heart was: it comes and goes slowly between the ribs
    if l < 3: return {}
    k = (1 + math.sin(t / 72 * math.tau * 2)) / 2; b = i in (4, 5, 6); x0 = 0 if f == 'down' else 1; out = {}
    for (dx, y), th in {(0, -7): .0, (-1, -7): .35, (1, -7): .35, (0, -5): .6, (-2, -7): .75, (1, -5): .8}.items():
        q = (x0 + dx, y + b)
        if k > th and g.get(q) == 'k': out[q] = 'W' if k > th + .35 else 'y' if k > th + .1 else 'b'
    return out
def a_air(c, me, l, f, t):
    if t % (24 if l == 2 else 14) == 3: bit(c, me, (-4, 5, 2, -6, 4)[t // 14 % 5], 7, .05, -.02, 'uuw' if l == 2 else 'WWy', 30, g=.02, shape='flake' if l == 2 else 'dot', sway=.25, rest=18)
A.update(front=a_front, air=a_air); SETS['left'] = A

B = {}
B['down', 2] = '''
.........k.kk
........krwwrkkk
.....k.kwrrwwrrwk
....krwwrwwrwwrwwk
....kwrwwrwwwrwwwk
.....kwwrwwrwwwwk
.....kwwwrwrrwrwwk
.....kwwrrurwurwk
.....kwrksuuskrwk
.....kkwruuuurwrk
......kwkuwwukwk
.....kgwwwwwwwwgk
....kggbwwwkwbngnk
....kgnkbbwwnkgnnk
....kkkkbbnwnkbnnk
...kyWybkbnnnkbnnk
...kybbnkbbnnnkuwk
....kkkkbbnnknkuwk
....kuwkkgkkgkkuwk
....kuwknnkknnkuwk
.....kkknnkknnkkk
......knnnkknnnk
.......kkk..kkk
'''
B['down', 3] = '''
.........k.kk
........kwrrwkkk
.....k.krrwrrwrrk
....krrwrrwrrwrrwk
....krwrrrwrrrwrrk
...krrwrrwrrwrrwrk
...krwrwwrwrwwrwrk
...krrwwwwwwwwwrrk
...krwrwWswwWswrwk
...krrkkwwwwwwkrrk
..kgrwrkkwkkwkrwrgk
..kgrrgrkkkkkgrrrgk
.kglkrgggrggrggrkgk
.kgnkgnrgggngrgnkngk
.kknkkgngnggnggnknk
..kyWybkgnngnngkwk
..kybbnkngngngnkwwk
...kkkkkgnngnngkwk
...kwwkkkgkngkgkwwk
...kwkwknnkgnnkwkwk
....kk.knnkknnkkkk
......knnnkknnnk
.......kkk..kkk
'''
B['right', 2] = '''
..........k.kkk
.......kkkrwwrrwk
......kwrrwwrrwwk
.....krrwwrwwrrwwk
.....kwrwwwrwwwrk
.....kwrwwwwwrrwk
....kwwwrrwwruuuk
.....kwwrrwwurrwuk
......kwwruuksuuk
......kkwrwuuuuuk
......kkwkrwkuukk
......kgwwwwwwwk
......kggbngbwnk
......kkgnbbkbnk
......knkkkkbbnk
......kkyWybkbnk
......kkybbnkbnk
......knkkkkkgk
.......kkkuwkkk
.......knkuwknk
.......knnkknnk
.......knnnnknnk
........kkkk.kk
'''
B['right', 3] = '''
..........k.kkk
.......kkkwrrwrrk
......krwrrwrrwrrk
.....krrwrrwrrwrrk
....krwrrrwrrrwrwk
....krrwrrwrrwrrk
....krwrwwrwwwwwk
...krrwrwwrwwwwwwk
...krwrrwwwwWswwk
...krrwrrkwwwwwwwk
..kgrwrrwrkwkkwkk
..kgrrgrrrggggggk
.kglgrgggrggnggnk
.kgnggngrgnggnggk
..kngnggnggnggngk
...kggkyWybkngngk
....kgkybbnkgnnk
....kkgkkkkkngkk
.....kkkkwwkkgk
.......knkwkwknk
.......knnkkknnk
.......knnnnknnk
........kkkk.kk
'''
REED = (((-9, -8), -25, 0), ((-7, -6), -22, 1), ((8, 7), -24, 2))
def b_back(f, l, t, i):                               # reeds have come up with him; they lean with a wind of their own
    out = {}
    for n, ((x0, _), top, ph) in enumerate(REED if l == 3 else REED[1:2]):
        if f == 'right' and x0 > 0: x0 = -4; top += 1
        w = math.sin((t / 72 + ph * .3) * math.tau)
        for y in range(top + (4 if l == 2 else 0), -9): x = x0 + round(w * ((-9 - y) / 14) ** 2 * 1.6) - (y < -16) * (x0 < 0) + (y < -16) * (x0 > 0); out[x, y] = ('u' if y < top + (4 if l == 2 else 0) + 5 and y > top + (4 if l == 2 else 0) else 'g'); 
        for y in range(top + (4 if l == 2 else 0) + 1, top + (4 if l == 2 else 0) + 5): x = x0 + round(w * ((-9 - y) / 14) ** 2 * 1.6) - (y < -16) * (x0 < 0) + (y < -16) * (x0 > 0); out[x + 1, y] = 'w'
    ink_ = {(x + a, y + b): 'k' for x, y in out for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in out}; return {**ink_, **out}
def b_air(c, me, l, f, t):
    if t % (18 if l == 2 else 8) == 2: k = t // 8; bit(c, me, (-6, 5, -2, 7, 3, -8, 1, 6, -4)[k % 9], (6, 9, 4, 5, 7)[k % 5], 0, -.3, 'Wyyb', 26, g=.09, shape='dot', sway=0, rest=5, bounce=0)
def b_ground(f, l):
    from scene import soft
    rx, ry = (9, 2.6) if l == 2 else (14, 4.6); return {(x, y + 1): 'b' if (d := math.hypot(x / rx, y / ry) + (soft(x + 9, y * 2, 3) - .5) * .7) < .55 else 'n' if d < .82 else 'g' for x in range(-18, 19) for y in range(-6, 7) if math.hypot(x / rx, y / ry) + (soft(x + 9, y * 2, 3) - .5) * .7 < 1.02}
B.update(back=b_back, air=b_air, ground=b_ground); SETS['bog'] = B

D_ = {}
D_['down', 2] = '''
.........k.kk
........kukwukkk
.....k.kwuuuwwuwk
....kukuuuwuwuwuk
....kwuuwuwwwuwwwk
.....kwwwwwwwwwwk
.....kwwwwewewewk
.....kpweeeeeeepk
.....kpewweewwepk
......kpWWeekWpwk
.....kkkweeeewkkk
....kybkrrrrrrkybk
...kyWbkrrrkrkyWbk
...kbbnkyburbykbbnk
....kkkkbybybykkkk
...kyWybkybybykwwk
...kybbnkbybybkwwk
....kkkkuuuuwwkepk
....kepkkokkkkkepk
....kepkwwkwwwkepk
.....kkkbnkwbnkkk
......kybnkkybnk
.......kkk..kkk
'''
D_['down', 3] = '''
.........k.kk
........kukwukkk
.....k.kwuuuwwuwk
....kukuuuwuwuwuk
....kwuuwuwwwuwwwk
.....kwWWWWWWWWwk
.....kybbkbbkbbbk
.....kbWeekeeeebk
.....kpewWeewWepk
......kpeeeeeepk
...kk.kkweeeewkk.kk
..kWykkrrrrrrrrkWybk
.kyWWbkrrrkrrrkWWybnk
.kybbnkbWybbbnkybbbnk
.kbnnkkyWybbnnkkbnnk
..kyWybkWybbbnkybnk
..kybbnkybbbnnkybbk
...kkkkosooosouknnk
..kwkepkwwkkwwwkepkwk
..kwkepkybkybnkkepkwk
..kwwkkkybkkbnkwkkkwk
...kwkkyybkkybbkwkkk
....kk.kkk..kkk.k
'''
D_['right', 2] = '''
..........k.kkk
.......kkkukwuuk
......kwuuwwuwwwk
.....kuuwuwwuwuuwk
.....kuwwwuwwwuwk
.....kwuwwwwwewwk
....kwwweewweeeek
.....kwweeppewwek
......kwweppeWWek
......kkwwewwweeeek
......kkkkkkkkkkk
......kyybkrrrrk
.....kyWWbbkurwk
.....kbbbbnkybuk
......kkkkkkbybk
......kkyWybkybk
......kkybbnkbyk
......kukkkkkwuk
.......kkkepkkk
.......kwkepkwk
.......kbbkkbbk
.......kybbnkybnk
........kkkk.kk
'''
D_['right', 3] = '''
..........k.kkk
.......kkkukwuuk
......kwuuwwuwwwk
.....kuuwuwwuwuuwk
.....kuwwwuwwwuwk
.....kwwWWWWWWWWk
....kwwkybbbbkbbbk
.....kwwybeeekeebk
......kwwepeeWWek
......kkwwewweeeeek
.....kkkkkkkkkkkk
....kWWyykrrrrrk
...kyWWWybbkrrybk
...kyyybbbnkWyybk
...kbbbbbnnkWybbk
..kwkkkkkkkkyybbk
..kwwkkyWybkybbnk
..kwwwkybbnksosok
.kwwwwkkkkkwwkwk
.kwkwwkkkepkkwwk
.kk.kwkybkepkybk
.....kkybbkkybbk
......kkyybbkyybnk
........kkkk.kkk
'''
def d_back(f, l, t, i):                               # a rag of the cloak he had, it moves late
    if l < 3 or f == 'right': return {}
    out = {}
    for y in range(-9, 0):
        s = round(math.sin((t / 72 * 2 + y * .09) * math.tau) * (y + 9) / 9); w = 8 + (y + 9) * .28
        for x in range(-round(w), round(w) + 1): out[x + s, y] = 'r' if abs(x) > w - 2 else 'w'
    return {**{(x + a, y + b): 'k' for x, y in out for a, b in ((1, 0), (-1, 0), (0, 1)) if (x + a, y + b) not in out}, **out}
def d_air(c, me, l, f, t):
    if t % (24 if l == 2 else 18) == 5: bit(c, me, (-6, 6, 3, -3)[t // 18 % 4], 8, 0, 0, 'oou' if l == 2 else 'soou', 30, g=.05, shape='flake', sway=.1, rest=20)
D_.update(back=d_back, air=d_air); SETS['was'] = D_

E = {}
E['down', 2] = '''
.........k.kk
........kWkWWkkk
.....k.kWWuWWuWWk
....kWkuuuWwuWuyk
....kWuuwuwwwuwwyk
.....kwwwwwwwwwyk
.....kywwwyWyWwyk
.....kpyWyyyyWypk
.....kpyWyyWWyypk
......kpWWyykWpWk
......kkyyyyyykyk
.....kWWrrWrrWWyk
....kWWWkrrkWWkWWk
....kuuyuurWyyknyk
....kkkkuuryynkwyk
...kyWybkuuyywkwyk
...kybbnkuuwyykwyk
....kkkkuuwwyykyyk
....kykkkkkykykykk
....kykknnkknykk
.....kkknnkknykk
......kuyykkuyyk
.......kkk..kkk
'''
E['down', 3] = '''
.......k..k
......kWkkWk.k
.....kWWWkWWkWkk
....kWWWyWWWyWWyk
....kWWyyyWyyyWyyk
...kWWyyyyyyyyyybk
...kWyybbbbbbbbybk
...kWyykWWkbkWkybk
...kWyyyWyyyyWyybk
....kWypyyyyypybk
...kkWyybykyybybkk
..kWWkyyybbbyybkWWk
.kWWyykrrbyybrkWyyyk
.kWyyybkrryyykyybbbk
.kyybbbkuwyybkybbbnk
..kyWybkuwbybkkbbnk
..kybbnkuwbyybkbnk
...kkkkkuwbbybkbk
...kWyk.knkkbnkWyk
....kyk.knnkbnkyk
.....k.kbnnkbbnk
......kWWybkWWybk
.......kkk...kkk
'''
E['right', 2] = '''
..........k.kkk
.......kkkWkWWWk
......kWWuWWuWWWk
.....kWuuWwuWuuWk
.....kyuwwwuwwwyk
.....kwywwwwwyWwk
....kwwwyWwyWyyyk
.....kwwyyppyWWyk
......kwwyppyWWyk
......kkwwyWwyyyyk
......kkkkkkkkykyk
......kWWrrWrrWk
......kkWWyykrWk
......kkkyyyuyyk
......kwkkkkuyyk
......kkyWybkwyk
......kkybbnkyyk
......kykkkkkyyk
.......kkkyykkk
.......knkyyknyk
.......knnkknnk
.......kuuyykwyyk
........kkkk.kkk
'''
E['right', 3] = '''
........k..k
.......kWkkWk.k
......kWWWWWWkWk
.....kWWWyWWWyWWk
....kWWWyyyWyyyWyk
....kWWyyyyyyyyyyk
....kWyyybbbbbbbyk
....kWyyybyyWWkbyk
....kWyyyypyyWyyyyk
.....kyyybpyyyyyyyk
....kkkyyybbykykkk
...kWWWkyyyyyyybk
..kWWyyyWWkrryybk
..kWyyyybbbkryybk
..kyyybbbbnkuyybk
...kybbbbnkkuybbk
....kkkyWybkuybk
....kWykybbnkybk
....kyk.kkkkkbbk
.....k.knkbybkk
.......kbkbbkbbk
.......kWWyybWyybk
........kkkk.kkkk
'''
def e_air(c, me, l, f, t):                            # cold runs off him and lies in the grass; a splinter falls now and then
    if t % (9 if l == 2 else 5) == 1: k = t // 5; c.rise_('WWyb', me.x + (k * 5 % 15 - 7), me.y + 2, (12, 5, 9)[k % 3] if l == 3 else 4, 1, 1, -.12, 24, sway=.5)
    if l == 3 and t % 24 == 12: bit(c, me, (-8, 7, 6)[t // 24 % 3], 10, 0, 0, 'WWy', 26, g=.12, shape='shard', sway=0, rest=16)
def e_ground(f, l):
    from scene import soft
    rx, ry = (10, 3) if l == 2 else (17, 5.5); out = {}
    for x in range(-22, 23):
        for y in range(-8, 9):
            d = math.hypot(x / rx, y / ry) + (soft(x * 1.3 + 30, y * 2, 7) - .5) * .8
            if d < .5 + .3 * ((x * 3 + y * 5) % 4 == 0): out[x, y + 1] = 'W' if (x + y * 2) % 5 == 0 or d < .3 else 'y'
    return out
def e_front(f, l, t, i, g):                           # light goes over the ice
    out = {}; k = t % 72
    if l == 3 and k < 26:
        for (x, y), c in g.items():
            if c in 'yb' and abs((x - y * .6) - (-16 + k * 1.6)) < 1.1: out[x, y] = 'W'
    return out
E.update(air=e_air, ground=e_ground, front=e_front); SETS['ice'] = E

M = {}
BASE = {'down': '''
.........k.kk
........kukwukkk
.....k.kwuuuwwuwk
....kukuuuwuwuwuk
....kwuuwuwwwuwwwk
.....kwwwwwwwwwwk
.....kwwwwewewewk
.....kpweeeeeeepk
.....kpewweewwepk
......kpWWeekWpwk
......kkweeeewkk
.....kurrrrrrrrwk
....kuukrrrkrrkwwk
....kuukuurruwkwwk
....kkkkuuuruwkwwk
...kyWybkuuuwwkwwk
...kybbnkuuwwwkepk
....kkkkuuwwkwkepk
....kepkkkkkkkkepk
....kepknnkknnkepk
.....kkknnkknnkkk
......kuuukkuwwk
.......kkk..kkk
''', 'right': '''
..........k.kkk
.......kkkukwuuk
......kwuuwwuwwwk
.....kuuwuwwuwuuwk
.....kuwwwuwwwuwk
.....kwuwwwwwewwk
....kwwweewweeeek
.....kwweeppewwek
......kwweppeWWek
......kkwwewwweeeek
......kkkkkkkkkkk
......krrrrrrrk
......kkwuukrwk
......kkkuukuwk
......kwkkkkuwk
......kkyWybkwk
......kkybbnkwk
......kwkkkkkwk
.......kkkepkkk
.......knkepknk
.......knnkknnk
.......kuuuukwwk
........kkkk.kk
'''}
for f_ in BASE:
    for l_ in (2, 3): M[f_, l_] = BASE[f_]
TONE = dict(a=('e', 'i', 'p'), b=('y', 'b', 'n'), c=('u', 'w', 'w'))
def limb(way, tone, open_=1.0):                      # an arm along a way, 3 px and round, a hand of three fingers that close and open
    from zombie import curve
    P = curve(way); T = TONE[tone]; px = {}
    for n, (x, y) in enumerate(P):
        q = P[min(n + 1, len(P) - 1)]; o = P[max(0, n - 1)]; dx, dy = q[0] - o[0], q[1] - o[1]; m = math.hypot(dx, dy) or 1; ux, uy = -dy / m, dx / m
        if uy + ux * .6 > 0: ux, uy = -ux, -uy
        for k, c in ((-.8, T[1]), (.6, T[0])): px[round(x + ux * k), round(y + uy * k)] = c
    (ax, ay), (bx, by) = P[-3], P[-1]; g = math.atan2(by - ay, bx - ax)
    for a, r in ((-.95 * open_ - .1, 3), (0, 4), (.95 * open_ + .1, 3)):
        for k in range(r + 1): px[round(bx + math.cos(g + a) * k), round(by + math.sin(g + a) * k)] = T[0] if k < r else T[1]
    return {**{(x + a, y + b): 'k' for x, y in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in px}, **px}
def sway(t, n, a=1.0): return a * math.sin((t / 72 + n * .29) * math.tau)
def m_back(f, l, t, i):
    out = {}; q = lambda n, a=1.4: sway(t, n, a); o = lambda n: .6 + .45 * math.sin((t / 72 * 2 + n * .37) * math.tau)
    if l == 2: A = [(((-3, -7), (-10, -12 + q(0, .8)), (-12 + q(0, .8), -4)), 'b', 0)] if f == 'down' else [(((-2, -8), (-9, -13 + q(0, .8)), (-12 + q(0, .8), -5)), 'b', 0)]      # elbows up, the hands hang: none waves
    elif f == 'down': A = [(((-3, -8), (-11, -21 + q(2)), (-15 + q(2), -12)), 'c', 2), (((3, -8), (12, -15 + q(3)), (15 + q(3), -5)), 'a', 3), (((-3, -7), (-10, -12 + q(0, .8)), (-12 + q(0, .8), -3)), 'b', 0)]
    else: A = [(((-3, -8), (-10, -23 + q(0)), (-16 + q(0), -15)), 'c', 0), (((-2, -8), (-6, -17 + q(1)), (-12 + q(1), -9)), 'b', 1), (((-2, -6), (-9, -9 + q(2, .8)), (-12 + q(2), -1)), 'a', 2)]
    for way, c, n in A: out.update(limb(way, c, o(n)))
    return out
def m_front(f, l, t, i, g):
    out = {}; b = i in (4, 5, 6); o = lambda n: .5 + .4 * math.sin((t / 72 * 2 + n * .37) * math.tau)
    A = [(((5, -8 + b), (1, -5 + b), (-3, -7 + b)), 'a', 0)] if f == 'down' else [(((-2, -8 + b), (1, -6 + b), (4, -8 + b)), 'a', 0)]
    if l == 3: A = [(((6, -7 + b), (2, -4 + b), (-3, -5 + b)), 'a', 0), (((6, -10 + b), (6, -14 + b), (3, -16 + b)), 'b', 1)] if f == 'down' else [(((-2, -8 + b), (1, -5 + b), (4, -7 + b)), 'a', 0), (((-6, -11 + b), (-5, -16 + b), (-1, -17 + b)), 'b', 1)]
    for way, c, n in A: out.update(limb(way, c, o(n)))
    return out
def m_air(c, me, l, f, t):
    if t % 18 == 6: bit(c, me, (-7, 6, -3, 4)[t // 18 % 4], 6, 0, 0, 'uuw', 26, g=.05, shape='flake', sway=.1, rest=16)
M.update(back=m_back, front=m_front, air=m_air); SETS['many'] = M

U = {}
U['down', 2] = '''
.........k.kk
........kWkywkkk
.....k.kyWWywWyyk
....kykWWywywWywk
....kyWywuwwwywwyk
.....kwwwkwwwkwwk
.....kwwkwewkkwwk
.....kpkweeekkkkk
.....kpewkeewkkkk
......kpkkwekkpkk
......kkkwekwkkk
.....kwrrkrrkrkk
....knwkrrkkwkkkkk
....kkwkwkwkkkknkk
....kkkkkwkkwkkkkk
...kyWybkkwkkkknk
...kybbnkwkkwkkkkk
....kkkkkkwkkkkpkk
....kpkkkkkkkkkpkk
....kkkknkkknkkkkk
.....kkkkkkkkkkkk
......knwkkkwnkk
.......kkk..kkk
'''
U['down', 3] = '''
........k.k
.......kWkyk..k
......kyWWWWkWkk
....kkWWyWWyWWWyk
....kWyWyyWyyWyyk
.....kyyknykkybnk
.....kknnkkwkkknk
.....knkkkwkkknkk
.....kkuukkwkuukk
......kkkkwkkkkk
......knkkkwkkk
...kyWWkkwkkkk.kk
..kWWyykkkwkkkkWWyk
..kyybkknkwwknkyyk
...kkkkkkkkwkkk.k
...kyWybknwkkkk
...kybbnkkkwkkk
....kkkkkwkkknkk
....knkkkkwkkkkkk
....kkkkkkkkkkknk
.....k.knkk.knkk
......kWWykkyWyk
.......kkk..kkk
'''
U['right', 2] = '''
..........k.kkk
.......kkkWkyWWk
......kyWWywyWwyk
.....kWWywWywyWwk
.....kywwwuwwywwk
.....kwuwkwwwkwwk
....kwwkwewkweewk
.....kwkeepkkwewk
......kwkepkkkkwk
......kkwkwkkweeek
......kkkkkkkkkkk
......krrkrrkrkk
......kkwkkwkrkk
......kkknkkkkwk
......kwkkkkwkkk
......kkyWybkkkk
......kkybbnkwkk
......kkkkkkkknk
.......kkkpkkkk
.......kkkkpknk
.......knkkkkkk
.......kwnkkkwnk
........kkkk.kk
'''
U['right', 3] = '''
.........k.k
........kWkyk.k
......kkWWWWWkWk
.....kWWyWWyWWWyk
....kyWyyWyyWyyWk
.....kybnyybkybyk
.....knkkkwkkknkk
.....kknkwkkkkkkk
......kkkkwkkuukk
......kknkkwkkkkk
.....kkkkkkwkkkkk
....kWWykkwkkkk
...kyWyyykkwkknk
...kkyykkkwkkkk
....kkk.knkwkkk
......kkyWybkkk
......kkybbnkwk
......knkkkkkkk
.......kkknkkk
.......kkk.knkk
.......knkkkkk
.......kWyyykWyyk
........kkkk.kkk
'''
def u_front(f, l, t, i, g):                           # char: the cracks warm for a moment as the chest goes down, no flame
    if l < 3: return {}
    out = {}; k = math.sin(t / 72 * math.tau)
    for (x, y), c in g.items():
        if c == 'w' and k > .1 + .25 * ((x * 7 + y * 3) % 4) / 4: out[x, y] = 'r' if k > .6 and (x + y) % 3 else 'u'
    return out
def u_air(c, me, l, f, t):
    if t % (12 if l == 2 else 5) == 2: k = t // 5; bit(c, me, k * 7 % 17 - 8, 17 - k * 5 % 10, .12, -.05, 'WWyyb' if k % 3 else 'kknn', 34, g=.01, shape='flake', sway=.35, rest=22)
def u_ground(f, l):
    from scene import soft
    rx, ry = (8, 2.6) if l == 2 else (13, 4.4); return {(x, y + 1): 'W' if soft(x + 5, y + 5, 2) > .72 and l == 3 else 'n' if (x + y) % 3 else 'b' for x in range(-17, 18) for y in range(-6, 7) if math.hypot(x / rx, y / ry) + (soft(x * 1.2, y * 2, 11) - .5) * .9 < .85}
U.update(front=u_front, air=u_air, ground=u_ground); SETS['burnt'] = U

G = {}
G['down', 2] = '''
.........k.kk
........kukwukkk
.....k.kwuuuwwuwk
....kukuuuwuwuwuk
....kwuuwuwwwuwwwk
.....kwwwwwwwwwwk
.....kwwwwewewewk
.....kpweeeeeeewk
.....kpewweewwewk
......kpWWeekWwwk
......kkweeeewwk
.....kurrrrrrrkwk
....kuukrrrkrwukWk
....kugkuurwwkwguk
....kkkkuwwkuwkuuk
...kyWybkuggwwkwwk
...kybbnkwuwwukukk
....kkkkwkguwgkwpk
....kepkwkkkukkukk
....kepkwnkkwnkepk
.....kkkwnkkunkkk
......kwuukkuwwk
.......kkk..kkk
'''
G['down', 3] = '''
.........k.kk
........kukwukkk
.....k.kwuuuwwuwk
....kukuuuwuwuwuk
....kwuuwuwwwuwwuk
.....kwwwwwwwwwwuk
.....kwwwwewewkwk
.....kpweeeeewwepk
.....kpewweewkeuk
......kpWWeekwuwk
.....kkkweeewukkkk
....kuwkrrrwwkrwuwk
...kuwwukkwukkuwkuuk
...kwukwuukkuwwkwgwk
...kkgkkwwuuwkkuwkk
...kyWybkgkwwugkwuk
...kybbnkuwkkwuwkwk
....kkkkuwkggkwuwuk
....kwukwkkkkkkwkwk
....kwkukwnkkuwkuk
.....kukkwukkwukwk
....kuwkuwwukuwwuuk
.....k.kkkk.kkkkkk
'''
G['right', 2] = '''
..........k.kkk
.......kkkukwuuk
......kwuuwwuwwwk
.....kuuwuwwuwuuwk
.....kuwwwuwwwuwk
.....kwuwwwwwewwk
....kwwweewweeeek
.....kwwweppewwek
......kwwuppeWWek
......kkwuuwwweeeek
......kkkkwkkkkkk
......kwuwrrrrrk
......kgkwuwkrwk
......kwkkkuwuwk
......kuwkkkkgwk
......kkyWybkuwk
......kkybbnkwuk
......kwkkkkkgwk
.......kukepkwk
.......kwkepkuk
.......kwukknwk
.......kuwuukwwk
........kkkk.kk
'''
G['right', 3] = '''
..........k.kkk
.......kkkukwuuk
......kwuuwwuwwwk
.....kuuwuwwuwuuwk
.....kuwwwuwwwuwk
.....kwuwwwwwewwk
....kwwwwewweeeek
....kuwwuwppewwek
.....kwuwweppWWek
....kkwuwuwewweeeek
...kwukkwwuwkkkkkk
..kuwuwukkrwurrrk
..kwkkwuwkkkwurwk
...kgkkwuwkkkwuwk
..kuwkkkkwuwkkgwk
...kwukyWybkuwkwk
....kwkybbnkkwuwk
....kkukkkkkgkkuk
.....kwukkepkwkwk
.....kkwuwepkwuk
......kuwukkwuwkk
.....kuwkuwukwwuuk
......kk.kkkkkkkk
'''
G['up', 2] = '''
..........kkk
......k.kkuuuk.k
.....kukuuwuwwkuk
......kwwwwuwwuuk
.....kuuwwwuwuuwuk
.....kwuuwuwwuwwk
.....kwwwwwwwwwwk
.....kwuwwwwuwwwk
......kwwwwwwwwkk
.......kkkkkkkk
.......kkkkkkkk
.....kkrkrrrrrkuwk
....kwkuukwwwkuuwk
....kwkkwuukkuwkuk
....kwwkkkwuuwkkkk
....kukwwgkwukbyWyk
....kwekwwkukknbbyk
....kpekwwkwukkkkk
....kpukkkkukkkpek
....kpwknwkknnkpek
.....kkkwnkkwnkkk
......kwuukkuwwk
.......kkk..kkk
'''
G['up', 3] = '''
..........kkk
......k.kkuuuk.k
.....kukuuwuwwkuk
......kwwwwuwwuuk
.....kuuwwwuwuuwuk
.....kwuuwuwwuwwk
.....kwwwwwwwwwuk
.....kwuwwwwuwkuk
......kwwwwwwkuwk
.......kkkkkkwuk
......kkkkkkkkuwk
....kukrkkrrkkwuwk
...kuwkuuwkkwwuukuk
...kwkkwuuukuuwkwuk
...kkuwkkwuuuwkkkkk
...kwukwgkwuwkbyWyk
...kukwkkuwukknbbyk
...kwkuwkkuwkukkkk
...kkwkukwukkwkkuwk
...kwkbyWykuwkwukwk
...kukknbbykwukkuwk
...kuwwkukkuwkkuwwuk
....kkkkkkkkkkkkkkk
'''
BUSH = {('down', 2): (((-6, -9), (-9, -14), (-8, -19)), ((-8, -13), (-12, -16))), ('right', 2): (((-4, -10), (-9, -15), (-9, -21)), ((-8, -14), (-12, -16))),
        ('down', 3): (((-5, -9), (-10, -15), (-9, -23)), ((-9, -14), (-14, -18), (-15, -22)), ((-10, -18), (-6, -23), (-5, -26)), ((-6, -8), (-12, -9), (-15, -12)), ((6, -8), (12, -9), (14, -13))),
        ('right', 3): (((-4, -9), (-10, -15), (-10, -24)), ((-9, -14), (-15, -17), (-17, -21)), ((-10, -18), (-6, -23), (-3, -26)), ((-5, -9), (-12, -9), (-16, -11)))}
def g_back(f, l, t, i):                               # a blackthorn has come up through the wound: bare black wood, thorns, few white flowers that open one by one
    from zombie import curve
    wood = {}; leaf = {}
    for n, way in enumerate(BUSH[f, l]):
        P = curve(way); N = len(P)
        for k, (x, y) in enumerate(P):
            w = sway(t, n * .4, .9) * (max(0, -y - 9) / 14) ** 1.5; X, Y = round(x + w), round(y); wood[X, Y] = 'u' if k % 5 < 2 else 'w'
            if k < N * .5 and l == 3 and n < 3: wood[X + 1, Y] = 'w'
            if k % 6 == 4: wood[X + (1 if k % 12 == 4 else -1), Y - 1] = 'u'
            if k % (8 if l == 2 else 6) == 5 and k > 5 or k == N - 1:
                a = 1 if k % 4 < 2 else -1; m = ((t + i) / 72 + n * .23 + k * .11) % 1; leaf.update({(X, Y): 'e' if m > .3 else 'g', (X + a, Y): 'W' if m > .15 else 'g', (X, Y - 1): 'W' if m > .3 else 'g'})
    rim = {(x + a, y + b): 'k' for x, y in wood for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in wood}; return {**rim, **wood, **leaf}
def g_air(c, me, l, f, t):                            # petals let go
    if t % (18 if l == 2 else 7) == 4: k = t // 7; bit(c, me, -5 - k * 5 % 11 if k % 4 else 11, 22 - k * 3 % 9, .12, .0, 'WWWy' if k % 3 else 'WeeW', 46, g=.012, shape='flake', sway=.45, rest=22)
def g_ground(f, l):
    out = {}
    if l == 3:
        for x0, y0, a in ((-6, 1, -1), (6, 1, 1), (-3, 3, -1), (4, 3, 1)):
            for k in range(8): out[x0 + a * k, y0 + round(math.sin(k * .9) * .8 + k * .25)] = 'w' if k < 6 else 'g'
    for x, y in ((-9, 3), (7, 4)) if l == 2 else ((-13, 2), (-9, 5), (10, 4), (3, 6), (13, 1), (-4, 5), (-16, 5)): out[x, y] = 'W'; out[x + 1, y] = 'W'; out[x, y + 1] = 'y'
    return out
G.update(back=g_back, air=g_air, ground=g_ground); SETS['thorn'] = G
