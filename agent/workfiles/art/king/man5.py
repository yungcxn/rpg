# man5.py: the men under the dark crowns of round 5: the player's own px, strongly recoloured (his skin, hair, eyes, cloth), a cast that differs man from man; python3 man5.py -> scratch/king/r5/men.png
# man(fr, key) -> px of the whole man (head, trunk, arms, legs) without a crown; head(fr, key) -> the head alone; eyes and marks are in it already, WHO says who he is
from kingkit import *
from eyes3 import eyes
# face: light, shade | hair: light, dark | eye white, pupil | cloth (was red), tunic light, tunic dark | marks: px under the eyes, (dx from the white eye px, dy, letter)
CAST = {
    '26': ('w', 'k', 'n', 'k', 'W', 'r', 'r', 'n', 'k', ((0, 1, 'k'),)),
    '6':  ('y', 'b', 'n', 'k', 'k', 'k', 'p', 'b', 'n', ((0, 1, 'k'),)),
    '18': ('p', 'n', 'W', 'y', 's', 'k', 's', 'n', 'k', ()),
    '20': ('e', 'i', 'k', 'k', 'k', 'k', 'n', 'b', 'n', ((0, 1, 'r'), (0, 2, 'r'))),
    '11': ('W', 'y', 'W', 'y', 'k', 'r', 'W', 'W', 'y', ()),
    '8':  ('r', 'w', 'w', 'k', 's', 'k', 'w', 'r', 'k', ()),
    '21': ('n', 'k', 'y', 'b', 'W', 'k', 'u', 'u', 'w', ((0, 1, 'W'),)),
    '4':  ('u', 'w', 'r', 'w', 'W', 'k', 'w', 'n', 'k', ((0, 1, 'r'),)),
    '23': ('b', 'n', 'w', 'k', 'W', 'k', 'r', 'W', 'y', ((0, 1, 'p'),)),
}
def head(fr, key):
    f, fd, h, hd, W_, P_, c, a, b, marks = CAST[key]; o = {}
    for p, q in headpx(fr).items():
        o[p] = {'u': h, 'w': hd}.get(q, q) if fr.part[p] == 'hair' and not _brow(fr, p) else {'o': f, 'u': fd, 'w': fd, 'W': W_}.get(q, q)
    e = eyes(fr, W_, P_); o.update(e)
    for (x, y), q in e.items():
        if q == W_:
            for dx, dy, l in marks:
                if (x + dx, y + dy) in o: o[x + dx, y + dy] = l
    return o
def _brow(fr, p): return p[1] >= -15 - (fr.dir == 'right') and sum(fr.part.get((p[0] + a, p[1] + b)) == 'face' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) >= 3
def man(fr, key):
    f, fd, h, hd, W_, P_, c, a, b, marks = CAST[key]; hd_ = head(fr, key); o = {}
    for p, q in fr.px.items():
        if p in hd_: continue
        part = fr.part[p]; o[p] = c if part == 'cloth' and q != 'k' else {'u': a, 'w': b}.get(q, f if part == 'hand' and q != 'k' else q)
    return {**o, **hd_}
if __name__ == '__main__':
    import set_DK_h3
    ks = list(CAST); w, h = 26, 32; o = Image.new('RGB', (w * (len(ks) + 2), h * 3))
    for j, d in enumerate(('down', 'right', 'up')):
        fr = at('idle', d, 0); pics = [Look(dict(fr.px)), set_DK_h3.dress(fr, 1, 0)] + [Look(man(fr, k)) for k in ks]
        for i, q in enumerate(pics): o.paste(paint(q, 0, 'idle', d).crop((CX - 13, FEET - 27, CX + 13, FEET + 5)), (i * w, j * h))
    big(o, 7).save(f'{OUT}/r5/men.png'); print(ks)
