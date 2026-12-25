# base_moves.py: his moves without a weapon, for game.py. the picked poses (scene.py, body.py) at the game's speeds: he walks 1.4 px a tick and gallops 2.4,
# twice as fast as in the clips, so the walk's stride is a third longer and a round of it takes 20 ticks, the gallop's 18
from game import *
import body as him, levels
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'halt', 'hurt', 'tired')
STRIDE = 1.3; STEPS = 10; LEAPS = 9
def cl(pose, f, level): s = type('S', (), dict(p=pose, dir=f, coat=COAT or level)); return him.Him.cl.fget(s)
def wave(level, k, snap=0): return () if (COAT or level) == 1 else (int(k * levels.PHASES) % levels.PHASES, snap)      # one swell a stride, rump to nape
def snapped(k, at): d = min((k - a) % 1 for a in at); return 2 if d < .2 else 1 if d < .4 else 0             # its lip flies forward as the forepaws land
BOB = .55; LEVEL = {n: sum(g[n][2] for g in WALK) / len(WALK) for n in ('hip', 'chest', 'head')}                 # at twice the speed the clip's bob is a shake
def longer(g):                                       # the feet reach further, each about its own middle; higher off the ground where they swing
    o = dict(g, **{n: (*g[n][:2], m + (g[n][2] - m) * BOB) for n, m in LEVEL.items()})
    for n, mid in (('rh', 6), ('lh', 6), ('rf', -6), ('lf', -6)): a, b, c = g[n]; low = 1.8 if n in ('rh', 'lh') else 0; o[n] = (a, mid + (b - mid) * STRIDE, low + (c - low) * 1.2)
    return o
def gait(G, n, f, level, lift, snaps):
    out = []
    for i in range(n):
        q = i / n * 6; j = int(q); p = Pose(**G[j]).mix(Pose(**G[(j + 1) % 6]), q - j); p.wave = wave(level, i / n, snapped(i / n, snaps)); s = math.sin(2 * math.pi * (i / n - .02)) if lift else 0
        p.tail = (p.tail[0] + (2.6 if lift else 1.4), p.tail[1]); out.append(Frame(p, 2, 0, cl(p, f, level), up(q) if lift else 0))
    return out
def up(q): return round(max(0, math.sin((q - 5) / 2 * math.pi) * 3 if q > 5 else math.cos(q / 1.4 * math.pi / 2) * 3 if q < 1.4 else 0))
def tired(f, level):                                 # head low, jaws open, his flanks go; the swell lies flat behind his nape
    out = []
    for i in range(12):
        k = .5 - .5 * math.cos(i / 12 * math.tau); p = P(tilt=9 - 3 * k, squat=2.5, chest=(0, 1, -3.4 + 1.8 * k), head=(0, 1.5, -2.5 + 1.6 * k), pitch=15, jaw=.35 + .5 * (i % 4 < 2), rh=(7.4, 8, 1.8), lh=(7.4, 12, 1.8), rf=(5.6, -7, 0), lf=(5.6, -4, 0), tail=(-3, 0), mane=.8, rd=(0, .4, -1), ld=(0, .4, -1))      # his paws carry him all through
        p.wave = (0, 0) if (COAT or level) > 1 else (); out.append(Frame(p, 5, 0, cl(p, f, level)))
    return out
def script(name, f):                                 # for any actor
    w = 60 if f == 'right' else 34
    return dict(dash=lambda me: me.play(Key(COIL, 1, 0), Key(PUSH, 2, w * .22, 'line', lift=1), Key(BOUND, 3, w * .34, 'line', lift=6), Key(REACH, 3, w * .32, 'line', lift=4), Key(LANDED, 2, w * .12, lift=0)),
        land=lambda me: started(me, LANDED, (Key(TUCK, 3, 2), Key(me.rest, 5, 0, 'both'))),
        halt=lambda me: started(me, P(**RUN[3]), (Key(him.STOP, 3, 7), Key(him.STOP, 4, 4), Key(him.WHIP, 4, how='both'), Key(me.rest, 5, 0, 'both'))),
        hurt=lambda me: me.struck(-1 if f != 'left' else 1, 14))[name]
def started(me, pose, keys): me.p = pose; yield from me.play(*keys)
def stands(me): n = {1: 48, 2: 144, 3: 48}[me.level]; me.mind.update(w=24, round=min(72, n)); return me.stand(n)      # breath 48 frames round, the swell of body 2 72, of 3 48: his round is the weapon's, a body 2 rolls once in 48 then
def idle(level, f): return capture(level, stands, f)
def moves(name, f, level):
    if name == 'idle': return idle(level, f)
    if name == 'walk': return gait([longer(g) for g in WALK], STEPS, f, level, False, (0, .5))
    if name == 'run': return gait(RUN, LEAPS, f, level, True, (.15,))
    if name == 'tired': return tired(f, level)
    return capture(level, script(name, f), f)
