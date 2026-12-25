"""back: him from behind, on the front's poses: the skull over his shoulders with the snout away from us, blades down the spine, wings as a mantle, haunches and tail nearest"""
import detail, red
from detail import *

SKULL = {1: '''
....kkkk....
...krrrwk...
.kkkrrrwkkk.
krrrrrrrrrwk
krrrrrrrrrwk
krrrrrrrrwwk
krrrrrrrrwwk
.kwrrrrrwwk.
..kwwwwwwk..
...kkkkkk...''', 2: '''
....kkkk....
...krrrwk...
...krrrwk...
.kkkrrrwkkk.
krrrrrrrrrwk
krrrrrrrrrwk
krrrrrrrrwwk
.krrrrrrwwk.
.kwrrrrrwwk.
..kwwwwwwk..
...kkkkkk...''', 3: '''
.....kkkk.....
....krrrwk....
...krrrrwwk...
.kkkrrrrwwkkk.
krrrrrrrrrrwwk
krrrrrrrrrrwwk
krrrrrrrrrrwwk
.krrrrrrrrwwk.
.kwrrrrrrrwwk.
..kwwrrrwwwk..
...kkkkkkkk...'''}
HEEL = {1: '.kkk.\nkrrwk\nkrrwk\nkukuk', 2: '.kkkk.\nkrrrwk\nkrrrwk\nkukkuk', 3: '.kkkkk.\nkrrrrwk\nkrrrwwk\nkuwkwuk'}
TAIL = {1: [(0, -10, 2.9), (0, -5, 2.6), (1, 0, 2.1), (4, 3.5, 1.5), (9, 3.5, .7)], 2: [(0, -10, 3.2), (-.5, -5, 2.9), (0, 0, 2.5), (3, 4, 1.9), (8, 5.5, 1.3), (13, 4, .7)], 3: [(0, -10, 3.6), (-1, -5, 3.2), (-1, 0, 2.8), (2, 4, 2.2), (8, 6, 1.6), (14, 4, .8)]}
CROWN = {1: [(4.5, 2, 1.5), (7.5, -.5, 1.1), (10, -3.5, .4)], 2: [(5, 2, 1.8), (10.5, 0, 1.6), (15, -3, 1.1), (17, -7, .4)], 3: [(5.5, 2.5, 1.9), (10.5, 1.2, 1.7), (15, -1, 1.2), (18, -4.5, .4)]}
def hind(px, P, q, s):
    lay(px, mass(P, 'rwk', (BODY[q.lv][0] + (.2 if s > 0 else 0), BODY[q.lv][1]))); x, y = P[-1][:2]; rows = HEEL[q.lv]; w = len(rows.split()[0]); grid(px, rows, round(x * K[0]) - w // 2, round((y + 2) * K[1]) - 3)
def back_view(px, q):
    p = red.pose(q); L = q.lv; go = getattr(p, 'legs', {}); sx, sy, sr = p.sh; sy -= q.b; lean, hx = getattr(p, 'lean', 0), round(getattr(p, 'turn', 0)); hy = round(p.head - (4, 4, 8.5)[L - 1] - .8 * getattr(p, 'ahead', 0)) - q.h; wag = getattr(q, 'wag', wave(q.t, 2, .1)); hipy = getattr(p, 'hip', (0, 0))[1]; hipx = getattr(p, 'rump', 0)
    foot = lambda P, n: toward(P, go[n], -1) if n in go else P
    for s in (1, -1): leg(px, foot([(s * sx + lean, sy, sr * .8), (s * (sx + 1.2), -12, 2.2), (s * (sx + .5), -8, 1.7), (s * (sx + .5), -6, 1.5)], 'fn' if s > 0 else 'ff'), q, 0, True, True)
    rows = SKULL[L].strip('\n'); half = rows.index('\n') // 2
    lay(px, mass([(hx, hy + 9, 4.4), (lean, sy, 5)], 'rwk', NECK[L])); stamped(px, rows, hx - half, round(hy * K[1]), L)
    for s in (1, -1): lay(px, mass([(x * s + hx, y + hy + 3, r) for x, y, r in CROWN[L]], 'suw', (-.35 if s < 0 else -.1, -1.1)))
    drop = (0, 0, 4.5)[L - 1]
    lay(px, mass([(lean - 5, sy, 3.6), (lean, sy - 1.2, 5.6), (lean + 5, sy, 3.6)], 'rwk', NECK[L])); lay(px, mass([(lean, sy, 6.4), ((lean + hipx) / 2, (sy - 11 + hipy) / 2, 6.2), (hipx, -11 + hipy, 5.8)], 'rwk', NECK[L]))
    for s in (1, -1): wing(px, q, (sx * .72 + lean * s, sy - 1), (p.wrist[0], p.wrist[1] - q.b + drop), [(x, y + drop * .5) for x, y in p.tips], (7.4, 7.2, 7.4)[L - 1] * (1 + (getattr(p, 'broad', 1) - 1) * .4), (1, .5, -.4)[L - 1], s=s, turned=s > 0)
    lay(px, mass([(hipx, -13 + hipy, 5), (hipx, -10 + hipy, 5.6)], 'rwk', BODY[L]))
    for s in (1, -1): hind(px, foot([(s * 4.6 + hipx, -10.5 + hipy, 4.2), (s * 6.4 + hipx * .5, -7, 3), (s * 5.8, -4, 1.9), (s * 6, -2, 1.7)], 'hn' if s > 0 else 'hf'), q, s)
    grown = YOUTH.get(L, {}).get('tail', 1); T = [(x * grown + getattr(p, 'swing', 0) * i * i / 9 + hipx * (1 - i / 5), (y + 10) * grown - 10 + hipy * (1 - i / 5) - getattr(p, 'up', 0) * i * .8 - (wag * 1.5 if i == len(TAIL[L]) - 1 else 0), r) for i, (x, y, r) in enumerate(TAIL[L])]
    lay(px, mass(T, 'rwk', BODY[L]))
    # the blades of his mane run down the spine, the nearer over the farther
    m = YOUTH.get(L, {}).get('mane', 1); up = max(0, p.mane); spine = crv([(lean, sy - 2), ((lean + hipx) / 2, -14.5 + hipy), (hipx, -9.5 + hipy)], 10)
    for i, at_ in enumerate((0, .36, .68, 1)[:(3, 4, 4)[L - 1]]):
        x, y = spine[round(at_ * (len(spine) - 1))]; ln = m * (6, 6.6, 7.4)[L - 1] * (.62 + .38 * min(1.5, up)) * (1, .95, .8, .6)[i]
        for s in ((1, -1) if i == 0 else ()): lay(px, leaf((x + s * 2, y + 1), (x + s * (5 + 1.6 * up), y - ln * .8), (4.4, 4.8, 5.4)[L - 1], -.6 * s, 'rwk', (.05, -.75)))
        lay(px, leaf((x, y + 3), (x, y - ln), (5, 5.6, 6.4)[L - 1], 0, 'rwk', (.0, -.75)))
    seams(px, q, p, hipx, hipy)
def seams(px, q, p, x, y):
    """the cracks from behind: a haunch at 1, both and the wing arms at 2 and 3, the root of the tail at 3"""
    crack(px, q, -6.5 + x, -12 + y, ('dldrd', 'dldrdd', 'dldrddr')[q.lv - 1])
    if q.lv > 1: crack(px, q, 5 + x, -11 + y, 'drdl', .3); crack(px, q, -p.sh[0] - 1, p.sh[1] + 1, 'ldl', .1)
    if q.lv > 2: crack(px, q, x - 1, -7 + y, 'drdd', .5); [crack(px, q, m[0] * s - 2, m[1], 'erer', .8) for s in (1, -1) for m in (mix(p.sh[:2], (p.wrist[0], p.wrist[1] + 4.5), .5),)]
plain_front = red.front_view
def front_view(px, q): (back_view if getattr(q, 'back', False) else plain_front)(px, q)
red.front_view = front_view
