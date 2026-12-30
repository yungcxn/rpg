# set_L11.py: his own coat of arms: the cloth behind him is cut into leaves, red with a gold inside; standing they roll up even left and right round him, walking they come undone and stream
from parts3_L11 import *
NAME = 'his own coat of arms'
LINE = 'When he stops, his cape curls up round him and he is a coat of arms.'
LEVELS = ('a red cape to the knee, two leaves of it fold over at his shoulders and show their gold inside',
          'four leaves with a white edge down to the hip, a red cap in the crown, a gold lily on his coat',
          'eight leaves frame him from the crown to the ground; one after the other comes loose and rolls up again, and shreds of red fly off when he walks')
CROWN = {1: '''
......s......
.s...sWo...s.
sso..rsw..soo
.sorrrsowwso.
sssssssssssoo
sbssrssossbou
ouuuuuuuuuuww''', 2: '''
......sW......
.s...srso...s.
sWso..so..soso
.so.rrsoww.so.
.srrrrsowwwwo.
sssssssssssoou
sbbsWrrosbboou
ouuuuuuuuuuuww''', 3: '''
.......W.......
......sso......
..s..sWsoo..s..
.sso..rsw..soo.
sWssorrsowsosoo
.sso.rrsoww.oo.
..srrrrsowwwo..
sssssssssssssou
sWbbssrrWssbbou
ouuuuuuuuuuuuww'''}
FRONT = {1: '''
.nbbbbbbbbn.
bbWWWWWWyynn
bnWbbssbbykn
bnWsbssbsykn
bnWssssssykn
ookybssbykuo
..nkyssykn..
..nnkyyknn..''', 2: '''
.WbbbbbbbbW.
WWWWWWWWyyyy
bbWbbssbbynn
snWsbssbsyko
bnWssssssykn
ookybssbykuo
..nkyssykn..
..nnkyyknn..''', 3: '''
.WWsssssoyy.
WWWWWWWWyyyy
sWWbbssbbyyo
snWsbssbsyko
bnWssssssykn
ookybssbykuo
..skyssyko..
..sskyykoo..'''}
SIDE = {1: '''
.nbsss..
nbbbbbn.
nbbbbnn.
nbbbbsn.
nbbbssn.
nbbbbsn.
osssssu.''', 2: '''
.WWsss..
WWbbbbn.
nbbbbsn.
nbbbssn.
nbbbbsn.
nbbbbbn.
osssssu.''', 3: '''
.WWsss..
WWWbbbs.
nbbbbsn.
nbbbssn.
nbbbbsn.
nbbbbbn.
osssssu.'''}
#        a leaf of cut cloth, to the right: broad at its root, notched below, white along its upper edge; its end has fallen over once and shows the gold side
ROLL = {'drop': '''
...rrrr.....
.rrrrrrrr...
rrrrrrrrrrr.
rrrrrrrrrrrr
rrrrwwkkkkkr
rrrwwksssssk
rrrwkkssssso
rrrrwksssso.
rrrrwksssoo.
rrrwwkssoo..
rrrw.ksoo...
rrww..koo...
.......o....''', 'low': '''
....WWW.........
..WWrrrkWWW.....
.WrrrrrkrrrWW...
WrrrrrrrrrrrrWW.
rrrrrrrrwkkkkkrW
rrrkrrrwkssssssso
rrw.krwwkssssooo
rw...wwksssoo...
w.....wkssoo....
.......kso......
.......ko.......'''.replace('ssssssso', 'sssssso'), 'high': '''
......WWWW....
....WWrrrrWW..
...WrrrrrrrrW.
..kkrrrrrrkkrW
.WrrrrrrwksskW
WrrrrrrwkssssO
rrrrkrrwksssoo
rrrw.kwksssoo.
rrrw..wkssoo..
rrw....kso....
rrw....ko.....
rw............'''.replace('O', 'o'), 'foot': '''
rrrwkssso.....
rrrrwksssoo...
WrrrrwkssssoWW
.WrrrrwkkkkkrW
..WWrrrrrrrrrW
....WWWWWWWWW.'''}
STAND = {1: (('drop', 2, -12, 1),), 2: (('low', 4, -8, 1), ('low', 4, -17, 1)), 3: (('foot', 1, -1, 1), ('high', 5, -25, 1), ('low', 4, -7, 1), ('low', 5, -16, 1))}
SIDEROLL = {1: (('drop', -1, -12, 1),), 2: (('low', 0, -8, 1), ('low', 0, -17, 1)), 3: (('foot', 0, -1, 1), ('high', -1, -24, 1), ('low', 0, -7, 1), ('low', 1, -16, 1))}
#          walking: root, way, long, how far it sinks along its way: behind him; from the front only the ends show past his hips, from behind they trail below his back
FLY = {'down': {1: ((4, -8, -62, 11, 8),), 2: ((3, -6, -70, 10, 6), (5, -9, -52, 13, 0)), 3: ((3, -5, -76, 10, 8), (4, -7, -62, 13, 6), (5, -9, -46, 14, -6))},
       'up': {1: ((3, -7, -70, 13, -6),), 2: ((1, -5, -84, 14, 0), (4, -7, -66, 15, -8)), 3: ((1, -4, -89, 17, 2), (3, -5, -76, 18, -2), (5, -8, -62, 17, -10))},
       'side': {1: ((1, -9, -14, 16, -16),), 2: ((1, -6, -34, 16, 20), (1, -9, -4, 19, -18)), 3: ((0, -4, -46, 16, 40), (1, -6, -24, 20, 16), (1, -9, 4, 22, -20))}}
def stream(x, y, a, long, sink, t, lv, ph):            # the same leaf undone: it streams, a wave runs out along it, its end turns over and shows the gold
    f = path(x, y, a, long, sink, 0, .99, wob=lambda s: 13 * s * sin(2 * pi * (2 * t / N - .9 * s + ph)))
    turn = .08 * sin(2 * pi * (2 * t / N + ph + .3))
    def tone(s, v):
        if s > .8 + turn - .16 * v: return 's' if v < .7 else 'o'
        return ('W' if lv > 1 and s > .12 else 'r') if v < .2 else 'r' if v < .62 else 'w' if v < .8 or s < .4 else 'o'
    return ribbon(f, lambda s: (4.4 + 1.8 * sin(pi * min(1, s * 1.25))) * (1 if s < .7 else 1 - 2.2 * (s - .7)), tone)
def loose(kind, x, y, a):                              # standing, one leaf slips: its end drops open and is rolled up again
    if a < .3: return None
    return rows(x, y, '''
....WWW...........
..WWrrrkWWW.......
.WrrrrrkrrrWWW....
WrrrrrrrrrrrrrWW..
rrrrrrrrrrrrrrrrW.
rrrkrrrwwwrrrrrrW.
rrw.krwkssswwrrrrW
rw...wwkssooowwrrW
w.....wksoo..kwrrr
.......koo....kwrr
...............ksr
...............kso
................oo''' if a > .75 else '''
....WWW.........
..WWrrrkWWW.....
.WrrrrrkrrrWW...
WrrrrrrrrrrrrWW.
rrrrrrrrrwwwrrrW
rrrkrrrwksskwrrr
rrw.krwwksssokrr
rw...wwkssssookr
w.....wkssooksss
.......ksoo.koso
.......koo...oo.''')
FIELD = {1: '''
.rrrrrrrrrww.
rrrrwrrrrwrrw
rrrwrrrrrwrrww
rrrwrrsrrwrrww
rrwrrsssrrwrww
rrwrssssorwrww
rrwrrossorrwrww
rwrrrsosrrrwrww
ssssssssssoooou
.uuuuuuuuuuuww.''', 2: '''
.ssssssssssou.
.sbbbbsbbbbno.
.sbbbsssbbbno.
.sbsbsssbsbno.
.sbssssssssno.
.sbbsssssobno.
.sobbbsobbnno.
..sobsssobno..
...sobbbnno...
....sobnno....
.....soou.....''', 3: '''
sssssssssssssou
sbbbbbbsbbbbbno
sbbbbbsssbbbbno
sbbsbbsssbbsbno
sbsssbsssbsssno
sbsbssssssobono
sbbbbssssobbbno
sbbbssssssobnno
.sbbbbssobbnno.
..sbbbbobbbno..
...sobbbbnno...
.....sobno.....
.......u.......'''}
def rolled(kind, x, y, way, lv):                      # way -1: the same leaf turned head down
    g = ROLL[kind].split(); px = rows(x, y, ' '.join(g[::way]))
    if way < 0:
        px = {p: {'W': 'w', 'w': 'W'}.get(c, c) if False else c for p, c in px.items()}
    return px if lv > 1 else {p: 'r' if c == 'W' else c for p, c in px.items()}
def leaves(fr, lv, t):
    o, pr = [], fr.dir in ('right', 'left')
    if fr.act == 'walk':
        F = FLY['side' if pr else fr.dir][lv]
        for i, l in enumerate(F):
            if pr: o.append(mirror(stream(*l, t, lv, i * .22)))
            else: o += [stream(*l, t, lv, i * .2), mirror(stream(*l, t, lv, i * .2 + .4))]
        return o
    if lv > 1 and not pr: o.append({(x, y): 'w' for x in range(-9, 9) for y in range(-13, -3)})     # the cape they are cut from
    S = (SIDEROLL if pr else STAND)[lv]; n = len(S); last = n - 1
    order = {1: (0,), 2: (0, 1), 3: (0, 2, 3, 1)}[lv]
    for i, l in enumerate(S):
        k = order.index(i); b = event(t, 1 + 2 * k, 2 + 2 * k, 3 + 2 * k, 4.5 + 2 * k) > .5      # from the ground up each pair draws a breath, one after the other
        q = rolled(*l, lv); q = move(q, int(b), 0)
        if b: q = swap(q, 'o', 's')
        slip = loose(*l[:3], event(t, 12, 15, 17, 19)) if i == last and lv > 1 else None
        if slip: q = slip
        if pr: o.append(mirror(q)); continue
        o += [q, mirror(rolled(*l, lv) if slip else q)]
    return o
SHRED = ('rr. Wrr .ww', 'Wr. rrw', 'rW .r ww', 'rw w.', 'w')
def under(fr, t):                                     # level 1: the short cape itself, behind him to the knee
    w = wave(t, 4 if fr.act == 'walk' else 2) * (1.6 if fr.act == 'walk' else .6)
    if fr.dir == 'down': return sheet(-9, 1, lambda q: -8 - 4 * q + w * q, lambda q: 7 + 4 * q + w * q, lambda u, q, x, y: 'o' if q > .99 else pick('rrwrrrrrwww', u))
    return sheet(-10, -2, lambda q: -3 - (3 + 1.6 * (fr.act == 'walk')) * q - abs(w) * q, lambda q: 1, lambda u, q, x, y: 'o' if q > .99 else pick('rrwrrw', u))
def shreds(fr, lv, t):                                 # walking, scraps of the red come off the ends and stay behind
    o = {}
    if fr.act != 'walk' or lv < 2: return o
    for i in range(3 if lv == 3 else 1):
        a = (t + i * 8) % 24
        if a > 10: continue
        dx, dy = drift(fr, a); s = {'down': (1, -1)[i % 2], 'up': (1, -1)[i % 2], 'right': -1, 'left': 1}[fr.dir]
        x = s * (21 + 2 * (i % 2)) + dx * .35 + s * a * .3; y = {'down': -20, 'up': -2}.get(fr.dir, -14 + 5 * i) + dy * .3 + a * .5 + 1.2 * sin(a)
        o |= rows(round(x), round(y), SHRED[a // 2 - (a > 9)])
    return {p: c for p, c in o.items() if -33 < p[0] < 32 and -44 < p[1] < 19}
def dress(fr, level, t):
    d, lv = fr.dir, level; side = d in ('left', 'right'); up = lambda p: move(p, 0, fr.bob)
    bt = boots(fr, 'nnn', 'sso', 'uuw', 'uww'); cr = crown(fr, CROWN[lv], t=t); cr = glint(cr, t, at0=9) if lv > 1 else cr
    L = [up(l) for l in leaves(fr, lv, t)]
    if lv == 1 and d != 'up': L = [up(under(fr, t))] + L
    if d == 'down': ls = L + [bt, up(rows(-6, -10, FRONT[lv]))]
    elif d == 'up': f = FIELD[lv].split(); ls = [bt] + L + [up(rows(-(len(f[0]) + 1) // 2, -10, FIELD[lv]))]
    else: ls = L + [bt, up(rows(-4, -10, SIDE[lv])), up(sleeve(fr))]
    if d == 'left': ls = [mirror(q) for q in ls]
    body = stack(*ls); body.update(headpx(fr)); body.update(rim(cr)); return Look(close(body), glow=shreds(fr, lv, t), ground=lawn(13, 3, t, seed=5) if lv == 3 else lawn(8, 2, t, seed=5, n=5) if lv == 2 else {})
