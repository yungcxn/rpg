# a: low black tricorn, skull, red cloth under it, black beard
B1d = (27, 34, '''
k........k
knnoooonnk
knnnkknnnk
.knbnnnnk.
..kknnkk..
....kk....''')
B2d = (27, 34, '''
k........k
knnoooonnk
knnnkknnnk
knbnnnk...
.knnnk....
..knk.....
...k......''')
B3d = (27, 34, '''
k........k
knnoooonnk
knnnkknnnk
knbnnnk...
knnnnnk...
.knnnk....
.kssk.....
..kk......''')
B1r = (29, 33, '''
.n........
knnnkook..
knnnnnnnk.
.kbnnnnk..
..knnnk...
...kkk....''')
B2r = (29, 33, '''
.n........
knnnkook..
knnnnnnnk.
kbbnnnnnk.
.knnnnnk..
..knnnk...
...kkk....''')
B3r = (29, 33, '''
.n........
knnnkook..
knnnnnnnk.
kbbnnnnnk.
.knnnnnk..
..kssk....
...kk.....''')
put('a1d', (22, 22, '''
.......kkkkk.......
.kk..kknnnkkkk..kk.
.knkknnkkkkkkkkknk.
.knnkkkWWWWWkkknnk.
..knnkkWkWkWkknnk..
..kknnkWWWWWknnkk..
...kknnkWkWknnkk...
....kknnnnnnnkk....
....kkkkkkkkkkk....
...krrrrrrrrrrrk...
...krwwwwwwwwwwk...'''), B1d)
put('a1r', (20, 21, '''
........kkkkkk......
.kk...kknnnkkkk.....
.knkkknnkkkkkkkk....
.knnkkkkkkWWWWkkkkk.
..knnkkkkkWkWWkknnk.
..kknnkkkkWWWWknnk..
...kknnkkkkWkWnnkk..
....kknnnnnnnnnk....
....kkkkkkkkkkkkk...
...krrrrrrrrrrrrrk..
..krkrwwwwwwwwwwk...
..krwk..............
...kk...............'''), B1r)
TA2 = '''
kk..
krrk
.krk
.kwk
..k.'''
TA3 = '''
kk...
krrk.
.krrk
.krrk
.kwrk
..krk
..kwk
...k.'''
put('a2d', (22, 21, '''
.......kkkkk.......
kk...kknnnkkkk...kk
kskkknkkkkkkkkkkksk
knskkkkWWWWWkkkksnk
knnskkkWkWkWkkksnnk
.knnskkWWWWWkksnnk.
..knnskWkWkWksnnk..
...knnskkkkksnnk...
....knnsssssnnk....
....kkkkkkkkkkk....
...krrrrrrrrrrrk...
...krwwwwwwwwwwk...'''), (37, 32, TA2, 1), B2d)
put('a2r', (20, 21, '''
........kkkkkk......
kk....kknnnkkkkk....
kskk.knkkkkkkkkkkkkk
knskkkkkkkWWWWkkkksk
knnskkkkkkWkWWkkksnk
.knnskkkkkWWWWkksnk.
..knnskkkkkWkWksnnk.
....knnsssssssnnk...
....kkkkkkkkkkkkk...
...krrrrrrrrrrrrrk..
..krkrwwwwwwwwwwk...'''), (19, 31, '''
..kk
.krk
krrk
krk.
kwk.
.k..''', 1), B2r)
put('a3d', (22, 20, '''
.......kkkkk.......
kk...kknnnkkkk...kk
kskkknkkkkkkkkkkksk
ksskkkkkkkkkkkkkssk
knsWkkkWWWWWkkkWsnk
knnsWkkWkWkWkkWsnnk
.knnsWkWWWWWkWsnnk.
..knnsWkWkWkWsnnk..
...knnsskkkssnnk...
....knnsssssnnk....
....kkkkkkkkkkk....
...krrrrrrrrrrrk...
...krwwwwwwwwwwk...'''), (37, 31, TA3, 1), B3d)
put('a3r', (20, 20, '''
........kkkkkk......
kk....kknnnkkkkk....
kskk.knkkkkkkkkkkkkk
ksskkkkkkkkkkkkkkssk
knsWkkkkkkWWWWkkkWsk
knnsWkkkkkWkWWkkWsnk
.knnsWkkkkWWWWkWsnk.
..knnsWkkkkWkWWsnk..
....knnsssssssnnk...
....kkkkkkkkkkkkk...
...krrrrrrrrrrrrrk..
..krkrwwwwwwwwwwk...'''), (18, 31, '''
....kk
...krk
..krrk
.krrk.
krrk..
krwk..
kwk...
.k....''', 1), B3r)
