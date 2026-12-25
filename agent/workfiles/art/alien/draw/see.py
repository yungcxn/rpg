# see.py out scale kind ..: drawn parts, levels 1 2 3 right then down, on grass; beats=1 shows 4 beats of each under each other
import sys, os
sys.path.insert(0, '/home/can/Documents/rpg/agent/workfiles/art/alien')
import scene, alien
from PIL import Image
INV = {c: q for q, c in scene.stage.BACK.items()}; W, H = 56, 46
def im(kd, l, f, i):
    m = Image.new('RGB', (W, H), INV['l'])
    try: P, B, L = alien.read(f'{alien.MINE}/parts/{kd}{l}_{f}.txt')
    except FileNotFoundError: return m
    own = {}
    for n, q in sorted(P.items(), key=lambda v: v[1]['z']): px = alien.piece(q, L, i); dx, dy = alien.shifted(P, B, n, i); own.update(alien.moved(px, dx, dy))
    for (x, y), c in alien.finish(own).items():
        if 0 <= x + W // 2 < W and 0 <= y + H - 6 < H: m.putpixel((x + W // 2, y + H - 6), INV[c][:3])
    return m
out, k = sys.argv[1], int(sys.argv[2]); beats = (0, 2, 4, 6) if os.environ.get('beats') else (0,); F = os.environ.get('F', 'right down').split(); R = [[im(kd, l, f, i) for f in F for l in (1, 2, 3)] for kd in sys.argv[3:] for i in beats]
o = Image.new('RGB', (W * len(R[0]), H * len(R))); [o.paste(c, (x * W, y * H)) for y, r in enumerate(R) for x, c in enumerate(r)]; o.resize((o.width * k, o.height * k), 0).save(out)
