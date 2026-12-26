# whirl_mix.py: the three greys on him, side by side: scratch/dragon/weapons/whirl/mix.png
import sys, os; sys.dont_write_bytecode = True; H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, H + '/../../mobs']
import whirl, whirl_look as WL, strip, arena
from PIL import Image
S = H + '/../../../../scratch/dragon/weapons/whirl/'; o = Image.new('RGB', (3 * 402, 3 * 162 + 90))
for i, m in enumerate('abc'):
    WL.GREY[0] = m; f = whirl.arms_thunder(3)[14]; g = whirl.arms_thunder(2)[14]; b = whirl.shape_bank(3)[8]
    for j, q in enumerate((f, g, b)): im = q.convert('RGB').crop(((10, 35, 110, 100), (10, 35, 110, 100), (30, 25, 170, 100))[j]); k = (4, 4, 2.86)[j]; w = im.resize((int(im.width * 2.4), int(im.height * 2.4)), 0).crop((0, 0, 400, 160)); o.paste(w, (i * 402, j * 162)); o.paste(im, (i * 402 + 268 if j < 2 else i * 402 + 250, j * 162 + 40) if j < 2 else (i * 402 + 100, 3 * 162 + 5))
o.save(S + 'mix.png')
