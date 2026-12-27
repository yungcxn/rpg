"""faces: his face from the front, several to choose from; head.wear(name) puts one on every version. The side view knows nothing of this file.
a face: level -> (jaw shut, jaw open), the left half as in head.FACE, its last column the middle (level 2: the one middle column); rows count from the old head's top, so empty rows on top make it lower.
ears: as head.EARS from the front; mouth: the row his breath leaves from; its A B C are drawn as planes: C lies in shade in the light coats and is ink in the black ones"""
TOP = 3
def up(rows): return '\n' + '.\n' * TOP + rows.strip('\n')
def pair(skull, shut, wide): s = skull.strip('\n'); return up(s + '\n' + shut.strip('\n')), up(s + '\n' + wide.strip('\n'))
def cut(ears, long, wide, side=1.):
    """ears of a smaller size: long and wide px off the great pair, side px off the length of the others"""
    return {lv: [(at, *((t, l - (long[lv - 1] if i == 0 else side), w - (wide if i == 0 else wide / 2), *more) for t, l, w, *more in two)) for i, (at, *two) in enumerate(E)] for lv, E in ears.items()}
SWEPT = {1: [((-4, 6), (138, 8, 4.2, -14, .5), (130, 8.5, 4.4, -14, .5)), ((-6, 9), (168, 5, 2.8, -10, .4), (154, 7, 3, -10, .4))],
         2: [((-5, 6), (138, 10, 4.8, -16, .5), (130, 11, 5, -16, .5)), ((-7, 10), (168, 6, 3.2, -12, .4), (154, 8, 3.4, -12, .4)), ((-2, 4), (112, 3.5, 2.4, 6, .3), (102, 5, 2.6, 6, .3))],
         3: [((-6, 6), (138, 12, 5.6, -18, .5), (130, 13, 6, -18, .5)), ((-8, 10), (166, 7.5, 3.6, -14, .4), (152, 10, 3.8, -14, .4)), ((-8, 14), (194, 5, 2.8, -10, .4), (182, 7, 3, -10, .4)), ((-3, 4), (112, 4, 2.6, 8, .3), (102, 6, 2.8, 8, .3))]}
SMALL = cut(SWEPT, (1, 1.5, 2), .8)                    # the user 12-27: "reduce the ear size and what not by 1-2 pixels"
SHORT = {lv: E[:2] for lv, E in cut(SWEPT, (2.5, 3.5, 4), 1, 2).items()}       # one short pair and a hint of a second
SHARP = {lv: [(at, *((t, l, w - .4, b, 0) for t, l, w, b, _ in two)) for at, *two in E] for lv, E in cut(SWEPT, (.5, .5, 1), .8, .5).items()}
LAID = {lv: [(at, *((t + (16 if i == 0 else 8), l, w, b, k) for t, l, w, b, k in two)) for i, (at, *two) in enumerate(E)] for lv, E in cut(SWEPT, (1, 1.5, 2), .9).items()}
FACES = {}
# a: low and broad, the eyes at its two ends, hardly any snout
FACES['a'] = dict(name='Salamander', ears=SMALL, mouth={1: 13, 2: 14, 3: 16}, rows={
 1: pair('''
...kkkk
.kkAABB
kAABBBB
kBkkkBB
kkSEVkB
kkEEVkB
kBkEEkB
.kBkkBB
.kkCBkB''', '''
..kBkkk
...kBBB
....kkk''', '''
..kkkkk
..kCkmm
...kCkm
....kBB
.....kk'''),
 2: pair('''
....kkkk
..kkAABB
.kAABBBB
kABBBBBB
kBkkkBBB
kkSEVkkB
kkEEVEkB
kBkkEEkB
.kBCkkBB
.kkCBBkB''', '''
..kkkkBB
..kCBkkk
...kkBBB
.....kkk''', '''
..kkkkkk
..kCkWmm
...kCkmm
....kCCm
.....kkk'''),
 3: pair('''
....kkkkk
..kkAAABB
.kAABBBBB
kABBBBBBB
kBkkkBBBB
kkSEVkkBB
kkEEVEkBB
kBkEVEkBB
kBCkkkBBB
.kCBBBBkB
.kkCBBBBB''', '''
..kkkkBBB
..kCBkkkk
...kkBBBB
.....kkkk''', '''
..kWkkkkk
..kCkWmmm
...kCkmmm
...kCCkkm
....kkBBB
......kkk''')})
# d: eyes as big as moons, round pupils, the rest of the face only holds them
FACES['d'] = dict(name='Moon Eyes', ears=SMALL, mouth={1: 13, 2: 14, 3: 15}, rows={
 1: pair('''
...kkkk
.kkABBB
kAkkkBB
kkSEEkB
kEVVEkB
kEVVEkB
kkEEkBB
kBkkBBB
.kBCBkB''', '''
.kkkkBB
..kBkkk
...kkkk''', '''
.kkkkkk
..kCkmm
...kCkm
....kCC
.....kk'''),
 2: pair('''
....kkkk
..kkAABB
.kABBBBB
kBkkkBBB
kkSEEkkB
kEEVVEkB
kEEVVEkB
kkEEEkBB
.kBkkBBB
.kBCBBkB''', '''
..kkkkBB
..kCBkkk
...kkBBB
.....kkk''', '''
..kkkkkk
..kCkWmm
...kCkmm
....kCCm
.....kkk'''),
 3: pair('''
...kkkkkk
.kkAABBBB
kAABBBBBB
kBkkkBBBB
kkSEEkkBB
kEEVVEEkB
kEEVVEEkB
kkEVVEkBB
kBkEEkBBB
kBBkkBBBB
.kBCBBBkB''', '''
.kkkBBBBB
..kBkkkBB
...kBBkkk
....kkkkk''', '''
.kkkkkkkk
..kCkWmmm
...kCkmmm
...kkCkkm
....kkCCC
......kkk''')})
MOUTH1 = ("""
..kBkkk
...kBBB
....kkk""", """
..kkkkk
..kCkmm
...kCkm
....kBB
.....kk""")
MOUTH2 = ("""
..kkkkBB
..kCBkkk
...kkBBB
.....kkk""", """
..kkkkkk
..kCkWmm
...kCkmm
....kCCm
.....kkk""")
MOUTH3 = ("""
..kkkkBBB
..kCBkkkk
...kkBBBB
.....kkkk""", """
..kWkkkkk
..kCkWmmm
...kCkmmm
...kCCkkm
....kkBBB
......kkk""")
AT = {1: 13, 2: 14, 3: 16}
# b: a's skull with d's moons under a heavy straight lid
FACES['b'] = dict(name='Half Moon', ears=SMALL, mouth=AT, rows={
 1: pair("""
...kkkk
.kkAABB
kAAAABB
kkkkkBB
kSEVEkB
kEEVEkB
kkEEkBB
.kBkBBB
.kkCBkB""", *MOUTH1),
 2: pair("""
....kkkk
..kkAABB
.kAABBBB
kAAAABBB
kkkkkkBB
kSEVVEkB
kEEVVEkB
kkEEEkBB
.kBkkBBB
.kkCBBkB""", *MOUTH2),
 3: pair("""
....kkkkk
..kkAAABB
.kAABBBBB
kAAAAABBB
kkkkkkkBB
kSEEVVEkB
kEEEVVEkB
kkEEVEkBB
.kkEEkBBB
.kBkkBBkB
.kkCBBBBB""", *MOUTH3)})
# c: a itself, the ears one short pair, the crown bare: the smoothest
FACES['c'] = dict(FACES['a'], name='Sleek', ears=SHORT)
# e: d's moons with a cat's slit, the lid slants to the snout
FACES['e'] = dict(name='Slit Moon', ears=SHORT, mouth=AT, rows={
 1: pair("""
...kkkk
.kkABBB
kAkkBBB
kkSEkkB
kEVEEkB
kEVEEkB
kkVEkBB
.kBkBBB
.kkCBkB""", *MOUTH1),
 2: pair("""
....kkkk
..kkAABB
.kABBBBB
kBkkBBBB
kkSEkkBB
kEEVEkkB
kEEVEEkB
kkEVEkBB
.kBkkBBB
.kkCBBkB""", *MOUTH2),
 3: pair("""
....kkkkk
..kkAAABB
.kAABBBBB
kBkkkBBBB
kkSEEkkBB
kEEEVEkkB
kEEEVEEkB
kkEEVEEkB
kBkEVEkBB
.kBkkkBkB
.kkCBBBBB""", *MOUTH3)})
# f: the broadest and lowest, the moons far out and low, much brow
FACES['f'] = dict(name='Broad Moon', ears=LAID, mouth={1: 12, 2: 14, 3: 15}, rows={
 1: pair("""
...kkkkk
.kkAABBB
kABBBBBB
kBkkBBBB
kkSEkBBB
kEVVEkBB
kEVVEkBB
kkEEkBkB
.kkBBBBB""", """
..kkBkkk
....kBBB
.....kkk""", """
..kkkkkk
...kCkmm
....kCkm
.....kBB
......kk"""),
 2: pair("""
....kkkkk
..kkAABBB
.kABBBBBB
kABBBBBBB
kBkkkBBBB
kkSEEkBBB
kEEVVEkBB
kEEVVEkBB
kkEEEkBkB
.kkkkBBBB""", """
..kkkkBBB
...kCBkkk
....kkBBB
......kkk""", """
..kkkkkkk
...kCkWmm
....kCkmm
.....kCCm
......kkk"""),
 3: pair("""
....kkkkkk
..kkAAABBB
.kAABBBBBB
kABBBBBBBB
kBkkkBBBBB
kkSEEkkBBB
kEEVVEEkBB
kEEVVEEkBB
kkEVVEkBBB
.kkEEkBBkB
..kkkBBBBB""", """
..kkkkBBBB
...kCBkkkk
....kkBBBB
......kkkk""", """
..kkWkkkkk
...kCkWmmm
....kCkmmm
....kCCkkm
.....kkBBB
.......kkk""")})
# g: a's skull, tall slit eyes like a lizard's, sharp plates
FACES['g'] = dict(name='Tall Eyes', ears=SHARP, mouth={1: 13, 2: 14, 3: 16}, rows={
 1: pair("""
...kkkk
.kkAABB
kABBBBB
kBkkBBB
kkSEkBB
kEVEkBB
kEVEkBB
kkVkkBB
.kkBBkB""", *MOUTH1),
 2: pair("""
....kkkk
..kkAABB
.kAABBBB
kBkkBBBB
kkSEkkBB
kEEVEkBB
kEEVEkBB
kkEVEkBB
.kBkkBBB
.kkCBBkB""", *MOUTH2),
 3: pair("""
....kkkkk
..kkAAABB
.kAABBBBB
kBkkkBBBB
kkSEEkkBB
kEEVVEkBB
kEEEVEkBB
kEEEVEkBB
kkEEVkBBB
.kBkkBBkB
.kkCBBBBB""", *MOUTH3)})
# h: d itself with sharp plates instead of blunt ones
FACES['h'] = dict(FACES['d'], name='Sharp Moon', ears=SHARP)
