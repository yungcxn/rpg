# arms.py: the stage of the player's twelve weapons: him in the open coat (the game's own body frames, blade level 1 2 3 on the man
# of level 1 3 5), any weapon in his hand, the game's mobs as foes, the land's places as ground. a chapter is a file with
# SCENES = {name: fn(level) -> frames} and LEVELS; build.py films it. a frame is 2 ticks (33 ms), the view 176x100.
#   c = Field2(ground='grass'); h = Hero(c, 40, 62, level); h.weapon = Weapon(level) ; Mob(c, 120, 62, 'wolf')
#   def go(): yield from h.stand(12); yield from h.play(Beat('swing', 0, 5, ang=-120), Beat('swing', 2, 2, ang=40, smear=True, go=6))
#   return c.film(go(), n=170)
import functools, glob, math, os, random, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True; ART = os.path.dirname(HERE)
sys.path[:0] = [HERE, f'{ART}/player/levels', f'{ART}/pirate']
from him import *
import him, his_arms, opencoat as oc
from his_clips import CLIPS
from scene import Foe, near, ahead, slashmark, Puff
HERE = os.path.dirname(os.path.abspath(__file__)); ART = os.path.dirname(HERE)      # again: the stars above bring their own
_mob = None
def Mob(c, x, y, kind, dir='left', hp=9):               # any mob of the game: grazer crab collie kite banger tripod pigeonhole imp wolf vulture skeleton ogre cobra ..
    global _mob
    if kind in ('crab', 'banger'): f = Foe(c, x, y, kind == 'banger', dir, hp); f.kind = kind; return f
    if _mob is None:                                    # by its path: the alien's folder has names of its own (moves, body)
        import importlib.util as iu; q = iu.spec_from_file_location('alien_mob', f'{ART}/alien/mob.py'); _mob = iu.module_from_spec(q); q.loader.exec_module(_mob)
    return _mob.Mob(c, x, y, kind, dir, hp)
REST = (6, -7)                                          # his near hand where a frame has none of its own
class Beat:
    """one stretch of a move: body clip and frame i, n film frames; ang: the weapon's angle at its end (0 ahead, -90 up, 90 down), eased by how
    (line out snap into both hang); go, side: px ahead and down the view over it; hand: px off the clip's own hand; lift: his feet off the ground;
    smear: the weapon draws its way; show: False puts the weapon away; at: a hand of your own instead of the clip's; dir: he turns"""
    def __init__(s, clip, i, n, ang=None, how='out', go=0, side=0, hand=(0, 0), lift=None, smear=False, show=True, at=None, dir=None, ang2=None):
        s.clip, s.i, s.n, s.ang, s.how, s.go, s.side, s.hand, s.lift, s.smear, s.show, s.at, s.dir, s.ang2 = clip, i, n, ang, how, go, side, hand, lift, smear, show, at, dir, ang2
def grip(clip, dir, i, level, off=False):               # the hand that holds the weapon in this frame, as the game has it; None: he shows none
    G = (his_arms.OFF if off else his_arms.GRIPS).get((clip, 'right' if dir == 'left' else dir)); h = G[i] if G and i < len(G) else None
    if h is None: return None
    dx, dy = his_arms.HOLD.get((clip, 'right' if dir == 'left' else dir, i, off, level), (0, 0)); h = h[0] + dx, h[1] + dy
    return (-1 - h[0], h[1]) if dir == 'left' else h
class Hero(Man):
    """him. weapon: an object with draw(h, at, ang) -> {(x, y): letter} round his ground point (at the hand, ang in screen degrees), optional
    under(h, at, ang) (drawn behind him), light (px that glow by night), live(h) once a frame, reach (px from hand to tip, for tip() and swept())
    off: the same for a second hand, its angle ang2. facing left mirrors all. h.f 1 or -1"""
    def __init__(s, c, x, y, blade=1, dir='right', man=None):
        super().__init__(c, None, man or (1, 3, 5)[blade - 1], x, y, dir); s.blade = blade; s.weapon = s.off = None; s.held = False; s.ang, s.ang2 = 60, 60; s.trail = []; s.smearing = False; s.shift = (0, 0); s.own = None
        s.tremble = 0; s.clip = None; s.ways = []; s.reel = None
    ACT = dict(walk='move')
    def frame_(s):
        n = s.ACT.get(s.act, s.act); return n, s.i % CLIPS[n][s.dir][2]
    def px(s): n, i = s.frame_(); return oc.wear(n, s.dir, i, s.level)
    def hand(s, off=False):                             # px round his ground point, mirrored already when he looks left
        if s.own and not off: return (s.own[0] * s.f, s.own[1])
        n, i = s.frame_(); g = grip(n, s.dir, i, s.level, off); g = g or (REST[0] * s.f if s.dir in ('left', 'right') else -7, REST[1]); return round(g[0] + s.shift[0] * s.f), round(g[1] + s.shift[1])
    def turned(s, ang): return 180 - ang if s.f < 0 else ang
    def tip(s, r=None, off=False):                      # the weapon's end: x, y, up of the world
        h = s.hand(off); a = math.radians(s.turned(s.ang2 if off else s.ang)); r = getattr(s.off if off else s.weapon, 'reach', 16) if r is None else r; return s.x + h[0] + math.cos(a) * r, s.y, -(h[1] + math.sin(a) * r) + s.lift
    def tick(s):
        super().tick()
        if s.weapon:
            s.trail.append((s.x, s.y, s.lift, s.hand(), s.turned(s.ang), s.smearing and s.held)); s.trail = s.trail[-8:]
            if hasattr(s.weapon, 'live'): s.weapon.live(s)
    def swept(s, tone, n=4, base=5, reach=None):        # the weapon's own way over the last n frames: tone(k 0 old..1 new, w 0 hand..1 tip, x, y) -> letter or None
        out = {}; T = s.trail[-n - 1:]; R = reach or getattr(s.weapon, 'reach', 16)
        for j, (a, b) in enumerate(zip(T, T[1:])):
            if not b[5]: continue
            m = max(4, int(abs(b[4] - a[4]) * R / 40) + int(abs(b[0] - a[0])))
            for q in range(m):
                k = (j + (q + 1) / m) / max(1, len(T) - 1); u = (q + 1) / m; an = math.radians(lerp(a[4], b[4], u)); hx, hy = lerp(a[0], b[0], u) - s.x + lerp(a[3][0], b[3][0], u), lerp(a[1], b[1], u) - s.y + lerp(a[3][1], b[3][1], u) - lerp(a[2], b[2], u) + s.lift
                for e in range(int(base * 2), int(R * 2) + 1):
                    r = e / 2; x, y = round(hx + math.cos(an) * r), round(hy + math.sin(an) * r); c = tone(k, (r - base) / max(1, R - base), x, y)
                    if c and y <= 5: out[x, y] = c
        return out
    def draw(s, sc):
        if s.hidden: return
        body = s.px(); n, i = s.frame_(); W = s.weapon if s.held else None; O = s.off if s.held else None; j = (s.c.t % 2) * s.tremble
        sc.flat(Cell({(x, y): 'g' for x in range(-12, 13) for y in range(-2, 4) if (x / (9 - min(4, s.lift * .12))) ** 2 + ((y - .5) / 2.4) ** 2 <= 1}), s.x, s.y)
        ph = his_arms.phase_of(n, i) if (n, 'right' if s.dir == 'left' else s.dir) in his_arms.GRIPS else None; low = s.dir == 'up' or (ph is not None and his_arms.behind(n, s.dir, ph)); low = low if s.reel is None else s.reel
        put = lambda px, z, glow=True: px and sc.put(Cell(px, glow), s.x + j, s.y, lift=s.lift, shadow=False, z=s.z + z)
        for w, off, z in ((O, True, .02), (W, False, .04)):
            if w and hasattr(w, 'under'): put(w.under(s, s.hand(off), s.turned(s.ang2 if off else s.ang)), .3)
            if w: put(w.draw(s, s.hand(off), s.turned(s.ang2 if off else s.ang)), (.4 if low and not off or off and s.dir != 'down' else .55) + z, False)
            if w and hasattr(w, 'light'): put(w.light(s, s.hand(off), s.turned(s.ang2 if off else s.ang)), (.4 if low else .55) + z + .005)
        if s.flash > 0: body = {p: 'W' if v != 'k' else 'k' for p, v in body.items()}
        put(body, .5, False)
        for g in s.over: g(sc, s)
    def play(s, *beats):
        for b in beats:
            s.act, s.i, s.held, s.smearing, s.own, s.shift = b.clip, b.i, b.show and s.weapon is not None, b.smear, b.at, b.hand; s.dir = b.dir or s.dir; x, y, a, a2, l = s.x, s.y, s.ang, s.ang2, s.lift
            for k in range(b.n):
                t = EASE[b.how]((k + 1) / b.n); s.x = x + b.go * t * s.f; s.y = y + b.side * t
                if b.ang is not None: s.ang = lerp(a, b.ang, t)
                if b.ang2 is not None: s.ang2 = lerp(a2, b.ang2, t)
                if b.lift is not None: s.lift = lerp(l, b.lift, t)
                yield
            s.smearing = False
    def away(s, n=2):                                   # the weapon goes (the game shows a blade only while it swings)
        for _ in range(n): yield
        s.held = False; s.act, s.i, s.own, s.shift, s.lift = 'idle', 0, None, (0, 0), 0
    def stand(s, n, dir=None): s.held = False; s.own = None; yield from super().stand(n, dir)
    def go(s, dx=0, dy=0, run=False): s.held = False; s.own = None; yield from super().go(dx, dy, run)
    def roll(s, dx=60, n=14): s.held = False; yield from super().roll(dx, n)
GROUNDS = f'{HERE}/ground'
class Field2(Field):                                    # ground: 'grass' (day), or a place cut from the game: ground/<name>.png, 176x100
    def __init__(s, ground='grass', night=False, seed=5, w=176, h=100):
        super().__init__(w, h, night=night, seed=seed); s.place = ground
        if ground != 'grass': s.sc.ground = Image.open(f'{GROUNDS}/{ground}.png').convert('RGB').crop((0, 0, w, s.sc.ground.height)) if os.path.exists(f'{GROUNDS}/{ground}.png') else sys.exit(f'no ground {ground}')
    def film(s, *scripts, n=170): return super().film(*scripts, n=n)
def blob(fn, ang, box, at=(0, 0)): return ink(shape(fn, ang, box, at))    # fn(along, across) -> letter, turned, inked: the way to draw a weapon
