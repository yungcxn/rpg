# sheet.py <sets> <facings: down,right> <levels 13> [frame] [scale] [flat]: levels across, sets down -> sheet.png; a 1x copy at the right
import sys
from PIL import Image
sets, fs, lv = sys.argv[1], sys.argv[2].split(','), sys.argv[3]; fr = int(sys.argv[4]) if len(sys.argv) > 4 else 0; K = int(sys.argv[5]) if len(sys.argv) > 5 else 5; flat = len(sys.argv) > 6
W, H = 40, 38; cols = [(f, l) for f in fs for l in lv]; import os
o = Image.new('RGB', (W * len(cols), H * len(sets)), (63, 158, 89))
for r, s in enumerate(sets):
    for c, (f, l) in enumerate(cols):
        p = f'{s}_{f}_{l}.png'
        if not os.path.exists('raw/' + p): continue
        b = (fr * 64 + 12, 10, fr * 64 + 52, 48)
        if flat: a = Image.open('raw/' + p).crop(b); o.paste((10, 8, 13), (c * W, r * H), a.getchannel('A'))
        else: o.paste(Image.open(p).convert('RGB').crop(b), (c * W, r * H))
big = o.resize((o.width * K, o.height * K), 0); out = Image.new('RGB', (big.width + o.width + 10, big.height)); out.paste(big, (0, 0)); out.paste(o, (big.width + 10, 0)); out.save('sheet.png')
