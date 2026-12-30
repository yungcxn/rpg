# parts3_L4.py: what the sets L4, L5, L6 share: crowns out of teeth on a band, seen as rings (inner back, front rim), half grids with a dark side, chips off metal
from parts3_L1 import *
SHADE = {'W': 's', 's': 'o', 'o': 'u', 'u': 'w', 'r': 'w', 'y': 'b', 'b': 'n', 'e': 'i', 'i': 'p'}
def sym(text, low, shade=SHADE, own=''):               # the left half given (its right edge is x -1), the right half mirrored one tone darker; own: letters that keep their tone
    g = text.split(); n = max(map(len, g)); l = rows(-n, low - len(g) + 1, ' '.join(r.rjust(n, '.') for r in g))
    return {**{p: c if c in own else shade.get(c, c) for p, c in mirror(l).items()}, **l}
METALS = dict(gold='Wssou', silver='WWyyb', steel='WWybn', copper='sooww', copper2='soouu')   # tip, light, body, shade, dark
FORM = {2: (1, .6), 3: (.4, 1, .4), 4: (.35, 1, 1, .35), 5: (.3, .75, 1, .75, .3)}
def ring(cx, cy, rx, ry, teeth, metal, gem='r', tilt=0., band=2, lean=0.):   # teeth (x0, wide, high) stand on the front rim of an ellipse; -> the dark inside with the far rim, the front
    tip, hi, body, mid, low = METALS[metal]; inn, front = {}, {}; xs = range(math.ceil(cx - rx), math.floor(cx + rx) + 1); base = {}
    for x in xs:
        u = (x - cx) / rx; d = math.sqrt(max(0, 1 - u * u)) * ry; f, b = round(cy + d + tilt * u), round(cy - d + tilt * u); base[x] = f
        for y in range(b - band, f): inn[x, y] = 'k'
        for j in range(band): inn[x, b - j] = low if j == 0 else mid
        for j in range(band): front[x, f - j] = (body if u < .3 else mid) if j == band - 1 else (mid if u < .5 else low)
    for n, (x0, w, h) in enumerate(teeth):
        for j, q in enumerate(FORM[w]):
            x = x0 + j; v = max(1, round(h * q))
            if x not in base: continue
            for i in range(v):
                dark = j >= w / 2; right = x > cx + rx * .35
                front[x + round(lean * (x0 + w / 2 - cx) / rx * i / 3), base[x] - band - i] = tip if i == v - 1 and q == 1 and j <= w / 2 and h > 2 else (mid if not right else low) if dark else body if right else hi
        if gem: front[x0 + (w - 1) // 2, base.get(x0 + (w - 1) // 2, 0) - band + 1] = gem[n % len(gem)]
    return inn, front
CHIP = {'gold': ('..W .Ws Ws. so.', 's.. .so ..u', 'so. .u.'), 'silver': ('..W .Wy Wy. yb.', 'W.. .Wy ..b', 'Wy. .b.'), 'copper': ('..s .so so. ou.', 's.. .ou ..w', 'ou. .w.')}
def chips(x, y, age, metal, side=1):                   # one spark struck off an edge: it jumps out, falls, dies
    if not 0 <= age < 6: return {}
    dx, dy = ((0, 0), (2, -2), (4, -3), (5, -2), (6, 0), (7, 3))[age]; p = rows(-1, -1, CHIP[metal][min(2, age // 2)]); return move(p if side > 0 else mirror(p), x + side * dx, y + dy)
def lit(fr, t, r=25, h=11, cy=1, many=36, seed=4):      # his light on the grass: blades that stand still in the world and shine while he is near
    q = random.Random(seed); o = {}; vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0)
    for i in range(many):
        wx, wy = q.randrange(64), q.randrange(48); x, y = (round(wx - vx * t) + 32) % 64 - 32, (round(wy - vy * t) + 24) % 48 - 24; e = (x / r) ** 2 + ((y - cy) / h) ** 2 + .06 * wave(t, 1, i / many)
        if e < 1: o |= {(x, y): 'l', (x + 1, y): 'l', (x + (i % 2), y - 1): 's' if e < .55 else 'l'}
    return o
def gleam(px, t, at0, over='soy', span=80):            # a light that runs over the metal from the upper left once in the loop
    g = -30 + ((t - at0) % N) * span / 10
    return {(x, y): 'W' if c in over and abs(x + (y + 17) * .6 - g) < 1.3 else c for (x, y), c in px.items()}
# the gold horsemen, 13 wide, their feet in row 0: gallop out of 4 pictures, standing out of 2, rearing out of 3; the stag they hunt
MAN = '....W.....s.. ...rW....sss. ...rrr..ssoss ...rr..sss..s '
GALLOP = (MAN + 'ss.srrsssso.. ..sssrsssso.. ..sssssssso.. .sso.....sso. ss..o.....oss s............',
          MAN + 's..srrsssso.. .ssssrsssso.. ..sssssssso.. ..so.....so.. .s..o....s.o. s....o...s..o',
          MAN + '...srrsssso.. ssssssrssso.. ..ssssssso... ...so..soo... ....so.s.oo.. ....s...o....',
          MAN + '.s.srrsssso.. s.sssrsssosss ..sssssssoo.s ..so.......o. .s..o........ .s...o.......')
STAND = (MAN + '.s.srrsssso.. s.sssrsssso.. s.sssssssso.. s.so....so... ..s.o...s.o.. ..s.o...s.o..',
         MAN.replace('.....s..', '........', 1).replace('....sss.', '.....s..', 1).replace('..ssoss', '...sss.', 1).replace('.sss..s', '.ssooss', 1) + 's..srrsss..s. .s.sssrssso.. ..ssssssso... ..so....so... ..s.o...s.o.. ..s.o...s.o..')
REAR = ('..W......s... .rW.....sss.. .rrr...ssoss. .rr...sss..s. ..rrssss.ss.. ..rsrsso...s. .ssssssoo.... ssssso..oo... s.ss.o....... ..s..o....... ..ss.oo......',
        '..W......s... .rW.....sss.. .rrr...ssoss. .rr...sss..s. ..rrsssso.... ..rsrssosss.. .ssssss....s. ssssso.oo.... s.ss.o...o... ..s..o....... ..ss.oo......')
STAG = ('......W...W.. ......W.W.W.W .......WWWWW. ........oo... ........oooo. .W.....oou... .oooooooou... ..ooooooou... .oou.....oou. oo.u.......oo', 
        '......W...W.. ......W.W.W.W .......WWWWW. ........oo... ........oooo. .W.....oou... .oooooooou... ..ooooooou... ....ouo.ou... .....oou.....')
STAGSTAND = STAG[0][:STAG[0].index('.oooooooou')] + '.oooooooou... .oooooooou... .oo.u..oou... .o..u...ou... .o..u...ou... .o..u...ou...'
def horse(g, x=0, y=0): return rows(x - 6, y + 1 - len(g.split()), g)
CLOTHS = ('Wyyb', 'ssoo', 'ippn', 'WWyb', 'rrrw')        # the five flags: light edge, body, body, shade
def bunting(p, n, first, t, a=.12, b=.97, size=6, blow=0., phase=0.):   # n flags that hang from the line p(s): each lags the one before it, the tip last
    o = {}; line = {}
    for i in range(150):
        x, y = p(i / 149); line[round(x), round(y)] = 's' if i % 12 < 8 else 'o'
    for i in range(n):
        s = a + (b - a) * i / max(1, n - 1); x, y = p(s); x1, y1 = p(min(1, s + .03)); x0, y0 = p(max(0, s - .03)); k = (y1 - y0) / (x1 - x0) if abs(x1 - x0) > .4 else 0; k = max(-.7, min(.7, k)); c = CLOTHS[(i + first) % 5]; one = {}
        tip = blow + 1.6 * wave(t, 2, phase - i * .17)
        for r in range(size + 1):
            w = 6 * (1 - r / (size + .6)); dx = tip * (r / size) ** 1.4; xa = x - w / 2 + dx; m = max(1, round(w))
            for j in range(m): X = round(xa) + j; one[X, round(y + 1 + r + k * (X - x) * (1 - r / size))] = c[min(3, int(j * 4 / max(3, m)))]
        o = {**o, **rim(one)}
    return {**rim(line), **o, **{q: c for q, c in line.items() if q not in o or o[q] == 'k'}}
