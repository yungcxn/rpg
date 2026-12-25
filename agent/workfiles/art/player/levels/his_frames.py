# his_frames.py: frames of his body off the sheet as letters, and contact sheets of them
import functools, sys
from him import SHEET, BACK, RGB, Image
from his_clips import CLIPS, D4, BOW_ROWS
@functools.lru_cache(maxsize=None)
def cellpx(clip, dir, i, gain=0):
    tx, ty, n, w, flip = CLIPS[clip][dir]; ty += BOW_ROWS * gain if clip.startswith('bow_') else 0
    c = SHEET.crop(((tx + i * w) * 16, ty * 16, (tx + i * w + w) * 16, ty * 16 + 32)); p = c.load(); out = {}; odd = set()
    for x in range(w * 16):
        for y in range(32):
            if p[x, y][3]:
                k = BACK.get(p[x, y][:3])
                if k is None: odd.add(p[x, y]); continue
                out[(-1 - (x - w * 8) if flip else x - w * 8), y - 30] = k
    return out, odd
def sheet(cells, path, cols, w=40, h=36, k=3, foot=31):
    o = Image.new('RGB', (cols * w, -(-len(cells) // cols) * h), RGB['l']); p = o.load()
    for j, q in enumerate(cells):
        X, Y = j % cols * w, j // cols * h
        for a in range(w): p[X + a, Y] = (90, 150, 60)
        for b in range(h): p[X, Y + b] = (90, 150, 60)
        for (x, y), c in (q or {}).items():
            if 0 <= x + w // 2 < w and 0 <= y + foot < h: p[X + w // 2 + x, Y + foot + y] = RGB[c]
    o.resize((o.width * k, o.height * k), 0).save(path)
if __name__ == '__main__':
    out = sys.argv[1]; names = [n for n in CLIPS]; odd = {}
    rows = []
    for n in names:
        r = []
        for d in ('down', 'right', 'up'):
            for i in range(CLIPS[n][d][2]): q, o = cellpx(n, d, i); r.append(q); odd.setdefault(n, set()).update(o)
        while len(r) % 12: r.append(None)
        rows.append((n, r))
    print({k: v for k, v in odd.items() if v})
    page, count, at = [], 0, 1
    for n, r in rows:
        if len(page) + len(r) > 12 * 12: sheet(page, f'{out}/bare_{at}.png', 12); page = []; at += 1
        print(at, len(page) // 12, n); page += r
    sheet(page, f'{out}/bare_{at}.png', 12)
