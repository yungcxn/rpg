from base import *
DRESS, SKIN, HAIR = ('u', 's', 'W'), ('n', 'b', 'y'), ('u', 's', 'W')
HAG = '''
...ruru......
..wrWrwWr....
.WWWWWWWWW...
WWsWWbbbyy...
WsWsbkkbbb...
Ws.ssbksnbb..
s.WsbbkkbbbyW
W.s.bbbbbnbbb
s..WsnbnnWn..
.W..snbkkk...
..s.s.nbWbb..
......nbbbb..'''
def veil(p, *pts): return p.shape(('y', 'W', 'W'), *pts, d=2)
def hem(p, pts):                                # the rotten hem: wine and rust, torn upwards
    for x, y, h in pts: p.mark(poly((x - 2.5, 1), (x - .5, y - h), (x + 2.5, 1)), 'u'); p.mark(poly((x - 1.5, 1), (x, y - h + 3), (x + 1.5, 1)), 'w')
    return p
def hag_a():                                    # bent double, the hump higher than the head, a candle, the train behind
    p = P(); p.limb(SKIN, (4, -17, 1.8), (9, -12, 1.5), (15, -14, 1.3))
    p.shape(DRESS, (-5, -17), (6, -17), (8, -9), (10, 0), (-20, 0), (-17, -4), (-10, -8), d=2)
    for a, b in (((-7, -8), (-10, 0)), ((-1, -12), (-3, 0)), ((4, -11), (4, 0))): p.mark(tube((*a, .7), (*b, .9)), 'u')
    hem(p, ((-16, 0, 3), (-11, 0, 5), (-5, 0, 4), (1, 0, 6), (7, 0, 4))); p.solid(ell(-1, -20, 8.5, 7), *DRESS, d=2)
    veil(p, (3, -29), (-6, -28), (-13, -20), (-17, -9), (-14, -10), (-12, -6), (-9, -11), (-6, -16), (1, -21)); p.mark(tube((-3, -26, .6), (-10, -18, .6), (-13, -10, .6)), 'y')
    p.art(HAG, 1, -29); p.limb(SKIN, (0, -18, 2.4), (5, -11, 1.9), (13, -11, 1.6)); p.shape(DRESS, (-4, -21), (2, -21), (6, -13), (3, -10), (-1, -13), d=1)
    p.art('.o.\nosW\noWs\n.s.\nWWW\nsWW\nsWW\nssW', 15, -23); return p.art('nbb\nbyy\n.nb', 14, -14)
def hag_b():                                    # far too tall, the neck hung forward, hands to the shins
    p = P(); p.limb(SKIN, (3, -28, 2), (10, -20, 1.5), (10, -9, 1.3)); p.art('b.b.b\nb.y.b\ny...y', 8, -9)
    p.shape(DRESS, (-5, -32), (3, -33), (5, -22), (4, -14), (8, 0), (-14, 0), (-8, -14), d=2)
    for a, b in ((-8, -7), (-3, -2), (2, 3)): p.mark(tube((a / 2, -14, .6), (b, -1, .9)), 'u')
    hem(p, ((-10, 0, 7), (-5, 0, 5), (0, 0, 8), (5, 0, 5))); p.mark(poly((-6, -21), (6, -21), (6, -18.5), (-6, -18.5)), 'w')
    p.limb(SKIN, (1, -32, 2.2), (6, -37, 2), (10, -35, 2))
    veil(p, (10, -44), (1, -41), (-7, -33), (-12, -20), (-14, -10), (-11, -12), (-9, -8), (-7, -14), (-4, -24), (3, -34)); p.mark(tube((3, -39, .6), (-5, -30, .6), (-10, -15, .6)), 'y')
    p.art(HAG, 5, -43); p.limb(SKIN, (-2, -29, 2.4), (-5, -19, 1.8), (1, -10, 1.5)); return p.art('yb.y.\nb.b.b\ny.b.y\n..y..', 0, -10)
def hag_c():                                    # on all fours like a spider, the dress and veil dragged after her
    p = P(); p.limb(SKIN, (4, -12, 1.8), (13, -20, 1.6), (18, -1, 1.5)); p.limb(SKIN, (-6, -11, 1.8), (-16, -20, 1.6), (-19, -1, 1.5))
    p.shape(DRESS, (-7, -16), (5, -16), (8, -8), (3, -3), (0, -6), (-3, -1), (-8, -3), (-12, 0), (-30, 0), (-25, -4), (-16, -7), d=2)
    for a in ((-20, -1), (-13, -2), (-7, -4), (1, -7)): p.mark(tube((a[0] + 5, a[1] - 7, .6), (*a, .9)), 'u')
    hem(p, ((-24, 0, 3), (-17, 0, 4), (-8, -2, 4), (3, -3, 4))); veil(p, (10, -25), (1, -24), (-9, -18), (-19, -10), (-28, -4), (-20, -6), (-14, -5), (-9, -10), (-3, -10), (4, -15)); p.mark(tube((2, -21, .6), (-8, -14, .6), (-18, -8, .6)), 'y'); p.art(HAG, 6, -23)
    p.limb(SKIN, (4, -10, 1.9), (7, -18, 1.6), (10, -1, 1.5)); p.limb(SKIN, (-4, -9, 1.9), (-9, -16, 1.6), (-6, -1, 1.5))
    for x in (10, 18, -8, -20): p.art('y.b.y', x, 0, edge=False)
    return p
CHAR, FIRE = ('k', 'w', 'u'), ('r', 'o', 's')
BULL = '''
.....uuuu......
...uuwwwwuu....
..uwwwwwwwwuu..
.uwwwwkkwwwwwu.
.wwwwwksowwwwwu
.wwwwwwwwwwwkkw
..wwwwwwwwwwwww
..kwwwwkkkkkkkk
..kkwwkWkkWkkW.
...kwwkkkkkk...
....wwwWkWk....
.....wwwww.....'''
def dem_a():                                    # a bull's weight, head low, five stone chimneys along the back
    p = P(); p.limb(CHAR, (6, -13, 4), (11, -7, 3), (10, -1, 2.4)); p.limb(CHAR, (8, -23, 5), (17, -16, 4), (17, -5, 3.4)); p.art('u.u.u', 15, -1)
    p.limb(CHAR, (-10, -14, 5), (-13, -8, 3.4), (-11, -1, 2.6), d=2)
    for x, y, h, t in ((-14, -22, 6, -30), (-8, -27, 8, -18), (-1, -30, 10, -8), (6, -31, 8, 4), (12, -29, 6, 14)): p.shape(('n', 'b', 'y'), (-3, 3), (-2, -h), (2, -h), (3, 3), at=(x, y), turn=t); q = math.radians(t); p.art('ooo', round(x + h * math.sin(q)) - 1, round(y - h * math.cos(q)), edge=False)
    p.solid(ell(-4, -19, 12, 9) | ell(4, -23, 11, 9), *CHAR, d=3)
    for a, m, b in (((-12, -23), (-9, -18), (-11, -13)), ((-5, -25), (-3, -19), (-5, -13))): p.mark(tube((*a, .7), (*m, .8), (*b, .5)), 'r')
    p.solid(tube((10, -27, 2.4), (15, -33, 2), (23, -33, 1.4), (27, -29, .6)), 'n', 'b', 'y'); p.art(BULL, 7, -27); p.solid(tube((8, -25, 2.6), (6, -33, 2.2), (13, -39, 1.6), (20, -38, .6)), 'n', 'b', 'y')
    p.limb(CHAR, (-1, -25, 6), (1, -14, 4.6), (6, -5, 3.8), d=2); return p.art('u.u.u\nW.W.W', 4, -2)
def dem_b():                                    # lean, one hand as big as himself: its five claws are the candles
    p = P(); p.limb(CHAR, (3, -14, 3), (8, -8, 2.2), (4, -1, 1.8)); p.limb(CHAR, (-5, -13, 3.4), (-10, -8, 2.4), (-7, -1, 1.8), d=1); p.art('kkkk', 4, 0); p.art('kkkk', -8, 0)
    p.limb(CHAR, (-6, -13, 1.6), (-14, -9, 1.2), (-19, -16, .8)); p.limb(CHAR, (-3, -14, 4), (-2, -21, 5), (1, -27, 4.6), d=2)
    for y in (-24, -21, -18): p.mark(tube((-1, y, .5), (5, y + 1, .5)), 'k')
    p.solid(tube((3, -38, 1.8), (-4, -43, 1.3), (-11, -41, .6)), 'n', 'b', 'y'); p.art('''
...uuuuu....
..uwwwwwuu..
.uwwwkkwwwu.
.wwwwksowwwu
.wwwwwwwwkkw
..wwwwkkkkkk
..kwwkWkWkW.
...kwwkkkk..
....wwWww...''', 1, -40)
    p.limb(CHAR, (3, -27, 3.4), (12, -24, 2.8), (17, -13, 3.6)); 
    for a, b, c in (((15, -12), (12, -19), (15, -26)), ((19, -14), (19, -22), (22, -29)), ((23, -13), (26, -20), (30, -26)), ((25, -10), (32, -13), (37, -18)), ((20, -5), (27, -4), (33, -7))): p.solid(tube((*a, 2.4), (*b, 1.9), (*c, .7)), 'w', 'u', 's')
    p.solid(ell(20, -9, 7, 6), *CHAR, d=2); p.mark(ell(20.5, -9, 2.6, 2.4), 'r'); p.art('oo\noo', 20, -10, edge=False)
    p.limb(CHAR, (-3, -26, 3), (-8, -18, 2), (-4, -11, 1.6)); return p.art('u.u', -5, -9)
def dem_c():                                    # squats in its wings, a bat of burnt skin; five spikes on the wing's rim
    p = P(); p.shape(('k', 'n', 'p'), (0, -24), (-8, -40), (-17, -36), (-25, -26), (-28, -13), (-22, -16), (-19, -8), (-14, -13), (-10, -5), (-4, -12), d=1)
    for q in ((-17, -36), (-25, -26), (-28, -13)): p.solid(tube((-3, -24, 1.4), (-8, -39, 1.2), (*q, .7)), 'w', 'u', 'o', edge=False)
    p.limb(CHAR, (3, -9, 3), (10, -11, 2.4), (8, -1, 2)); p.limb(CHAR, (-3, -9, 4), (4, -10, 3.2), (-1, -2, 2.2)); p.art('u.u.u', 7, 0); p.art('u.u.u', -2, 0)
    p.limb(CHAR, (-3, -10, 4.4), (-1, -17, 5), (3, -22, 4.6), d=2); p.solid(tube((3, -29, 1.8), (-3, -33, 1.4), (-2, -39, .6)), 'k', 'n', 'b'); p.solid(tube((8, -30, 1.8), (13, -34, 1.4), (12, -40, .6)), 'k', 'n', 'b')
    p.art('''
..eeeee...
.eeeeeeee.
essssseeee
eskkkskkks
.skrkskrks
.ssssskkss
..skssssss
..skWkWkW.
...kkkkkk.
..uWkWkW..''', 1, -32); p.limb(CHAR, (1, -20, 3), (8, -16, 2.2), (12, -5, 1.8)); return p.art('u.u.u\nW.W.W', 10, -3)
def dem_d():                                    # no legs: a snake of ember ribs, five spines down the back
    p = P(); p.limb(CHAR, (-22, -3, 1.4), (-14, -4, 3.4), (-2, -4, 4.4), (8, -6, 4.8), (4, -14, 5), (-3, -20, 5.4), (1, -28, 5), d=2)
    for x, y in ((-15, -5), (-9, -5), (-3, -5), (3, -5)): p.mark(tube((x, y - 3, .7), (x + 1, y + 4, .7)), 'r')
    for a, b in (((-6, -17), (-15, -18)), ((-8, -22), (-17, -26)), ((-5, -28), (-13, -35)), ((-2, -32), (-7, -42)), ((3, -34), (2, -45))): p.solid(tube((*a, 2.2), (*b, .6)), 'n', 'b', 'y')
    p.limb(CHAR, (3, -23, 3), (13, -24, 2.2), (14, -15, 1.8)); p.art('u.u\nW.W', 13, -13)
    p.art('''
...uuuu....
.uuwwwwuu..
uwwwwwwwwu.
wwwkkwwwwww
wwkssowwwwwu
wwwwwwwkkwww
.wwwkkkkkkkk
..wWkWkWkW..
..kkkkkkk...
..wwWkWkW...
...wwwww....''', 0, -37); p.limb(CHAR, (-3, -24, 3.4), (4, -17, 2.6), (12, -19, 2)); return p.art('.u.u\nW.W.W', 12, -20)
if __name__ == '__main__':
    d = [('a', hag_a()), ('b', hag_b()), ('c', hag_c()), ('a', dem_a()), ('b', dem_b()), ('c', dem_c()), ('d', dem_d())]
    contact(d, '/home/can/Documents/rpg/agent/scratch/mobs/picked/open1.png', 6, 210)
