from lib import *
# spread arms
def beats(f):
    f.beat('chest', dy('11000011')); f.beat('armd', [(0,0),(0,0),(0,1),(0,0),(0,0),(0,0),(0,-1),(0,0)]); f.beat('arms', dy('00111000')); f.beat('tip', dy('00100001'))
cap = '''
......yb......
....yybbbb....
...yybbbbbn...
..yybbbbbbnn..
..ybbbbbbbnn..
.kkkkkkkkkkkk.
uuoouuuuuwwwww
uuuuuuwwuwwwww'''
f = Fig('z1_down'); beats(f)
f.part('legs', 24, 40, '''
....rrrrrrrr....
...rrrrrrrrrw...
...rrrrrrrrww...
...rrrw..rrww...
..ybbn....bbnn..
.ybbbn....bbbnn.
.bbbnn....bbnnn.''')
f.part('trunk', 27, 36, '''
.oooooooo.
ooooouoouu
rrrrrrrrrw
.ooookouu.
.uoookuuu.''', z=2, move='chest')
f.part('neck', 30, 35, 'wuuw', on='trunk', z=1)
f.part('head', 26, 30, '''
kwwwwowowowk
kuwooooooouk
kuowwoowwouk
.kuWkookWuk.
.kkwoooowkk.''', on='trunk', z=5)
f.part('cap', 25, 22, cap, on='head', z=6)
f.part('armL', 16, 35, '''
.........yybb
.....yyybbbbb
...ookybbbbbn
.oooookbbbbn.
soooou.nnnn..
ooouu........
ouuu.........''', on='trunk', move='armd', z=3)
f.part('armR', 34, 35, '''
bbbb.........
bbbbbbnn.....
nbbbbbnkoo...
.nbbbnkoooou.
..nnnn.ooooou
........uoouu
.........uuuu''', on='trunk', move='armd', z=3)
f.save()

f = Fig('z2_down', 'z1_down')
f.part('legs', 24, 40, '''
....rrrrrrrr....
...rrrrrrrrrw...
...rrrw..rrww...
..yyyyy..ybbbb..
..ybbn....bbnn..
.ybbbn....bbbnn.
.bbbnn....bbnnn.''')
f.part('trunk', 27, 36, '''
.oooooooo.
rrrrrrrrrw
ooooouoouu
sssssssssu
rrrrrrrrrw
rwwwwwwwww''', z=2, move='chest')
f.part('armL', 16, 33, '''
.......yyyb...
......yyybbbb.
.....yybbbbbn.
.....kkkkkkkkb
.....yybkbbbkb
...ookybkbbbkn
.oooookbkbbbk.
soooouknknnnk.
ooouu.........
ouuu..........''', on='trunk', move='armd', z=3)
f.part('armR', 33, 33, '''
...yybb.......
.yybbbbbn.....
.bbbbbbnn.....
bkkkkkkkk.....
bkbbbkbbn.....
nkbbbkbnkoo...
.kbbbkbnkoooo.
.knnnknkoooouu
.........uoouu
..........uuuu''', on='trunk', move='armd', z=3)
f.save()

f = Fig('z3_down', 'z2_down'); f.light('1', 'sseeeess')
f.part('collar', 22, 33, '''
yy................bb
ynn..............bnn
.ynnnnnnnnnnnnnnnnn.''', on='trunk', z=1)
f.part('trunk', 27, 36, '''
.oooooooo.
rrrrrrrrrw
oooooooouu
ybbk11kbbn
bnnkssknnn
rrrrrrrrrw
.rrr..rrw.''', z=2, move='chest')
f.part('armL', 16, 33, '''
.........yWWb.
........yWyybb
.....yWWkybbbb
....yWybkybbbn
..ookyybkbbbbn
.ssskybbkbbbnn
.uuukbbnkbbnn.
soookbnnkbnn..
ooook.nkknn...
oouu...kkk....''', on='trunk', move='armd', z=3)
f.part('armR', 33, 33, '''
.yWyb.........
yyybbb........
ybbbbkyWb.....
bbbbnkybbb....
bbbbnkbbbkoo..
nbbbnkbbnksss.
.nbbnkbbnkuuu.
..nbnkbnnkoouu
...nnkkn.koouu
....kkk...ouuu''', on='trunk', move='armd', z=3)
f.part('hipL', 22, 40, '''
..kyWbk
.kyybbk
kyybbnk
kybbnnk
.sssuk.''', z=3)
f.part('hipR', 35, 40, '''
kbbbk..
kbbbnk.
kbbbnnk
kbbnnnk
.kssuu.''', z=3)
f.save()

LEG = '''
.....rrrrrrrrw...
....rrrrrrrwwww..
...rrrrrkkwwwwww.
..rrrrk....wwwww.
..yybb.....nbbn..
.ybbbn.....bbnn..
.bbbbn.....bnnnn.'''
def body(f, trunk, y=36): f.part('trunk', 27, y, trunk, z=2, move='chest', cover=1)
f = Fig('z1_right'); beats(f)
f.part('legs', 21, 40, LEG)
body(f, '''
.bboooo.
bbbooooo
bbbrrrrr
bboooouu
.uoooou.''')
f.part('neck', 29, 35, 'uuuu', on='trunk', z=1)
f.part('head', 25, 30, '''
.wwwoowwooook.
.kwwoouuowwok.
..kwwouuoWkok.
..kkwowwwooook
....kkkwwwwwk.''', on='trunk', z=8)
f.part('cap', 25, 22, cap, on='head', z=9)
f.part('armN', 14, 34, '''
...............kkkk..
............kkkyybbk.
.........kkkyybbbbbbk
..kkk.kkkyybbbbbbbbnk
.koookkoybbbbbbbbbnk.
koooookoobbbbnnnnkk..
koosooouukkkkkkkk....
koouuuukk............
.kuuukk..............
..kkk................''', on='trunk', move='armd', z=6)
f.part('armF', 34, 35, '''
........uuu.
.......oouuu
.bbbnn.ouuuu
bbbbnnnuuuuu
nbbnnnn.uuu.
.nnnnn......''', on='trunk', move='armd', z=1)
f.save()

f = Fig('z2_right', 'z1_right')
f.part('legs', 21, 40, LEG.replace('''..rrrrk....wwwww.
..yybb.....nbbn..''','''..yyyyb....bbbbb.
..yybbn....nbbnn.'''))
body(f, '''
.bboooo.
bbbooooo
bbbrrrrr
ssssssssu
rrrrrrrrw
wwwwwwwww'''.replace('bbbrrrrr','bbbrrrrr.').replace('.bboooo.','.bboooo..').replace('bbbooooo','bbbooooo.'))
f.part('armN', 14, 31, '''
..........kkkkk.....
........kkyyybbk....
.......kyyybbbbbk...
.......kyybbbbbbbk..
.......kybbbbbbbbbk.
........kbbbbbbbbnk.
..kkk.kkknbbbbbbnnk.
.koookkoybknbbbnnnk.
koooookoobbkknnnkk..
koosooouubnnkkkk....
koouuuukkkkk........
.kuuukk.............
..kkk...............''', on='trunk', move='armd', z=6)
f.part('armF', 34, 34, '''
.bbbb.......
bbbbbnk.uuu.
bbbbbnkoouuu
nbbbnnkouuuu
.nnnnk.uuuuu
.nbbnnk.uuu.
..nnn.......''', on='trunk', move='armd', z=1)
f.save()

f = Fig('z3_right', 'z2_right'); f.light('1', 'sseeeess')
f.part('collar', 22, 30, '''
yyb.....
yybb....
yybbn...
.ybbnn..
.ybbbnnn
..ybbbnn''', on='trunk', z=4)
f.part('armN', 14, 33, '''
...........kkkkkkk..
..........kyWWWbbbk.
.........kyWbbbbbbnk
.........kybbbbbbnnk
..kk....kkbbbbbbnnk.
.ksskkkkyWkkkkkkkk..
ksssskyyWbbbbbnk....
kuuuukybbbbbbnnk....
kooooukkbbbnnnk.....
koosuuk.kkkkkk......
.kuuuk..............
..kkk...............''', on='trunk', move='armd', z=6)
f.part('armF', 34, 33, '''
.yWbb.......
yWbbbbk.....
kkkkbbnk.ss.
bbbbkbnkssuu
kkbbnknkouuu
bnkknnk.uuuu
.bbnnk..uuu.
...kk.......''', on='trunk', move='armd', z=1)
f.part('hip', 23, 39, '''
..kkkkkk.
.kyWbbbnk
kyybbbnnk
kybbbbnnk
kssssssuk
.kkkkkkk.''', z=5)
f.save()
