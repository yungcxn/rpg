# set_DK_a.py: the blind crown: it has sunk over his eyes, the train is a pool of shadow that crawls after him on fingers
from parts_a import *
NAME = 'the blind crown'
LINE = 'The crown has slipped over his eyes and still shines; he does not. His train has become a pool of shadow that flows after him and feels its way over the ground with fingers.'
LEVELS = ('The crown covers his eyes, a pale mouth is left under it; a small pool with short feelers.',
    'Only the mouth is left. The pool is wide and its fingers are long, bits of shadow tear off behind him.',
    'No face is left, the closed crown sits on the dark. Out of the pool come two great hands that crawl beside him.')
BAND = '''
.ksssssnnsooouk.
.kWuuuuuuuuuuwk.
.ksWpssWpssWpwk.
.kWpnsspnsopnwk.
.ksuuuuuuuuuuwk.
.kWssssssooouwk.
..kkuuooouuwkk..
....kkkkkkkk....'''
CROWN = {1: '''
.......kk.......
.k....kWsk....k.
kWk...ksuk...kuk
ksk..kssouk..kuk
ksskkksnnokkkouk
kWsskssWnoskouwk''' + BAND, 2: '''
.......kk.......
......kWsk......
.k..k.ksuk.k..k.
kWkkWkksukkukkuk
kskkskksukkokkuk
ksskkssnnokkouuk
kWsssksWnoksoouk''' + BAND, 3: '''
.......kk.......
......kWsk......
......ksuk......
.k..k.ksuk.k..k.
kWkkWkksukkukkuk
kskkskksukkokkuk
kWkkWkksukkokkuk
ksskkssnnokkouuk
kWsssksWnoksoouk
.ksssssnnsooouk.
.ksrssrssrsorwk.''' + BAND}
FACE = {1: 'kbbbbbbnnk\nkyWWWyyybk\n.kyWkkkyk.\n..kyWyyk..\n...kkkk...', 2: 'kbbbbbbnnk\n.kyWkkkyk.\n..kyWyyk..\n...kkkk...'}
SIDEFACE = {1: '.kkbbyyyWWk\n.kkbbbyyyWWk\n..kkbbywkkk.\n..kkbbyyWyk.\n...kkkkkkk..', 2: '.kkbbyyyyWWk\n..kkbbywkkk.\n..kkkbyyWyk.\n....kkkkkk..'}
def crown(lv, t): return glint(rows(-8, 0, CROWN[lv]), t, 0, {1: 1.2, 2: 1.4, 3: 1.6}[lv], lv + 1)
def limb(px, x, y, a, n, w0, w1, bend, c='k'):                        # a finger: n cells long, from w0 to w1 thick, bending as it goes
    for i in range(int(n * 2)):
        u = i / max(1, n * 2 - 1); w = lerp(w0, w1, u); a += bend / (n * 2)
        x += math.cos(a) * .5; y += math.sin(a) * .5 * .72
        for dx in range(math.floor(-w / 2 + .5), math.floor(w / 2 + .5) + (w < 1)):
            for dy in range(math.floor(-w / 2 + .5), math.floor(w / 2 + .5) + (w < 1)): px[round(x + dx), round(y + dy)] = c
    return x, y
def pool(lv, t, d, walk):
    px = {}; k = 2 * math.pi; back = dict(down=-k / 4, up=k / 4, right=k / 2, left=0)[d]
    rx, ry = {1: (10, 4), 2: (13, 5), 3: (15, 6)}[lv]; vx, vy = math.cos(back), math.sin(back)
    cx, cy = -.5 + vx * (3 + 2 * lv + walk * 2), 0 + vy * (1 + 1.4 * lv + walk)
    for x in range(-34, 34):
        for y in range(-20, 18):
            a = math.atan2((y - cy) / ry, (x - cx) / rx); r = math.hypot((x - cx) / rx, (y - cy) / ry)
            if r < 1 + .1 * math.sin(3 * a + k * t / N * 2) + .06 * math.sin(5 * a - k * t / N): px[x, y] = 'k'
    n = {1: 7, 2: 9, 3: 8}[lv]; ln = {1: 4.5, 2: 9, 3: 7}[lv]
    for i in range(n):
        f = (i + .5) / n * 2 - 1; a = back + f * (2.2 if walk else 2.7); beat = math.sin(k * t / N * (4 if walk else 1) + i * 2.4)
        L = ln * (1.05 - .45 * abs(f)) * (.85 + .25 * beat); x, y = cx + math.cos(a) * rx * .85, cy + math.sin(a) * ry * .85
        limb(px, x, y, a - f * .5, L, 3, 1, (-1.1 if f > 0 else 1.1) * (.5 + .5 * beat))
    if lv == 3:                                                          # the two hands: arm, palm, four fingers and a thumb
        for s in (-1, 1):
            beat = math.sin(k * t / N * (4 if walk else 1) + (s > 0) * math.pi); reach = 7 + 2 * beat
            side = dict(down=(s * 9, 0), up=(s * 9, 4), right=(-8, s * 4.5), left=(8, s * 4.5))[d]
            a = dict(down=(.35 if s > 0 else math.pi - .35), up=(.5 if s > 0 else math.pi - .5), right=math.pi - s * .5, left=s * .5)[d]
            x, y = limb(px, *side, a, reach, 5, 3, .3 * -s)
            limb(px, x, y, a, 2, 4, 4, 0); x, y = x + math.cos(a) * 1.5, y + math.sin(a)
            for j in (-1.5, -.5, .5, 1.5): limb(px, x + (-math.sin(a)) * j * 1.3, y + math.cos(a) * j * 1.3, a + j * .5, 7.5 - abs(j) * .8 + beat * .8, 1, 1, -j * .3)
    px = {p: c for p, c in px.items() if -38 < p[0] < 37 and -18 < p[1] < 19}; s = set(px)
    for x, y in s:                                                       # a thin cold light on the upper left edge, and slow rings in it that run to the fingers
        if ((x, y - 1) not in s or (x - 1, y) not in s) and (x, y + 1) in s and (x + 1, y) in s and (x + 2 * y) % 5 < 4: px[x, y] = 'n'
        else:
            r = math.hypot((x - cx) / rx, (y - cy) / ry)
            if .55 < r < 1 and abs((r * 2 - t / N * 2) % 1 - .5) < .1 and math.sin(4 * math.atan2((y - cy) / ry, (x - cx) / rx) + 2) > .1: px[x, y] = 'n'
    return px
def torn(lv, t, d):                                                      # walking: bits of the pool stay behind and dry up
    px = {}; vx, vy = SPEED[d]
    for i in range((1, 3, 4)[lv - 1]):
        T = 6; a = (t + i * 5) % T
        if d == 'down': continue
        x = -vx * a + dict(right=-14 - 3 * lv, left=14 + 3 * lv).get(d, (-10, 9, -4, 5)[i] ) ; y = -vy * a + dict(up=7 + lv, down=-6 - lv).get(d, (-2, 2, 0, 3)[i])
        px.update(rows(round(x), round(y), ('.knk.\nkkkkk\n.kkk.', '.nk..\nkkkk.\n..kk.', '.nk.\n.kkk', 'nkk.\n.k..', 'nk\n.k', 'k.\n.k')[a]))
    return px
GOWN = 'nkkkkknkkkkkkkkkknkkkkkk'
def gown(lv, t, d, walk):
    k = 2 * math.pi; hw = {1: 7, 2: 9, 3: 13}[lv]; top = {1: 3, 2: 4, 3: 3}[lv]; y0 = {1: -11, 2: -12, 3: -14}[lv]
    if d in ('down', 'up'):
        px = drape(y0, 1, ((y0, -top), (y0 + 3, -top - 2), (-5, -top - 2 - (lv == 2)), (-1, -hw + 2), (1, -hw)), ((y0, top - 1), (y0 + 3, top + 1), (-5, top + 1 + (lv == 2)), (-1, hw - 3), (1, hw - 1)), GOWN)
        lit = lambda x, y: x < 0 or y < y0 + 2
    else:                                                                # bent forward under the weight, the back a long bow that runs out into the pool
        L, R = {1: (((y0, -1), (y0 + 3, -3), (-4, -3), (-1, -5), (1, -8)), ((y0, 3), (y0 + 3, 3), (1, 3))),
            2: (((y0, -2), (y0 + 2, -6), (-6, -7), (-2, -10), (1, -14)), ((y0, 3), (y0 + 2, 4), (-6, 4), (1, 5))),
            3: (((y0, -2), (y0 + 3, -4), (-7, -6), (-3, -10), (1, -15)), ((y0, 3), (y0 + 3, 4), (-5, 4), (1, 7)))}[lv]; px = drape(y0, 1, L, R, GOWN)
        lit = lambda x, y: x < 0
    e = rim(px, 1); px.update({p: 'n' for p in e if lit(*p) and p[1] < 0})
    if lv > 1: px.update({p: 'u' if p[0] < 1 else 'w' for p in e if p[1] in range(y0, y0 + 3 + lv) and lit(*p)})      # the crown lights his shoulders
    s = lambda y: (.9 if walk else .5) * math.sin(k * t / N * (4 if walk else 1) - y * .5) * min(1, max(0, (y + 7) / 7))
    return inked(rowshift(px, s))
def leak(t, d, walk):                                                     # level 3: the dark burns up out of the crown, black with a violet heart
    px = {}; k = 2 * math.pi
    for x in range(-6, 6):
        h = 5 + 3 * math.sin(x * 1.1 + k * t / N * 3) + 2 * math.sin(x * .7 - k * t / N * 2 + 1) - abs(x + .5) * .5
        for y in range(max(0, round(h)) + 4): px[x + round(.5 * math.sin(k * t / N * 2 + y * .5) * y / 4), -23 - y] = 'k' if y > h + 2 or x in (-6, 5) else 'p' if (x + y) % 5 == 0 and y < h else 'n' if (x - y) % 5 < 2 and y < h + 1 else 'k'
    return px
def dress(fr, lv, t):
    if fr.dir == 'left':
        q = dress(at(fr.act, 'right', t), lv, t); return Look(mirror(q.body), mirror(q.behind), mirror(q.front), mirror(q.glow), {**pool(lv, t, 'left', fr.act == 'walk'), **(clip(torn(lv, t, 'left')) if fr.act == 'walk' else {})})
    d, walk = fr.dir, fr.act == 'walk'; b = fr.bob + (0 if walk or t % 12 not in (7, 8, 9, 10) else 1)
    cr = crown(lv, t); h = len(CROWN[lv].split()); low = {1: -13, 2: -12, 3: -10}[lv]; cr = move(cr, 0, low - h + b)
    if d == 'right': cr = move({(x, y + round((x + .5) * .16)): c for (x, y), c in cr.items()}, 2, 0)
    if d == 'up': cr = move(cr, 0, -1); cr = {p: {'p': 'n', 'W': 's'}.get(c, c) if abs(p[0] + .5) < 2 else c for p, c in cr.items()}
    face = {}; lk = move(leak(t, d, walk), 2 if d == 'right' else 0, b) if lv == 3 else {}
    if lv < 3 and d == 'down': face = move(rows(-5, -13 if lv == 1 else -12, FACE[lv]), 0, b)
    if lv < 3 and d == 'right': face = move(rows(-3, -12 if lv == 1 else -11, SIDEFACE[lv]), 0, b)
    g = gown(lv, t, d, walk); head = drape(-15, -10, ((-15, -5), (-10, -4)), ((-15, 4), (-10, 3)), 'k'); head = move(head, 2 if d == 'right' else 0, b)
    q = Look({**g, **head}, lk, {**face, **cr}, {}, {**pool(lv, t, d, walk), **(clip(torn(lv, t, d)) if walk else {})}); q.ground = clip(q.ground)
    return seal(q)
