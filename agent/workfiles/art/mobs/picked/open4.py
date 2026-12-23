from base import *
STEEL, IRON, RED, GOLD = ('n', 'b', 'y'), ('k', 'n', 'b'), ('w', 'r', 'o'), ('u', 'o', 's')
def katana(p, x, y, turn, l=26, bare=True):
    if bare: p.shape(('y', 'W', 'W'), (4, -1), (l - 3, -2), (l, -3), (l - 3, .6), (4, 1), at=(x, y), turn=turn, d=1)
    else: p.shape(RED, (4, -1.4), (l, -2.4), (l, .8), (4, 1.4), at=(x, y), turn=turn)
    p.shape(GOLD, (2.6, -2.6), (4.4, -2.6), (4.4, 2.6), (2.6, 2.6), at=(x, y), turn=turn); return p.shape(('w', 'w', 's'), (-6, -1), (3, -1), (3, 1), (-6, 1), at=(x, y), turn=turn)
def plate(p, x, y, w, h, n, tones=RED, lean=0):  # laced plates, one row over the other
    for r in reversed(range(n)): p.shape(tones, (x - w / 2 - r * .8 + lean * r, y + r * h), (x + w / 2 + lean * r, y + r * h), (x + w / 2 + .8 + lean * r, y + (r + 1) * h + 1), (x - w / 2 - r * .8 - 1 + lean * r, y + (r + 1) * h + 1), d=1)
    return p
def mleg(p, x, k, f, tones=STEEL):
    p.limb(IRON, (x, -14, 3), (k, -9, 2.4), (f, -3, 2)); p.solid(ell(k, -9, 3, 3), *RED); p.shape(tones, (f - 3, -7), (f + 2, -7), (f + 3, -2), (f - 3, -2)); return p.shape(IRON, (f - 4, -3), (f + 3, -3), (f + 6, 1), (f - 4, 1))
def mec_a():                                    # a general: horned helmet, laced shoulder plates, hand on the sheathed blade
    p = P(); mleg(p, 3, 8, 7); katana(p, 4, -17, 158, 32, False); mleg(p, -3, -7, -8); p.solid(ell(0, -21, 8, 7.4), *STEEL, d=2); plate(p, 0, -15, 15, 3, 2); p.mark({(x, -17) for x in range(-8, 9)}, 'o')
    plate(p, 9, -27, 6, 3, 3, lean=.4); p.solid(tube((7, -34, 1.6), (13, -39, 1.4), (13, -46, .6)), *GOLD); p.solid(tube((3, -35, 1.6), (0, -42, 1.4), (4, -48, .6)), *GOLD); p.art('''
...bbbbb...
..byybbbnn.
.byybbbbbnn
rrrrrrrrrrrr
bnkkkkkkkkk
nbkWskksWkk
nbnkkkkkkkn
rrbyyyyyyn.
wrrkykykyk.
.wrryyyyn..
..ww.nnn...''', 0, -38); plate(p, -5, -28, 10, 3, 4, lean=-.4)
    p.limb(IRON, (-5, -18, 2.4), (-1, -14, 2.2), (4, -16, 2)); p.solid(ell(5, -16, 2.6, 2.4), *STEEL); return p
def mec_b():                                    # lean, a wide flat hat over one lens, a cape of plates, the blade drawn low behind
    p = P(); mleg(p, 2, 7, 5); p.limb(IRON, (-2, -15, 2.6), (-7, -9, 2), (-11, -3, 1.6)); p.shape(IRON, (-15, -3), (-8, -3), (-6, 1), (-15, 1)); katana(p, -9, -14, 164, 30)
    p.shape(STEEL, (-4, -29), (5, -29), (6, -20), (4, -14), (-5, -14), (-6, -22), d=2); p.mark(poly((2, -26), (5, -26), (5, -18), (2, -18)), 'n'); p.dots('o', (3, -24), (3, -21))
    p.shape(RED, (-3, -30), (3, -30), (3, -22), (-3, -12), (-9, -7), (-14, -9), (-10, -17), (-8, -26), d=2)
    for a, b in (((-6, -24), (-10, -12)), ((-1, -22), (-5, -13))): p.mark(tube((*a, .6), (*b, .6)), 'w')
    p.shape(STEEL, (-2, -36), (6, -36), (7, -31), (4, -28), (-2, -29)); p.shape(('w', 'u', 's'), (-13, -35), (-4, -39), (1, -43), (4, -43), (9, -39), (17, -35), (15, -34), (-11, -34), d=2)
    p.mark(tube((2, -42, .5), (-6, -36, .5)), 'w'); p.mark(tube((3, -42, .5), (9, -36, .5)), 'w'); p.art('kkkkkk\nknosWk\nkkkkkk', 3, -34, edge=False); p.limb(IRON, (-4, -26, 2.4), (-9, -20, 2), (-9, -15, 1.8)); return p.solid(ell(-9, -14, 2.4, 2.2), *STEEL)
def mec_c():                                    # low like a spider, four arms, four blades, a mask with a horse tail of cables
    p = P(); katana(p, 14, -27, -50, 22); p.limb(IRON, (3, -24, 2), (9, -29, 1.8), (14, -27, 1.6)); katana(p, 17, -12, 8, 22); p.limb(IRON, (4, -19, 2), (11, -16, 1.8), (17, -12, 1.6))
    mleg(p, 3, 12, 11); mleg(p, -3, -12, -13); p.solid(ell(0, -19, 8, 7), *STEEL, d=2); plate(p, 0, -14, 15, 3, 2, IRON); p.solid(ell(2, -19, 2.6, 2.6), *RED); p.dots('s', (1, -20), (2, -20), (1, -19))
    p.limb(('k', 'w', 'r'), (0, -33, 2), (-8, -36, 2.2), (-15, -29, 1.8), (-18, -20, .8)); p.art('''
..nbbby..
.nbbyyyW.
nbbkkyWWW
nbkrskWkk
nbbkkyWsk
.nbyyyyyW
.kkkkkkkk
.nyWyWyWk
..kkkkkk.
...nbyy..''', 0, -35)
    p.limb(IRON, (-3, -24, 2.4), (-11, -29, 2), (-14, -34, 1.8)); katana(p, -14, -35, -118, 22); p.limb(IRON, (-4, -18, 2.4), (-9, -13, 2), (0, -10, 1.8)); return katana(p, 1, -10, 18, 24)
def gun_a():                                    # the chest is the cylinder: six lamps, two burnt out; hat of sheet iron
    p = P(); p.limb(IRON, (3, -11, 2.4), (6, -6, 2), (5, -2, 1.8)); p.limb(IRON, (-3, -11, 2.6), (-6, -6, 2.2), (-6, -2, 1.9)); p.art('kkkkk\nuwwwwk', 4, -1); p.art('kkkkk\nuwwwwk', -8, -1)
    p.limb(IRON, (4, -22, 2), (11, -21, 1.8), (15, -22, 1.6)); p.shape(STEEL, (0, -2), (14, -2), (14, 1), (4, 1), (1, 5), (-2, 5), at=(15, -23))
    p.solid(ell(0, -18, 9, 9), *('w', 'u', 's'), d=2)
    for i in range(6): a = math.radians(i * 60 - 90); x, y = round(math.cos(a) * 5), round(math.sin(a) * 5) - 18; p.art('.kk.\nksok\nkook\n.kk.' if i not in (1, 2) else '.kk.\nknnk\nknkk\n.kk.', x - 2, y - 2, edge=False)
    p.solid(ell(0, -18, 1.4, 1.4), *STEEL); p.shape(('w', 'r', 'r'), (-6, -29), (7, -29), (5, -25), (-9, -24), (-13, -21), (-12, -26)); p.art('nbbbbbb\nnkkkkkk\nnkskksk\nnkkkkkk\nnbybyby\n.nbbbbb', -2, -35); p.shape(('w', 'u', 'o'), (-10, -36), (-5, -37), (-4, -42), (0, -41), (5, -42), (6, -37), (13, -37), (11, -34), (-8, -34), d=1); p.mark({(x, -37) for x in range(-5, 7)}, 'w')
    p.limb(('w', 'u', 's'), (-7, -23, 2.8), (-11, -16, 2.2), (-6, -11, 2)); return p.shape(STEEL, (0, -2), (10, -2), (10, 1), (3, 1), (1, 4), (-2, 4), at=(-5, -11), turn=28)
def gun_b():                                    # a walking revolver: the barrel is the head, the grip a tail, two iron legs
    p = P(); p.limb(IRON, (4, -14, 2.4), (9, -9, 1.8), (6, -2, 1.6)); p.shape(IRON, (3, -2), (9, -2), (12, 1), (3, 1)); p.shape(('w', 'u', 'o'), (-6, -24), (-13, -20), (-20, -9), (-17, -6), (-12, -8), (-7, -14), (-2, -17), d=2); p.mark(tube((-14, -16, .6), (-16, -10, .6)), 's')
    p.shape(STEEL, (-8, -29), (6, -30), (27, -30), (27, -24), (12, -23), (6, -15), (-6, -16), d=2); p.shape(STEEL, (24, -32), (27, -32), (27, -30), (23, -30)); p.part(ell(27, -27, 1.4, 2.2), 'k'); p.shape(IRON, (-8, -28), (-14, -33), (-12, -35), (-5, -30)); p.solid(ell(1, -22, 7, 6.4), *STEEL, d=2)
    for y in (-26, -22, -18): p.mark({(x, y) for x in range(-5, 8)} | {(x, y + 1) for x in range(-5, 8)}, 'n'); p.dots('o', (-3, y), (-2, y), (1, y), (2, y))
    p.art('kkkk\nkroW\nkkkk', 12, -29, edge=False); p.shape(IRON, (5, -30), (6, -34), (12, -33), (14, -30)); p.limb(IRON, (-2, -14, 2.8), (-7, -9, 2.2), (-3, -2, 1.8)); return p.shape(IRON, (-7, -2), (0, -2), (4, 1), (-7, 1))
def gun_c():                                    # long coat over a frame of pipes, a gun for each hand, a lamp under the hat brim
    p = P(); p.bone((3, -10), (6, -1), 'nb'); p.bone((-2, -10), (-5, -1), 'nb'); p.art('kkkk', 5, 0); p.art('kkkk', -6, 0); gb = lambda x, y, t: p.shape(STEEL, (0, -1.6), (13, -1.6), (13, 1), (4, 1), (1, 5), (-2, 4), at=(x, y), turn=t)
    p.limb(IRON, (4, -27, 1.6), (10, -25, 1.4), (15, -27, 1.3)); gb(15, -28, -8); p.part(poly((-3, -29), (4, -29), (4, -12), (-3, -12)), 'k')
    for y in (-26, -23, -20, -17): p.dots('y', *[(x, y) for x in range(-1, 4)]); p.dots('b', (4, y + 1))
    p.shape(('w', 'u', 'o'), (-3, -31), (1, -30), (-1, -20), (2, -4), (-3, -2), (-6, -5), (-11, -1), (-14, -4), (-9, -14), (-8, -26), d=2); p.mark(tube((-5, -24, .6), (-8, -8, .7)), 'w'); p.shape(('w', 'r', 'r'), (-5, -33), (5, -33), (3, -29), (-6, -28))
    p.shape(IRON, (-3, -39), (6, -39), (6, -33), (-3, -33)); p.art('oss\nsWW\noss', 3, -37); p.shape(('k', 'w', 'u'), (-11, -39), (-5, -40), (-4, -46), (0, -45), (5, -46), (6, -40), (15, -40), (12, -37), (-9, -37), d=1); p.limb(('w', 'u', 'o'), (-4, -28, 2.6), (-8, -20, 2.2), (0, -17, 1.8)); return gb(1, -17, 14)
def saw(p, x, y, turn, l=26):
    p.shape(STEEL, (4, -3), (l - 2, -3), (l, 0), (l - 2, 3), (4, 3), at=(x, y), turn=turn); a = math.radians(turn); at = lambda u, v: (x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a))
    for u in range(6, l, 3): p.dots('W', at(u, -4)); p.dots('W', at(u, 3.6))
    return p.shape(('w', 'r', 'o'), (-7, -5), (5, -5), (5, 4), (-7, 4), at=(x, y), turn=turn, d=2)
def lum_a():                                    # a forest machine on two legs: cab with one work lamp, the saw is its arm
    p = P(); mleg(p, 4, 9, 8, IRON); mleg(p, -4, -8, -9, IRON); p.limb(IRON, (6, -23, 3), (12, -18, 2.4), (14, -13, 2.4)); p.shape(GOLD, (-10, -32), (6, -34), (10, -27), (9, -15), (-9, -14), (-12, -22), d=2)
    p.shape(IRON, (2, -31), (6, -32), (9, -26), (8, -22), (2, -22)); p.art('sW\nss', 5, -28); p.mark({(x, -17 - (x // 3) % 2) for x in range(-9, 9)} | {(x, -18) for x in range(-9, 9, 3)}, 'k'); p.shape(IRON, (-11, -42), (-7, -42), (-7, -31), (-11, -30)); p.solid(ell(-11, -45, 3.4, 2.6), 'n', 'p', 'i', d=1); p.solid(ell(-16, -48, 2.6, 2), 'n', 'p', 'i', d=1)
    p.mark(poly((-9, -28), (-5, -29), (-6, -24), (-9, -23)), 'u'); p.limb(IRON, (-4, -25, 3.4), (-3, -15, 2.8), (6, -12, 2.6)); return saw(p, 9, -12, 4, 27)
def lum_b():                                    # a saw mill that got up: the round blade in its middle, logs for legs
    p = P(); BARK = ('w', 'u', 's'); p.shape(BARK, (3, -14), (9, -14), (10, 1), (4, 1)); p.shape(BARK, (-9, -14), (-3, -14), (-4, 1), (-11, 1)); p.limb(BARK, (7, -29, 2.6), (15, -25, 2.4), (18, -17, 2.4)); p.art('b.b\nbyb\ny.y', 17, -15)
    p.shape(BARK, (-11, -35), (10, -35), (9, -13), (-10, -13), d=2)
    for y in (-30, -23, -17): p.mark({(x, y) for x in range(-11, 11)}, 'w')
    b = ell(4, -22, 11, 11); t = {(round(4 + 12 * math.cos(math.radians(a)) + dx), round(-22 + 12 * math.sin(math.radians(a)) + dy)) for a in range(0, 360, 24) for dx in (0, 1) for dy in (0, 1)}; p.part(t, 'W'); p.solid(b, *STEEL, d=2); p.mark(ell(4, -22, 7, 7) - ell(4, -22, 6, 6), 'n'); p.solid(ell(4, -22, 2.4, 2.4), *RED)
    p.shape(IRON, (-7, -42), (5, -42), (7, -35), (-8, -35)); p.art('oW.oW\noo.oo', 0, -40, edge=False); p.limb(BARK, (-9, -30, 3), (-15, -23, 2.6), (-12, -14, 2.6)); return p.art('b.b\nbyb\ny.y', -13, -12)
def lum_c():                                    # thin, a pole with two saws for arms, a cracked helmet, checks painted on the tin
    p = P(); p.limb(IRON, (2, -16, 1.8), (7, -9, 1.4), (4, -1, 1.2)); p.limb(IRON, (-2, -16, 1.8), (-6, -9, 1.4), (-7, -1, 1.2)); p.art('kkkkk', 3, 0); p.art('kkkkk', -8, 0); saw(p, 12, -30, -24, 22); p.limb(IRON, (3, -30, 1.8), (8, -26, 1.6), (12, -29, 1.6))
    p.shape(RED, (-6, -34), (5, -34), (7, -24), (3, -14), (-4, -14), (-7, -24), d=2); p.mark({(x, y) for x in range(-7, 8) for y in range(-34, -13) if x % 5 == 0 or y % 5 == 0}, 'w'); p.shape(IRON, (-4, -41), (6, -41), (6, -34), (-4, -34)); p.art('kkkk\nsWWo\nkkkk\nbybk\nkkkk', 2, -40, edge=False); p.shape(GOLD, (-6, -41), (-5, -46), (0, -48), (5, -46), (9, -41), d=1); p.mark(tube((-1, -47, .5), (1, -44, .5), (0, -42, .5)), 'k')
    p.limb(IRON, (-5, -30, 2.2), (-8, -21, 1.8), (-1, -17, 1.8)); return saw(p, 2, -17, 14, 25)
if __name__ == '__main__':
    contact([('a', mec_a()), ('b', mec_b()), ('c', mec_c()), ('a', gun_a()), ('b', gun_b()), ('c', gun_c()), ('a', lum_a()), ('b', lum_b()), ('c', lum_c())], '/home/can/Documents/rpg/agent/scratch/mobs/picked/open4.png', 6, 210)
