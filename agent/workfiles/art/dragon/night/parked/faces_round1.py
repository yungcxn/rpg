"""faces: his face from the front, several to choose from; head.wear(name) puts one on every version. The side view knows nothing of this file.
a face: level -> (jaw shut, jaw open), the left half as in head.FACE, its last column the middle (level 2: the one middle column); rows count from the old head's top, so empty rows on top make it lower.
ears: as head.EARS from the front; mouth: the row his breath leaves from; its A B C are drawn as planes: C lies in shade in the light coats and is ink in the black ones"""
TOP = 3
def up(rows): return '\n' + '.\n' * TOP + rows.strip('\n')
def pair(skull, shut, wide): s = skull.strip('\n'); return up(s + '\n' + shut.strip('\n')), up(s + '\n' + wide.strip('\n'))
SWEPT = {1: [((-4, 6), (138, 8, 4.2, -14, .5), (130, 8.5, 4.4, -14, .5)), ((-6, 9), (168, 5, 2.8, -10, .4), (154, 7, 3, -10, .4))],
         2: [((-5, 6), (138, 10, 4.8, -16, .5), (130, 11, 5, -16, .5)), ((-7, 10), (168, 6, 3.2, -12, .4), (154, 8, 3.4, -12, .4)), ((-2, 4), (112, 3.5, 2.4, 6, .3), (102, 5, 2.6, 6, .3))],
         3: [((-6, 6), (138, 12, 5.6, -18, .5), (130, 13, 6, -18, .5)), ((-8, 10), (166, 7.5, 3.6, -14, .4), (152, 10, 3.8, -14, .4)), ((-8, 14), (194, 5, 2.8, -10, .4), (182, 7, 3, -10, .4)), ((-3, 4), (112, 4, 2.6, 8, .3), (102, 6, 2.8, 8, .3))]}
FACES = {}
# a: low and broad, the eyes at its two ends, hardly any snout
FACES['a'] = dict(name='Salamander', ears=SWEPT, mouth={1: 13, 2: 14, 3: 16}, rows={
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
# b: a big cat's round skull, slanted eyes, cheeks and a short muzzle that gets broader to the nose
FACES['b'] = dict(name='Panther', ears={1: [((-5, 5), (124, 5.5, 4.4, -6, .7), (118, 6, 4.6, -6, .7)), ((-6, 10), (176, 5, 2.6, -8, .3), (164, 6, 2.8, -8, .3))],
 2: [((-6, 5), (126, 7, 5.2, -8, .7), (120, 7.5, 5.4, -8, .7)), ((-7, 10), (178, 6, 3, -10, .3), (166, 8, 3.2, -10, .3))],
 3: [((-7, 6), (128, 8.5, 6, -10, .7), (122, 9, 6.4, -10, .7)), ((-7, 10), (170, 7, 3.2, -10, .3), (154, 9, 3.4, -10, .3)), ((-8, 13), (192, 6, 2.8, -8, .3), (180, 8, 3, -8, .3))]}, mouth={1: 13, 2: 15, 3: 17}, rows={
 1: pair('''
...kkkk
.kkABBB
.kABBBB
kkkBBBB
kSEkkBB
kEEVkBB
kkEEkBB
kBkkBBB
.kBCBkB''', '''
.kkCBBk
..kBkBk
...kkkk''', '''
.kkCBBk
..kCkkk
..kkCkm
....kCC
.....kk'''),
 2: pair('''
....kkkk
..kkABBB
.kAABBBB
.kBBBBBB
kkkkBBBB
kSEEkkBB
kkEEVkBB
kCkkEkBB
kBCCkBBB
.kBCBBkB''', '''
.kkCBBBk
..kBkBkk
...kkBBB
.....kkk''', '''
.kkCBBBk
..kCkkkk
..kkCkWm
....kCkm
.....kCC
......kk'''),
 3: pair('''
.....kkkk
...kkAABB
..kAABBBB
.kABBBBBB
.kBBBBBBB
kkkkBBBBB
kSEEkkBBB
kkEEVEkBB
kCkkEEkBB
kBCCkkBBB
kBBCCBBkB
.kBBCBBBk''', '''
.kkBCCBkk
..kCBkkBB
...kkBBBB
.....kkkk''', '''
.kkBCBBkk
..kCkkkkk
..kkCkWmm
...kkCkmm
....kkCCC
......kkk''')})
# c: a viper's wedge: the skull broad behind, straight to a blunt nose, the eyes at the rim under a shelf
FACES['c'] = dict(name='Viper', ears={1: [((-5, 6), (150, 8, 3, -14, 0), (130, 10, 3.2, -12, 0)), ((-2, 4), (118, 5, 2.6, 6, 0), (106, 6, 2.8, 6, 0))],
 2: [((-6, 6), (148, 10, 3.6, -16, 0), (128, 12, 3.8, -14, 0)), ((-7, 9), (172, 7, 2.8, -12, 0), (156, 9, 3, -12, 0)), ((-3, 4), (120, 6, 2.8, 6, 0), (108, 8, 3, 6, 0))],
 3: [((-7, 6), (148, 12, 4, -18, 0), (134, 13, 4.2, -16, 0)), ((-8, 9), (170, 9, 3.2, -14, 0), (154, 11, 3.4, -14, 0)), ((-4, 4), (122, 7.5, 3.4, 8, 0), (108, 10, 3.6, 8, 0))]}, mouth={1: 13, 2: 15, 3: 16}, rows={
 1: pair('''
..kkkkk
.kAABBB
kABBBBB
kkkkBBB
kSEVkkB
kkEVEkB
.kkkkkB
.kBCBBB
..kBBkB''', '''
..kkkBB
...kBkk
....kkk''', '''
..kkkkk
..kWkmm
...kCkm
....kCC
.....kk'''),
 2: pair('''
...kkkkk
.kkAAABB
kAABBBBB
kBBBBBBB
kkkkkBBB
kSEEVkkB
kkkEVEkB
.kCkkkkB
.kBCCBBB
..kBCBkB''', '''
..kkCBBB
...kkkBB
...kCBkk
....kkkk''', '''
..kkCBBB
..kkkkkk
..kWkWmm
...kCkmm
....kCCm
.....kkk'''),
 3: pair('''
..kkkkkkk
.kAAAABBB
kAABBBBBB
kBBBBBBBB
kkkkkBBBB
kSEEVkkBB
kkkEVEkBB
.kCkkkkBB
.kBCCBBBB
..kBCBBBB
..kkBBBkB
...kCBBBB''', '''
...kkkkBB
...kCBkkk
....kkkkk''', '''
..kkkkkkk
..kWkWmmm
...kCkmmm
...kkCkmm
.....kCCC
......kkk''')})
# d: eyes as big as moons, round pupils, the rest of the face only holds them
FACES['d'] = dict(name='Moon Eyes', ears=SWEPT, mouth={1: 13, 2: 14, 3: 15}, rows={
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
# e: a ray: a wide flat shelf of a skull, the eyes half shut under it, the mouth from end to end, no snout at all
FACES['e'] = dict(name='Ray', ears={1: [((-5, 6), (128, 6, 3.8, -20, .4), (122, 6.5, 4, -18, .4)), ((-7, 9), (214, 5, 2.8, 30, .4), (196, 6, 3, 20, .4))],
 2: [((-6, 6), (128, 8, 4.4, -22, .4), (122, 8.5, 4.6, -20, .4)), ((-8, 9), (216, 7, 3.2, 34, .4), (196, 8, 3.4, 22, .4))],
 3: [((-7, 6), (128, 10, 5, -24, .4), (122, 11, 5.4, -22, .4)), ((-10, 9), (218, 9, 3.8, 38, .4), (196, 11, 4, 24, .4)), ((-3, 5), (112, 4, 2.6, 6, .3), (102, 6, 2.8, 6, .3))]}, mouth={1: 13, 2: 14, 3: 15}, rows={
 1: pair('''
.......
...kkkk
.kkABBB
kABBBBB
kkkkBBB
kSEVkBB
kkEVEkB
.kBkkBB
.kkCBkB''', '''
..kBkkk
...kkBB
.....kk''', '''
..kkkkk
..kCmmm
...kCkk
....kkk'''),
 2: pair('''
........
...kkkkk
.kkAABBB
kAABBBBB
kBBBBBBB
kkkkkBBB
kSEEVkkB
.kkEVEkB
.kBkkkBB
.kkCBBkB''', '''
..kBkkkk
...kkBBB
.....kkk''', '''
..kkkkkk
..kCkmmm
...kCkkm
....kkCC
......kk'''),
 3: pair('''
..........
....kkkkkk
..kkAAABBB
.kAABBBBBB
kABBBBBBBB
kBBBBBBBBB
kkkkkkBBBB
kSEEEVkkBB
.kkEEVEkBB
.kBkkkkBBB
.kBCBBBBkB''', '''
..kkkkBBBB
..kCBkkkkk
...kkBBBBB
.....kkkkk''', '''
..kkkkkkkk
...kCkWmmm
...kCCkmmm
....kkCkkk
......kkkk''')})
# f: a mask of bone: two deep black hollows, the eye a light far inside
FACES['f'] = dict(name='Hollow Eyes', ears={1: SWEPT[1], 2: [((-5, 5), (142, 11, 4, -14, .1), (130, 12, 4.2, -12, .1)), ((-7, 9), (166, 8, 3, -12, .1), (150, 10, 3.2, -10, .1)), ((-7, 13), (194, 6, 2.6, -8, .1), (182, 7, 2.8, -8, .1))],
 3: [((-5, 5), (138, 13, 4.4, -14, .1), (128, 14.5, 4.8, -12, .1)), ((-7, 8), (160, 11, 3.6, -14, .1), (144, 13, 3.8, -12, .1)), ((-8, 11), (182, 9, 3.2, -12, .1), (168, 10, 3.4, -10, .1)), ((-7, 14), (206, 7, 2.8, -8, .1), (194, 8, 3, -8, .1))]}, mouth={1: 13, 2: 14, 3: 16}, rows={
 1: pair('''
...kkkk
.kkABBB
kABBBBB
kBkkBBB
kkkkkBB
kkSEkkB
kkEEkkB
kBkkkBB
.kBCBkB''', '''
..kkkBB
..kBkkk
...kkkk''', '''
..kkkkk
..kCkmm
...kCkm
....kCC
.....kk'''),
 2: pair('''
....kkkk
..kkABBB
.kABBBBB
kABBkBBB
kBkkkkBB
kkkkkkkB
kkkSEkkB
kBkkEEkB
.kBkkkBB
.kBCCBkB''', '''
..kkkkBB
..kBBkkk
...kkBBB
.....kkk''', '''
..kkkkkk
..kBkWmm
...kCkmm
....kCCm
.....kkk'''),
 3: pair('''
....kkkkk
..kkAABBB
.kAABBBBB
kABBBBBBB
kBBkkBBBB
kBkkkkkBB
kkkkkkkkB
kkkkSEkkB
kBkkEEEkB
kBCkkkkBB
.kBCCBBkB
.kkBCBBBB''', '''
..kkkkBBB
..kBBkkkk
...kkBBBB
.....kkkk''', '''
..kkkkkkk
..kBkWmmm
...kBkmmm
...kkCkkm
....kkCCC
......kkk''')})
