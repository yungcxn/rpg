# set_j.py: the gem king. the stones grow on the crown like crystal on a rock, by level over his shoulders and the hem
from parts_i import *
NAME = 'the gem king'
LINE = 'Emerald, ruby and sapphire have grown over his crown like crystal over rock, and a glint walks from stone to stone.'
LEVELS = ('Gold crown with three cut stones, dark wine cape, one ruby at the throat.', 'The stones break out of the gold, a shoulder of crystal on each side, a jewelled gold hem.', 'The crown is a cluster of tall crystals, more break out of his shoulders and hem; splinters fall and lie glinting in the grass.')
# stones are drawn with digits: 1 lit facet, 2 colour, 3 dark facet of the left stone, 4 5 6 the middle one, 7 8 9 the right one
RU, EM, SA = 'erw', 'lgn', 'Wyb'
SEE = dict(down=(RU, EM, SA), right=(EM, SA, RU), up=(SA, RU, EM), left=(SA, RU, EM))
C = {1: (-7, -24, '''
......kk......
.kk..k45k..kk.
k12k.k45k.k78k
k123kk56kk789k
ks3sksouskss9k
kssuossssussuk
kWsssosssosouk
kuouuuuuuuuuwk
.kkkkkkkkkkkk.'''), 2: (-8, -27, '''
.......k........
..k...k4k....k..
.k1k..k45k..k7k.
k112k.k45k.k778k
k123kk4456kk789k
k123kk4456kk789k
.k13k.k46k.k79k.
ks3sskk5kksss9sk
kWsssssusssssuok
ksskksskkssskkuk
kuouuuuuuuuuuuwk
.kkkkkkkkkkkkkk.'''), 3: (-8, -29, '''
......k.........
.....k4k.....k..
.k...k45k...k7k.
k1k.k445k...k78k
k12kk4456k.k778k
k122k4456k.k789k
k123k4456kk7789k
.k123k4556k789k.
kk12k2k56k8k89kk
ksk3s5s6ks8s9suk
kWsssk5ksssk8sok
ksokssssukssousk
kuouuuuuuuuuuuwk
.kkkkkkkkkkkkkk.''')}
def stones(px, see):
    return {p: (see[(int(c) - 1) // 3][(int(c) - 1) % 3] if c.isdigit() else c) for p, c in px.items()}
def glint(px, t, spots, long=5):                                                      # a hard slant of light that wanders: spots (x, y) one after the other
    n = 24 // len(spots); i, a = (t // n) % len(spots), t % n; o = {}; x, y = spots[i]
    if a >= long: return o
    for k in ((0,), (-1, 0, 1), (-1, 0, 1), (0, 1), (1,))[min(a, 4)]:
        if (x + k, y - k) in px and px[x + k, y - k] != 'k': o[x + k, y - k] = 'W'
    return o
FRONT = {1: '''
.kkwrrrrrwkk..
kwwkkrerkkwwwk
kwrkskrkskwkwk
kwrknsksnkwwkk
kwwknnsbnkwwk.
kwwknnnbnkwwk.
kwwkssusukwkk.
.kwknnnbnkwkk.
.kkknnnnnkkk..''', 2: '''
.kkkwwkknwkkkk..
k12kkwnnbkkkk78k
k1223ksrrwkk789k
.k23ksserwsuk9k.
kwrkkksrwskkwwk.
kwrkknnsnnbkwwk.
kwwkkssususkkwk.
kwwkknnunnbkkwk.
.kkkkkkkkkkkkk..''', 3: '''
.k..............k.
k1k............k7k
k12kkwwkknwkkkk78k
k122kkwnnbkkkk788k
k1223kkerwkkk7889k
.k123ksrrwsukk789k
..kkkskrwksukkk9k.
.kwrkknnsknnbkwwk.
.kwrkkssususukkwk.
.kwwkknnsunnbkkwk.
..kkkkkkkkkkkkkk..'''}
def gemhem(c, lv, see, d):                                                            # along the lowest rows of the cape: gold, at 3 with stones in it
    low = {}
    for x, y in c: low[x] = max(low.get(x, -99), y)
    xs = sorted(low); o = {}
    for i, x in enumerate(xs):
        y = low[x]
        if lv == 1: o[x, y] = 'u' if i % 3 else 'w'
        else:
            o[x, y] = 'u' if i % 4 < 2 else 'w'; o[x, y - 1] = 's' if i < len(xs) * .6 else 'o'
            if lv == 3 and i % 5 in (1, 2, 3) and 0 < i < len(xs) - 1:
                s = see[(i // 5) % 3]; j = i % 5 - 1
                o[x, y - 1] = s[j]; o[x, y] = s[2] if j else s[1]
                if j == 1: o[x, y - 2] = s[0]
    return {p: v for p, v in o.items() if p in c}
def dress(fr, lv, t): return done(_dress(fr, lv, t), fr)
def _dress(fr, lv, t):
    if fr.dir == 'left':
        r = _dress(at(fr.act, 'right', t), lv, t); hd = headpx(fr); old = mirror(headpx(at(fr.act, 'right', t)))
        body = {p: c for p, c in mirror(r.body).items() if p not in old}
        fnt = {p: c for p, c in mirror(r.front).items() if p[1] > -15 + fr.bob}
        cr = crown(fr, lv, t, 'left')
        return Look(over(body, hd), mirror(r.behind), over(fnt, cr), over({p: c for p, c in mirror(r.glow).items() if p[1] > -14}, shine(cr, fr, lv, t)), ground(fr, lv, t))
    b, walk = fr.bob, fr.act == 'walk'; st = wave(t, 4); see = SEE[fr.dir]
    lag = lambda k: (wave(t, 4, -.25 * k) * 1.4 if walk else wave(t, 1, -.2 * k) * .9) * k ** 1.5
    head = headpx(fr); cr = crown(fr, lv, t, fr.dir); behind, front = {}, {}; body = {}; gl = {}
    if fr.dir == 'down':
        keys = {1: ((-9, -7, 6), (1, -8, 7)), 2: ((-9, -7, 6), (-4, -8, 7), (0, -9, 8)), 3: ((-9, -7, 6), (-4, -8, 7), (1, -9, 9))}[lv]
        hem = tails((0, .3, keys[-1][0], keys[-1][0] - 2), (.3, .7, -3, -3), (.7, 1, keys[-1][0], keys[-1][0] - 2))
        c = cloth(keys, 'w', ((.05, 2, 'r', -9), (.17, 1, 'k', -5), (.93, 2, 'k', -5)), hem, lag); c.update(gemhem(c, lv, see, 'down')); behind = ring(c)
        body = over(steps(fr), stones(rows(-6 - lv, (-12 if lv == 3 else -10) + b, FRONT[lv]), see), swing(fr), head)
        gl = glint(body, t + 12, ((-7, -8 + b), (5, -8 + b)) if lv > 1 else ((-1, -9 + b),) * 2, 4)
    elif fr.dir == 'up':
        body = over(steps(fr), head)
        keys = {1: ((-11, -4, 3), (-8, -7, 6), (0, -8, 7)), 2: ((-11, -5, 4), (-8, -7, 6), (-3, -7, 6), (0, -9, 8)), 3: ((-11, -5, 4), (-8, -7, 6), (-3, -7, 6), (2, -10, 9))}[lv]
        e = keys[-1][0]; hem = {1: None, 2: tails((0, .5, e, e - 2), (.5, 1, e, e - 2)), 3: tails((0, 1, e, e - 3))}[lv]
        c = cloth([(y + b, l, r) if y < -4 else (y, l, r) for y, l, r in keys], 'w', ((.13, 2, 'r', -8), (.3, 1, 'k', -5), (.42, 2, 'r', -7, -2), (.6, 1, 'k', -6), (.72, 1, 'r', -7, -3), (.93, 3, 'k', -6)), hem, lag)
        c.update(gemhem(c, lv, see, 'up')); front = ring(c)
        front.update(stones(rows(-8, (-12 if lv < 3 else -13) + b, {1: '''
...kkkkkkkkkk...
..kssossssuuuk..
...kkkkkkkkkk...''', 2: '''
...kkkkkkkkkkk..
.kkkssossssukkk.
k12kkkskskkkk78k
k1223kkskkkk789k
.k23k.kkkk..k9k.''', 3: '''
k1k..........k7k
k1kssossssuukk7k
k122kskkkskkk78k
k1223ks45skk7889
k1223kk56kkkk789
.k23k..kk...kk9k'''}[lv]), see))
        gl = glint(front, t + 12, ((-7, -9 + b), (5, -9 + b)), 4) if lv > 1 else {}
    else:
        back = 1.5 * max(0, st) + 1 if walk else .7 + .7 * wave(t, 1)
        coat = cloth(((-10 + b, -3, 2), (-6, -3, 3), (-2, -4, 3)), 'n', ((.95, 1, 'b', -9), (.7, 1, 'k', -5))); coat.update({(x, -5): 'su'[x > 0] for x in range(-3, 4)})
        body = over(boots(fr, 'n', 'k'), ring(coat), head)
        keys = {1: ((-10 + b, -4, 0), (-6, -6, -1), (0, -8 - back, -2)), 2: ((-10 + b, -5, 1), (-6, -7, -1), (0, -9 - back, -2)), 3: ((-10 + b, -5, 1), (-6, -7, -1), (-2, -9 - back * .6, -1), (1, -12 - back, -2))}[lv]
        hem = {1: None, 2: None, 3: tails((0, 1, 1, 0))}[lv]
        c = cloth(keys, 'w', ((.15, 2, 'r', -8), (.4, 1, 'k', -6), (.62, 1, 'r', -7, -3), (.9, 1, 'k', -6)), hem); c.update(gemhem(c, lv, see, 'right'))
        a = ARM[fr.i] if walk else 0
        front = over(ring(c), ring(limb(-2, -9 + b, -2 + a, -5 + b, 3, 'bnn', 'oow')))
        front.update(move(stones(rows(-6, -10, {1: '''
.kkkkkkkkk
.kssssusuk
..kkkkkkk.''', 2: '''
...kk.kkkkk
..k78kssusk
.k7889kkkk.
.k7889k....
..k89k.....''', 3: '''
..kk..kkkkk
.k7kkkssusk
.k788k8kkk.
k77889k9k..
.k7889889k.
..k889k9k..
...kk.kk...'''}[lv]), see), 0, b)); front = {p: c for p, c in front.items() if p not in head}
    return Look(body, behind, over(front, cr), over(gl, shine(cr, fr, lv, t)), ground(fr, lv, t))
def crown(fr, lv, t, d): x0, y0, g = C[lv]; return stones(rows(x0, y0 - 1 + fr.bob, g), SEE[d])
def shine(cr, fr, lv, t):
    b = fr.bob - 1; return glint(cr, t, {1: ((-5, -20 + b), (4, -20 + b)), 2: ((-6, -22 + b), (0, -23 + b), (5, -22 + b)), 3: ((-6, -24 + b), (-1, -25 + b), (5, -24 + b))}[lv])
CHIP = ((0, 0), (1, 0), (0, 1), (1, 1), (2, 0), (-1, 1))
def ground(fr, lv, t):                                                                # at 3 splinters break off his shoulders, fall, lie glinting and sink into the grass
    if lv < 3: return {}
    o = {}; vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0)
    for j, (x, s) in enumerate({'down': ((-11, 0), (11, 2), (-13, 1)), 'up': ((-12, 0), (10, 2), (12, 1)), 'right': ((-10, 0), (-13, 2), (-7, 1)), 'left': ((9, 0), (12, 2), (6, 1))}[fr.dir]):
        a = (t + j * 8) % 24
        if a > 15: continue
        y = (-9, -8, -6, -3, 1)[min(a, 4)]; k = max(0, a - 4); c = SEE[fr.dir][s]; px, py = round(x - vx * k), round(y + j % 2 - vy * k)
        if not (-38 < px < 36 and -48 < py < 19): continue
        for m, (p, q) in enumerate(CHIP[:6 if a < 12 else 4 if a < 14 else 3]): o[px + p, py + q] = 'W' if m == 0 and a % 4 < 2 else (c[0], c[0], c[1], c[1], c[2], 'k')[m]
    return o
