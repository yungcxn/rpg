# lode.py: the Lodestone: a rust red mask of stone with hollow eyes, carried by a mound of black wet metal that bristles in waves; 2: the stone is cracked, 3: held apart in two
import math, sys
from plate import inside, rows
D = '/home/can/Documents/rpg/agent/workfiles/art/alien/parts'
BEATS = '''beat breath 0,0 0,0 0,0 0,0 0,1 0,1 0,1 0,1
beat lag 0,1 0,0 0,0 0,0 0,-1 0,0 0,0 0,0
beat off 0,0 0,0 -1,0 -1,0 -1,0 0,0 0,0 0,0
beat part 0,0 0,0 0,-1 0,-1 0,-1 0,0 0,0 0,0
light 1 Wybbnnnn
light 2 nWybbnnn
light 3 nnWybbnn
light 4 nnnWybbn
light 5 nnnnWybb
light 6 bnnnnWyb
light 7 bbnnnnWy
light 8 ybbnnnnW
light 9 rrrrrwkw'''
def spine(root, tip, w, n):
    """a wet spine: black, its upper edge catches the light that runs from spine to spine (n: its turn)"""
    px = {}; L = math.dist(root, tip); u = ((tip[0] - root[0]) / L, (tip[1] - root[1]) / L); v = (-u[1], u[0])
    if v[1] > 0 or (v[1] == 0 and v[0] > 0): v = (-v[0], -v[1])
    for j in range(int(L * 3) + 1):
        k = j / (L * 3); h = w * (1 - k) ** .8 / 2
        for e in range(-8, 9):
            q = e / 8 * h; x, y = root[0] + u[0] * L * k + v[0] * q, root[1] + u[1] * L * k + v[1] * q
            px.setdefault((math.floor(x), math.floor(y)), 'n' if q > h * .1 else 'k')
    x, y = math.floor(tip[0] - u[0]), math.floor(tip[1] - u[1]); px[x, y] = str(n % 8 + 1); px[math.floor(tip[0] - u[0] * 2.2), math.floor(tip[1] - u[1] * 2.2)] = str(n % 8 + 1)
    return px
def mound(P, sheen):
    """the body: P its corners, sheen: lines of light that lie on the wet planes, ((x, y), (x, y), letter)"""
    xs, ys = [a for a, _ in P], [b for _, b in P]; px = {}
    for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
        for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
            if inside(P, x + .5, y + .5): px[x, y] = 'k'
    for (a, b), (c, d), w, t in sheen:
        n = int(math.dist((a, b), (c, d)) * 2)
        for i in range(n + 1):
            k = i / n; h = w * math.sin(math.pi * (.12 + .82 * k))
            for e in range(-6, 7):
                q = math.floor(a + (c - a) * k + e / 6 * h / 2), math.floor(b + (d - b) * k)
                if q in px: px[q] = t
    return px
def part(name, px, tail): x, y, r = rows(px); return '\n'.join([f'part {name} at {x} {y} {tail}', *r])
def hand(name, at, tail, text): return f'part {name} at {at} {tail}\n' + text.strip('\n')
def many(S): px = {}; [px.update(spine(*s)) for s in S]; return px
def cut(P, planes, lit='o'):
    """a cut stone: P its corners, planes: (corners, letter) laid over it, its upper left edge lit"""
    px = {}; box = [(x, y) for x in range(64) for y in range(48)]
    for q in box:
        if inside(P, q[0] + .5, q[1] + .5): px[q] = 'u'
    full = set(px)
    for Q, c in planes:
        for q in full:
            if inside(Q, q[0] + .5, q[1] + .5): px[q] = c
    for x, y in full:
        if px[x, y] == 'u' and ((x, y - 1) not in full or (x - 1, y) not in full): px[x, y] = lit
    return px
def thorn(root, tip, w, n):
    """a spine of wet metal: a straight sided thorn, blue on its upper side, a light that runs from one to the next"""
    L = math.dist(root, tip); u = ((tip[0] - root[0]) / L, (tip[1] - root[1]) / L); v = (-u[1], u[0]); px = {}
    if v[1] > 0: v = (-v[0], -v[1])
    A, B = (root[0] + v[0] * w / 2, root[1] + v[1] * w / 2), (root[0] - v[0] * w / 2, root[1] - v[1] * w / 2)
    for x in range(-4, 68):
        for y in range(-4, 50):
            if inside([A, tip, B], x + .5, y + .5):
                s = (x + .5 - root[0]) * v[0] + (y + .5 - root[1]) * v[1]; k = ((x + .5 - root[0]) * u[0] + (y + .5 - root[1]) * u[1]) / L
                px[x, y] = str(n % 8 + 1) if k > .5 and s > -.6 else 'n' if s > 0 else 'k'
    for j in range(5): k = .7 + j * .07; px[math.floor(root[0] + u[0] * L * k), math.floor(root[1] + u[1] * L * k)] = str(n % 8 + 1)
    return px
def thorns(S): px = {}; [px.update(thorn(*s)) for s in S]; return px
def cones(px, S):
    """short wet cones that stand in rows on the metal, as iron does over a magnet: (x, y of the tip, turn), each lit on its upper left side"""
    for x, y, n in S:
        for dx, dy, c in ((0, 0, str(n % 8 + 1)), (-1, 1, 'b'), (0, 1, 'n'), (1, 1, 'k'), (-1, 2, 'n'), (0, 2, 'n'), (1, 2, 'k')): px[x + dx, y + dy] = c
    return px
# ---- facing right: a tall slab leans back in a wave of metal that has him by the edge; its cut face looks right
SLAB_R = '''
..ooooooo..........
.ooooooooou........
oooooooouuuu.......
ooooouuuuuuuww.....
.ooouuuuuuuuwww....
.ooouuuuuuuuuwww...
..ouuuuuuuuuuuwww..
..oouuuuuuuuuuwwww.
...oukkkuuuuuuuwww.
...oukkkkkkuuuuwwkk
...ookkkkkkkkuuwkkk
....oukkk99kkkuk9kk
....ouuukkkkkkuwkkw
....oouuuukkkuuuwww
.....ouuuuuuuuuuuww
.....ouuuuuuuuuuuww
......ouuuuuuuuuww.
......ouuuuuuuuuww.
.......wuuuuuuuww..
.......wwuuuuuww...
........wwwwwww....'''
def grid(at, text):
    x0, y0 = at; return {(x0 + x, y0 + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r) if c != '.'}
def broken(px, way, l, up, low, gap):
    """the stone by level: whole; cracked through along way (corner points); held apart: the upper piece moved by up, the lower by low, gap: the metal that looks out between them"""
    if l == 1: return px
    def side(x, y):
        for (a, b), (c, d) in zip(way, way[1:]):
            if a <= x <= c: return y - (b + (d - b) * (x - a) / ((c - a) or 1))
        return y - (way[0][1] if x < way[0][0] else way[-1][1])
    def far(x, y):
        out = 99
        for (a, b), (c, d) in zip(way, way[1:]): k = max(0, min(1, ((x - a) * (c - a) + (y - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2))); out = min(out, math.hypot(x - a - (c - a) * k, y - b - (d - b) * k))
        return out
    s = {q: (side(*q) or .1, far(*q)) for q in px}; edge = lambda q, c: 'o' if s[q][0] > 0 and s[q][1] < 1.7 and c in 'uw' else c
    if l == 2: return {q: 'k' if s[q][1] < .62 else edge(q, c) for q, c in px.items()}
    out = dict(gap)
    for q, c in px.items():
        if s[q][1] < .5: continue
        dx, dy = up if s[q][0] < 0 else low; out[q[0] + dx, q[1] + dy] = edge(q, c)
    return out
def right(l):
    g = l - 1
    body = mound([(19, 21), (24, 21), (31, 30), (33, 37), (37, 41), (43, 45.4), (15, 45.4), (17, 40), (16, 34), (16, 27)], [((20, 24), (17.6, 34), 2.6, 'n'), ((25, 32), (21, 45), 2.6, 'n'), ((30.6, 34), (36, 45), 2.2, 'n'), ((24.4, 34), (22, 40), 1, 'b')])
    cones(body, [(22, 33, 1), (22, 39, 3), (29, 38, 5)][:1 + g])
    r = (3, 7, 10)[g]; back = [((20, 25), (17 - r * .9, 21 - r * .7), 6, 0), ((20, 30), (15 - r, 27 - r * .4), 6, 1), ((19, 36), (15 - r, 34.4), 6, 2), ((20, 42), (15 - r * .8, 42.6), 5.4, 3)]
    if l > 2: back += [((23, 22), (13, 4), 6, 7)]
    P = [part('spines', thorns(back), 'move lag z 0'), part('body', body, 'move still z 2'), part('foot', thorns([((37, 42.5), (46, 45), 4, 6)]), 'move still z 1')]
    s = grid((22, 11), SLAB_R); way = [(23, 35), (25, 26), (26.4, 24), (26.6, 19), (31, 17), (33, 9)]
    gap = mound([(27, 11), (31, 11), (35, 15), (36, 24), (31, 31), (24, 30), (23, 22)], []); gap.update({})
    P += [part('slab', broken(s, way, l, (-3, -3), (2, 1), gap), 'move breath z 5')] + ([hand('look', '25 20', 'move breath z 7', 'W..\nWW.\n.WW')] if l > 2 else []) + [part('grip', thorns([((21, 30), (32, 31), 4, 5), ((20, 25), (27, 21), 4, 4)]), 'move breath z 6')]
    return P
# ---- from the front: the same slab upright, a little turned, spines to both sides
SLAB_D = '''
....oooooooo......
...oooooooouuw....
..oooooouuuuuww...
.oooouuuuuuuuuww..
ooouuuuuuuuuuuwww.
ooouuuuuuuuuuuuww.
oouuuuuuuuuuuuuwww
oouuuuuuuuuuuuuwww
okkkuuuuuuuuukkkww
okkkkkuuuuukkkkkww
.kkkkkkuuukkkkkkw.
.ouk99kuuuk99kkww.
.ouukkkuuukkkkuww.
..ouuuuuuuuuuuuw..
..ouuuuuuuuuuuww..
..oouuuuuuuuuuww..
...ouuuuuuuuuww...
...wuuuuuuuuuww...
....wuuuuuuuww....
....wwuuuuuwww....
.....wwwwwww......'''
def down(l):
    g = l - 1
    body = mound([(25, 20), (38, 20), (40, 28), (39, 35), (42, 41), (46, 45.4), (17, 45.4), (21, 41), (24, 35), (23, 28)], [((25, 30), (19, 45), 2.8, 'n'), ((31, 34), (28, 45), 2.8, 'n'), ((37, 33), (42, 45), 2, 'n'), ((24, 33), (20.6, 41), 1, 'b')])
    cones(body, [(26, 38, 1), (36, 38, 4), (35, 42, 6)][:1 + g])
    r = (2, 5, 8)[g]; back = [((25, 25), (22 - r * .8, 19 - r), 7, 0), ((24, 31), (19 - r, 26 - r * .7), 7, 1), ((23, 38), (17 - r, 34 - r * .4), 6, 2), ((38, 25), (41 + r * .8, 19 - r), 7, 5), ((39, 31), (44 + r, 26 - r * .7), 7, 4), ((40, 38), (46 + r, 34 - r * .4), 6, 3)]
    s = grid((23, 11), SLAB_D); way = [(27, 36), (29, 27), (30.6, 25), (31, 18), (34, 16), (36, 9)]
    gap = mound([(29, 10), (33, 9), (37, 14), (38, 22), (34, 31), (26, 30), (26, 20)], []); gap.update({})
    return [part('spines', thorns(back), 'move lag z 0'), part('body', body, 'move still z 2'), part('slab', broken(s, way, l, (-3, -3), (3, 1), gap), 'move breath z 5'), *([hand('look', '30 18', 'move breath z 7', '.WW\n.WW\n..W\nW..\nWW.\nWW.')] if l > 2 else []), part('grip', thorns([((22, 31), (29, 28), 4, 5), ((41, 31), (35, 29), 4, 4)]), 'move breath z 6')]
if __name__ == '__main__':
    for l in (1, 2, 3):
        for f, fn in (('right', right), ('down', down)):
            open(f'{D}/lode{l}_{f}.txt', 'w').write(BEATS + '\n' + '\n'.join(fn(l)) + '\n')
