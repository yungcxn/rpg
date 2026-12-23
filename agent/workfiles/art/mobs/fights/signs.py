# signs.py: the sign over a mob's head: a small picture of the thing that kills him, it changes with every right step
# grid(name, step) -> px, 0,0 its middle bottom; STEPS[name] the last step (then he is open). class Sign draws it over an act:
# pops up, hops and flashes at a step, drops back at a wrong move, beats while he is open, breaks at the kill
import math
from show import Cell, ink
A = {}
def rows(t, table={}):
    r = t.strip('\n').split('\n'); w = max(map(len, r)); h = len(r)
    return {(x - w // 2, y - h + 1): table.get(c, c) for y, l in enumerate(r) for x, c in enumerate(l) if c not in '. '}
def move(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
def lay(*ps):
    out = {}
    for p in ps:
        out.update(p)
    return out
def edge(px): return ink(px)
FL = '..o..\n.oo..\n.osr.\nosWso\nosWso\nroWor\n.rrr.'
FL2 = '...o.\n..oo.\n.rso.\nosWso\nosWso\nroWor\n.rrr.'
ASH = '..b..\n.nyn.\nnbkbn'
# --- mecha: the blade in the forge, red from the tip on, white, then it snaps
def blade(k):
    px = {}
    for i in range(11):
        t = i / 10; hot = k and t > 1 - k / 3 - .02
        a, b = (('W', 's') if k == 3 else ('s', 'o') if k == 2 else ('o', 'r')) if hot else ('W', 'b')
        px[(-3 + i, -4 - i)] = a; px[(-2 + i, -4 - i)] = b; px[(-3 + i, -5 - i)] = a
    for i in range(3): px[(-6 + i, -1 - i)] = 'w'; px[(-5 + i, -1 - i)] = 'r'
    px.update({(-5, -5): 'o', (-4, -4): 's', (-3, -3): 's', (-2, -2): 'o', (-4, -3): 'o'}); return edge(px)
# --- hellhound: his three fires, each burnt shut to ash
def fires(k, t=0):
    f = rows(FL if t // 4 % 2 else FL2); at = ((-6, 0), (0, -5), (6, 0)); order = (0, 2, 1)
    return lay(*[edge(move(rows(ASH) if order.index(i) < k else f, *at[i])) for i in (1, 0, 2)])
# --- beekeeper: a straw hive and its bees; one leaves with every step you lure them off, then the door stands dark
def comb(k, t=0):
    px = edge(rows('...sss...\n..sssoo..\n.uuuuuuu.\n.sssssoo.\nuuuuuuuuu\nsssskkooo\nsssskkkoo\nuuuukkkuu', {} if k < 3 else {'s': 'o', 'o': 'u', 'u': 'w'})); at = ((-8, -8), (7, -10), (8, -2)); f = t // 3 % 2
    for i, (x, y) in enumerate(at):
        if i >= k: px.update(edge({(x, y): 's', (x + 1, y): 'k', (x + 2, y): 's', (x - 1, y): 'o'})); px.update({(x + f, y - 1): 'W', (x + 1 + f, y - 2 + f): 'y'})
    return px
# --- headless: his ear, and how loud you are
def ear(k):
    e = rows('..eeee.\n.eoooee\neouuuoe\neoueeoe\n.eouuoe\n..eouoe\n.eeouoe\n.eouoe.\n.eooe..\n..ee...', {} if k < 3 else {'e': 'y', 'o': 'b', 'u': 'n'}); px = edge(move(e, 4, 0)); waves = []
    for n, r, c in ((1, 14, 'r'), (2, 10, 'o'), (3, 6, 's')):
        if k < n: waves.append(edge({(round(-math.cos(math.radians(a)) * r) + 5, round(math.sin(math.radians(a)) * r * .75) - 5): c for a in range(-34, 35, 3)}))
    return lay(*waves, px)
# --- hag: her eye on you; it shuts step by step while you look away
def eye(k):
    ball = rows('...WWWWW...\n.WWWnnnWWW.\nWWWnbkbnWWW\nWWWnkWknWWW\nWWWnbkbnWWW\n.yWWnnnWWy.\n...yyyyy...'); low = (-7, -5, -3, 1)[k]
    for (x, y) in list(ball):
        if y < low: ball[x, y] = 'b' if y < low - 1 else 'n'
    if k == 3: ball = rows('...yyyyy...\n.yybbbbbyy.\nybbbbbbbbby\nbbbbbbbbbbb\nkbbbbbbbbbk\n.kkbbbbbkk.\nk..kkkkk..k\n..k..k..k..'); return edge({q: c for q, c in ball.items()})
    return edge(ball)
# --- demon: a candle, every flame he throws burns him down
def candle(k):
    h = (8, 6, 4, 2)[k]; px = {(x, -y): 's' if x < 2 else 'o' for x in range(-2, 3) for y in range(h)}; px.update({(-2, -y): 'W' for y in range(h)})
    px.update({(x, 0): 'u' for x in range(-4, 5)}); px[-3, -1] = 's'; px[3, -1] = 'o'
    if h > 3: px[3, -h + 2] = 'o'; px[3, -h + 3] = 'o'; px[-3, -h + 2] = 'W'
    top = edge(px); top[0, -h] = 'k'
    return lay(top, move(edge(rows(FL)), 0, -h) if k < 3 else {(0, -h - 1): 'y', (1, -h - 2): 'W', (1, -h - 3): 'W', (0, -h - 4): 'y', (-1, -h - 5): 'W', (-1, -h - 6): 'y'})
# --- vultures: what the birds take you for: standing, on his knees, down, carrion
def man(k):
    t = ('...uu..\n..uuuu.\n..uee..\n..eee..\n.rrrrr.\n.rrrrr.\n.r.rrr.\n...rrr.\n...w.w.\n...w.w.', '.......\n...uu..\n..uuuu.\n..uee..\n..eee..\n.rrrrr.\n.rrrrr.\n.rrrwww', '.uu.........\nuuuerrrrrr..\nuueerrrrrwww\n.ueerrrrrwww', '.WW.........\nWkWWy.yWyW..\nWWkWWyWyWyyy\n.WWWy.y.yW.y')[k]
    return edge(rows(t))
# --- skeleton: a bone that breaks for good
def bone(k):
    t = 'WW......yW\nWWy....yWW\n.WWyyyyWW.\n..WWWWWWy.\n.WWy..yWW.\nWWy....yWW\nWy......WW'
    whole = {}
    for i in range(12):
        for j in range(3): whole[(-6 + i, -4 - i // 2 + j)] = 'W' if j < 2 else 'y'
    for x, y in ((-7, -5), (-6, -2), (5, -11), (7, -8)): whole.update({(x + a, y + b): 'W' if b < 1 else 'y' for a in (0, 1, 2) for b in (-1, 0, 1)})
    if k == 0: return edge(whole)
    if k == 1: px = edge(whole); px.update({(0, -8): 'k', (0, -7): 'k', (1, -6): 'k', (0, -5): 'k'}); return px
    left = {q: c for q, c in whole.items() if q[0] < 0}; right = {q: c for q, c in whole.items() if q[0] > 0}
    return lay(edge(move(left, -1, 1)), edge(move(right, 2, -2))) if k == 2 else edge(rows('....W.......\n.W.WWy..yW..\nWWyWyWWyWWWy'))
# --- ogre: the ground under him: whole, cracked, broken through
def ground(k):
    px = {}
    for x in range(-7, 8):
        for y in range(-7, 1): px[x, y] = 'l' if y < -5 else 'g' if y == -5 else 'u' if (x * 3 + y * 5) % 7 else 'o'
    if k: px.update({q: 'k' for q in ((0, -7), (0, -6), (1, -5), (0, -4), (-1, -3))})
    if k > 1: px.update({q: 'k' for q in ((-1, -7), (1, -6), (2, -4), (3, -3), (-1, -4), (-2, -2), (0, -3), (0, -2), (-4, -7), (-4, -6), (-3, -5), (4, -7), (5, -6), (4, -5))})
    if k > 2: px = {(x, y): c for (x, y), c in px.items() if abs(x) > 3 + (y + 7) * -.35 or y > -2}; px.update({(x, y): 'k' for x in range(-4, 5) for y in range(-7, -1) if abs(x) <= 3 + (y + 7) * -.35})
    return edge(px)
# --- wolves: the moon the scarred one howls at; a howl cut short darkens it
def moon(k):
    px = {}
    for x in range(-6, 7):
        for y in range(-6, 7):
            if x * x + y * y <= 38:
                lit = k == 0 or (x + (0, 5, 3, 0)[k]) ** 2 + y * y > (0, 22, 40, 0)[k] and k < 3
                px[x, y - 6] = ('W' if x + y < 3 else 's') if lit else ('n' if x + y < 3 else 'w')
    for x, y in ((-2, -8), (2, -5), (-1, -3)): px[x, y] = px[x + 1, y] = {'W': 's', 's': 'o'}.get(px[x, y], 'k')
    return edge(px)
# --- cobra: a flask that fills with her own poison
def flask(k):
    t = ['...uuu...', '....y....', '...y.b...', '...y.b...', '..y...b..', '.y.....b.', 'y.......b', 'y.......b', 'y.......b', '.ybbbbbb.']; px = {}
    for j, l in enumerate(t):
        ends = [i for i, c in enumerate(l) if c != '.']
        for i in range(9):
            if l[i] != '.': px[i - 4, j - 9] = l[i]
            elif ends[0] < i < ends[-1]: px[i - 4, j - 9] = ('i' if j == 9 - (0, 2, 4, 7)[k] else 'p') if j >= 9 - (0, 2, 4, 7)[k] else 'n'
    if k > 1: px[-1, -3] = 'W'
    if k == 3: px.update({(-1, -10): 'i', (1, -11): 'p', (0, -9): 'p'})
    return edge(px)
# --- man with the sack: a top: it spins, it wobbles, it lies there
def top(k, t=0):
    if k == 3: return edge(rows('..rrr....\n.rssrr...\nrrrssrrWk\nrrrrssr..\n.rrrrr...\n..www....'))
    base = rows('....W....\n....y....\n..rrrrr..\n.rrrrrrr.\nrrrrrrrrr\nsssssssss\nbbbbbbbbb\n.rrrrrrr.\n..rrrrw..\n..wrrrw..\n...wrw...\n....w....\n....y....'); s = t // 2 % 3
    px = {(x, y): c for (x, y), c in base.items()}
    for (x, y), c in base.items():
        if c in 'sb' and (x + s * 3) % 9 < 3: px[x, y] = 'W'
    lean = (0, .35, .75)[k] * (1 if t // 5 % 2 else -1); return edge({(x + round(-y * lean * .6), y): c for (x, y), c in px.items()})
# --- butcher: hook and chain, shorter with every pull
def hook(k):
    n = (4, 2, 1, 0)[k]; px = {}
    for i in range(n): px.update({(1, -10 - 2 * i): 'y', (2, -10 - 2 * i): 'b', (1 if i % 2 else 2, -11 - 2 * i): 'b'})
    h = rows('....WWW..\n....W.W..\n....WWW..\n.....Wy..\n.....Wy..\nW....Wy..\nWW...Wy..\nWyW.WWy..\n.WWWWy...\n..yyy....', {} if k < 3 else {'y': 'o', 'W': 's'}); return edge(lay(px, h))
# --- the suit: the air he has left
def bubbles(k):
    b = rows('.yyy.\nyWb.y\nyb..y\ny...y\n.yyy.'); fill = {(x, y): 'b' for x in range(-1, 2) for y in range(-3, 0)}; one = lay(fill, b); at = ((-4, 0), (3, -3), (-2, -7))
    if k == 3: return edge(rows('......W...W\n.WW..W.W.WW\nWkWWWWWWWW.\n.WW..W.W.WW\n......W...W'))
    return lay(*[edge(move(one, *at[i])) for i in range(3) if i < 3 - k])
# --- gunslinger: six rounds in the cylinder
def drum(k, t=0):
    px = {(x, y - 7): 'n' if x + y > 4 else 'b' if x + y > -5 else 'y' for x in range(-7, 8) for y in range(-7, 8) if x * x + y * y <= 52}
    for i in range(6):
        a = math.radians(-90 + 60 * (i - k)); u, v = math.cos(a) * 4.6, math.sin(a) * 4.6 - 7; x, y = round(u), round(v); live = i >= k
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                if abs(a) + abs(b) < 2: px[x + a, y + b] = ('W' if (a, b) == (0, 0) else 's' if a + b < 1 else 'o') if live else 'k'
    px[0, -7] = 'W'; return edge(px)
# --- lumberjack: the tree he fells
def tree(k):
    crown = rows('...ggg...\n.gglllg..\ngglllglgg\nglllgllgg\n.ggllggg.\n..ggggg..', {'l': 'g', 'g': 'n'}); trunk = {(x, y): 'u' if x < 1 else 'w' for x in (-1, 0, 1) for y in range(-5, 1)}
    crown = {q: ('l' if q[0] + q[1] * 1.2 < -5 and c == 'g' else 'g' if c == 'g' else 'n') for q, c in crown.items()}
    if k == 3: return edge({**{(-7 + (-y), x - 4): c for (x, y), c in {**trunk, **move(crown, 0, -5)}.items()}, **{(-9, 0): 'u', (-8, 0): 'u', (-9, -1): 's', (-8, -1): 's'}})
    lean = (0, .15, .55)[k]; up = {**trunk, **move(crown, 0, -5)}
    if k: up = {q: c for q, c in up.items() if not (q[1] == -2 and q[0] < k - 0)}; up.update({(x, -2): 's' for x in range(-1, k)})
    return edge({(x + round(-(y + 2) * lean) if y < -2 else x, y): c for (x, y), c in up.items()})
# --- cursed swordsman: the blood in his blade; three cuts into the air and it is dry
def drop(k):
    r = '.....r.....\n....rrr....\n....rrr....\n...rrrrr...\n..rrrrrrr..\n.rrrrrrrrr.\n.rrrrrrrrr.\n.rrrrrrrrr.\n..rrrrrrr..\n...wwwww...'; px = rows(r); level = -(10, 6, 3, -1)[k]
    for (x, y), c in list(px.items()):
        if y < level + 1: px[x, y] = 'w' if any((x + a, y + b) not in px for a, b in ((1, 0), (-1, 0), (0, -1), (0, 1))) else 'k'
        elif y == level + 1 and k: px[x, y] = 'i'
    if k < 2: px[-2, -4] = px[-2, -3] = 'W'
    return edge(px)
# --- berserker: his heart; every blow swells it, left alone it bursts
def heart(k, t=0):
    n = (0, 1, 2, 3)[k]; r = (3, 4, 5, 5)[k] + (t // (5 - n) % 2 if k else 0); px = {}
    for x in range(-12, 13):
        for y in range(-14, 12):
            u, v = x / r, -(y + .5) / r
            if (u * u * .55 + v * v - 1) ** 3 - u * u * v * v * v * .8 <= 0: px[x, y] = 'r'
    low = max(y for _, y in px); px = {(x, y - low): c for (x, y), c in px.items()}
    for (x, y) in list(px):
        if (x, y + 1) not in px or (x + 1, y) not in px and x > 0: px[x, y] = 'w'
    hi = min(y for _, y in px); px[-r // 2, hi + 2] = 'W'; px[-r // 2 + 1, hi + 2] = 'i'; px[-r // 2, hi + 3] = 'i'
    if k > 1: px.update({(0, hi + 3): 'w', (1, hi + 4): 'w', (0, hi + 5): 'w', (3, hi + 4): 'w', (3, hi + 5): 'w', (-3, hi + 6): 'w'})
    if k == 3: px.update({(0, hi + 2): 'k', (1, hi + 3): 'k', (0, hi + 4): 'k', (-1, hi + 5): 'k', (0, hi + 6): 'k'})
    return edge(px)
# --- cowboy: the rope: a loose loop, taut, cut; then the wheel that comes for him
def rope(k, t=0):
    if k == 0: return edge({**{(round(math.cos(a / 20 * math.pi) * 6), round(math.sin(a / 20 * math.pi) * 3) - 8): 's' if a % 4 else 'o' for a in range(40)}, **{(5 + i // 3, -6 + i): 's' if i % 3 else 'o' for i in range(7)}})
    if k == 1: return edge({**{(x, -5): 's' if x % 3 else 'o' for x in range(-8, 9)}, **{(x, -4): 'o' if x % 3 else 'u' for x in range(-8, 9)}})
    if k == 2: return edge(rows('s............s\n.s..........s.\noossoss..ssooo\n.uuuouu..uouuu\n.....s..s.....\n....s....s....'))
    px = {(x, y - 6): 'n' for x in range(-6, 7) for y in range(-6, 7) if 17 < x * x + y * y <= 40}
    for i in range(3):
        a = math.radians(60 * i + t * 14)
        for r in range(-4, 5): px[round(math.cos(a) * r), round(math.sin(a) * r) - 6] = 'y'
    px[0, -6] = 'r'; return edge(px)
# --- imps: the fire they pass on, its fuse shorter each time
def bomb(k, t=0):
    px = {(x, y - 4): 'r' if x + y > 2 else 'o' for x in range(-5, 6) for y in range(-5, 6) if x * x + y * y <= 24}; px[-2, -6] = px[-1, -6] = px[-2, -5] = 'W'
    px.update({(1, -10): 'y', (2, -10): 'y', (0, -10): 'y'}); fuse = [(2, -11), (3, -12), (4, -13), (5, -13), (6, -12), (7, -11)][:(6, 4, 2, 0)[k]]; px.update({q: 'u' for q in fuse}); px = edge(px); x, y = fuse[-1] if fuse else (1, -11)
    s = (((0, 0), 'W'), ((1, 0), 's'), ((-1, 0), 's'), ((0, -1), 's'), ((0, 1), 'o'), ((0, -2), 'o')) if t // 2 % 2 else (((0, 0), 'W'), ((1, -1), 's'), ((-1, -1), 's'), ((1, 1), 'o'), ((-1, 1), 'o'))
    px.update({(x + a, y + b): c for (a, b), c in s}); return px
ART = dict(mecha=blade, hellhound=fires, beekeeper=comb, headless=ear, hag=eye, demon=candle, vultures=man, skeleton=bone, ogre=ground, wolves=moon, cobra=flask, sackman=top, butcher=hook, suit=bubbles, gunslinger=drum, lumberjack=tree, cursed=drop, berserker=heart, cowboy=rope, imp=bomb)
STEPS = {n: 3 for n in ART}; STEPS['gunslinger'] = 6
MOVING = {'beekeeper', 'hellhound', 'sackman', 'berserker', 'cowboy', 'imp'}
def grid(name, k, t=0): return ART[name](k, t) if name in MOVING else ART[name](k)
def box(px): return min(x for x, _ in px), min(y for _, y in px), max(x for x, _ in px), max(y for _, y in px)
if __name__ == '__main__':
    from show import Scene; import sys
    names = list(ART); W, H = 7 * 24 + 6, 19; cols = 2; s = Scene(W * cols, H * 10 + 4); s.frame()
    for i, n in enumerate(names):
        for k in range(STEPS[n] + 1): s.over(Cell(grid(n, k, 3)), i % cols * W + 14 + k * 23, i // cols * H + 19)
    s._close(); im = s.frames[0]; im.resize((im.width * 5, im.height * 5), 0).save(sys.argv[1]); print(im.size, names)
