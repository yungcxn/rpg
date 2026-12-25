# roll.py: the roll toward us and away, one steady ball that turns over: what lies on it (crown, back, seat, soles, face) comes over the top and goes down it, away from us the other way round.
# a frame is one grid (x -8..7, the last row on the ground) and his own head laid over or under it: his hair ball, or the hood from behind. J the jacket's (levels 2, 3, today's cape too), K the long coat's (4, 5).
# C coat, c its shade, L lining, w u trousers and their light, S s sole and its shade, o hand, k ink. light: upper left. one boot ahead of the other: side by side the soles are a toad's eyes.
import functools
from him import ink, frame
TONES = {1: dict(C='r', c='w', L='w'), 2: dict(C='u', c='w', L='r'), 3: dict(C='u', c='w', L='r'), 4: dict(C='u', c='w', L='r'), 5: dict(C='r', c='w', L='u')}
G = {}
def g(name, text): G[name] = [r.strip() for r in text.strip().splitlines()]
g('down1J', '''
......CCCCCC......
....CCCCCCCCCc....
...CCCCCCCCCCCc...
..CCCCCCCCCCCCcc..
..CCcCCCCCCCcCcc..
.CCCcCCCCCCCcCccc.
.CCcCCCCCCCCCcccc.
.CCcCCCCCCCCCcccc.
CCCCCCCCCCCCCccccc
CCCCCCCCCCCCcccccc
CcCCCCCCCCCCcccccc
CcCCCCCCCCCCcccccc
.cCCCCCCCCCcccccc.
.cCCCCCCCCcccccc..
ooCCCCCCCcccccc.oo
oo.CCCCCCccccc..oo''')
g('down1K', '''
...w..w...........
...wC.wC..w.......
....CC.CCwC..w....
....wCCCCCCwCw....
...CCCCCCCCCCCc...
..CCCCCCCCCCCCcc..
..CCcCCCCCCCcCcc..
.CCCcCCCCCCCcCccc.
.CCcCCCCCCCCCcccc.
.CCcCCCCCCCCCcccc.
CCCCCCCCCCCCCccccc
CCCCCCCCCCCCcccccc
CcCCCCCCCCCCcccccc
CcCCCCCCCCCCcccccc
.cCCCCCCCCCcccccc.
.cCCCCCCCCcccccc..
ooCCCCCCCcccccc.oo
oo.CCCCCCccccc..oo''')
g('down2J', '''
.....LLLLLL.....
...LLCCCCCCLL...
..CCCCCCCCCCCc..
.CCCCCCCCCCCCcc.
.CCCCCCCcCCCCcc.
.CCcCCCCcCCCcCc.
.CCcCCCCcCCCccc.
.CcCCCCCcCCCccc.
.CcCCCCCCCCCccc.
.CCCCCCCCCCcccc.
..CCCCCCCCCccc..
..CCCCCCCCcccc..
...CCCCCCcccc...
oo..kkkkkkkk....
oo............oo
..............oo''')
g('down2K', '''
.w...w..........
.wC..wC..w......
..wC..CC.wC.....
..wCC.CCCCC..w..
...CCCCCcCCwCw..
...CCcCCcCCCcc..
..CCCcCCcCCCcCc.
.CCCCCCCCCCCCcc.
.CCcCCCCCCCCcCc.
.CCcCCCCCCCCccc.
.CcCCCCCCCCCccc.
.CcCCCCCCCCCccc.
.CCCCCCCCCCcccc.
..CCCCCCCCCccc..
..CCCCCCCCcccc..
...CCCCCCcccc...
oo..kkkkkkkk....
oo............oo
..............oo''')
g('down3J', '''
...uww..........
..uwwww..uww....
..wwwwwkuwwww...
..kkkkkkwwwww...
.wuwwwwkkkkkkk..
.uwwwwwkwuwwwww.
.wwwwwwwwwwwwww.
.kkwwwwwwwwwwkk.
.LLkkkkkkkkkkLL.
.CCLLLLLLLLLLcc.
.CCCCCCCCCCCCcc.
.CCcCCCCcCCCCcc.
.CCcCCCCcCCcCcc.
..CcCCCCCCCcccc.
ooCCCCCCCCCccc..
oo.CCCCCCCccc.oo
.....CCCccc...oo''')
g('down3K', '''
...uww..........
..uwwww..uww....
..wwwwwkuwwww...
..kkkkkkwwwww.C.
.CLLCCLkkkkkkCC.
.CCCCCCLLCCLLCc.
.CCcCCCCCCCCCCc.
.CCcCCCCcCCCCcc.
.CCcCCCCcCCcCcc.
.CCCcCCCcCCcCcc.
.CCCcCCCcCCcCcc.
.CCCcCCCcCCCccc.
.CCCCCCCCCCCccc.
..CcCCCCCCCcccc.
ooCCCCCCCCCccc..
oo.CCCCCCCccc.oo
.....CCCccc...oo''')
g('down4', '''
...uwww.........
..uwwwwwkuww....
..wwwwwwkwwwwo..
..kkkkkwkuwwwsk.
.kSSSSkkkuwwwsc.
CkSSSSSkkwwwwsc.
CkSSSSskkwwwssLc
CkSSSsskLkkkkLLc
CLkSsskLLLLLLLLc
oLkSSskLLLLLLLLo
oLkSsskLLLLLLLLo
.CLkkkLLLLLLLcc.
.CCLLLLLLLLLLcc.
..CCCLLLLLLccc..
...CCCCCCCccc...
.....CCCccc.....''')
g('up2J', '''
......CCCCC.....
....CCCCCCCCc...
..CCCCCCCCCCCc..
.CCcCCCCCCCcCcc.
.CCcCCCCCCcCccc.
CCCcCCCCCCCCcccc
CCCCCCCCCCCccccc
LLLLLLLLLLLLLLLL
kkkkkkkkkkkkkkkk
wwuuwwwwwwuuwwww
wuuwwwwwkwuwwwww
wuwwwwwwkwwwwwww
.kkkkkwwkkwwwww.
.SSSSskwwuwwkkk.
..SSSskwwwwwk...
...Sskkwwwww....''')
g('up2K', '''
......CCCCC.....
....CCCCCCCCc...
..CCCCCCCCCCCc..
.CCcCCCCCCCcCcc.
.CCcCCCCCCcCccc.
CCCcCCCCcCCCcccc
CCcCCCCCcCCccccc
CCcCCCCCcCCcCccc
CCCLCCCLCCcCCLcc
CCCkLCCkLCCkkccc
CCkwkLLkwLckwkcc
CkwwwkkwwkkwwwkC
.kkkkkwwkkwwwww.
.SSSSskwwuwwkkk.
..SSSskwwwwwk...
...Sskkwwwww....''')
g('up3', '''
..SSSS..........
.SSSSSSkwww.....
.SSSSSskuwwwo...
.SSSSsskuwwws...
..SSsskkuwwws...
..kSSskwwwwss...
.CkSsskwwkkkkCc.
.CLkkkkwwwwkLLc.
CCLkwwwwwwwkLLcc
CLLLkkkkkkkLLLLc
oLLLLLLLLLLLLLLo
oCCLLLLLLLLLLcco
..CCCCCCCCCCcc..
................
................
................
................''')
g('up4', '''
....uww..uww....
...uwwwwkwwww...
...wwwwwwwwww...
..Ckkkkkkkkkkc..
.CCLLLLLLLLLLcc.
CCLLLLLLLLLLLLcc
CLLLLLLLLLLLLLLc
CLLLLLLLLLLLLLLc
CCLLLLLLLLLLLLcc
CCLLLLLLLLLLLLcc
.CCLLLLLLLLLLcc.
ooCCLLLLLLLLccoo
oo.CCCCCCCCcc.oo
.....CCCccc.....''')
g('leapdownK', '''
...w..w.........
...wCCCwCC.w....
....CCCCcCCCCc..
...CCcCCcCCcCCc.
...CCcCCCCCcCcc.
..CCCCCCCCCCCccc
..CCCCCCCCCCCccc
..CCCCCCCCCCCccc
..CCCCCCCCCCCccc
..CCCCCCCCCCCccc
.CCCc......CCccc
.CCCc......CCcc.
CCCc........CCcc
CCCc........CCcc
CCc..........Ccc
ooo..........ooo
.oo..........oo.''')
g('leapdownJ', '''
...CCCCCCCCcc...
...CCcCCCCcCcc..
..CCcCCCCCcCccc.
..CCCCCCCCCCccc.
..CCCCCCCCCCccc.
..CCCCCCCCCCccc.
..CCCCCCCCCCccc.
..CCCCCCCCCCccc.
..CCCCCCCCCCccc.
.CCCc......CCccc
.CCCc......CCcc.
CCCc........CCcc
CCCc........CCcc
CCc..........Ccc
ooo..........ooo
.oo..........oo.''')
g('leapupK', '''
.oo..........oo.
.CCc........CCc.
.CCCc......CCcc.
..CCCCCCCCCCCcc.
..CCCCCCCCCCcc..
..CCCCCCCCCCcc..
..CCCCCCCCCCcc..
..CCcCCCcCCCcc..
.CCCcCCCcCCcCcc.
.CCcCCCCcCCcCcc.
.CCcCCCCcCCCccc.
CCCcCCCccCCCcccc
CCcCCcCwcCCcCccc
Cc.CC.ww.Cc.wcCc
C..Cw.ww.wC.w.cw
w..w..ww.kSSs.w.
.....kwwwkSSss..
......wwwkSss...
......kkk.......''')
g('leapupJ', '''
.oo..........oo.
.CCc........CCc.
.CCCc......CCcc.
..CCCCCCCCCCCcc.
..CCCCCCCCCCcc..
..CCCCCCCCCCcc..
..CCCCCCCCCCcc..
..CCcCCCcCCCcc..
..CCcCCCcCCcCc..
..LLLLLLLLLLLL..
...wwuwwwwuwww..
...wuwwwkwwwww..
...uwwwk.wwwww..
...wwww..kwwwk..
...uwww..SSSSs..
...wwww..SSSss..
...wwww...Sss...
...www..........''')
def leap(d, level):                                      # the first frame of the long roll: arms out ahead, legs or tails behind
    rows = G['leap' + d + ('K' if level > 3 else 'J')]; q = small(rows, -8, 1 - len(rows), {**TONES[level], **SOLE}); h = head(level)
    if d == 'down': lay(q, {(x, y - 2): c for (x, y), c in face(level).items()})
    else: lay(q, {(x, y - 10): c for (x, y), c in h.items()})
    return ink(q)
HEADS = {('down', 1): (0, 0, 1), ('down', 2): (0, 0, 0), ('up', 3): (0, 0, 0), ('up', 4): (0, 0, 1)}      # his head in a frame: dx, dy, over the grid or under it
SHOES = '''
..uww......uww..
.uwwwk....kuwwk.
.wwwww....wwwww.
..kkk......kkk..'''.split()
def small(rows, x0, y0, T={}): return {(x0 + i, y0 + j): T.get(c, c) for j, r in enumerate(rows) for i, c in enumerate(r) if c != '.'}
def lay(q, part):                                        # over what is there, its own ink round it
    for x, y in part:
        for p in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if p not in part and p in q: q[p] = 'k'
    q.update(part)
@functools.lru_cache(maxsize=None)
def head(level):                                         # the crown of his head, its lowest row at 0: his own hair ball out of his own roll, or the hood from behind
    import opencoat as oc
    if level < 4: q = {p: c for p, c in frame('roll', 'down', 1).px.items() if c in 'uw'}
    else: q = oc.wear('idle', 'up', 0, level); t = min(y for _, y in q); q = {(x, y): c for (x, y), c in q.items() if y <= t + 11 and c != 'k'}
    xs = [x for x, _ in q]; b = max(y for _, y in q); m = (min(xs) + max(xs) + 1) // 2; return {(x - m, y - b): c for (x, y), c in q.items()}
SOLE = dict(S='s', s='o')
def ball(d, i, level):                                   # frames 1 to 4 toward us, 2 to 4 away -> px
    n = f'{d}{i}'; rows = G.get(n) or G[n + ('K' if level > 3 else 'J')]; q = small(rows, -len(rows[0]) // 2, 1 - len(rows), {**TONES[level], **SOLE})
    if (d, i) in HEADS:
        dx, dy, over = HEADS[d, i]; h = {(x + dx, y + dy): c for (x, y), c in head(level).items()}
        if over: lay(q, h)
        else: h = ink(h); lay(h, q); q = h
    return ink({p: c for p, c in q.items() if p[1] <= 0})
def feet(q, level):                                      # toward us, sitting up: knees drawn up before him, both soles down
    q = dict(q); lay(q, small(['..uww......uww..', '.uwwwwkkkkuwwww.', '.wwwwwwwwwwwwww.', '.wwwwwwwwwwwwww.'], -8, -6)); lay(q, small(SHOES, -8, -3, SOLE)); return ink({p: c for p, c in q.items() if p[1] <= 0})
@functools.lru_cache(maxsize=None)
def face(level):                                         # his head as he ducks, looking ahead; the chin at 0
    import opencoat as oc
    q = oc.rolled('down', 8, level); t = min(y for _, y in q); return {(x, y - t - 12): c for (x, y), c in q.items() if y <= t + 12 and -8 < x < 7 and not (c == 'k' and (y == t or x in (-7, 6)))}
def rolled(d, i, level, duck, leaps):                    # a frame of the roll, d down or up; duck(i): him on his feet in it; leaps: the long roll
    if i == 1 and leaps: return leap(d, level)
    if i in ((1, 2, 3, 4) if d == 'down' else (2, 3, 4)): return ball(d, i, level)
    return feet(duck(i), level) if (d, i) == ('down', 5) else duck(i)
