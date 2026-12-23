# sets.py [a2 a3 ..]: the gear and coats of leopard's sets over base.py's body -> parts/*.txt ; then ../../parts.py leopard
import sys
from base import *
C = lambda a, b, c, m, d, p='w', q='w', **k: dict(dict(A=a, B=b, C=c, M=m, D=d, P=p, Q=q, L='l', N='u'), **k)
GOLD = C('s', 'o', 'u', 'w', 'u'); BURNT = C('o', 'u', 'w', 'k', 'w')
BLACK = C('n', 'k', 'k', 's', 'o', 'n', 'n', N='w', K='s')
PALE = C('W', 's', 's', 'w', 'u', 'u', 'u'); SNOW = C('W', 'y', 'b', 'k', 'n', 'n', 'n', N='n')
TAWNY = C('o', 'u', 'w', 'w', 'k', 'w', 'w'); OLD = C('u', 'u', 'w', 'k', 'k', 'n', 'n')
SW3 = [2, 0, 0, 0, 1, 2, 2, 2]; SWR = [0, 0, 0, 0, 1, 1, 1, 1]
TD = [(18, 28, '''
TT.......
TT.......
AAA......
.MMAAMAA.
..MBBMBB.'''), (17, 28, '''
.TT.......
TTA.......
.AAA......
..MMAAMAA.
...MBBMBB.'''), (17, 28, '''
TT........
TTA.......
.AAA......
..MMAAMAA.
...MBBMBB.''')]
TR = [(18, 37, '''
AT.....M
.AAABBBBB
..AMBBMB.'''), (19, 34, '''
A.......
AA......
AMA....A
.AAABBB.
...MBBMB''')]
def fig(coat, face, **t):
    if face == 'right': coat = {**coat, **SIDE.get(coat['A'] + coat['B'] + coat['C'], {})}
    f = body(coat, face); f.d = face == 'down'; tail(f, TD if f.d else TR, SW3 if f.d else SWR, **{**t, 'thick': t.get('thick', 0) and not f.d}); f.d and f.bare(); return f
# facing right: the ink rosettes and their middle where the coat needs them softer or louder
SIDE = dict(uuw=dict(D='w'), nkk=dict(D='s'), Wss=dict(K='w'), Wyb=dict(K='n', D='b'))
def both(f, name, x, y, rows, dark, **k):
    """on both arms facing down: x is the left one's; the right one is its mirror about 31.5 in the tones of dark"""
    rows = g(rows); w = max(map(len, rows)); rows = [r.ljust(w, '.') for r in rows]; side = 'on' not in k
    f.add(name + 'l', x, y, rows, **{**k, **({'on': 'arml'} if side else {})})
    f.add(name + 'r', 64 - x - w, y, [''.join(dark.get(c, c) for c in r[::-1]) for r in rows], **{**k, **({'on': 'armr'} if side else {})})
RUFF_D = {0: (22, '''
..F..........G..
.FFF........GGG.
FFFFFFFFGGGGGGGG
.FFGFFFFGGGGHGG.
..kkFFGFGGHGkk..
....kkGFGHkk....
......kkkk......'''), 1: (21, '''
...F............G...
..FFF..........GGG..
.FFFFF........GGGGG.
..FFFFFFFFGGGGGGGG..
.FFFGFFFFFGGGGHGGGG.
..kFFFGFFGGGGHGGkk..
..k.kkFFGFGGHGkk.k..
......kkGFHHkk......
........kkkk........'''), 2: (21, '''
..F..............F..
..FF............FG..
..FFFF........FFFG..
..FFFFFFFFFFFFFFGG..
..FGFFFFFFFFFFGFGG..
..FGFFFGFFFGFFGFGGH.
.HkkGFFGFFFGFFGkkHk.
.....kGGFFFGGHk.....
......kkGFGkk.......
........kGk.........''')}
RUFF_R = {0: (22, '''
..FFF..........
..FFFFFFFGG....
..FGFFFFFGGGG..
.FkGFFGFGGHG...
.k.kkFkGkHkk...
.....kk.kk.....'''), 1: (22, '''
..FFF..........
..FFFFFFFGG....
.FFFFFFFFGGGG..
.FFGFFFFGGHGG..
FFkGFFGFGGHG...
.k.kkFkGkHkk...
.....kk.kk.....'''), 2: (21, '''
...FF..........
...FFFF........
..FFFFFF.......
.FFFFFFFFFFG...
FFFGFFFFGFFFG..
.FFGFFFGFFFGGH.
.kkFFGFFGFGkGk.
...kGFFGkGHkk..
....kkGk.kk....
......k........''')}
def ruff(f, size, m):
    if f.d: y, rows = RUFF_D[size]; f.add('ruff', 32 - len(g(rows)[0]) // 2, y, rows, on='chest', z=5, coat=m)
    else:
        y, rows = RUFF_R[size]; f.add('ruff', 24, y, rows, on='chest', z=7 if size == 2 else 5, coat=m)
        f.add('headtop', 28, 15, f.raw['head'][3], on='chest', z=9)
def claws(f, long=1, m=None, dark='y'):
    if f.d: both(f, 'claw', 21, 37, '''
..AAABk.
.AAAABk.
.WkWkWk.''' + ('\n.WkWkWk.' if long > 1 else ''), {'A': 'B', 'B': 'C', 'W': dark}, z=5, coat=m)
    else: f.add('claw', 33, 37, '''
.WkWkWk''' + ('\n.WkWkWk' if long > 1 else ''), on='arm', z=7, coat=m)
def a2(face):
    f = fig(GOLD, face)
    if f.d:
        both(f, 'wrap', 22, 31, '''
.WWyk..
WWyWyk.
WyWWyk.
WWWyyk.
.WyWk..
..Wyk..
.WWWyk.
.WWyyk.''', {}, z=5)
        f.add('strap', 28, 25, '''
uk......
wuk.....
wwuk....
.wwuk...
..wwuk..
...wwuk.
....wwuk
.....wwu
......ww''', on='chest', z=3)
        f.add('pad', 21, 22, '''
....uuuk.
...ouuuuk
..oouuuwk
.oouuuuwk
oousuuwwk
ouuuuuwwk
kuwwwwwk.
.kkkkkk..''', on='arml', z=5)
    else:
        f.add('wrap', 33, 32, '''
WWWk..
yyWWk.
WWyyWk
WWWWyk
kWWyyk''', on='arm', z=7)
        f.add('strap', 33, 24, '''
uuB..
wuuB.
Bwuu.
BBwuu
BBBw.
BBB..''', on='chest', z=3)
        f.add('pad', 25, 24, '''
..ouuuk..
.oouuuuk.
oosuuuuwk
ouuuuuuwk
ouuuuuwwk
kwwwwwwk.
.kkkkkk..''', on='chest', z=8)
    return f
def a3(face):
    f = fig(BURNT, face)
    if f.d:
        both(f, 'brace', 22, 33, '''
.ssok.
sssouk
kkkkkk
sssouk
.WWyk.
.WWyk.''', {'s': 'o', 'o': 'u', 'u': 'w'}, z=5)
        f.add('belt', 27, 32, '''
kkkkkkkkkk
uuusssowww
uuusWsowww
wwwsooowww
kkkkkkkkkk''', move='breath', z=3)
        f.add('pad', 21, 23, '''
...ssso..
..ssssook
.ssWsssok
.sWsssook
ssssssouk
sooooouuk
kkkkkkkk.''', on='arml', z=7)
        f.add('strap', 29, 25, '''
wk......
wwk.....
.wwk....
..wwk...
...wwk..
....wwk.
.....wwk''', on='chest', z=3)
    else:
        f.add('brace', 32, 31, '''
.kkkk..
kssok..
kksssok
.kkkkkk
.WWWWyk
.kWWyyk''', on='arm', z=7)
        f.add('belt', 25, 32, '''
.AABBBBB
.AABBBBB
uuuuuWss
uwwwwsoo
kkkkkkkk''', z=4)
        f.add('pad', 24, 23, '''
...ssso...
..sWsssok.
.sWssssouk
sssssssouk
ssssssoouk
kkkkkkkkkk
.sssssouk.
..soouuk..
...kkkk...''', on='chest', z=8)
    return f
def b2(face):
    limb = C('u', 'u', 'w', 'k', 'o'); f = fig(limb, face, tip='k')
    f.recoat('chest', C('o', 'u', 'w', 'k', 'w'))
    ruff(f, 1, dict(F='o', G='u', H='w'))
    for n in ('head', 'headtop'): f.recoat(n, GOLD)
    return f
def b3(face):
    f = fig(BLACK, face, tip='k')
    if not f.d: f.recoat('arm', dict(BLACK, B='n', D='s'))
    ruff(f, 2, dict(F='p', G='n', H='k')); claws(f, 2, BLACK); return f
def fur(f, m, big):
    if f.d:
        if not big: both(f, 'fur', 21 if not big else 22, 32, '''
..AABk.
.AAABk.
AAABBk.
.kBABk.
..kBk..''', {'A': 'B', 'B': 'C'}, z=5, coat=m)
        rows = '''
.A..............B.
.AAA..........BBB.
AAkkAAAAAABBBBkkBB
.AAkAAAAAABBBBBkB.
AAAAAAAAAAABBBBBBB
.kAABAkkAABBBCBBk.
..kAAkAABBBkCkk...
...kkAAABBCkk.....
.....kkABCk.......
.......kkk........''' if big else '''
..A............B..
.AAA..........BBB.
AAkkAAAAAABBBBkkBB
.AkAAAAAABBBBBkBC.
..kkAkAABBBkCkkk..
.....kkABBkk......
.......kk.........'''
        n = len(g(rows)[0]); f.add('collar', 32 - n // 2, 23, light(g(rows)), on='chest', z=5, coat=m)
    else:
        if not big: f.add('fur', 33, 36, '''
kAAAABk
AAkABk.
Ak.kk..''', on='arm', z=7, coat=m)
        rows = '''
...AA.........
..AAAA........
.AAkkAAABB....
.AAkAAABBBBB..
AAAAAAABkkBBC.
.ABAABABkBBCC.
..kAkABABBCkC.
....kkABkBCkk.
......kk.kk...''' if big else '''
...AAA........
..AAAAABBB....
.AkkAAABBBBB..
AAkAAAABBBCC..
.kkkAkkBCkk...
.....kkkk.....'''
        f.add('collar', 24, 22, rows, on='chest', z=8, coat=m)
        f.add('headtop', 28, 15, f.raw['head'][3], on='chest', z=9)
def c2(face):
    f = fig(PALE, face)
    for n in ('chest', 'pelvis'):
        o = list(f.raw[n]); o[3] = light(o[3], .8); f.add(*o)
    f.recoat('armr', dict(PALE, B='W', C='s'))
    fur(f, dict(PALE, A='W', B='W', C='s'), 0); return f
def c3(face):
    f = fig(SNOW, face, thick=1, tip='k'); fur(f, dict(A='W', B='y', C='b'), 1); claws(f, 2, C('y', 'b', 'n', 'k', 'n'), 'W'); return f
def sash(f):
    if f.d:
        f.add('sash', 28, 31, '''
rrrrrrrw
rrwwrrrr
wrrrwwrr
wwrrrrrr
kkkkkkkk''', move='breath', z=3)
        f.add('ends', 34, 34, '''
krrwk
krrwk
krrwk
krrwk
krrrwk
krrrwk
krrrwk
.krkrk
..k.k.''' , z=3, move='hem')
    else:
        f.add('sash', 25, 33, '''
.rrrrrrrw
rrrwwrrrw
wwrrrwwww
.kkkkkkkk''', z=4, move='breath')
        f.add('ends', 35, 35, '''
rrr.
rrr.
wrrr
wrrr
wrrr
wrrr
wrkr
.k.k''', z=3, move='hem')
def bands(f):
    if f.d: both(f, 'band', 22, 33, '''
.wwwk
.wwwk''', {}, z=5)
    else: f.add('band', 33, 32, '''
www.
.www''', on='arm', z=7)
def d2(face):
    f = fig(GOLD, face); sash(f); bands(f); return f
def d3(face):
    f = fig(GOLD, face); sash(f)
    if f.d:
        both(f, 'shin', 25, 40, '''
.kyybk
.ybbbk
.ybbnk
.kbbnk
.kbnnk
..kkk.''', {'y': 'b', 'b': 'n', 'n': 'n'}, z=2, on=None)
        f.add('cape', 21, 23, '''
....rrrr.
..rrrrrrw
.rrrrrrrw
.rrrrwrrw
rrrrrwrrw
rrrrwrrww
rrrrwrrwk''', on='arml', z=8, cover=1)
        f.add('hem', 21, 29, '''
rrrrwrrwk
rrrwwrrwk
rrkwrrwwk
rk.krrwk.
k...krk..
.....k...''', on='cape', move='hem2', z=7)
        f.add('scarf', 27, 23, '''
rrrrrrrrrw
krssrrrwwk
.kssoowkk.
..kook....''', on='chest', z=5)
    else:
        f.add('shin', 31, 40, '''
kyybk
kybbk
kybnk
kbbnk
kbnnk
.kkk.''', z=4)
        f.add('cape', 23, 23, '''
.....rrrr..
...rrrrrrw.
..rrrrrrrw.
..rrrrrrrww
..rrrrwrrrw
.rrrrrwrrrw
.rrrrwrrrww
.rrrrwrrrww''', on='chest', z=8, cover=1)
        f.add('hem', 23, 31, '''
.rrrrwrrww.
rrrrwwrrww.
rrrrwrrrwk.
rrkrwrrkw..
rk.krrk.k..
k...kk.....''', on='cape', move='hem', z=7)
    return f
def scars(f, c='e'):
    if f.d:
        for n in ('chest', 'pelvis'): f.recoat(n, dict(f.coat, A='u', B='u', C='w'))
        f.add('scar', 28, 30, '''
e..e....
.e..e...
..e..e..
...e..e.
....e..e''', on='chest', z=3, coat=dict(e=c))
    elif c == 'e': f.add('scar', 30, 29, '''
e..
.e.
..e''', on='chest', z=3, coat=dict(e=c))
def cuff(f):
    if f.d: f.add('cuff', 21, 31, '''
.ybbbnk
yybbbnk
bbbbnnk
nnnnnnk
.kkkkkk''', on='arml', z=5)
    else: f.add('cuff', 31, 31, '''
.kkkkk..
kyybbk..
kybbbnk.
.kbbnnk.
..kkkkk.''', on='arm', z=7)
def torn(f):
    if f.d: f.add('head', 27, 16, '''
.kkk......
kAAAkk.kkk
kAAAAAkBBk
.kLkAAkLk.
kALkAAkLBk
kAAAkkAABk
kAAANNABBk
.kAAAABBk.''', on='chest', z=6)
def e2(face):
    f = fig(TAWNY, face); torn(f); ruff(f, 0, dict(F='s', G='o', H='u')); scars(f); claws(f, 1, TAWNY); cuff(f); return f
def e3(face):
    f = fig(OLD, face, tip='k'); torn(f); scars(f, 'o'); claws(f, 2, OLD, 'W'); cuff(f)
    if f.d:
        f.add('jaw', 29, 22, '''
sWwwWs
kWkkWk
.W..W.''', on='chest', z=8)
        f.add('iron', 25, 23, '''
.bb........nn.
ybnnnnnnnnnnnk
bnnbbnnbbnnbnk
.kkkkkkkkkkkk.
....kybbbk....
....kbkknk....
....kbnnnk....
.....kkkk.....''', on='chest', z=7)
    else:
        f.add('jaw', 33, 22, '''
...kWk
....W.''', on='chest', z=9)
        f.add('iron', 26, 22, '''
.ybb.......
ybnnnnnnn..
bnbbnnbbnnk
knnnnnnnnnk
.kkkkkkybbk
......kbknk
......kbnnk
.......kkk.''', on='chest', z=8)
    return f
SPOT = dict(a2_down='37,25c 39,28b 37,31a 33,28a 29,32a 33,35b 27,37a 35,38c',
    a3_down='38,26S 37,30a 31,24a 28,30a 24,30a 27,38a 34,37d',
    b2_down='24,28R 23,32b 24,36a 38,28S 39,32b 37,36b 31,31a 34,32c 28,38a 34,35b',
    b3_down='24,28b 23,32a 38,28a 39,32b 37,36b 23,35h 29,31a 34,32c 28,36a 34,37b',
    c2_down='23,29b 23,33a 23,37c 38,29a 39,33b 38,37c 31,25a 29,31a 33,33c 28,36a 34,36b',
    c3_down='31,25a 23,34b 39,33a 29,32a 34,33c 28,36a 34,37d 39,27c',
    d2_down='24,25c 23,29a 24,37a 37,25b 39,28a 38,31c 38,36a 33,25b 29,36a',
    d3_down='24,36a 37,25b 39,28a 38,31c 38,36a 31,27c 29,36a',
    e2_down='24,28R 23,36c 38,28S 39,34c 37,36b 29,36b 33,36a',
    e3_down='24,28R 23,36c 38,28S 39,34c 37,36b 29,36b 33,36a',)
ROS = dict(a2=('www', 'u'), a3=('kkk', 'w'), b2=('kkk', 'w'), b3=('sss', 'u'), c2=('www', 'u'), c3=('kkk', 'n'), d2=('www', 'u'), d3=('www', 'u'), e2=('kkk', 'w'), e3=('kkk', 'w'))
MAKE = {k: v for k, v in list(globals().items()) if len(k) == 2 and k[0] in 'abcde' and k[1] in '23'}
if __name__ == '__main__':
    for k, fn in MAKE.items():
        if len(sys.argv) > 1 and k not in sys.argv[1:]: continue
        for face in ('down', 'right'):
            f = fn(face); f.d and f.spots(SPOT[f'{k}_{face}'], *ROS[k])
            if k[1] == '3':  # the one light of level 3: his eyes, and what shines on the metal
                eye, shine = f.light('lllllsss'), f.light('WWWWWsss')
                f.parts = [(n, x, y, [r.replace('l', eye) if n.startswith('head') else r.replace('W', shine) if n in ('pad', 'belt') else r for r in rows], *z) for n, x, y, rows, *z in f.parts]
            f.write(f'{k}_{face}')
