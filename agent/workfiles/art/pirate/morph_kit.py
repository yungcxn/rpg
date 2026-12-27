# morph_kit.py: what every idea of the page pirate-morph shares (change, steps, dash, gate, splash, passive): the player's own man and
# the pirate as one actor, the game's real river and sea as moving grounds, the clip's lengths. a file of ideas: SCENES = {name: fn(level)}
from scene import *
from scene import stage
from swap import tumble, loosehat, pool
from captain import splash
from show import Cell, ink
import moves
PLATE = os.path.join(ROOT, 'agent/scratch/pirate/morph/plate')
IN, STAY, BACK, REST = 36, 20, 26, 9                # frames of 33 ms: into him at most, as the pirate, back at most, the man before and after
@functools.lru_cache(maxsize=None)
def men():                                          # the player's frames (coat 3): {(move, facing, i): Cell}, feet on 0, his idle's middle on 0
    rows = [l.split() for l in open(f'{ROOT}/assets/player/bodies.txt')]; im = Image.open(f'{ROOT}/assets/player/level_3.png').convert('RGBA'); let = {v: k for k, v in stage.RGB.items() if k != '.'}; out = {}
    cut = lambda at: im.crop((int(at.split(',')[0]) * 48, int(at.split(',')[1]) * 32, int(at.split(',')[0]) * 48 + 48, int(at.split(',')[1]) * 32 + 32))
    rest = {w[1]: cut(w[4]).getbbox() for w in rows if w[0] == 'idle' and int(w[2]) == 0}
    for w in rows:
        if w[1] not in rest: continue
        c = cut(w[4]); x0, _, x1, y1 = rest[w[1]]; mid = (x0 + x1 - 1) // 2
        out[w[0], w[1], int(w[2])] = Cell({(x - mid, y - y1 + 1): let[c.getpixel((x, y))[:3]] for x in range(48) for y in range(32) if c.getpixel((x, y))[3]})
    return out
def man(move, i=0, facing='right'): return men()[move, facing, i]
def plate(c, name, at=0):                           # the real water behind it all: 'river' 200x100 (water from about x 48 to 128), 'sea' 196x100
    im = Image.open(f'{PLATE}/{name}.png').convert('RGB'); w = dict(river=200, sea=196)[name]
    def d(sc, t): k = (t + at) % 150; sc.ground = im.crop((k % 30 * w, k // 30 * 100, k % 30 * w + w, k // 30 * 100 + 100)).crop((0, 0, sc.w, sc.h))
    c.each.insert(0, d)
class Both(Him):
    """Him, and the man he is: .man (move, i) shows the player's frame instead; .under_ [(px, dx, dy)] on the grass below him, .over_
    before him, .clip fn(x, y, letter) -> letter or None on what he shows (px round his feet: cut at a water line, tear, tint)"""
    def __init__(s, c, x, y, hatname='tricorn', level=2, man=('idle', 0)): super().__init__(c, x, y, hatname, level); s.man, s.under_, s.over_, s.clip, s.shade = man, [], [], None, True
    def cell(s):
        q = man(*s.man) if s.man else super().cell()
        if s.man and s.f < 0: q = q.flip()
        return Cell({p: n for p, v in q.px.items() for n in [s.clip(*p, v)] if n}, q.glow) if s.clip else q
    def draw(s, sc):
        for px, dx, dy in s.under_: sc.flat(Cell(px, True), s.x + dx, s.y + dy)
        s.under_ = []; f = sc.flat
        if not s.shade: sc.flat = lambda *a: None
        try: super().draw(sc)
        finally: sc.flat = f
        for px, dx, dy in s.over_: sc.put(Cell(px, True), s.x + dx, s.y, lift=-dy, shadow=False, z=1)
        s.over_ = []
    def as_man(s, n, move='idle', i=None):          # n frames as the man; idle breathes by itself
        for _ in range(n): s.man = (move, s.c.t // 16 % 2 if i is None and move == 'idle' else i or 0); yield
    def as_him(s, n): s.man = None; yield from s.stand(n)
def film(w, h, script, n, x=None, y=None, seed=5, level=2, hatname='tricorn', back=None, man=('idle', 0)):
    """one clip: script(c, me) is a generator, n frames are kept"""
    c = Stage(w, h, seed=seed); me = Both(c, x or w // 2, y or h - 22, hatname, level, man)
    if back: plate(c, back)
    return c.film(script(c, me), n=n)
def _check(level):                                  # the kit itself: man, pirate, man on grass; the river; the sea
    def s(c, me): yield from me.as_man(8); yield from me.as_him(8); yield from me.as_man(4)
    return film(128, 84, s, 20)
def _river(level):
    def s(c, me): me.man = None; yield from me.go(110, 2)
    return film(200, 100, s, 50, 30, 66, back='river')
def _sea(level):
    def s(c, me): me.man = None; me.shade = False; splash(c, 120, 60, 1.2); yield from me.as_him(20)
    return film(196, 100, s, 20, 40, 60, back='sea')
SCENES = dict(check=_check, river=_river, sea=_sea); LEVELS = dict(check=(2,), river=(2,), sea=(2,))
