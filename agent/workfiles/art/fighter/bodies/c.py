from lib import *
# c Bound
H1 = '''
......yyb.......
....yybbbbb.....
...yybbbbbbbn...
..yybbbbbbbbnn..
..ybbbbbbbbbnn..
.kkkkkkkkkkkkkk.
yyybbbbbbbnnnnnn
bbbbbbnnbnnnnnnn'''
H2 = '''
.......yyb......
.....yybbbb.....
....ybbbbbbn....
...orrrrrrrrw...
.orrrrrwwwrrrww.
orrwwwwrrrrrrwkw
rwwrrrrrrrwwwkww
.krrrrwwwwrwwww.'''
KNOT = '''
.rr.
orrk
rrwk
.rww'''
T1 = '''
rrw
rrw
rrw'''
T2 = '''
rrw.
rrw.
rrww
.rrw
..rw'''
H3 = '''
.......yb......
......ybbn.....
.....orrrrw....
....orrrwwrw...
...orrwwrrrw...
..orwwrrrrrww..
..wwrrrrrwwrw..
.orrrrrwwrrrww.
orrrrwwrrrrwwkw
rrwwwrrrrwwrkww
.krrrrwwwrrwww.'''
for F, z in (('down', 6), ('right', 9)):
    f = Fig(f'c1_{F}', f'z1_{F}'); f.part('cap', 24, 22, H1, on='head', z=z); f.save()
    f = Fig(f'c2_{F}', f'z2_{F}'); lags(f)
    f.part('cap', 24, 22, H2, on='head', z=z); f.part('knot', 21, 26, KNOT, on='head', z=z + 1)
    f.part('t1', 20, 30, T1, on='head', move='lag1', z=z); f.part('t2', 20, 33, T2, on='head', move='lag2', z=z); f.save()
    f = Fig(f'c3_{F}', f'z3_{F}'); lags(f)
    f.part('cap', 24, 19, H3, on='head', z=z); f.part('knot', 21, 25, KNOT, on='head', z=z + 1)
    f.drop('collar')
    ribbon(f, 'up', 22, 25, [(0, 'rrr rrr www'), (-1, 'orr rrr www'), (-1, 'orr rrr .ww'), (-1, 'rrr rww'), (-1, '.rr ..w')], 'head', 0)
    ribbon(f, 'lo', 22, 28, [(0, 'rrr www'), (1, 'orr rrw'), (2, 'orr rww'), (2, '.rr ..w')], 'head', 0, ph=.11)
    for k in (('armL', 'armR') if F == 'down' else ('armN', 'armF')):
        turn(f, F, 3, k, 'su' if k != 'armF' else 's', 'rw' if k != 'armF' else 'r', on='trunk', move='armd', z={'armN': 6, 'armF': 1}.get(k, 3), rows=[5, 6] if F == 'down' else None)
    f.save()
