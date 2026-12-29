# w_shout_sod.py: the matter of the clips. rag(): a flat torn rag of turf, long and thin, corners not rounds, blades over its edges, roots that trail; it turns
# over in the air: grass, a dark sliver on edge, its night coloured belly. torn(): bare ground as narrow tears along the way of the blow, grass between.
# surf(): rip() of w_shout_turf in night colours with straw lit on its lip, drawn once a stage. straw(): blades and pebbles that hang in the air.
from w_shout import *
def ease(k): k = max(0.0, min(1.0, k)); return k * k * (3 - 2 * k)
def out(k): return 1 - (1 - max(0.0, min(1.0, k))) ** 2.4
@functools.lru_cache(maxsize=6000)
def rag_(w, ang, seed, tail, face, bend_):           # ang along, tail where blades and roots stream, face its turn in steps of 30 degrees; -> x, y, c
    g = random.Random(seed * 13 + 1); q = {}; A = math.radians(ang); T = math.radians(tail); F = math.radians(face); n = w * 3; tilt = math.cos(F); H_ = w * g.uniform(.24, .33); cut = [g.uniform(.35, 1.25) for _ in range(9)]; low = [g.uniform(.35, 1.25) for _ in range(9)]; pts = []; x = y = 0.0
    for i in range(n): s = i / (n - 1); a = A + bend_ * (s - .5) * 1.5 + (.35 if s > .62 else 0) * (1 if seed % 2 else -1); x += math.cos(a) / 3; y += math.sin(a) * .8 / 3; pts.append((x, y, a, s))
    mx, my = pts[n // 2][:2]; put_ = lambda X, Y, c, o=True: q.__setitem__((round(X), round(Y)), c) if o or (round(X), round(Y)) not in q else None
    f = tilt; th = 1.2 + w * .035 + 1.4 * (1 - abs(f)); belly = f < -.15; edge = abs(f) <= .15
    for X, Y, a, s in pts:                           # the thickness first: a dark sliver below
        X -= mx; Y -= my; end = min(1, s * 5 + .15, (1 - s) * 4 + .2); j = s * 8; i = min(7, int(j)); up, dn = lerp(cut[i], cut[i + 1], j - i) * H_ * end, lerp(low[i], low[i + 1], j - i) * H_ * end; nx, ny = -math.sin(a), math.cos(a) * .8
        for v in np.arange(-up, dn + .4, .45):
            PX, PY = X + nx * v * abs(f), Y + ny * v * abs(f)
            for t in np.arange(0, th + .1, .5): put_(PX, PY + t, 'n' if t < th - .8 and noise2(int(s * w / 2), int(t), seed) > .3 else 'k', False)
    for X, Y, a, s in pts:
        X -= mx; Y -= my; end = min(1, s * 5 + .15, (1 - s) * 4 + .2); j = s * 8; i = min(7, int(j)); up, dn = lerp(cut[i], cut[i + 1], j - i) * H_ * end, lerp(low[i], low[i + 1], j - i) * H_ * end; nx, ny = -math.sin(a), math.cos(a) * .8
        for v in np.arange(-up, dn + .2, .45):
            PX, PY = X + nx * v * abs(f), Y + ny * v * abs(f); z = soft(s * w * .5, v * 2.6 + 20, seed)
            if edge: continue
            put_(PX, PY, ('g' if v < 1.2 - up and z > .4 else 'k' if z < .36 else 'w' if z > .7 else 'n') if belly else 'n' if z < .28 else 'g' if z < .66 else 'l' if z < .84 or v > 0 else 's')
        if int(s * n) % 4 == 0:                      # blades over both edges, combed back
            for e, m in ((-1, up), (1, dn)):
                L = g.uniform(2, 4.5 + w * .14); B = math.atan2(ny * e * .7 + math.sin(T) * 1.1, nx * e * .7 + math.cos(T) * 1.1); PX, PY = X + nx * m * e * abs(f), Y + ny * m * e * abs(f)
                if g.random() < .7: [put_(PX + math.cos(B) * t, PY + math.sin(B) * t + (.06 * t * t if e > 0 else 0), ('s' if t > L * .55 else 'l') if e < 0 and g.random() < .8 else 'g' if t < L * .7 else 'n', e < 0) for t in np.arange(0, L, .8)]
    for _ in range(max(2, w // 7)):                  # roots
        X, Y, a, s = pts[g.randrange(n)]; L = g.uniform(.3, .55) * w; b = T + g.uniform(-.45, .45); [put_(X - mx + math.cos(b) * t + math.sin(t * .7 + s * 9) * .7, Y - my + th + math.sin(b) * t * .8 + .03 * t * t, 'w' if t < L * .5 else 'u', False) for t in np.arange(0, L, .8)]
    k = np.array(list(q)); return k[:, 0], k[:, 1], np.array([Z[c] for c in q.values()])
def paste(a, lit, P, x, y):
    X_, Y_, c = P; X_, Y_ = X_ + round(x), Y_ + round(y); ok = (X_ >= 0) & (X_ < W) & (Y_ >= 0) & (Y_ < H); a[Y_[ok], X_[ok]] = c[ok]
    if lit is not None: lit[Y_[ok], X_[ok]] = True
def rag(a, lit, x, y, w, ang=0, seed=1, tail=180, face=30, bend_=.3): paste(a, lit, rag_(max(5, round(w)), round(ang / 10) * 10 % 360, seed, round(tail / 20) * 20 % 360, round(face / 30) * 30 % 360, bend_), x, y)
def torn(a, x, y, rx, ry, seed=2, ang=0, k=1.0, open_=.0, thick=.0, blow=1):      # tears round x, y: rx along the blow, ry across; open_: wider ahead; thick: how much is gone; blow -1: it went left
    A = math.radians(ang); c, s = math.cos(A), math.sin(A); dx, dy = (XX - x) * blow, (YY - y) / .7; p, q = dx * c + dy * s, -dx * s + dy * c; h = ry / .7 * (1 + open_ * np.clip(p / rx, -1, 1)); d = (np.abs(p / rx) ** 2.4 + np.abs(q / np.maximum(1, h)) ** 2.4) ** .42; sq = np.maximum(.4, 1 + open_ * p / rx)
    f = noise(p / 17 + 40, q / 3.4 / sq + 40, seed) + .35 * noise(p / 5 + 9, q / 1.8 + 60, seed + 1); m = (f > .98 - .5 * k - thick + .75 * np.maximum(0, d - .45)) & (d < 1.15); e = noise(p / 7 + 3, q / 1.5 + 5, seed + 3); up = m & ~np.roll(m, 1, 0); dn = ~m & np.roll(m, 1, 0)
    ink_ = 'k' if ry > 6 else 'n'; put(a, m, 'n'); put(a, m & (e < .3), ink_); put(a, m & (e > .74), 'w'); st = hash_(IX // 2, IY, seed + 5) > .985; put(a, m & st, 'b'); put(a, up | (np.roll(up, 1, 0) & m & (e < .6)), 'k'); put(a, dn & (hash_(IX, 3, seed) > .3), 'g'); hair = hash_(IX, 9, seed) > .72; put(a, m & np.roll(dn, -1, 0) & hair, 'g'); put(a, m & np.roll(dn, -2, 0) & hair & (hash_(IX, 4, seed) > .4), 'l'); return m
NIGHT_ = np.arange(16); NIGHT_[Z['u']] = Z['w']; NIGHT_[Z['w']] = Z['n']
@functools.lru_cache(maxsize=600)
def surf_(y0, y1, k, high, seed, slope, f, ph, n_, thick):
    a = np.full((H, W), -1); m = (y0 + y1) / 2; P = plates(y0, y1, seed, n_, (3, 6)); r = random.Random(ph * 7 + 1); P = [(p[0], p[1], p[2] * (1 + .1 * math.sin(ph * math.tau / 4 + i * 2)), p[3], p[4] + 1.5 * math.sin(ph * math.tau / 4 + i * 1.3), p[5]) for i, p in enumerate(P)]
    lip = rip(a, None, lambda gy: 104 - slope * (gy - m) - 5 * math.sin(gy / 13), hump(y0, y1 - y0, high / 24, high / 12), y0, y1, k=k / 10, seed=seed, run=ph * .06, f_=f, n_=n_, thick=thick, P=P); b = a >= 0; a[b] = NIGHT_[a[b]]
    for i, (x, y, gy, e) in enumerate(lip):          # its lip: straw and blades blown over, in the light
        X_, Y_ = round(x + f * 2), round(y - 2)
        if noise2(i, 3, seed) > .5 or not (2 <= y < H and 0 <= X_ < W) or a[Y_, X_] >= 0 or a[Y_ - 1, X_ - f] >= 0: continue
        L = 4 + 10 * noise2(i, 5, seed) * k / 10; up = .75 * noise2(i, 6, seed) + .1
        for t in np.arange(0, L, .8):
            X_, Y_ = round(x + f * t), round(y - up * t + .03 * t * t)
            if 0 <= X_ < W and 0 <= Y_ < H: a[Y_, X_] = Z['s' if noise2(i, 8, seed) > .35 else 'W' if t > 2 else 'l']
    Y_, X_ = np.nonzero(a >= 0); return X_ - 104, Y_, a[Y_, X_]
def surf(a, lit, x, y0, y1, k=1.0, high=1.2, seed=11, slope=.55, f=1, ph=0, n_=5, thick=6): paste(a, lit, surf_(int(y0), int(y1), round(k * 8) * 10 / 8, round(high * 12), seed, slope, f, int(ph) % 4, n_, thick), x, 0)      # high in full height at its middle, x where it stands on the ground
def straw(a, lit, x, y, L, ang, tone_='s'):          # one blade that hangs in the air, its root dark
    A = math.radians(ang)
    for t in range(L):
        X_, Y_ = round(x + math.cos(A) * t), round(y + math.sin(A) * t + .03 * t * t)
        if 0 <= X_ < W and 0 <= Y_ < H:
            a[Y_, X_] = Z['n' if t == 0 else 'g' if t < L * .35 else tone_]
            if lit is not None: lit[Y_, X_] = True
def ring_(a, x, y, r, seed=3, k=1.0, inn=0, run=None, sq=.5, tear=1.0, shine=.0):      # the grass lies round him, away: whole grass inside inn, its edge in tongues
    dx, dy = XX - x, (YY - y) / sq; d = np.hypot(dx, dy); th = np.arctan2(dy, dx); wob = .78 + .5 * (noise(np.cos(th) * 3 + 20, np.sin(th) * 3 + 20, seed)); M = np.clip((r * wob - d) / 9, 0, 1) * np.clip((d - inn) / 5, 0, 1) * k; u, v = unit(dx, dy * sq); m = comb(a, M, u, v, 18, seed, shine - .12 + .75 * np.clip(1 - (d - inn) / 16, 0, 1) + .3 * np.clip(1 - np.abs(d / max(1, r) - .75) * 4, 0, 1), run); put(a, m & (d < inn + 15) & (a == Z['n']), 'g'); return m      # no dark ring at his feet
def rim(a, x, y, r, t=0, sq=.5, seed=5):              # the edge of the lying grass: a dark broken line, lit blades lean out over it
    n = round(r * 1.5)
    for i in range(n):
        A = (i + .7 * hash_(i, 1, seed)) / n * math.tau; R = r * (.93 + .14 * hash_(i, 2, seed)); X, Y = x + math.cos(A) * R, y + math.sin(A) * R * sq; L = 3 + round(5 * hash_(i, 3, seed)) + (i + t // 3) % 2
        for j in range(-3, L): X_, Y_ = round(X + math.cos(A) * j), round(Y + math.sin(A) * j * sq - (max(0, j) * .35)); 0 <= X_ < W and 0 <= Y_ < H and a.__setitem__((Y_, X_), Z['n' if j < 0 else 'W' if i % 4 == 0 else 's'])
if __name__ == '__main__':
    c = Air(43); a = nums(c.sc.ground); m = Lad(c, 104, 84, 3, Straw(3, c)).cell()
    for i in range(12): rag(a, None, 16 + i % 6 * 34, 14 + i // 6 * 20, (26, 18, 12)[i % 3], (i * 40) % 180 - 60, i + 1, 180 if i < 6 else 90, (30, 60, 90, 150, 0, 120)[i % 6])
    torn(a, 44, 70, 34, 9, 3, 0); torn(a, 160, 66, 40, 14, 6, 10, open_=.5); torn(a, 60, 98, 50, 8, 9, -8, thick=.15); surf(a, None, 160, 40, 110, 1, .9, 8)
    for (x, y), v in m.px.items(): a[88 + y, 104 + x] = Z[v]
    b = nums(c.sc.ground); surf(b, None, 150, 22, 118, 1, 1.42); [surf(b, None, 20 + 30 * i, 60, 110, .25 + .25 * i, .6, 8, n_=3) for i in range(2)]; o = Image.new('RGB', (W * 3, H * 6))
    for j, q in enumerate((a, b)): z = Image.fromarray(PAL[q]); o.paste(z.resize((W * 3, H * 3), 0), (0, j * H * 3))
    o.save(f'{OUT}/shout/sod.png'); z = Image.new('RGB', (W * 2, H)); [z.paste(Image.fromarray(PAL[q]), (W * j, 0)) for j, q in enumerate((a, b))]; z.save(f'{OUT}/shout/sod_1x.png')
