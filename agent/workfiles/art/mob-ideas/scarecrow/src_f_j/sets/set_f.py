from paint import fr
ST = (('s', 's', 'o'), ('s', 'o', 'u'), ('o', 'u', 'u'))
def straw(lst):
    def f(c, i):
        for t, *p in lst: c.rib([(x, y + F[i] + (F[(i - 1) % 8] - F[i]) * (j > 1)) for j, (x, y) in enumerate(p)], (3.4, 3.6, 1.6), ST[t])
    return fr(f)
from __main__ import L, F, Z, rel, lag, add, neg
R = [0, 1, 1, 1, 0, -1, -1, -1]
LIGHT = {'1': 'rrrroorr'}
def sweep(n): return lambda i, r: 0 if r < n else -lag(R, 1)[i] if r < n + 4 else -lag(R, 2)[i]
STAKE = '''
uuww
uuww
uwww
uuww
uuww
uuww
uwww
uuww
.uw.
.uw.
'''
SKULL = '''
..WWWWWWWW..
.WWWWWWWWWe.
WWWWWWWWWWee
WkkWWWWWWkke
WkkkWWWWkkke
Wk1kkWWkk1ke
WkkkkWWkkkke
.eekWWWWkee.
..eWWWWWWe..
..eWWWWWee..
..WkkWWkke..
..WkkWWkke..
...WkWWke...
...WWWee....
....eee.....
'''
HORN = '''
.s........................o.
ss........................oo
sso......................sou
ssso....................soou
.sssoss..............sssoou.
..ssssss............ssoouu..
...uoooo............oouuw...
.....uuu............uuu.....
'''
HORN3 = '''
.y..............................n.
yy..............................nn
ynnn..........................nnnn
.sss..........................oonn
.ssso........................ooou.
..ssssrrrrrr..........rrrrooouu...
...ssorrrrr............rrrwuuu....
....oorwwww............wrrwuu.....
.......wwww............wwww.......
'''
MANTLE = '''
......rrrrrr......
....rrrrrrrrrr....
...rrrrrrrrrrrw...
..rrrrrrrrrrrrww..
.rrrrrrwrrrrrrwww.
.rrrrrwwrrrwrrwww.
rrrrrrwwrrrwwrrwww
rrrrrkwwrrrwwkrwww
rrrrrkwrrrrrwkrrww
rrrrwkkrrrrwkkrwww
.rrwk.krrrww.kwww.
..rw...rrww...ww..
'''
STRAW = '''
sskkooouu
ssskoookuu
.sskkookuu
.ss..oo.u.
'''
UNDER = '''
......oooooooo........
...oooooooooooooouu...
..oooooooooooooooouu..
sooookooooookooouuuuu.
sooookkooooukoouukuuuu
ssookkkooooukkouukkuuu
.sokk..koouk..kuuk.uu.
.......oouu....uu..u..
.......oou............
'''
COLLAR = '''
...ssssoooooooooouu...
.sssssssoooooooooouuu.
sssssossoooosoooouuuuu
.sssosskooooskoouuouu.
sskssskoookoookouukuuu
...sk.sok.ook.ouu.ku..
...s...o...o...u...u..
'''
SKULL_R = '''
...WWWWW.........
.WWWWWWWWW.......
WWWWWWWWWWWW.....
WWWWWWWWWWWWW....
eWWkkkWWWWWWWW...
eWWkkkkkWWWWWWW..
eeWWkk1kkWWWWWW..
.eeWkkkkkWWWWWWW.
..eeWkkkeWWWWWWW.
...eeeeeeWWWWWWW.
....eeeeeeWWWkkWW
......eeeeeWWkkkW
.......eeeeWWkkkW
........eeeeWkkkW
.........eeeeWkkW
...........eeeWW.
.............ee..
'''
MANTLE_R = '''
.........rrrrrr...
.......rrrrrrrrr..
......rrrrrrrrrrw.
.....rrrrrrrrrrrww
....rrrrrrrrrrrrww
...rrrrrrrwrrrrrww
..rrrrrrrwwrrrrwww
.rrrrrrrrwrrrrrwww
rrrrrrrwwrrrrrwwww
rrrrrrkwwrrrrwwwkw
rrrr.kkwrrrrkwwk.w
rr....krrrrk.www..
......rrrr...ww...
'''
UNDER_R = '''
.........ooooooooo..
......sooooooooouu..
....soooooooooooouu.
..ssooooooooooooouuu
sssoooookoooooookuuu
ssoooookkooooookkuuu
sook...koooouk.kuuu.
.......ooouu....uu..
.......ooo..........
'''
COLLAR_R = '''
.s..sss..........
..sssssooo.......
ssssssoooooo.....
..ssssooooooooo..
sssskssoooooooou.
.sskssokooookouuu
..s.ssk.ook.ouku.
....s...o...u..u.
'''
def horns(near, lv):
    H = ([(30, 19), (34, 16), (40, 16.6), (45, 15.4), (48, 11)] if lv < 3 else [(30, 19), (34, 16), (41, 16.6), (47, 14.6), (50, 9.5)]) if near else [(33, 16), (37, 12), (41, 10.4)]
    def f(c, i):
        q = [(x + R[i], y + F[i]) for x, y in H]
        t = (('s', 'o', 'u') if near else ('u', 'u', 'w')); w = (5, 5, 4.6, 3.8, 1.6) if near else (4, 3.6, 1.6)
        c.rib(q, w, t, tip=(6, ('y', 'n', 'n')) if lv > 2 else None)
        if lv > 2 and near: c.rib([q[1], (q[1][0] + 4, q[1][1] + .3)], (5, 5), ('r', 'r', 'w'))
    return fr(f)
def draw(face, lv):
    ls = [L(30, 31, STAKE, dy=F)]
    if face == 'down':
        ls.append(L(27, 32, STRAW, dy=F))
        if lv > 1: ls.append(L(21, 28, UNDER, dy=F, rsh=sweep(2)))
        ls.append(L(23, 21, MANTLE, dy=F, rsh=sweep(5)))
        if lv > 2: ls = [q for q in ls if q['rows'] and q['x'] != 21]; ls += straw([(0, (28, 28), (24, 28), (20, 30)), (2, (36, 28), (40, 28), (44, 30)), (0, (29, 29), (26, 31), (24, 34)), (1, (35, 29), (38, 31), (40, 34))])
        ls.append(L(18, 13, HORN, R, F) if lv < 3 else L(15, 12, HORN3, R, F))
        ls.append(L(26, 16, SKULL, R, F))
    else:
        ls.append(L(27, 32, STRAW, dy=F))
        if lv > 1: ls.append(L(17, 27, UNDER_R, dy=F, rsh=sweep(2)))
        ls.append(L(19, 20, MANTLE_R, dy=F, rsh=sweep(5)))
        if lv > 2: ls += straw([(0, (30, 24), (24, 24), (18, 26)), (0, (31, 26), (26, 28), (20, 32)), (1, (33, 27), (31, 31), (28, 35))])
        ls += horns(False, lv); ls.append(L(28, 16, SKULL_R, R, F)); ls += horns(True, lv)
    return ls
