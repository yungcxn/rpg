# pips.py: the game's piles of stacks over a head (view/fight/status.zig: a pile a kind, 3 px a stack, the newest drops 2 px onto it), for the clips of page 2. slow and agility are the game's own cells, clawed and fearshock are new
import os
from PIL import Image
import stage
from stage import Cell
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4)
def art(t): return {(x, y): c for y, r in enumerate(t.split()) for x, c in enumerate(r) if c != '.'}
def sheet(*at):
    im = Image.open(f'{ROOT}/assets/sheet.png').convert('RGBA'); tone = {q[:3]: c for q, c in stage.BACK.items()}; out = []
    for X, Y in at: c = im.crop((X * 16, Y * 16, X * 16 + 16, Y * 16 + 16)); p = c.load(); out.append({(x - 1, y - 1): min(tone.items(), key=lambda q: sum(abs(a - b) for a, b in zip(q[0], p[x, y])))[1] for x in range(16) for y in range(16) if p[x, y][3]})
    return out
PIP = dict(clawed=[art('....kk. ..kkWk. .kWWyk. kWWyk.. kWsuk.. kwrrk.. .kkk...')], fearshock=[art('.kkkkk. kWWWWWk kWkkkWk kWksk.k kWkkkWk kyWWWyk .kkkkk.'.replace('kWksk.k', 'kWkWkWk'))], slow=sheet((25, 49), (26, 49), (27, 49), (28, 49)), agility=sheet((33, 49), (34, 49)))
TURN = dict(slow=20, agility=8)
def piles(c, sc, x, y, up, have, land):              # have: kind -> stacks; land: kind -> the frame its newest came down
    have = {k: n for k, n in have.items() if n > 0}; w = {k: 1 + max(a for a, _ in PIP[k][0]) for k in have}; left = round(x - (sum(w.values()) + len(w) - 1) / 2)
    for k, n in have.items():
        px = {}; p = PIP[k][c.t // TURN.get(k, 9) % len(PIP[k])]; h = max(b for _, b in p)
        for i in range(n): d = i * 3 + (max(0, 2 - (c.t - land.get(k, -9)) // 1) if i == n - 1 else 0); px.update({(a, b - h - d): v for (a, b), v in p.items()})
        sc.put(Cell(px, True), left, y, lift=up, shadow=False, z=40); left += w[k] + 1
