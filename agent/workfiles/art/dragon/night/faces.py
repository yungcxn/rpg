"""faces: his face from the front, a, the one the user chose (2026-12-27: "not the moon eyes but the others they fit the sideways better"); the others: parked/; head.wear(name) puts one on every version. The side view knows nothing of this file.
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
