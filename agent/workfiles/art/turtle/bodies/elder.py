# elder.py a <zoom> <out.png> <facings> [save <dir>]: the picked turtle, The Elder on the Saw Back body, three levels, four facings, 8 frames each.
# grids are the head without its outline; X Y Z skin from light to dark, H I J horn, G the light in the eye, F a fold; T U V the horns' tones
import os, sys
if __name__ == '__main__' and os.environ.get('PYTHONHASHSEED') != '6': os.environ['PYTHONHASHSEED'] = '6'; os.execv(sys.executable, [sys.executable, *sys.argv])  # rig's px ties fall by hash order: 6 is the picked body
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import figure, horns, kit, turtle as base
from figure import Head, glyph
from PIL import Image
figure.SKINS.update({1: 'ouw', 2: 'ipn', 3: 'ipn'}); figure.MUZ.update({1: 'ouw', 2: 'iip', 3: 'eip'}); figure.SETS.clear(); figure.SIDE.clear()
def of(n): return lambda g: figure.SETS.setdefault(n, g)
def on(n): return lambda g: figure.SIDE.setdefault(n, g)
def eyeglow(s): return s.replace('G', 's')
def put(h, rows, x, y, ink=True): h.put(eyeglow(rows), x, y, ink=ink)
# facing down: x -5 .. 6 is the head's twelve px; y 1 its crown
@of('a')
def elder(h):  # the giant tortoise: narrow skull, heavy lids, a long throat in folds
    up = RISE[h.L]
    for k in range(-(-(up + 3) // 2)): put(h, '.YYYYYZZ.|YYYYYZZZZ' if k else '..YYYZZ..|.YYYYZZZ.', -4, 12 - up + 2 * k)
    h.y -= up
    put(h, '''
...XXYYYY...
..XXYYYYYZ..
.XXYYYYYYZZ.
.XYYYYYYYYZ.
.XYZYYYYZZZ.
.YZkkYYkkZZ.
.ZkGkYYkGkZ.
.YZZZHIZZZZ.
..YYHHIIZZ..
..YkHHIIkZ..
...ZkkkkZ...
....YYZZ....''' if h.i not in (5, 6) else '''
...XXYYYY...
..XXYYYYYZ..
.XXYYYYYYZZ.
.XYYYYYYYYZ.
.XYYYYYYYZZ.
.YYYYYYYYZZ.
.ZkkkYYkkkZ.
.YZZZHIZZZZ.
..YYHHIIZZ..
..YkHHIIkZ..
...ZkkkkZ...
....YYZZ....''', -5, 0)
# facing right: x 0 the back of his head. the horn is only the beak's tip (a big one is a parrot's)
def skull(h, rows, x=1, y=0): put(h, rows, x, y)
def shut(h, rows, *pairs):
    if h.i in (5, 6):
        for a, b in pairs:
            assert a in rows, a
            rows = rows.replace(a, b)
    return rows
@on('a')
def elder_s(h):
    up = RISE[h.L]; left = kit.LX > 0  # facing left is drawn facing right and mirrored: there the light falls on his face, not on the back of his head
    for k in range(-(-(up + 2) // 2)): put(h, '.ZYYYYXX.|.ZZYYYYX' if left else '.XYYYYZZ.|.YYYYYZZZ', 0 - k // 2, 11 - up + 2 * k)
    h.y -= up; h.x += 1
    skull(h, shut(h, """
...ZYYYXXX....
.ZYYYYYYXXXY..
ZZYYYYYYYYXXX.
ZYYYYYZZZYYXX.
ZYYYYZkkkkYYX.
ZYYYYYkGkZYYHH
ZZYYYYZZZYYHHI
ZZYYYYYYYYYHHI
ZZYYYZkYYYYkkI
.ZZYYZZkkkkYY.
...ZZZZZZZZY..""" if left else """
...XXXYYZ.....
.XXYYYYYYZZ...
XYYYYYYYYYZZ..
XYYYYYZZZYYZZ.
YYYYYZkkkkZZZ.
YYYYYYkGkZYYHI
YYYYYYZZZYYHHI
ZYYYYYYYYYYHIJ
ZYYYYZkYYYYkkJ
.ZYYYZZkkkkZZ.
...ZZZZZZZZZ..""", ('Zkkkk', 'YYYYY'), ('kGkZ', 'kkkZ')), 0)
def elder_up(f, P, L, dy):
    f.put(figure.stamp("""
...XXYYYY...
..XXYYYYYZ..
.XXYYYYYYZZ.
.XYYYYYYYYZ.
.XYYYYYYYZZ.
.YYYYYYYYZZ.
.ZYYYYYYZZZ.
..ZYYYYZZZ..
..kkkkkkkk..
..YYYYYZZZ..
..kkkkkkkk..
.YYYYYYZZZZ.
.kkkkkkkkkk.
.YYYYYYZZZZ.""", 26, P['head'][1] - 5 - RISE[L]), dy=dy, keep=True)
figure.saw.BACK_OF_HEAD['a'] = elder_up
RISE = {1: 1, 2: 3, 3: 4}
if __name__ == '__main__':
    sets, z, out, fs = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4].split(','); CW = 48; n = 1 if len(fs) > 1 else 2; N = -(-len(sets) // n)
    o = Image.new('RGB', (CW * 3 * len(fs) * n, 46 * N)); grass = Image.open(f'{D}/../../bodies-tools/grass.png').convert('RGB').crop((9, 2, 9 + CW, 48))
    for j, s in enumerate(sets):
        for a, face in enumerate(fs):
            for L in (1, 2, 3):
                g = figure.draw(s, face, L, int(os.environ.get('FRAME', 0))); x0, y0 = (j % n * len(fs) * 3 + a * 3 + L - 1) * CW, j // n * 46; o.paste(grass, (x0, y0))
                for y in range(2, 48):
                    for x in range(9, 9 + CW):
                        if g[y][x] != '.': o.putpixel((x0 + x - 9, y0 + y - 2), glyph.RGB[g[y][x]])
                if len(sys.argv) > 6: glyph.save([figure.draw(s, face, L, i) for i in range(8)], sys.argv[6], f'turtle-body-{face}-{L}')
    o.resize((o.width * z, o.height * z), 0).save(out)
