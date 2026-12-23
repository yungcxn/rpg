# sheet.py <sets> <frames> [scale] [flat]: the player, then levels 1 2 3; down in one half, right in the other; a row a set and frame
import sys, os
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__)); B = os.path.dirname(D)
sets, fr, K = sys.argv[1], [int(q) for q in sys.argv[2].split(',')], int(sys.argv[3]) if len(sys.argv) > 3 else 7
flat = 'flat' in sys.argv; x0, x1, y0 = 0, 64, 12; w, h = x1 - x0, 48 - y0
o = Image.new('RGB', (w * 7, h * len(sets) * len(fr)), (63, 158, 89))
def cell(p, i):
    im = Image.open(p).convert('RGBA').crop((i * 64 + x0, y0, i * 64 + x1, 48))
    if flat: im = Image.merge('RGBA', [im.getchannel('A').point(lambda v: 0)] * 3 + [im.getchannel('A')])
    return im
r = 0
for s in sets:
    for i in fr:
        c = 0
        for f in ('down', 'right'):
            for l in '0123':
                if f == 'right' and l == '0': continue
                p = (f'{B}/player/{{}}p_down_1.png' if l == '0' else f'{D}/{{}}{s}_{f}_{l}.png').format('raw/' if flat else '')
                if os.path.exists(p):
                    q = cell(p, i); o.paste(q, (c * w, r * h), q)
                c += 1
        r += 1
o.resize((o.width * K, o.height * K), 0).save(f'{D}/sheet.png'); print(o.size)
