# ring_page.py: the rings of the game and one new picture beside them, on the bag's ground and on grass: scratch/zombie/morph/ring_<name>.png, look.png all of them
from PIL import Image
import sys, os; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from scene import stage, ROOT
RGB = stage.RGB; S = ROOT + '/agent/scratch/zombie/morph/'
def rings():
    L = open(HERE + '/parts/ring.txt').read().split('\n')[1:]; out = {}
    for i in range(0, len(L) - 1, 17):
        im = Image.new('RGBA', (16, 16)); out[L[i]] = im
        for y, r in enumerate(L[i + 1:i + 17]):
            assert len(r) == 16, (L[i], y, r)
            for x, c in enumerate(r): c != '.' and im.putpixel((x, y), RGB[c] + (255,))
    return out
if __name__ == '__main__':
    sheet = Image.open(ROOT + '/assets/sheet.png').convert('RGBA'); old = [sheet.crop((x * 16, y * 16, x * 16 + 16, y * 16 + 16)) for x, y in ((5, 47), (6, 47), (7, 47), (191, 45))]; rows = []
    for k, p in rings().items():
        o = Image.new('RGBA', (92, 40), RGB['n'] + (255,)); o.paste(RGB['l'] + (255,), (0, 20, 92, 40))
        for y in (2, 22): [o.alpha_composite(q, (2 + i * 18, y)) for i, q in enumerate(old + [p])]
        o.convert('RGB').save(f'{S}ring_{k}.png'); rows.append(o)
    v = Image.new('RGB', (92 * 2, 80)); [v.paste(o, (i % 2 * 92, i // 2 * 40)) for i, o in enumerate(rows)]; v.resize((v.width * 7, v.height * 7), 0).save(S + 'look_rings.png')
