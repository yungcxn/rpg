from lib import *
# b Worn Off
H1 = '''
......yyb.......
....yybbbbb.....
...yybbbbbbbn...
..yybbbbbbbbnn..
..ybbbbbbbbbnn..
..ssssssssssuu..
.kkkkkkkkkkkkkk.
ooooouuuuuuuwwww
.uuuuuuuuuwwwww.'''
H2 = '''
......yyb........
....yybbbbbk.....
...yybbbbbk.u.w..
..yybbbbbkuuwww..
..ybbbbbbbkuwwww.
..sssssskkuuwwww.
.kkkkkkkkkkuwwwww
ooooouuuukuuwwww.
.uuuuuuuuukuwww..'''
HAIR = '''
.....u...w.w....
...u.uuw.uww.w..
...uuuuwwuuwww..
..uuwuuuwwuwwww.
.kuuwuuwwwwwkwww
.kuwwuuwwwwwkwww
kuuwuuwwuwwwwwkw
kuwwuwwwuwwwkwww'''
LOCKL = '''
kuuw
kuuw
kuww
kkuw
.kuw
..kw'''
LOCKR = '''
ww
wk
ww
.w'''
BACK = '''
.........oo
...yyyb.oou
..yybbbsouu
.yybbbbsuw.
.ybbbbsouw.
.ybbbsouw..
.bbbsouuw..
..nsouuw...
ooouuww....
.uuuw......'''
BACKR = '''
......oo.
......oou
..yybsouu
.yybbsouw
yybbbsouw
ybbbbsouw
bbbbbsuuw
bbbbnsuw.
.bbbnsuww
..nnnsuww
......ww.'''
NAPE = '''
wwww
kwwww
wwwww
uwwww
.uww.'''
for F, z in (('down', 6), ('right', 9)):
    f = Fig(f'b1_{F}', f'z1_{F}'); f.part('cap', 24, 21, H1, on='head', z=z); f.save()
    f = Fig(f'b2_{F}', f'z2_{F}'); lags(f)
    f.part('cap', 24, 21, H2, on='head', z=z); f.save()
    f = Fig(f'b3_{F}', f'z3_{F}'); lags(f)
    f.drop('collar'); f.part('cap', 23, 22, HAIR, on='head', z=z)
    if F == 'down':
        f.part('lockL', 22, 30, LOCKL, on='head', move='lag1', z=z); f.part('lockR', 38, 30, LOCKR, on='head', move='lag1', z=z)
        f.part('back', 13, 27, BACK, on='trunk', move='lag2', z=1); f.part('cord', 26, 36, 'ssssssssuu', on='trunk', z=4)
    else:
        f.part('lockL', 22, 30, LOCKL, on='head', move='lag1', z=z)
        f.part('back', 14, 25, BACKR, on='trunk', move='lag2', z=5); f.part('nape', 25, 32, NAPE, on='head', z=7)
        turn(f, F, 3, 'armN', 'W', 'y', on='trunk', move='armd', z=6)
        f.part('cord', 25, 35, 'sssssuu', on='trunk', z=8)
    f.save()
