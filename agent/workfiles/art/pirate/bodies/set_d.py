# d: navy tricorn, point over the brow, red cloth, long brown plaits with gold beads
D1L = '''
.kw..
kwuk.
kwkk.
kuwk.
kwuk.
kwkk.
kuwk.
kssk.
kwk..
.k...'''
D1R = '''
..wk
.kwuk
.kkwk
.kuwk
.kwuk
.kkwk
.kuwk
.kssk
..kwk
...k.'''
D3L = '''
.kw..
kwuk.
kwkk.
kuwk.
kssk.
kwkk.
kuwk.
kwuk.
kwkk.
kssk.
kssk.
.kk..'''
D3R = '''
..wk
.kwuk
.kkwk
.kuwk
.kssk
.kkwk
.kuwk
.kwuk
.kkwk
.kssk
.kssk
..kk.'''
D1S = '''
.kwuk
kwuk.
kuwk.
kwuk.
kwkk.
kuwk.
kwuk.
kssk.
.kwk.
..k..'''
D3S = '''
.kwuk
kwuk.
kuwk.
kssk.
kwkk.
kuwk.
kwuk.
kwkk.
kssk.
kssk.
.kk..'''
put('d1d', (22, 22, '''
kk...............kk
kbk...kkkkkkk...kbk
kbbkkknnnkkkkkkkbbk
.knbkkkkkkkkkkkbnk.
.knnbkkkkkkkkkbnnk.
..knnbbkkkkkbbnnk..
..kknnnbbkbbnnnkk..
...kknnnnbnnnnkk...
....kkknnnnnkkk....
...krrrrknkrrrrk...
...krwwrrkrrwwwk...'''), (25, 32, D1L, 1), (35, 32, D1R, 1))
put('d1r', (20, 21, '''
kk..................
kbkk....kkkkkk......
kbbkkkkknnnkkkkk..kk
.knbkkkkkkkkkkkkkkbk
.knnbbkkkkkkkkkkkbbk
..knnnbbkkkkkbbbbnnk
..kknnnnbbbbbnnnnnk.
...kknnnnnnnnnnnkk..
....kkkkkkkkkkkkk...
...krrrrrrrrrrrrrk..
..krkrwwwwwwwwwwk...'''), (24, 32, D1S, 1))
put('d2d', (22, 21, '''
kk...............kk
ksk...kkkkkkk...ksk
kskkkknnnkkkkkkkksk
knskkkkkkkkkkkkksnk
knnsskkkkkkkkksssnk
.knnnsskkkkksssnnk.
..knnnnssksssnnnk..
..kkknnnnsnnnnkkk..
....kkknnnnnkkk....
...krrrrknkrrrrk...
...krwwrrkrrwwwk...'''), (25, 32, D1L, 1), (35, 32, D1R, 1))
put('d2r', (20, 21, '''
kk..................
kskk....kkkkkk......
knskkkkknnnkkkkk..kk
knnsskkkkkkkkkkkkkkk
.knnnsskkkkkkkkkkssk
..knnnnsskkkksssssnk
..kknnnnnssssnnnnnk.
...kknnnnnnnnnnnkk..
....kkkkkkkkkkkkk...
...krrrrrrrrrrrrrk..
..krkrwwwwwwwwwwk...'''), (24, 32, D1S, 1))
put('d3d', (22, 20, '''
kk...............kk
kskk...kkkkk...kksk
ksskkkknnnkkkkkkssk
ksskkkkkkkkkkkkkssk
knnsskkkkkkkkksssnk
knnnssskkkkksssnnnk
.knnnnsssksssnnnnk.
.kkknnnnsssnnnnkkk.
...kkknnnsnnnkkk...
....kkkknnnkkkk....
...krrrrknkrrrrk...
...krwwrrkrrwwwk...'''), (25, 32, D3L, 1), (35, 32, D3R, 1))
put('d3r', (20, 20, '''
kk..................
kskk....kkkkkk......
ksskkkkknnnkkkkk...k
ksskkkkkkkkkkkkkkkkk
knusskkkkkkkkkkkkssk
knnusssskkkksssssssk
.knnnussssssssuuunk.
.kkknnnuuuuuunnnkk..
...kknnnnnnnnnnnkk..
....kkkkkkkkkkkkk...
...krrrrrrrrrrrrrk..
..krkrwwwwwwwwwwk...'''), (24, 32, D3S, 1))
