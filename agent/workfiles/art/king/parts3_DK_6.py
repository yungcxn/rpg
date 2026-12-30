# parts3_DK_6.py: what DK_6, DK_7, DK_8 share: keyed moves, a crown hung at a tilt, dents in the grass
from parts3_DK_1b import *
def ease(u): u = min(1, max(0, u)); return u * u * (3 - 2 * u)
def keyed(t, *keys):                                  # keys (t, value) round the loop of 24, eased between them
    t %= N
    ks = [*keys, (keys[0][0] + N, keys[0][1])]
    if t < ks[0][0]: t += N
    for (a, x), (b, y) in zip(ks, ks[1:]):
        if a <= t <= b: return x + (y - x) * ease((t - a) / max(1, b - a))
    return keys[-1][1]
def raw(text): g = text.split(); return rows(-(max(map(len, g)) // 2), 1 - len(g), text)      # a grid without its ink, its lowest row at 0
def tilt(px, k, x0=-.5): return {(x, y + round(k * (x - x0))): c for (x, y), c in px.items()}   # turned a little: columns slide, k px a px
def hung(text, x, y, k, t, start=2, on='so', to='W', slow=1.4):   # a crown in the air, inked, its glint once a loop
    return move(ringed(glint(tilt(raw(text), k), t, start, slow, 2, on, to)), round(x), round(y))
SOLE = {1: ('.nnn.. n.n.nl .n.n.l n.n.nl .n.nl. ..nnl. .n.nl. ..nll.', '.n.n.. ..n..l .n.n.. ...n.l ..n... ...nl. .n.... ..n.l.', '..n... ...... .n.n.. .....l ...... ..n... ...l..'),
        2: ('..nnn.. .n.n.nl n.n.n.l .n.n.nl n.n.n.l .n.n.l. ..nnnl. .n.n.l. ..n.nl. ...lll.', '..n.n.. .n...nl ..n.n.. .n...nl ..n.n.. .....l. ..n.n.. .n...l. ..n.n.. ....l..', '..n.... ....n.. ......l ..n.... ....... ....nl. ....... ..n....')}
def sole(big, age, side, flip_):                      # a big boot pressed into the grass: dark upper lip, light lower one, the grass itself between
    px = rows(-3, -4 - big, SOLE[big][age]); px = mirror(px) if flip_ else px
    return {(-y, x): c for (x, y), c in px.items()} if side else px
def dents(fr, t, off, big=1, every=12, life=15, back=0):     # the prints of the tall one: one a long step, left and right in turn; they stay on the ground
    vx, vy = SPEED[fr.dir]; o = {}
    if fr.act == 'idle':
        for s in (-1, 1): o.update(move(sole(big, 0, vy == 0, s > 0), s * off if vx == 0 else -9, -3 if vx == 0 else 3 * s))
        return o
    for n in (0, 1):
        for lap in (0, N):
            a = (t - n * every) % N + lap
            if a < life:
                s = 1 if n else -1; x, y = (s * off, 0) if vx == 0 else (0, 3 * s); x -= vx * a + math.copysign(back, vx) * bool(vx); y -= vy * a + math.copysign(back, vy) * bool(vy)
                o.update(move(sole(big, 0 if a < 5 else 1 if a < 10 else 2, vy == 0, s > 0), round(x), round(y)))
    return o
def tidy(px, least=6):                                # crumbs smaller than least px fall away
    todo = set(px); o = {}
    while todo:
        st = [todo.pop()]; got = set(st)
        while st:
            x, y = st.pop()
            for p in [(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)]:
                if p in todo: todo.remove(p); st.append(p); got.add(p)
        if len(got) >= least: o.update({p: px[p] for p in got})
    return o
