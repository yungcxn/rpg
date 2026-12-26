# breath_jaws.py: one look for all three sets of the breath: jaws bigger than his skull, the lower one ahead, a throat sack at 2, at 3 a grate before a white heart. p is the inside of the mouth: dark, or fire
from arena import *
lay, mass = red.lay, red.mass
fl = lambda v: math.floor(v + .5)
JAWS = {1: ('''
...kkkkkk...............
.kkrrrrrrkk......kk.....
krrrrrrrrrrk.kk..kWk....
krrrkkrrrrrrkrrk.kWk....
krrrkekkrrrrrrrk.kWWk...
kmrrkeekrrrrrrrkkWWsk.k.
kmrrrkkrrrrrkkkkkWWskkWk
kmmrrrrrkkkkkWkkkWsskWsk
kmmrrrrkskskskWkrsssrssk
kmmrrrkskjkjkjkkrrrrjrrk
.kwmrrrjjrrjjjrrjjrjjjjk
.kkwjjjjjjjjjjjjjjjjjjjk
...kkwwjjjjjjjjjjjjjjjwk
.....kkwwwjjjjjjjjjjwkk.
.......kkkkwwwwwjjwkk...
...........kkkkkkkk.....''', '''
.......kk..kkk...........
..kkkkkrrkkrrrk..........
.krrrrrrrrrrrrrk.........
krrrkkrrrrrrrrkk.........
krrrkekkrrrrkkk..........
krrrkeekrrkkWkWk.........
kmrrrkkrrkpkWkWk..kk.....
kmmrrrrrkppkkkk..kWWk....
kmmrrrrkpppp......kWWk...
kmmrrrkppppp....kWWsk.k..
kwmrrrkpppppp...kWWskkWk.
.kwmjjkpppppppkk.kWssksWk
.kwwjjjkpppkkWkkkrsrkrsk.
..kwwjjjkkkkWskrrrrrrrrk.
...kwwjjjjrrrjjjrjjrjjrk.
....kkwwjjjjjjjjjjjjjjjk.
......kkkwwwjjjjjjjjjwk..
.........kkkkwwwjjwwkk...
.............kkkkkkk.....'''), 2: ('''
.....kkkkk...................
...kkrrrrrkk.................
..krrrrrrrrrk...kkk..........
.krrrrkkkrrrrkkkrryk..kk.....
kmrrrkkeEkrrrrrrybbk.kWk.....
kmmrrrrkkrrrrybbbbnk.kWWk....
kmmrrrrrrrybbbbnnkkk.kWWk....
kwmmrrrrybnnkkkWkWkkkkWsk.k..
kwmmrrrkkkWkskskWkWkWkWskkWk.
.kwmmrrksksksksksWWkWkssksWk.
.kwwjjjkyybbbbyybbbkrrsrkrsk.
..kwwjjbnnbnnnbnnbbbyrrryrrbk
..kkwwjnnnnnnnnnnnbbbbybbbbbk
....kkkwwnnnnnnnnnnnbbnnbbnk.
.......kkkkknnnnnnnnnnnnnkk..
...........kkkknnnnnkkkkk....
..............kkkkkk.........''', '''
.......kkkk...kkkk............
....kkkrrrrkkkrryyk...........
..kkrrrrrrrrrrrybbk...........
.krrrrkkkrrrrrybbbnk..........
krrrrkkeEkrrrybbnnk...........
krrrrrrkkrrrybnkkk............
kmrrrrrrrrrybkkWkWk...........
kmmrrrrrrrrkpskWkWk....kk.....
kmmmrrrrrkkpppkkkk....kWk.....
kwmmrrrrkpppppp.......kWWk....
kwwmmrrkppppppp......kkWWk.k..
.kwwmjjkppppppppkk...kWWsk.kWk
..kwwjjykpppppkkWkk.kkWsskksWk
...kwwjybkkppkkWskWkkrssrkrsk.
...kkwwbbbkkkkbybbbyrrrryrrbk.
....kkwwbnnnbbnnbnnbbbybbbbbk.
......kkwnnnnnnnnnnnnnbbnnbk..
........kkkknnnnnnnnnnnnnkk...
............kkkkkkkkkkkkk.....'''), 3: ('''......kkkkkk.....................
....kkrrrrrrkk......kkk..........
..kkrrrrrrrrrrkk..kkrrrkkk.......
.krrrrrkkkrrrrrrkkrrrrrrrk..kk...
.krrrrkkeEkrrrrrrrrrrrrrkk.kWWk..
krrrrrrkkkrrrrrrrrrrrrrkk..kWWk..
krrrrrrrrrrrrrrrrkkkkkkk...kWWsk.
kmrrkkkkkkrrrrkkkkWWkWk.k.kkWWsk.
kmrkkWykWkkkkkkWkkWWykk.kWkkWWsk.
kmkkkWykkkkkkkkWykWWykkkWWskWssrk
kmmkkkykkkkWkkkkkkkWykjkrssrrrrrk
kwmmjkkkkkWykjkkkkkWykjjrrrrrrrjk
.kwwmjjjkkWykjjkkWkkykjjjjjjjjjjk
..kwwmmbjjkkkjjjjkjjkjjbbbjjbbbk.
...kknbbbnbbbbnbbbbbbbbbnbbbnnk..
.....knnnnnnnnnnnnnnnnnnnnnnkk...
......kkkkkkkkkkkkkkkkkkkkkk.....
.................................''', '''
........kkkkk....kkkk............
.....kkkrrrrrkkkkrrrrk...........
...kkrrrrrrrrrrrrrrrrrk..........
..krrrrkkkrrrrrrrrrrrkk..........
.krrrrkkeEkrrrrrrkkkkk...........
.krrrrrkkkrrrrrkkWykWk...........
krrrrrrrrrrrkkkokWykWk...........
krrrrrrrrrkkskpokWykkk.....kk....
kmrrrrrrkkpkskppkWykp.....kWWk...
kmrrrrrkskppppppkWykp.....kWWk...
kmrrrrkkppppppppkkyk......kWWsk..
kmmrrrkpppppppppppkk.kk..kkWWsk..
kwmrrrkkpppppppppp..kWk..kWWssk..
kwmmrrrkppppppppppp.kWWk.kWsssk..
.kwmmrrkkpppppppkskkrWsrkrrssrrk.
.kwwmmjjkkpppkokksWkrrrrrrrrrrjk.
..kwwmjjjkkskkokWsWkjjjjrrjjjjjbk
...kwwmjjjjjjjjjjjjjjjjjjjjbjjbk.
....kknbbjjjjbjjjjjbbjjbbbbbbbbk.
......knnbbbbbbbnbbbbbbbnbbbnkk..
........kknnnnnnnnnnnnnnnnnkk....
..........kkkkkkkkkkkkkkkkk......''')}
SET = {1: (0, 0), 2: (1, 2), 3: (2, 4)}             # px the bigger head sits back and up, so his nape stays where it was
class Breath(Dragon):
    """glow 0..3: how much fire he holds in throat, sack or heart (float); heat 0..2 its colour; fire True: it stands in his open jaws; part_ 0..1 the bars of the grate apart"""
    def __init__(s, c, x, y, level, dir='right', rest=None):
        s.glow = 0.; s.heat = 0.; s.fire = False; s.part_ = 0.; s.spit = True
        super().__init__(c, x, y, level, dir, rest); s.shapes.append(s._set); s.part('head', s._mouth); s.part('arm', s._chest); s.part('body', s._front); c.each += [s._drip, s._teeth]
    def _with(s, fn, *a):
        k = (s.level, True); old = red.HEADS.get(k); red.HEADS[k] = JAWS[s.level]
        try: return fn(*a)
        finally: red.HEADS.__setitem__(k, old) if old else red.HEADS.pop(k)
    def cell(s): return s._with(super().cell)
    def spot(s, name):
        if name != 'maw': return s._with(super().spot, name)
        x, y = s.spot('jaws'); side = s.dir in ('right', 'left'); return (x - (11, 17, 16)[s.level - 1], y - (4.9, 2.7, 4)[s.level - 1]) if side else (x, y - 2)      # where the fire leaves him
    def _set(s, o, m, me):
        if s.dir in ('right', 'left'): a, b = SET[s.level]; o['head'] = (o['head'][0] - a, o['head'][1] - b)
    def _hot(s): return 'ssoor' if getattr(s.c, 'gold', False) else {0: 'Wsoor', 1: 'WWsso', 2: 'WWWss'}[min(2, fl(s.heat))]
    def _mouth(s, px, q, p):
        if s.dir == 'up': return
        L = s.level; t = s.c.t
        if q.side:
            rows = JAWS[L][q.grin].strip('\n').split('\n'); K = red.K; x0, y0 = round(round(p.head[0]) * K[0]), round((round(p.head[1]) - q.h) * K[1])
            for j, r in enumerate(rows):
                for i, v in enumerate(r):
                    X, Y = x0 + i, y0 + j
                    if s.fire and v == '.' and 'p' in r[max(0, i - 4):i] and (X, Y) not in px: px[X, Y] = 's' if soft(X - t * 2, Y, 3) > .4 else 'o'
                    if v == 'p': px[X, Y] = ('Ws', 'so')[getattr(s.c, 'gold', False)][soft(X * 1.4 - t * 2, Y, 3) <= .3] if s.fire else 'w' if (i + j) % 5 or s.glow < 1 else 'r'
                    elif s.fire and v in 'Wsyo' and i > len(r) * .33 and px.get((X, Y)) == v: px[X, Y] = 'k'      # his teeth stand black against it
                    elif s.fire and v == 'k' and 'p' in r[max(0, i - 1):i + 2]: px[X, Y] = 'w'
            return
        x, y = s.spot('jaws'); x, y = fl(x), fl(y) - (0, 1, 6)[L - 1]; w = (6, 7, 8)[L - 1]; o = {}                                     # from the front: the jaw is a slab wider than his cheeks, tusks up over the lip
        d = 3 if q.grin else 0
        for b in range(-1, 5): n = w - (b > 2) * (b - 2) * 2; o.update({(x + a, y + b + d): ('j' if L == 1 else ('b' if b == 0 or (a % 5 == 0 and b < 3) else 'n') if L == 2 else ('b' if abs(a) > 5 else 'u') if b < 2 else 'w') if b > -1 else ('ks' if L < 3 else 'kWkoks')[(a + 9) % (2 if L < 3 else 6)] for a in range(-n, n + 1)})
        lay(px, {k: 'u' if v == 'j' else 'n' if L == 2 and k[1] > y + d + 2 else v for k, v in o.items()})
        if q.grin: px.update({(x + a, y + b): (s._hot()[min(4, abs(a) // 2)] if s.fire else 'w') for a in range(-w + 3, w - 2) for b in range(-2, d - 1)})
        for a, h in ((-w + 1, 4), (w - 2, 5), *(((-w + 4, 2), (w - 6, 3)) if L > 2 else ())):
            for b in range(h): px[x + a, y + d - 1 - b] = 'W' if b > 1 else 's'; px[x + a + 1, y + d - 1 - b] = 'k' if b == h - 1 else 's' if L < 3 else 'y'; px[x + a - 1, y + d - 1 - b] = 'k'
    def _chest(s, px, q, p):
        if not q.side or s.level == 1: return
        L = s.level; t = p.trunk[-1]; n = p.neck[-1]; br = math.sin(s.i * .13); g = s.glow
        if L == 2:                                   # the sack: hide stretched over a dull light that sinks and swells
            r = 5.6 + .55 * br + g * .75; cx, cy = t[0] + 8.2 + g * .4, t[1] + 4.6 + br * .4 + g * .3; o = {}; T = 'uwrk' if g < .3 else ('souw', 'Wsor', 'WWso')[min(2, fl(s.heat))]
            for a in range(-9, 10):
                for b in range(-9, 11):
                    d = math.hypot(a / r, b / (r * 1.08)); 
                    if d >= 1: continue
                    e = math.hypot((a - .8) / r, (b - 1.6 + br) / r) + (soft(a + 9, b, 4) - .5) * .5 - .12 * br - g * .12; vein = abs(soft(a * .8 + 3, b * .7, 9) - .5) < .06
                    o[fl(cx) + a, fl(cy) + b] = ('o' if e < .32 else 'r' if e < .62 else 'w') if g < .3 and not vein else 'w' if vein and d > .3 else T[min(3, int(max(0, e * 1.25 + .28) * 3.4))] if g >= .3 else 'w'
                    if a < -r * .1 and b < -r * .5: o[fl(cx) + a, fl(cy) + b] = 'r'
            lay(px, o); return
        k = max(s.part_, .22 * g / 3); cx, cy = fl(t[0] + 6), fl(t[1] + 5); o = {}; f = .5 + .5 * br      # the grate: his breast open down to the ribs, a white heart behind them
        for a in range(-6, 7):
            for b in range(-7, 9):
                d = math.hypot(a / (5.4 + k * 1.2), b / 7.6)
                if d >= 1: continue
                e = math.hypot(a / 3.2, (b - .5) / 4.6) - .16 * f - .06 * g - k * .1 + (soft(a * 1.6, b * .8 + s.i * .6, 6) - .5) * 1.1; o[cx + a, cy + b] = 'W' if e < .55 else 's' if e < .95 else 'o' if e < 1.35 else 'r'
        lay(px, o)
        for a, to, low, slant in ((-3.6, -5.6, 7, .1), (-1, -4, 5, .16), (1.8, 4.4, 8, .2), (4.4, 6, 4, .12)):    # four ribs, none like the next; they part in the middle
            for b in range(-7, low + 1):
                X = cx + fl(lerp(a, to, k) + 1.6 * (1 - (b / 8) ** 2) - slant * b - .6)
                for j in ((0, 1) if b < -1 else (0,)):
                    if (X + j, cy + b) in px: px[X + j, cy + b] = 'k' if j == 0 else 'r' if b < -3 else 'w'
    def _front(s, px, q, p):
        if q.side or q.back or s.level == 1: return
        y = fl((p.sh[1] + 5)); br = math.sin(s.i * .13); L = s.level; o = {}
        for a in range(-6, 7):
            for b in range(-5, 7):
                d = math.hypot(a / 5.6, b / 5.6)
                if d < 1: e = d - .15 * br - .15 * s.glow; o[a, y + b] = ('o' if e < .3 else 'r' if e < .7 else 'w') if L == 2 and s.glow < .5 else 'W' if e < .45 else 's' if e < .75 else 'o'
        lay(px, o); L == 3 and px.update({(a, y + b): 'k' for a in (-3, 0, 3) for b in range(-5, 7) if (a, y + b) in o})
    def _teeth(s, sc, t):                            # his lower tusks stand black before the fire
        if not s.fire or s.hidden or s.dir not in ('right', 'left'): return
        L = s.level; rows = JAWS[L][1].strip('\n').split('\n'); x, y = s.spot('jaws'); w, h = len(rows[0]), len(rows); x0, y0 = fl(x - w + 2), fl(y - h * .72); c0, r1 = ((17, 13), (20, 14), (20, 15))[L - 1]
        px = {(s.f * (x0 + i), y0 + j): 's' if v == 's' and r[i + 1:i + 2] == 'k' else 'k' for j, r in enumerate(rows[:r1]) for i, v in enumerate(r) if i >= c0 and j > r1 - 8 and v in 'kWsy'}
        sc.put(Cell(px), s.x, s.y, lift=round(s.m['lift']), shadow=False, z=s.z + 4)
    def _drip(s, sc, t):                             # spit off the lower tusk: it stretches, falls, hisses into a rag of steam
        if not s.spit or s.hidden or s.fire or s.dir == 'up': return
        u = (t + 9) % (30, 46, 38)[s.level - 1]; hot = s.level == 3
        if u < 14: x, y = s.spot('jaws'); s.dx = s.world((x - (2 if s.dir != 'down' else 5), y)); n = min(5, 1 + u // 3); sc.put(Cell({(0, i): ('o' if hot else 'y') if i < n - 2 else ('s' if hot else 'W') for i in range(n)}, True), s.dx[0], s.y + 1, lift=s.dx[2] - 2, shadow=False, z=2)
        elif u < 19: sc.put(Cell({(0, 0): 's' if hot else 'W', (0, 1): 's' if hot else 'W', (1, 1): 'o' if hot else 'y', (0, -1): 'o' if hot else 'y'}, True), s.dx[0], s.y + 1, lift=max(0, (s.dx[2] - 6) * (1 - ((u - 13) / 5) ** 2)), shadow=False, z=2)
        elif u == 19: s.c.puff(s.dx[0], s.y + 1, 2, (2.2, 2.5, 2.8)[s.level - 1], 'WWWWy', 11, vu=.8, vx=.5 * s.f); hot and s.c.puff(s.dx[0], s.y + 2, 1, 3, 'sor', 8)
    def breathe(s, heat=None, **k):                  # the stream out of his own jaws, his neck is its way: turn_ degrees over the ground, pitch
        from breath_fire import Stream
        def m(): S.z = -3 if s.dir == 'up' else 2; x, y, up = s.world(s.spot('maw')); w = {'right': 0, 'left': 180, 'down': 90, 'up': -90}[s.dir]; return x, s.y + 1, up - 1, w + s.turn_ * s.f, s.pitch
        s.turn_ = 0; s.pitch = -1.05; S = Stream(s.c, m, s.level, heat=s.heat if heat is None else heat, **k); return S
